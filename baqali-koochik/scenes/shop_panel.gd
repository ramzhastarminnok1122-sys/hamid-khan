extends CanvasLayer
## پنل «فروشگاه و ارتقا» — خرید جنس، پر کردن قفسه، باز کردن محصول، ارتقای سطح، جایزه‌ی تبلیغ

signal product_selected(key: String)
signal closed()

var open_tab = "shop"   # "shop" یا "upgrade"

var dimmer: ColorRect
var panel: PanelContainer
var content: VBoxContainer
var tab_shop_btn: Button
var tab_upgrade_btn: Button


func _ready() -> void:
	# پس‌زمینه‌ی تیره
	dimmer = ColorRect.new()
	dimmer.color = Color(0, 0, 0, 0.6)
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close()
	)
	add_child(dimmer)

	# پنل اصلی
	panel = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.05, 0.97)
	sb.border_color = Color(1.0, 0.82, 0.4, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(400, 520)
	panel.offset_left = -200
	panel.offset_right = 200
	panel.offset_top = -260
	panel.offset_bottom = 260
	add_child(panel)

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)

	_build()


func _build() -> void:
	for c in content.get_children():
		c.queue_free()

	# عنوان + دکمه‌ی بستن
	var header = HBoxContainer.new()
	var title = _label("فروشگاه", 20, Color("ffd166"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_btn = Button.new()
	close_btn.text = "✕ بستن"
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.pressed.connect(close)
	header.add_child(title)
	header.add_child(close_btn)
	content.add_child(header)

	# تب‌ها
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	tab_shop_btn = _button("خرید جنس 🛍", func(): _switch_tab("shop"), open_tab == "shop")
	tab_upgrade_btn = _button("ارتقای بقالی ⬆", func(): _switch_tab("upgrade"), open_tab == "upgrade")
	tabs.add_child(tab_shop_btn)
	tabs.add_child(tab_upgrade_btn)
	content.add_child(tabs)

	# پول فعلی
	var money_line = _label("💰 پولت: " + GameState.fa_money(GameState.money), 15, Color("ffe9c4"))
	content.add_child(money_line)

	var sep = HSeparator.new()
	content.add_child(sep)

	if open_tab == "shop":
		_build_shop(title)
	else:
		_build_upgrade(title)


func _switch_tab(tab: String) -> void:
	open_tab = tab
	_build()


func _build_shop(title: Label) -> void:
	title.text = "فروشگاه — خرید جنس"
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(380, 320)
	content.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for key in GameData.product_order:
		var p = GameData.get_product(key)
		var unlocked = p["unlock_level"] <= GameState.level
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		# آیکون محصول (از AssetLoader — در صورت نبود، مربع رنگی)
		var icon = TextureRect.new()
		icon.texture = AssetLoader.load_texture_or_placeholder(p["icon_path"], p["fallback_color"], Vector2(40, 40))
		icon.custom_minimum_size = Vector2(40, 40)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		# نام و قیمت
		var info_box = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_lbl = _label(p["emoji"] + " " + p["name"], 15, Color("ffe9c4") if unlocked else Color("8a7a66"))
		var price_lbl
		if unlocked:
			price_lbl = _label("خرید " + GameState.fa_num(p["buy"]) + " | فروش " + GameState.fa_num(p["sell"]) + " تومن", 12, Color("b8a98a"))
		else:
			price_lbl = _label("🔒 از سطح " + GameState.fa_num(p["unlock_level"]) + " باز می‌شه", 12, Color("e07a5f"))
		info_box.add_child(name_lbl)
		info_box.add_child(price_lbl)
		row.add_child(info_box)

		# دکمه‌ها
		if unlocked:
			var pick_btn = _button("انتخاب ✓" if key == _selected_key() else "انتخاب", func():
				product_selected.emit(key)
				GameState.selected_product = key
				GameState.toast.emit("«" + p["name"] + "» انتخاب شد؛ حالا روی خانه‌ی خالی قفسه بزن")
				_build()
			, key == _selected_key())
			row.add_child(pick_btn)
			var buy_btn = _button("خرید ۱ تا", func():
				GameState.place_product_in_first_empty(key)
				_refresh_money()
			, false)
			buy_btn.add_theme_stylebox_override("normal", _btn_style(Color("7ce8dd")))
			row.add_child(buy_btn)
		else:
			var lock = _label("قفله 🔒", 12, Color("8a7a66"))
			row.add_child(lock)
		list.add_child(row)

	# دکمه‌ی پر کردن خودکار همه‌ی قفسه‌ها
	var sep2 = HSeparator.new()
	content.add_child(sep2)
	var restock_all = _button("پر کردن همه‌ی قفسه‌های خالی با «" + GameData.get_product(_selected_key())["name"] + "» 📦", func():
		GameState.restock_all_empty(_selected_key())
		_refresh_money()
	, true)
	content.add_child(restock_all)

	# جایزه‌ی تبلیغ (استاب)
	var ad_btn = _button("تبلیغ ببین، جایزه بگیر 🎁 (+" + GameState.fa_num(30 + GameState.level * 15) + " تومن)", func():
		GameState.watch_ad_reward()
		_refresh_money()
		_build()
	, false)
	ad_btn.add_theme_stylebox_override("normal", _btn_style(Color("c98a5e")))
	content.add_child(ad_btn)


func _selected_key() -> String:
	# محصول انتخاب‌شده‌ی فعلی بازیکن
	return GameState.selected_product


func _build_upgrade(title: Label) -> void:
	title.text = "ارتقای بقالی — سطح " + GameState.fa_num(GameState.level) + " از ۱۰"

	var info = GameData.upgrade_info(GameState.level)
	var current = _label("الان: «" + info["title"] + "»", 16, Color("ffe9c4"))
	content.add_child(current)

	# نوار پیشرفت ۱۰ سطحی
	var prog = HBoxContainer.new()
	prog.add_theme_constant_override("separation", 3)
	for i in range(1, 11):
		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(26, 26)
		dot.color = Color("ffd166") if i <= GameState.level else Color(0.3, 0.25, 0.2, 0.6)
		prog.add_child(dot)
	content.add_child(prog)

	var sep = HSeparator.new()
	content.add_child(sep)

	if GameState.level >= 10:
		content.add_child(_label("🎉 بقالیت به بالاترین سطح رسیده!", 18, Color("7ce8dd")))
		content.add_child(_label("هایپرمارکت بزرگ داری داری! 🏆", 14, Color("b8a98a")))
	else:
		var next = GameData.upgrades[GameState.level]  # سطح بعدی (اندیس = level چون 0-based)
		var next_lbl = _label("سطح بعدی: «" + next["title"] + "»", 16, Color("ffd166"))
		content.add_child(next_lbl)
		var perks = _label("مشتری‌ها سریع‌تر میان، جنس بیشتری می‌خرن و قفسه‌ی تازه باز می‌شه", 12, Color("b8a98a"))
		perks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(perks)
		var cost = next["cost"]
		var affordable = GameState.money >= cost
		var up_btn = _button("ارتقا بده — " + GameState.fa_money(cost) + (" ✅" if affordable else " (پولت کمه)"), func():
			if GameState.buy_upgrade():
				_refresh_money()
				_build()
		, true)
		if not affordable:
			up_btn.add_theme_stylebox_override("normal", _btn_style(Color("8a7a66")))
		content.add_child(up_btn)

	# چیزهایی که با ارتقا باز می‌شوند
	var sep2 = HSeparator.new()
	content.add_child(sep2)
	content.add_child(_label("با ارتقا باز می‌شه:", 13, Color("d8c9a8")))
	for s in GameData.shelves:
		if s["unlock_level"] == GameState.level + 1:
			content.add_child(_label("🗄 " + s["name"] + " (سطح " + GameState.fa_num(s["unlock_level"]) + ")", 13, Color("7ce8dd")))
	for key in GameData.product_order:
		var p = GameData.get_product(key)
		if p["unlock_level"] == GameState.level + 1:
			content.add_child(_label(p["emoji"] + " محصول «" + p["name"] + "» (سطح " + GameState.fa_num(p["unlock_level"]) + ")", 13, Color("7ce8dd")))

	# جایزه‌ی تبلیغ
	var ad_btn = _button("تبلیغ ببین، جایزه بگیر 🎁 (+" + GameState.fa_num(30 + GameState.level * 15) + " تومن)", func():
		GameState.watch_ad_reward()
		_refresh_money()
		_build()
	, false)
	ad_btn.add_theme_stylebox_override("normal", _btn_style(Color("c98a5e")))
	content.add_child(ad_btn)


func _refresh_money() -> void:
	# به‌روزرسانی سریع خط پول بدون ساخت دوباره‌ی کل پنل
	for c in content.get_children():
		if c is Label and c.text.begins_with("💰 پولت"):
			c.text = "💰 پولت: " + GameState.fa_money(GameState.money)
			return


func _label(text: String, size: int, col: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _btn_style(col: Color) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	return sb


func _button(text: String, cb: Callable, primary: bool) -> Button:
	var b = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 13)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", _btn_style(Color("ffb057") if primary else Color("5a4632")))
	var hover = _btn_style(Color("ffd166") if primary else Color("7a6248"))
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_color_override("font_color", Color("1a1026") if primary else Color("ffe9c4"))
	b.pressed.connect(cb)
	return b


func close() -> void:
	closed.emit()
	queue_free()
