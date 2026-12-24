extends Node
## GameData (Autoload) — کاتالوگ محصولات، قیمت‌ها، قفسه‌ها و ارتقاها

# ── محصولات ──
# key: شناسه، name: نام فارسی، buy: قیمت خرید از عمده‌فروش، sell: قیمت فروش
# icon_path: مسیر تصویر (در صورت نبود، رنگ جایگزین استفاده می‌شود)
# fallback_color: رنگ جایگزین، unlock_level: از چه لولی باز می‌شود
# sell_chance: شانس مشتری برای برداشتن این محصول از قفسه
var products: Dictionary = {
	"juice": {
		"name": "آبمیوه", "buy": 4, "sell": 10,
		"icon_path": "res://assets/products/juice.png",
		"fallback_color": Color("ff9a3c"), "unlock_level": 1, "sell_chance": 0.40,
		"emoji": "🍊",
	},
	"doogh": {
		"name": "دوغ", "buy": 3, "sell": 8,
		"icon_path": "res://assets/products/doogh.png",
		"fallback_color": Color("8ecae6"), "unlock_level": 1, "sell_chance": 0.25,
		"emoji": "🥛",
	},
	"chips": {
		"name": "چیپس", "buy": 5, "sell": 12,
		"icon_path": "res://assets/products/chips.png",
		"fallback_color": Color("ffd166"), "unlock_level": 2, "sell_chance": 0.20,
		"emoji": "🍟",
	},
	"soda": {
		"name": "نوشابه", "buy": 6, "sell": 15,
		"icon_path": "res://assets/products/soda.png",
		"fallback_color": Color("ef476f"), "unlock_level": 3, "sell_chance": 0.15,
		"emoji": "🥤",
	},
	"cake": {
		"name": "کیک", "buy": 8, "sell": 20,
		"icon_path": "res://assets/products/cake.png",
		"fallback_color": Color("c98a5e"), "unlock_level": 5, "sell_chance": 0.12,
		"emoji": "🍰",
	},
	"shirini": {
		"name": "شیرینی", "buy": 10, "sell": 25,
		"icon_path": "res://assets/products/shirini.png",
		"fallback_color": Color("f4a0c0"), "unlock_level": 7, "sell_chance": 0.10,
		"emoji": "🍩",
	},
}

var product_order: Array = ["juice", "doogh", "chips", "soda", "cake", "shirini"]

# ── قفسه‌ها: هر قفسه چند جا برای محصول دارد و از چه لولی باز می‌شود ──
var shelves: Array = [
	{"id": 0, "slots": 4, "unlock_level": 1,  "name": "قفسه‌ی اول"},
	{"id": 1, "slots": 4, "unlock_level": 2,  "name": "قفسه‌ی دوم"},
	{"id": 2, "slots": 4, "unlock_level": 4,  "name": "قفسه‌ی سوم"},
	{"id": 3, "slots": 4, "unlock_level": 6,  "name": "قفسه‌ی چهارم"},
	{"id": 4, "slots": 4, "unlock_level": 8,  "name": "قفسه‌ی پنجم"},
	{"id": 5, "slots": 4, "unlock_level": 10, "name": "قفسه‌ی ششم"},
]

# ── ارتقای بقالی: سطح ۱ تا ۱۰ ──
# cost: هزینه‌ی رفتن از این سطح به سطح بعدی
# customer_speed: سرعت آمدن مشتری‌ها (ثانیه بین هر مشتری)
# customer_max_items: هر مشتری حداکثر چند جنس می‌برد
var upgrades: Array = [
	{"level": 1,  "title": "آبمیوه‌فروشی سرِ کوچه", "cost": 0,     "customer_speed": 7.0, "max_items": 1},
	{"level": 2,  "title": "دکه‌ی کوچولو",          "cost": 100,   "customer_speed": 6.2, "max_items": 1},
	{"level": 3,  "title": "بقالی محله",            "cost": 250,   "customer_speed": 5.4, "max_items": 2},
	{"level": 4,  "title": "بقالی شلوغ",            "cost": 500,   "customer_speed": 4.7, "max_items": 2},
	{"level": 5,  "title": "سوپرمارکت کوچیک",       "cost": 900,   "customer_speed": 4.1, "max_items": 2},
	{"level": 6,  "title": "سوپرمارکت محل",         "cost": 1500,  "customer_speed": 3.6, "max_items": 3},
	{"level": 7,  "title": "هایپر کوچولو",          "cost": 2500,  "customer_speed": 3.1, "max_items": 3},
	{"level": 8,  "title": "فروشگاه زنجیره‌ای کوچیک","cost": 4000, "customer_speed": 2.7, "max_items": 3},
	{"level": 9,  "title": "مینی‌مارکت مدرن",       "cost": 6000,  "customer_speed": 2.3, "max_items": 4},
	{"level": 10, "title": "هایپرمارکت بزرگ! 🎉",   "cost": 0,     "customer_speed": 1.9, "max_items": 4},
]

# ── مسیر فایل‌های گرافیکی (در صورت نبود، جایگزین رنگی ساخته می‌شود) ──
var asset_paths: Dictionary = {
	"shelf_rack":    "res://assets/shelves/shelf_rack.png",
	"slot_empty":    "res://assets/shelves/slot_empty.png",
	"cash_counter":  "res://assets/props/cash_counter.png",
	"register":      "res://assets/props/register.png",
	"door_en":       "res://assets/props/door_en.png",
	"cashier_idle":  "res://assets/characters/cashier_idle.png",
	"customer_walk": "res://assets/characters/customer_walk.png",
	"btn_shop":      "res://assets/ui/btn_shop.png",
	"btn_upgrade":   "res://assets/ui/btn_upgrade.png",
	"btn_restock":   "res://assets/ui/btn_restock.png",
}


func get_product(key: String) -> Dictionary:
	return products.get(key, {})


func unlocked_products(level: int) -> Array:
	var result: Array = []
	for key in product_order:
		if products[key]["unlock_level"] <= level:
			result.append(key)
	return result


func unlocked_shelves(level: int) -> Array:
	var result: Array = []
	for s in shelves:
		if s["unlock_level"] <= level:
			result.append(s)
	return result


func upgrade_cost(level: int) -> int:
	if level >= 10:
		return -1  # بالاترین سطح
	return upgrades[level]["cost"]


func upgrade_info(level: int) -> Dictionary:
	return upgrades[clampi(level - 1, 0, 9)]
