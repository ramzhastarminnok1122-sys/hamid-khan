extends Node
## AssetLoader (Autoload) — بارگذاری باکس‌های گرافیکی با جایگزین خودکار
## اگر فایل تصویر وجود نداشته باشد، یک باکس رنگی تمیز می‌سازد؛
## بازی هیچ‌وقت با ارور «منبع پیدا نشد» متوقف نمی‌شود.

var _cache: Dictionary = {}


func load_texture_or_placeholder(path: String, fallback_color: Color, size: Vector2 = Vector2(64, 64)) -> Texture2D:
	var key = path + "|" + str(fallback_color) + "|" + str(size)
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			tex = res
	if tex == null:
		tex = _make_placeholder(fallback_color, size)
	_cache[key] = tex
	return tex


func has_texture(path: String) -> bool:
	return path != "" and ResourceLoader.exists(path)


## ساخت باکس رنگی تمیز با حاشیه‌ی کمی تیره‌تر (مثل کارت بازی)
func _make_placeholder(color: Color, size: Vector2) -> Texture2D:
	var img = Image.create(int(size.x), int(size.y), false, Image.FORMAT_RGBA8)
	img.fill(color)
	# حاشیه‌ی تیره‌تر برای زیبایی
	var border = color.darkened(0.35)
	var w = int(size.x)
	var h = int(size.y)
	for x in w:
		img.set_pixel(x, 0, border)
		img.set_pixel(x, h - 1, border)
	for y in h:
		img.set_pixel(0, y, border)
		img.set_pixel(w - 1, y, border)
	# گوشه‌های گرد (ساده)
	var corner = color.lightened(0.15)
	img.set_pixel(1, 1, corner)
	img.set_pixel(w - 2, 1, corner)
	img.set_pixel(1, h - 2, corner)
	img.set_pixel(w - 2, h - 2, corner)
	return ImageTexture.create_from_image(img)
