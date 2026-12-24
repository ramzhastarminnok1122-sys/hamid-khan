extends Node
## GameState (Autoload) — وضعیت بازی: پول، سطح، قفسه‌ها، صندوق، مشتری‌ها و ذخیره

signal money_changed(new_amount: int)
signal level_changed(new_level: int)
signal stock_changed(shelf_id: int, slot_id: int)
signal register_changed(pending: int)
signal product_unlocked(key: String)
signal toast(message: String)
signal game_loaded()
signal upgrade_done(new_level: int)

const SAVE_PATH = "user://save.json"
const OFFLINE_MAX_SECONDS = 4 * 60 * 60  # حداکثر ۴ ساعت درآمد آفلاین

var money: int = 50
var level: int = 1
var total_earned: int = 0

# قفسه‌ها: هر خانه یک محصول یا خالی ("" یعنی خالی)
# shelves_stock[shelf_id][slot_id] = {"product": "juice"} یا null
var shelves_stock: Array = []

# صندوق: پولی که مشتری‌ها گذاشتن و هنوز «جمع نشده»
var register_pending: int = 0

# صف مشتری‌ها: هر مشتری {"items": [{"product": key, "sell": price}], "paid": bool}
var customers: Array = []

# آمار
var customers_served: int = 0
var ads_watched: int = 0

# درآمد آفلاین (بعد از بارگذاری محاسبه می‌شود)
var offline_earnings: int = 0
var selected_product: String = "juice"  # محصولی که بازیکن برای گذاشتن در قفسه انتخاب کرده

var _last_save_time: int = 0
var rng = RandomNumberGenerator.new()


func _init_shelves() -> void:
	shelves_stock = []
	for s in GameData.shelves:
		var row: Array = []
		for i in s["slots"]:
			row.append(null)
		shelves_stock.append(row)


# ── پول ──

func add_money(amount: int) -> void:
	money += amount
	total_earned += maxi(0, amount)
	money_changed.emit(money)


func spend_money(amount: int) -> bool:
	if money < amount:
		toast.emit("پولت کافی نیست!")
		return false
	money -= amount
	money_changed.emit(money)
	return true


# ── قفسه و موجودی ──

func stock_of(shelf_id: int, slot_id: int) -> Variant:
	if shelf_id < 0 or shelf_id >= shelves_stock.size():
		return null
	return shelves_stock[shelf_id][slot_id]


func place_product(shelf_id: int, slot_id: int, product_key: String) -> bool:
	# خرید یک جنس و گذاشتنش در خانه‌ی خالی قفسه
	var p = GameData.get_product(product_key)
	if p.is_empty():
		return false
	if not spend_money(p["buy"]):
		return false
	shelves_stock[shelf_id][slot_id] = {"product": product_key}
	stock_changed.emit(shelf_id, slot_id)
	toast.emit("«" + p["name"] + "» گذاشته شد تو قفسه")
	return true


func place_product_in_first_empty(product_key: String) -> bool:
	# خرید یک جنس و گذاشتنش در اولین خانه‌ی خالیِ قفسه‌های بازشده
	var p = GameData.get_product(product_key)
	if p.is_empty():
		return false
	if p["unlock_level"] > level:
		toast.emit("این محصول هنوز باز نشده!")
		return false
	for s in GameData.unlocked_shelves(level):
		for i in s["slots"]:
			if shelves_stock[s["id"]][i] == null:
				return place_product(s["id"], i, product_key)
	toast.emit("قفسه‌هات پرن! اول ارتقا بده یا صبر کن مشتری بخره")
	return false


func clear_slot(shelf_id: int, slot_id: int) -> void:
	shelves_stock[shelf_id][slot_id] = null
	stock_changed.emit(shelf_id, slot_id)


func total_stock_value() -> int:
	var v = 0
	for row in shelves_stock:
		for cell in row:
			if cell != null:
				v += GameData.get_product(cell["product"])["buy"]
	return v


func restock_all_empty(product_key: String) -> int:
	# پرکردن خودکار همه‌ی خانه‌های خالیِ قفسه‌های بازشده با یک محصول
	var p = GameData.get_product(product_key)
	if p.is_empty():
		return 0
	if p["unlock_level"] > level:
		toast.emit("این محصول هنوز باز نشده!")
		return 0
	var bought = 0
	var cost = p["buy"]
	for s in GameData.unlocked_shelves(level):
		for i in s["slots"]:
			if shelves_stock[s["id"]][i] == null and money >= cost:
				money -= cost
				shelves_stock[s["id"]][i] = {"product": product_key}
				stock_changed.emit(s["id"], i)
				bought += 1
	if bought > 0:
		money_changed.emit(money)
		toast.emit(str(bought) + " تا «" + p["name"] + "» رفت تو قفسه‌ها ✅")
	else:
		toast.emit("یا جا خالی نیست یا پولت کافی نیست!")
	return bought


# ── مشتری‌ها و فروش ──

func spawn_customer() -> void:
	# مشتری وارد می‌شود و از قفسه‌های پر جنس برمی‌دارد
	var info = GameData.upgrade_info(level)
	var max_items = info["max_items"]
	var items: Array = []
	# لیست همه‌ی خانه‌های پر
	var filled: Array = []
	for s in GameData.unlocked_shelves(level):
		for i in s["slots"]:
			if shelves_stock[s["id"]][i] != null:
				filled.append({"shelf": s["id"], "slot": i, "product": shelves_stock[s["id"]][i]["product"]})
	if filled.is_empty():
		return  # چیزی برای فروش نیست؛ مشتری‌ای نمی‌آید
	var count = rng.randi_range(1, max_items)
	count = mini(count, filled.size())
	for k in count:
		var idx = rng.randi_range(0, filled.size() - 1)
		var pick = filled[idx]
		filled.remove_at(idx)
		var p = GameData.get_product(pick["product"])
		items.append({"product": pick["product"], "sell": p["sell"], "shelf": pick["shelf"], "slot": pick["slot"]})
		shelves_stock[pick["shelf"]][pick["slot"]] = null
		stock_changed.emit(pick["shelf"], pick["slot"])
	customers.append({"items": items, "paid": false})
	toast.emit("یه مشتری اومد بقالی 🛒")


func pay_customer() -> int:
	# اولین مشتری صف حساب می‌کند و پول می‌رود تو صندوق
	if customers.is_empty():
		return 0
	var c = customers[0]
	if c["paid"]:
		return 0
	var sum = 0
	for it in c["items"]:
		sum += it["sell"]
	c["paid"] = true
	register_pending += sum
	register_changed.emit(register_pending)
	customers_served += 1
	toast.emit("فروش! " + fa_num(sum) + " تومن رفت تو صندوق 💰")
	return sum


func collect_register() -> int:
	# برداشتن پول صندوق
	if register_pending <= 0:
		return 0
	var amount = register_pending
	register_pending = 0
	register_changed.emit(register_pending)
	add_money(amount)
	toast.emit(fa_num(amount) + " تومن برداشتی 💵")
	save_game()
	return amount


func customers_waiting() -> int:
	return customers.size()


func remove_paid_customer() -> void:
	# مشتری‌ای که حساب کرده می‌رود
	if not customers.is_empty() and customers[0]["paid"]:
		customers.pop_front()


# ── ارتقا ──

func buy_upgrade() -> bool:
	var cost = GameData.upgrade_cost(level)
	if cost < 0:
		toast.emit("بقالیت به بالاترین سطح رسیده! 🎉")
		return false
	if not spend_money(cost):
		return false
	level += 1
	level_changed.emit(level)
	upgrade_done.emit(level)
	toast.emit("ارتقا به سطح " + fa_num(level) + "! «" + GameData.upgrade_info(level)["title"] + "» 🎊")
	# محصولات تازه‌ای که با این سطح باز شدند
	for key in GameData.product_order:
		if GameData.products[key]["unlock_level"] == level:
			product_unlocked.emit(key)
			toast.emit("محصول تازه: «" + GameData.products[key]["name"] + "» 🆕")
	save_game()
	return true


# ── جایزه‌ی تبلیغ (استاب — برای وصل کردن به سیستم تبلیغات) ──

func watch_ad_reward() -> bool:
	ads_watched += 1
	var reward = 30 + level * 15
	add_money(reward)
	toast.emit("جایزه‌ی تبلیغ: " + fa_num(reward) + " تومن 🎁")
	save_game()
	return true


# ── درآمد آفلاین ──

var _autosave_timer: Timer

func _ready() -> void:
	rng.randomize()
	_init_shelves()
	load_game()
	# ذخیره‌ی خودکار هر ۳۰ ثانیه
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = 30.0
	_autosave_timer.autostart = true
	_autosave_timer.timeout.connect(save_game)
	add_child(_autosave_timer)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _calc_offline_progress(saved_time: int) -> void:
	var now = int(Time.get_unix_time_from_system())
	var away = clampi(now - saved_time, 0, OFFLINE_MAX_SECONDS)
	if away < 60:
		return
	# هر دقیقه دوری، به اندازه‌ی چند مشتری فروش می‌رود (اگر قفسه پر باشد)
	var filled_count = 0
	for row in shelves_stock:
		for cell in row:
			if cell != null:
				filled_count += 1
	if filled_count == 0:
		return
	var minutes = away / 60
	var per_minute = 2 + level
	offline_earnings = minutes * per_minute
	if offline_earnings > 0:
		register_pending += offline_earnings
		register_changed.emit(register_pending)
		toast.emit("خسته نباشی! تو نبودنت " + fa_num(offline_earnings) + " تومن فروش رفته 😴💰")


# ── ذخیره و بارگذاری JSON ──

func save_game() -> void:
	var data = {
		"money": money,
		"level": level,
		"total_earned": total_earned,
		"register_pending": register_pending,
		"customers_served": customers_served,
		"ads_watched": ads_watched,
		"shelves_stock": shelves_stock,
		"save_time": int(Time.get_unix_time_from_system()),
	}
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		# بازی تازه: دو تا آبمیوه بگذار قفسه‌ی اول تا بازی خالی نباشد
		shelves_stock[0][0] = {"product": "juice"}
		shelves_stock[0][1] = {"product": "doogh"}
		game_loaded.emit()
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		game_loaded.emit()
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		game_loaded.emit()
		return
	money = int(parsed.get("money", 50))
	level = clampi(int(parsed.get("level", 1)), 1, 10)
	total_earned = int(parsed.get("total_earned", 0))
	register_pending = int(parsed.get("register_pending", 0))
	customers_served = int(parsed.get("customers_served", 0))
	ads_watched = int(parsed.get("ads_watched", 0))
	var saved_stock = parsed.get("shelves_stock", [])
	if typeof(saved_stock) == TYPE_ARRAY and saved_stock.size() == shelves_stock.size():
		for i in shelves_stock.size():
			var row = saved_stock[i]
			if typeof(row) == TYPE_ARRAY:
				for j in mini(row.size(), shelves_stock[i].size()):
					shelves_stock[i][j] = row[j]
	var saved_time = int(parsed.get("save_time", 0))
	if saved_time > 0:
		_calc_offline_progress(saved_time)
	money_changed.emit(money)
	level_changed.emit(level)
	register_changed.emit(register_pending)
	game_loaded.emit()


func reset_game() -> void:
	money = 50
	level = 1
	total_earned = 0
	register_pending = 0
	customers_served = 0
	customers.clear()
	_init_shelves()
	shelves_stock[0][0] = {"product": "juice"}
	shelves_stock[0][1] = {"product": "doogh"}
	money_changed.emit(money)
	level_changed.emit(level)
	register_changed.emit(register_pending)
	save_game()


# ── نمایش اعداد فارسی ──

static func fa_num(n: int) -> String:
	var fa = ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]
	var s = str(n)
	var out = ""
	for ch in s:
		var code = ch.unicode_at(0)
		if code >= 48 and code <= 57:
			out += fa[code - 48]
		else:
			out += ch
	return out


static func fa_money(n: int) -> String:
	# جداسازی سه‌رقمی با ویرگول + «تومن»
	var s = str(n)
	var out = ""
	var count = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "٬" + out
	return fa_num_str(out) + " تومن"


static func fa_num_str(s: String) -> String:
	var fa = ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]
	var out = ""
	for ch in s:
		var code = ch.unicode_at(0)
		if code >= 48 and code <= 57:
			out += fa[code - 48]
		else:
			out += ch
	return out
