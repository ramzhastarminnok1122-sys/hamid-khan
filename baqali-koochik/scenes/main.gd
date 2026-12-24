extends Node2D
## صحنه‌ی اصلی «بقالی کوچیک» — نمای رو‌به‌روی داخل مغازه
## چیدمان دقیقاً مثل نقاشی: قفسه‌ها چپ، صندوق وسط، در ورودی EN راست

const VIEW_W = 480.0
const VIEW_H = 720.0

# نواحی نقاشی (نمای رو‌به‌رو)
const SHELF_AREA = Rect2(14, 150, 150, 430)     # چپ: قفسه‌های طبقه‌طبقه
const COUNTER_AREA = Rect2(190, 420, 130, 180) # وسط: پیشخوان صندوق + فروشنده
const DOOR_AREA = Rect2(360, 150, 106, 300)    # راست: در نیمه‌باز با تابلوی EN

const ShopPanelScene = preload("res://scenes/shop_panel.tscn")

var hud_layer: CanvasLayer
var money_label: Label
var level_label: Label
var title_label: Label
var register_label: Label
var toast_label: Label
var toast_timer = 0.0
var customer_timer = 4.0
var auto_customers = true
var customers_visual: Array = []   # مشتری‌های روی صحنه (انیمیشن)
var shop_panel: Node = null
var selected_product = "juice"    # محصولی که با کلیک روی خانه‌ی خالی گذاشته می‌شود
var time_passed = 0.0
var save_flash = 0.0

# بافت‌های بارگذاری‌شده (از AssetLoader — در صورت نبود، جایگزین رنگی)
var tex_shelf: Texture2D
var tex_counter: Texture2D
var tex_register: Texture2D
var tex_door: Texture2D
var tex_cashier: Texture2D
var tex_customer: Texture2D
var product_textures: Dictionary = {}
var _sound_on = true

var _rng = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	selected_product = GameState.selected_product
	_load_textures()
	_build_hud()
	GameState.money_changed.connect(_on_money_changed)
	GameState.level_changed.connect(_on_level_changed)
	GameState.stock_changed.connect(_on_stock_changed)
	GameState.register_changed.connect(_on_register_changed)
	GameState.toast.connect(_show_toast)
	GameState.game_loaded.connect(_refresh_all)
	_refresh_all()


func _load_textures() -> void:
	tex_shelf = AssetLoader.load_texture_or_placeholder(GameData.asset_paths["shelf_rack"], Color("8a5a33"), Vector2(150, 430))
	tex_counter = AssetLoader.load_texture_or_placeholder(GameData.asset_paths["cash_counter"], Color("a9713e"), Vector2(130, 150))
	tex_register = AssetLoader.load_texture_or_placeholder(GameData.asset_paths["register"], Color("4a4a5a"), Vector2(50, 40))
	tex_door = AssetLoader.load_texture_or_placeholder(GameData.asset_paths["door_en"], Color("7a4a22"), Vector2(106, 300))
	tex_cashier = AssetLoader.load_texture_or_placeholder(GameData.asset_paths["cashier_idle"], Color("3f88c5"), Vector2(56, 110))
	tex_customer = AssetLoader.load_texture_or_placeholder(GameData.asset_paths["customer_walk"], Color("8d5a9e"), Vector2(44, 92))
	for key in GameData.product_order:
		var p = GameData.get_product(key)
		product_textures[key] = AssetLoader.load_texture_or_placeholder(p["icon_path"], p["fallback_color"], Vector2(40, 40))


# ── ساخت رابط فارسی ──

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)

	# نوار بالا: پول + سطح + عنوان
	var top = PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.08, 0.05, 0.9)
	sb.border_color = Color(1.0, 0.82, 0.4, 0.4)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(8)
	top.add_theme_stylebox_override("panel", sb)
	top.offset_left = 10
	top.offset_right = -10
	top.offset_top = 8
	hud_layer.add_child(top)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	top.add_child(row)

	title_label = _label("بقالی کوچیک", 17, Color("ffd166"))
	money_label = _label("💰 ۰ تومن", 15, Color("ffe9c4"))
	level_label = _label("سطح ۱", 13, Color("7ce8dd"))
	row.add_child(title_label)
	row.add_child(money_label)
	row.add_child(level_label)

	# ردیف دوم: دکمه‌های پایین
	var bottom = HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 10
	bottom.offset_right = -10
	bottom.offset_bottom = -10
	bottom.offset_top = -60
	bottom.add_theme_constant_override("separation", 8)
	hud_layer.add_child(bottom)

	var shop_btn = _button("فروشگاه 🛍", func(): _open_shop_panel("shop"))
	var upgrade_btn = _button("ارتقا ⬆", func(): _open_shop_panel("upgrade"))
	var restock_btn = _button("پر کردن قفسه 📦", _on_restock_pressed)
	var save_btn = _button("ذخیره 💾", _on_save_pressed)
	bottom.add_child(restock_btn)
	bottom.add_child(shop_btn)
	bottom.add_child(upgrade_btn)
	bottom.add_child(save_btn)

	# ناحیه‌ی صندوق (دکمه‌ی جمع‌کردن پول روی پیشخوان)
	register_label = _label("", 13, Color("c8f7c5"))
	register_label.position = Vector2(COUNTER_AREA.position.x, COUNTER_AREA.position.y + 152)
	register_label.size = Vector2(COUNTER_AREA.size.x, 22)
	register_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_layer.add_child(register_label)

	# پیام‌های شناور
	toast_label = _label("", 15, Color("ffe9c4"))
	toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.position = Vector2(40, -120)
	toast_label.size = Vector2(VIEW_W - 80, 30)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.visible = false
	var tsb = StyleBoxFlat.new()
	tsb.bg_color = Color(0.05, 0.04, 0.1, 0.85)
	tsb.set_corner_radius_all(10)
	tsb.set_content_margin_all(6)
	toast_label.add_theme_stylebox_override("normal", tsb)
	hud_layer.add_child(toast_label)

	# راهنمای کوچک
	var hint = _label("روی خانه‌ی خالی قفسه بزن تا جنس بذاری | روی صندوق بزن تا پول رو برداری", 11, Color("b8a98a"))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -34
	hint.offset_bottom = -18
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_layer.add_child(hint)


func _label(text: String, size: int, col: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _button(text: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color("ffb057")
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	b.add_theme_stylebox_override("normal", sb)
	var hover = sb.duplicate()
	hover.bg_color = Color("ffd166")
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_color_override("font_color", Color("1a1026"))
	b.pressed.connect(cb)
	return b


# ── رسم صحنه (دقیقاً مثل نقاشی) ──

func _draw() -> void:
	_draw_room()
	_draw_shelves()
	_draw_counter()
	_draw_door()
	_draw_customers()


func _draw_room() -> void:
	# دیوار و کف
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color("3a2718"))
	draw_rect(Rect2(0, 120, VIEW_W, 380), Color("4a3222"))  # دیوار پشت
	draw_rect(Rect2(0, 500, VIEW_W, 220), Color("2a1c10"))  # کف
	# تاقچه‌ی بالای قفسه‌ها
	draw_rect(Rect2(8, 132, 162, 8), Color("5d3d22"))
	# تابلوی بالای مغازه
	var font = ThemeDB.fallback_font
	var info = GameData.upgrade_info(GameState.level)
	var title = info["title"]
	var ts = font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
	draw_string(font, Vector2((VIEW_W - ts.x) / 2.0, 145), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("ffd9a0"))
	# کاشی‌های کف
	for i in 8:
		draw_line(Vector2(0, 500 + i * 28), Vector2(VIEW_W, 500 + i * 28), Color(0, 0, 0, 0.15), 1.0)
	# نور گرم سقف
	for k in 3:
		draw_circle(Vector2(VIEW_W / 2, 60), 90.0 - k * 25.0, Color(1.0, 0.85, 0.5, 0.05))


# ── چپ: قفسه‌های طبقه‌طبقه با خانه‌های قابل کلیک ──

func _draw_shelves() -> void:
	# بدنه‌ی قفسه (از بافت یا جایگزین)
	draw_texture_rect(tex_shelf, SHELF_AREA, false, Color(1, 1, 1, 0.9))
	var font = ThemeDB.fallback_font
	var unlocked = GameData.unlocked_shelves(GameState.level)
	var shelf_count = GameData.shelves.size()
	var shelf_h = SHELF_AREA.size.y / shelf_count
	for s in GameData.shelves:
		var sid = s["id"]
		var y = SHELF_AREA.position.y + sid * shelf_h
		var is_open = s["unlock_level"] <= GameState.level
		# خط جداکننده‌ی طبقه
		draw_rect(Rect2(SHELF_AREA.position.x, y, SHELF_AREA.size.x, shelf_h), Color(0, 0, 0, 0.25))
		if not is_open:
			# قفسه‌ی قفل: خاکستری + قفل
			draw_rect(Rect2(SHELF_AREA.position.x + 4, y + 4, SHELF_AREA.size.x - 8, shelf_h - 8), Color(0, 0, 0, 0.45))
			var lock_txt = "🔒 از سطح " + GameState.fa_num(s["unlock_level"])
			var ls = font.get_string_size(lock_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
			draw_string(font, Vector2(SHELF_AREA.position.x + (SHELF_AREA.size.x - ls.x) / 2.0, y + shelf_h / 2.0 + 4), lock_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("b8a98a"))
			continue
		# خانه‌های این طبقه
		var slots = s["slots"]
		var slot_w = (SHELF_AREA.size.x - 12) / slots
		for i in slots:
			var x = SHELF_AREA.position.x + 6 + i * slot_w
			var slot_rect = Rect2(x, y + 6, slot_w - 4, shelf_h - 14)
			var cell = GameState.stock_of(sid, i)
			if cell != null:
				# پر: محصول با رنگش
				var key = cell["product"]
				var p = GameData.get_product(key)
				draw_texture_rect(product_textures[key], slot_rect, false)
				draw_rect(slot_rect, Color(1.0, 0.9, 0.6, 0.5), false, 1.5)
			else:
				# خالی: جای خالی با علامت +
				draw_rect(slot_rect, Color(0, 0, 0, 0.3))
				draw_rect(slot_rect, Color(1.0, 0.82, 0.4, 0.35), false, 1.0)
				draw_string(font, Vector2(slot_rect.position.x + slot_rect.size.x / 2.0 - 5, slot_rect.position.y + slot_rect.size.y / 2.0 + 5), "+", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color(1.0, 0.82, 0.4, 0.5))


func _slot_at(pos: Vector2) -> Dictionary:
	# کدام خانه‌ی قفسه زیر انگشت/ماوس است؟
	var shelf_count = GameData.shelves.size()
	var shelf_h = SHELF_AREA.size.y / shelf_count
	for s in GameData.shelves:
		var sid = s["id"]
		if s["unlock_level"] > GameState.level:
			continue
		var y = SHELF_AREA.position.y + sid * shelf_h
		if pos.y < y or pos.y > y + shelf_h:
			continue
		var slots = s["slots"]
		var slot_w = (SHELF_AREA.size.x - 12) / slots
		for i in slots:
			var x = SHELF_AREA.position.x + 6 + i * slot_w
			var slot_rect = Rect2(x, y + 6, slot_w - 4, shelf_h - 14)
			if slot_rect.has_point(pos):
				return {"shelf": sid, "slot": i}
	return {}


# ── وسط: پیشخوان صندوق + فروشنده ──

func _draw_counter() -> void:
	# فروشنده پشت پیشخوان
	var cashier_rect = Rect2(COUNTER_AREA.position.x + 34, COUNTER_AREA.position.y - 118, 60, 118)
	draw_texture_rect(tex_cashier, cashier_rect, false)
	# پیشخوان
	draw_texture_rect(tex_counter, Rect2(COUNTER_AREA.position.x, COUNTER_AREA.position.y, COUNTER_AREA.size.x, 130), false)
	# تابلوی CASH روی پیشخوان (مثل نقاشی)
	var font = ThemeDB.fallback_font
	var cash = "صندوق"
	var cs = font.get_string_size(cash, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
	draw_rect(Rect2(COUNTER_AREA.position.x + 8, COUNTER_AREA.position.y + 30, COUNTER_AREA.size.x - 16, 36), Color("1a1026"))
	draw_string(font, Vector2(COUNTER_AREA.position.x + (COUNTER_AREA.size.x - cs.x) / 2.0, COUNTER_AREA.position.y + 55), cash, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("ffd166"))
	# دستگاه صندوق (ترمینال) روی پیشخوان
	draw_texture_rect(tex_register, Rect2(COUNTER_AREA.position.x + 78, COUNTER_AREA.position.y + 2, 44, 34), false)
	# پول جمع‌نشده: کیسه‌ی کوچک چشمک‌زن
	if GameState.register_pending > 0:
		var pulse = 1.0 + sin(time_passed * 4.0) * 0.12
		draw_circle(Vector2(COUNTER_AREA.position.x + 100, COUNTER_AREA.position.y + 19), 12.0 * pulse, Color(1.0, 0.85, 0.4, 0.5))


# ── راست: در نیمه‌باز با تابلوی EN ──

func _draw_door() -> void:
	draw_texture_rect(tex_door, DOOR_AREA, false)
	# چارچوب در
	draw_rect(DOOR_AREA, Color("5d3d22"), false, 6.0)
	# لنگه‌ی نیمه‌باز (مثل نقاشی — در به داخل باز شده)
	var door_leaf = PackedVector2Array([
		Vector2(DOOR_AREA.position.x + 8, DOOR_AREA.position.y + 8),
		Vector2(DOOR_AREA.position.x + 8, DOOR_AREA.position.y + DOOR_AREA.size.y - 8),
		Vector2(DOOR_AREA.position.x + 52, DOOR_AREA.position.y + DOOR_AREA.size.y - 24),
		Vector2(DOOR_AREA.position.x + 52, DOOR_AREA.position.y + 24),
	])
	draw_colored_polygon(door_leaf, Color("8a5a33"))
	# تابلوی EN بالای در (دقیقاً مثل نقاشی)
	var sign_rect = Rect2(DOOR_AREA.position.x + 30, DOOR_AREA.position.y - 44, 60, 38)
	draw_rect(sign_rect, Color("1a1026"))
	draw_rect(sign_rect, Color("ffd166"), false, 2.0)
	var font = ThemeDB.fallback_font
	var en = "EN"
	var es = font.get_string_size(en, HORIZONTAL_ALIGNMENT_CENTER, -1, 22)
	draw_string(font, Vector2(sign_rect.position.x + (sign_rect.size.x - es.x) / 2.0, sign_rect.position.y + 27), en, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, Color("ffd166"))
	# متن «ورود» زیر تابلو
	var vorood = "ورود"
	var vs = font.get_string_size(vorood, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
	draw_string(font, Vector2(sign_rect.position.x + (sign_rect.size.x - vs.x) / 2.0, sign_rect.position.y + 54), vorood, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("d8c9a8"))
	# آستانه‌ی در
	draw_rect(Rect2(DOOR_AREA.position.x + 8, DOOR_AREA.position.y + DOOR_AREA.size.y - 10, DOOR_AREA.size.x - 16, 10), Color("d4af6a"))


# ── مشتری‌ها: از در می‌آیند، صف می‌کشند، جنس برمی‌دارند، پای صندوق می‌آیند ──

func _draw_customers() -> void:
	var queue_x = DOOR_AREA.position.x - 24
	for i in customers_visual.size():
		var c = customers_visual[i]
		var pos = c["pos"]
		var rect = Rect2(pos.x - 22, pos.y - 46, 44, 92)
		draw_texture_rect(tex_customer, rect, false, c.get("tint", Color.WHITE))
		# سبد خرید کوچیک دست مشتری
		draw_rect(Rect2(pos.x + 16, pos.y - 20, 16, 12), Color("c98a5e"))


# ── ورودی‌ها ──

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_click(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_handle_click(event.position)


func _handle_click(pos: Vector2) -> void:
	if shop_panel != null and is_instance_valid(shop_panel):
		return  # پنل باز است؛ کلیک‌ها مال پنل
	# کلیک روی خانه‌ی خالی قفسه → خرید و گذاشتن محصول انتخاب‌شده
	var slot = _slot_at(pos)
	if not slot.is_empty():
		if GameState.stock_of(slot["shelf"], slot["slot"]) == null:
			GameState.place_product(slot["shelf"], slot["slot"], selected_product)
		else:
			# خانه‌ی پر: پیام
			GameState.toast.emit("اینجا پره! مشتری خودش برمی‌دارد")
		return
	# کلیک روی پیشخوان صندوق → جمع کردن پول + حساب کردن مشتری
	var counter_rect = Rect2(COUNTER_AREA.position.x, COUNTER_AREA.position.y, COUNTER_AREA.size.x, 150)
	if counter_rect.has_point(pos):
		if GameState.customers_waiting() > 0:
			_game_state_pay_customer()
		elif GameState.register_pending > 0:
			GameState.collect_register()
		else:
			GameState.toast.emit("صندوق خالیه؛ مشتری که بیاد حساب کن 🛒")
		return


func _game_state_pay_customer() -> void:
	var paid = GameState.pay_customer()
	if paid > 0:
		# انیمیشن: مشتری اول صف آرام‌آرام می‌رود
		if not customers_visual.is_empty():
			customers_visual[0]["leaving"] = true


func _on_restock_pressed() -> void:
	GameState.restock_all_empty(selected_product)


func _on_save_pressed() -> void:
	GameState.save_game()
	save_flash = 1.0
	_show_toast("ذخیره شد ✅")


func _open_shop_panel(tab: String) -> void:
	if shop_panel != null and is_instance_valid(shop_panel):
		return
	shop_panel = ShopPanelScene.instantiate()
	shop_panel.open_tab = tab
	shop_panel.product_selected.connect(func(key):
		selected_product = key
		GameState.selected_product = key)
	shop_panel.closed.connect(func(): shop_panel = null)
	add_child(shop_panel)


# ── حلقه‌ی بازی: آمدن مشتری‌ها و انیمیشن ──

func _process(delta: float) -> void:
	time_passed += delta
	# ذخیره‌ی چشمک
	save_flash = maxf(0.0, save_flash - delta)
	# تایمر مشتری خودکار
	if auto_customers:
		customer_timer -= delta
		if customer_timer <= 0.0:
			var info = GameData.upgrade_info(GameState.level)
			customer_timer = info["customer_speed"] + _rng.randf_range(-0.5, 0.8)
			_try_spawn_customer()
	# انیمیشن مشتری‌ها
	_update_customers_visual(delta)
	# تایمر پیام
	if toast_timer > 0.0:
		toast_timer -= delta
		toast_label.visible = toast_timer > 0.0
	queue_redraw()


func _try_spawn_customer() -> void:
	# اگر قفسه‌ای پر نباشد، مشتری نمی‌آید
	var has_stock = false
	for s in GameData.unlocked_shelves(GameState.level):
		for i in s["slots"]:
			if GameState.stock_of(s["id"], i) != null:
				has_stock = true
				break
		if has_stock:
			break
	if not has_stock:
		return
	GameState.spawn_customer()
	if GameState.customers_waiting() > 0:
		# مشتری تازه روی صحنه ظاهر می‌شود (از در)
		var door_pos = Vector2(DOOR_AREA.position.x + DOOR_AREA.size.x / 2.0, DOOR_AREA.position.y + DOOR_AREA.size.y - 40)
		customers_visual.append({
			"pos": door_pos,
			"target": _queue_position(customers_visual.size()),
			"leaving": false,
			"tint": [Color.WHITE, Color(1.0, 0.9, 0.8), Color(0.85, 0.95, 1.0), Color(1.0, 0.85, 0.9)][_rng.randi_range(0, 3)],
		})


func _queue_position(index: int) -> Vector2:
	# جایگاه صف جلوی صندوق
	return Vector2(COUNTER_AREA.position.x - 34 - index * 6.0, COUNTER_AREA.position.y + 118 - index * 26.0)


func _update_customers_visual(delta: float) -> void:
	var to_remove: Array = []
	for i in customers_visual.size():
		var c = customers_visual[i]
		if c.get("leaving", false):
			# به سمت در می‌رود و محو می‌شود
			var exit_pos = Vector2(DOOR_AREA.position.x + DOOR_AREA.size.x / 2.0, DOOR_AREA.position.y + DOOR_AREA.size.y - 40)
			c["pos"] = c["pos"].lerp(exit_pos, delta * 2.2)
			if c["pos"].distance_to(exit_pos) < 4.0:
				to_remove.append(c)
		else:
			# می‌رود سر جاش تو صف
			c["target"] = _queue_position(i)
			c["pos"] = c["pos"].lerp(c["target"], delta * 1.6)
	for c in to_remove:
		customers_visual.erase(c)
		GameState.remove_paid_customer()


# ── سیگنال‌ها ──

func _on_money_changed(_v: int) -> void:
	_refresh_hud()


func _on_level_changed(_v: int) -> void:
	_refresh_hud()


func _on_stock_changed(_s: int, _i: int) -> void:
	pass  # رسم دوباره خودکار است


func _on_register_changed(_v: int) -> void:
	_refresh_hud()


func _refresh_all() -> void:
	_refresh_hud()
	queue_redraw()


func _refresh_hud() -> void:
	money_label.text = "💰 " + GameState.fa_money(GameState.money)
	level_label.text = "سطح " + GameState.fa_num(GameState.level)
	title_label.text = GameData.upgrade_info(GameState.level)["title"]
	if GameState.register_pending > 0:
		register_label.text = "پول صندوق: " + GameState.fa_money(GameState.register_pending) + " — بزن بردار 👇"
	else:
		register_label.text = "صندوق خالی"
	# اگر سطح عوض شد، قفسه‌های تازه باز شده‌اند
	queue_redraw()


func _show_toast(message: String) -> void:
	toast_label.text = message
	toast_label.visible = true
	toast_timer = 2.4
