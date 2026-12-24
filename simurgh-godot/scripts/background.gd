extends Node2D
## پس‌زمینه‌ی پارالاکس ایران — آسمان، البرز برفی، گنبد و مناره، نخلستان
## همه‌چیز با _draw() رسم می‌شود و با گذر موج‌ها، زمان شبانه‌روز عوض می‌شود.

const VIEW_W := 480.0
const VIEW_H := 720.0
const TAU_ := TAU

# چرخه‌ی شبانه‌روز بر اساس شماره‌ی موج (هر ۲ موج یک پالت)
# [بالای آسمان، میانه، افق، کوه دور، کوه میانی، تپه‌ی نزدیک، زمین، درخشش، میزان ستاره]
const PALETTES := [
	{"sky": [Color("1a1a4e"), Color("7a3b6e"), Color("ff9a56")],
	 "mount": [Color("2a2350"), Color("1e1a3c"), Color("14122a")],
	 "ground": Color("0d0b1a"), "glow": Color("ffb347"), "stars": 0.3},   # غروب
	{"sky": [Color("030312"), Color("0a1030"), Color("1a2456")],
	 "mount": [Color("101636"), Color("0a102a"), Color("060a1e")],
	 "ground": Color("04060f"), "glow": Color("cfd8ff"), "stars": 1.0},   # شب
	{"sky": [Color("16213e"), Color("5a4a7a"), Color("ffb98a")],
	 "mount": [Color("2c2a52"), Color("221f40"), Color("181630")],
	 "ground": Color("100e1f"), "glow": Color("ffd9a0"), "stars": 0.5},   # سحر
	{"sky": [Color("2e6bb0"), Color("7fb3d9"), Color("f2d9a0")],
	 "mount": [Color("8a7a5c"), Color("6e6046"), Color("544832")],
	 "ground": Color("3a3122"), "glow": Color("fff2c4"), "stars": 0.0},   # روز کویری
]

var scroll := 0.0
var time := 0.0
var wave := 1
var stars: Array = []
var clouds: Array = []
var meteors: Array = []
var mountain_maps: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1404  # سال ۱۴۰۴ شمسی!
	for i in 110:
		stars.append({"x": _rng.randf() * VIEW_W, "y": _rng.randf() * VIEW_H * 0.6,
			"r": _rng.randf() * 1.4 + 0.3, "tw": _rng.randf() * TAU_, "sp": _rng.randf() * 2.0 + 1.0})
	for i in 5:
		clouds.append({"x": _rng.randf() * VIEW_W, "y": _rng.randf() * VIEW_H * 0.25 + 20.0,
			"s": _rng.randf() * 0.5 + 0.5, "sp": _rng.randf() * 12.0 + 6.0})
	for peaks in [9, 13, 17]:
		var pts: Array = []
		for i in peaks * 2 + 1:
			pts.append(_rng.randf() * 0.15 if i % 2 == 0 else _rng.randf() * 0.55 + 0.25)
		mountain_maps.append(pts)


func _process(delta: float) -> void:
	time += delta
	scroll += delta * 60.0  # پرواز به سمت راست، منظره به سمت چپ
	if _rng.randf() < delta * 0.12 and _palette()["stars"] > 0.4:
		meteors.append({"x": _rng.randf() * VIEW_W, "y": _rng.randf() * VIEW_H * 0.3,
			"vx": _rng.randf_range(-320.0, -200.0), "vy": _rng.randf_range(120.0, 200.0), "life": 1.0})
	var keep: Array = []
	for m in meteors:
		m["x"] += m["vx"] * delta
		m["y"] += m["vy"] * delta
		m["life"] -= delta * 0.8
		if m["life"] > 0.0:
			keep.append(m)
	meteors = keep
	queue_redraw()


func _palette() -> Dictionary:
	var phase := float((wave - 1) % 8) / 2.0
	var i := int(phase) % PALETTES.size()
	var j := (i + 1) % PALETTES.size()
	var t := phase - floorf(phase)
	var a: Dictionary = PALETTES[i]
	var b: Dictionary = PALETTES[j]
	var sky: Array = []
	var mount: Array = []
	for k in 3:
		sky.append((a["sky"][k] as Color).lerp(b["sky"][k], t))
		mount.append((a["mount"][k] as Color).lerp(b["mount"][k], t))
	return {
		"sky": sky, "mount": mount,
		"ground": (a["ground"] as Color).lerp(b["ground"], t),
		"glow": (a["glow"] as Color).lerp(b["glow"], t),
		"stars": lerpf(a["stars"], b["stars"], t),
	}


func _draw() -> void:
	var p := _palette()
	_draw_sky(p)
	_draw_stars(p)
	_draw_meteors()
	_draw_clouds()
	_draw_mountains(p)
	_draw_domes(p)
	_draw_ground(p)


func _draw_sky(p: Dictionary) -> void:
	var sky: Array = p["sky"]
	var cols := 16
	for i in cols:
		var y0 := VIEW_H * float(i) / cols
		var y1 := VIEW_H * float(i + 1) / cols + 1.0
		var t := float(i) / (cols - 1)
		var c: Color
		if t < 0.55:
			c = (sky[0] as Color).lerp(sky[1], t / 0.55)
		else:
			c = (sky[1] as Color).lerp(sky[2], (t - 0.55) / 0.45)
		draw_rect(Rect2(0, y0, VIEW_W, y1 - y0), c)


func _draw_stars(p: Dictionary) -> void:
	var amount: float = p["stars"]
	if amount <= 0.02:
		return
	for s in stars:
		var tw := 0.5 + 0.5 * sin(time * s["sp"] + s["tw"])
		var a: float = amount * tw
		draw_circle(Vector2(s["x"], s["y"]), s["r"], Color(1, 1, 1, a))
	# ماه هلالی
	var mx := VIEW_W * 0.78
	var my := VIEW_H * 0.16
	_glow(Vector2(mx, my), 46.0, Color(1.0, 0.96, 0.84, 0.25))
	draw_circle(Vector2(mx, my), 22.0, Color("fdf3d3"))
	var sky_top: Color = (p["sky"] as Array)[0]
	draw_circle(Vector2(mx - 9, my - 5), 19.0, sky_top)


func _draw_meteors() -> void:
	for m in meteors:
		var dir := Vector2(m["vx"], m["vy"]) * 0.15
		draw_line(Vector2(m["x"], m["y"]), Vector2(m["x"], m["y"]) - dir,
			Color(1, 1, 1, clampf(m["life"], 0.0, 1.0)), 2.0)


func _draw_clouds() -> void:
	for c in clouds:
		var cw := VIEW_W * 1.4
		var x := fposmod(c["x"] - scroll * 0.1 * c["sp"], cw) - VIEW_W * 0.2
		var y: float = c["y"] + sin(time * 0.5 + c["x"]) * 3.0
		var s: float = c["s"]
		var col := Color(1, 1, 1, 0.25)
		draw_set_transform(Vector2(x, y), 0.0, Vector2(45.0 * s, 12.0 * s))
		draw_circle(Vector2.ZERO, 1.0, col)
		draw_set_transform(Vector2(30.0 * s, -8.0 * s), 0.0, Vector2(30.0 * s, 12.0 * s))
		draw_circle(Vector2.ZERO, 1.0, col)
		draw_set_transform(Vector2(-28.0 * s, -5.0 * s), 0.0, Vector2(26.0 * s, 10.0 * s))
		draw_circle(Vector2.ZERO, 1.0, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_mountains(p: Dictionary) -> void:
	var mounts: Array = p["mount"]
	var layers := [
		{"base": 0.66, "amp": 0.22, "sp": 0.15},
		{"base": 0.78, "amp": 0.16, "sp": 0.35},
		{"base": 0.90, "amp": 0.10, "sp": 0.70},
	]
	for li in 3:
		var L: Dictionary = layers[li]
		var map: Array = mountain_maps[li]
		var n := map.size()
		var seg := VIEW_W / float(n - 2)
		var off := fposmod(scroll * L["sp"], seg * float(n - 1))
		var pts := PackedVector2Array()
		pts.append(Vector2(-seg - off, VIEW_H))
		for rep in 3:
			for i in n:
				var x := rep * seg * float(n - 1) + i * seg - off
				pts.append(Vector2(x, VIEW_H * L["base"] - map[i] * VIEW_H * L["amp"]))
		pts.append(Vector2(VIEW_W + seg, VIEW_H))
		draw_colored_polygon(pts, mounts[li])
		# برف قله‌ها روی لایه‌ی دور
		if li == 0:
			var snow := Color(1, 1, 1, 0.5 + 0.4 * (1.0 - p["stars"]))
			for rep in 3:
				for i in range(1, n - 1, 2):
					if map[i] < 0.6:
						continue
					var x := rep * seg * float(n - 1) + i * seg - off
					var y_top: float = VIEW_H * L["base"] - map[i] * VIEW_H * L["amp"]
					var tri := PackedVector2Array([
						Vector2(x, y_top),
						Vector2(x - seg * 0.22, y_top + VIEW_H * L["amp"] * 0.12),
						Vector2(x + seg * 0.22, y_top + VIEW_H * L["amp"] * 0.12),
					])
					draw_colored_polygon(tri, snow)


## گنبد فیروزه‌ای و دو مناره — نماد معماری ایرانی، در دوردست
func _draw_domes(p: Dictionary) -> void:
	var spacing := VIEW_W * 1.6
	var x0 := fposmod(-scroll * 0.25, spacing)
	var cx := VIEW_W - x0 - spacing * 0.2
	var base_y := VIEW_H * 0.82
	var mount_near: Color = (p["mount"] as Array)[2]
	for cxx in [cx, cx + spacing]:
		# بدنه‌ی مسجد
		draw_rect(Rect2(cxx - 46, base_y - 34, 92, 34), Color(mount_near.r, mount_near.g, mount_near.b, 0.85))
		# گنبد فیروزه‌ای
		var dome := PackedVector2Array()
		dome.append(Vector2(cxx - 34, base_y - 34))
		var steps := 14
		for i in steps + 1:
			var t := float(i) / steps
			var ang := PI * t
			# نیم‌بیضی کشیده با نوک تیز
			var px := cxx - cos(ang) * 34.0
			var py := base_y - 34.0 - sin(ang) * 54.0 - pow(sin(ang), 8.0) * 10.0
			dome.append(Vector2(px, py))
		dome.append(Vector2(cxx + 34, base_y - 34))
		var dome_col := Color("2aa5a0")
		dome_col.a = 0.95
		draw_colored_polygon(dome, dome_col)
		draw_line(Vector2(cxx - 30, base_y - 40), Vector2(cxx + 30, base_y - 40), Color("7ce8dd"), 2.0)
		# سردر (طاق)
		var arch := PackedVector2Array([
			Vector2(cxx - 12, base_y),
			Vector2(cxx - 12, base_y - 16),
			Vector2(cxx, base_y - 26),
			Vector2(cxx + 12, base_y - 16),
			Vector2(cxx + 12, base_y),
		])
		draw_colored_polygon(arch, Color("0e2a2e"))
		# دو مناره
		for mx in [cxx - 58, cxx + 58]:
			draw_rect(Rect2(mx - 5, base_y - 66, 10, 66), Color(mount_near.r, mount_near.g, mount_near.b, 0.9))
			draw_rect(Rect2(mx - 6, base_y - 50, 12, 3), Color("d4af6a"))
			draw_rect(Rect2(mx - 6, base_y - 34, 12, 3), Color("d4af6a"))
			# کلاهک فیروزه‌ای مناره
			var cap := PackedVector2Array([
				Vector2(mx - 6, base_y - 66),
				Vector2(mx, base_y - 82),
				Vector2(mx + 6, base_y - 66),
			])
			draw_colored_polygon(cap, dome_col)
			_glow(Vector2(mx, base_y - 74), 8.0, Color(1.0, 0.86, 0.55, 0.5))


func _ground_y(x: float) -> float:
	return VIEW_H * 0.94 + sin((x + scroll * 1.1) * 0.02) * 6.0 + sin((x + scroll * 1.1) * 0.007) * 10.0


func _draw_ground(p: Dictionary) -> void:
	# تپه‌ی نزدیک
	var pts := PackedVector2Array()
	pts.append(Vector2(0, VIEW_H))
	var x := 0.0
	while x <= VIEW_W + 20.0:
		pts.append(Vector2(x, _ground_y(x)))
		x += 20.0
	pts.append(Vector2(VIEW_W, VIEW_H))
	draw_colored_polygon(pts, p["ground"])

	# نخل‌ها و بوته‌ها (تکرارشونده با اسکرول)
	var spacing := 260.0
	var off_g := fposmod(scroll * 1.4, spacing)
	var idx_base := int(scroll * 1.4 / spacing)
	var i := -1
	while i < int(VIEW_W / spacing) + 2:
		var gx := i * spacing - off_g
		var r := RandomNumberGenerator.new()
		r.seed = absi((i + idx_base) * 7919 + 13)
		gx += r.randf() * 40.0
		var gy := _ground_y(gx)
		var h := r.randf() * 14.0 + 26.0
		if posmod(i + idx_base, 2) == 0:
			_draw_palm(gx, gy, h, p)
		else:
			_draw_bush(gx, gy)
		i += 1


func _draw_palm(x: float, y: float, s: float, p: Dictionary) -> void:
	var trunk_col := Color("2c2418") if (p["ground"] as Color).r > 0.15 else Color("0a0814")
	draw_polyline(PackedVector2Array([Vector2(x, y), Vector2(x - 4, y - s * 0.6), Vector2(x - 2, y - s)]), trunk_col, 4.0)
	var sway := sin(time * 1.5 + x) * 2.0
	var a := -2.4
	while a <= -0.7:
		var tip := Vector2(x - 2 + cos(a) * s * 0.75, y - s + sin(a) * s * 0.75 + 8)
		var mid := Vector2(x - 2 + cos(a + sway * 0.05) * s * 0.5, y - s + sin(a) * s * 0.5)
		draw_polyline(PackedVector2Array([Vector2(x - 2, y - s), mid, tip]), Color("123a2a"), 3.0)
		a += 0.55


func _draw_bush(x: float, y: float) -> void:
	draw_set_transform(Vector2(x, y - 6), 0.0, Vector2(12, 9))
	draw_circle(Vector2.ZERO, 1.0, Color("123a2a"))
	draw_set_transform(Vector2(x + 10, y - 4), 0.0, Vector2(8, 6))
	draw_circle(Vector2.ZERO, 1.0, Color("123a2a"))
	draw_set_transform(Vector2(x - 9, y - 4), 0.0, Vector2(8, 6))
	draw_circle(Vector2.ZERO, 1.0, Color("123a2a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# دایره‌ی درخشان (هاله‌ی نور) با چند دایره‌ی هم‌مرکز
func _glow(pos: Vector2, r: float, col: Color) -> void:
	var rings := 4
	for i in rings:
		var t := float(i + 1) / rings
		var c := col
		c.a = col.a * (1.0 - t) * 0.6
		draw_circle(pos, r * t, c)
