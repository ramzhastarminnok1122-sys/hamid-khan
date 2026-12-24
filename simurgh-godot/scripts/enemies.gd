extends Node2D
## دشمن‌ها، باس اژدهای هفت‌سر، گوی آتش و پاورآپ‌ها — همه با کد رسم می‌شوند

class_name Enemies

const VIEW_W := 480.0
const VIEW_H := 720.0

const ENEMY_TYPES := {
	"snake":   {"hp": 1, "r": 14.0, "score": 50,  "color": Color("4caf50")},
	"vulture": {"hp": 2, "r": 16.0, "score": 80,  "color": Color("8d6e63")},
	"demon":   {"hp": 5, "r": 22.0, "score": 150, "color": Color("7b5ea7")},
	"drake":   {"hp": 3, "r": 18.0, "score": 120, "color": Color("d84343")},
}

const POWERUP_TYPES := ["rapid", "triple", "shield", "bomb", "life"]
const POWERUP_INFO := {
	"rapid":  {"label": "تیر سریع",  "color": Color("ffd166"), "icon": "⚡"},
	"triple": {"label": "سه‌تایی",   "color": Color("ff8a4c"), "icon": "🔱"},
	"shield": {"label": "سپر",       "color": Color("7ce8dd"), "icon": "🛡"},
	"bomb":   {"label": "بمب",       "color": Color("ff5c8a"), "icon": "💥"},
	"life":   {"label": "جان اضافه", "color": Color("8bc34a"), "icon": "❤"},
}


# ─── دشمن عادی ───

class Enemy extends Node2D:
	var type := "snake"
	var base_y := 0.0
	var r := 14.0
	var hp := 1
	var max_hp := 1
	var score := 50
	var speed := 100.0
	var t := 0.0
	var shoot_timer := 2.0
	var flash := 0.0
	var dead := false
	var game: Node  # ارجاع به main برای شلیک

	func _init(w: float, h: float, p_type: String, wave: int, p_game: Node) -> void:
		type = p_type
		game = p_game
		var cfg: Dictionary = ENEMY_TYPES[p_type]
		position = Vector2(w + cfg["r"] + 10.0, randf_range(40.0, h * 0.88))
		base_y = position.y
		r = cfg["r"]
		hp = cfg["hp"] + wave / 6
		max_hp = hp
		score = cfg["score"]
		t = randf_range(0, TAU)
		shoot_timer = randf_range(1.5, 3.5)
		var base_speed := 150.0 if p_type == "snake" else (120.0 if p_type == "vulture" else (100.0 if p_type == "drake" else 65.0))
		speed = base_speed + wave * 4.0

	func _process(delta: float) -> void:
		t += delta
		position.x -= speed * delta
		flash = maxf(0.0, flash - delta)
		match type:
			"snake": position.y = base_y + sin(t * 6.0) * 26.0
			"vulture": position.y = base_y + sin(t * 2.2) * 40.0
			"drake":
				if game and game.player:
					position.y += clampf(game.player.position.y - position.y, -90.0 * delta, 90.0 * delta)
		# شلیک به سمت بازیکن
		shoot_timer -= delta
		var can_shoot := type == "demon" or type == "drake"
		if shoot_timer <= 0.0 and can_shoot and position.x < VIEW_W - 10.0 and game and game.player:
			shoot_timer = randf_range(1.8, 2.6) if type == "demon" else randf_range(2.0, 3.0)
			var dir := (game.player.position - position).normalized()
			game.spawn_fireball(position + Vector2(-r, 0), dir * 190.0)
		if position.x < -60.0:
			dead = true
			queue_free()
		queue_redraw()

	func damage() -> bool:
		hp -= 1
		flash = 0.1
		return hp <= 0

	func _draw() -> void:
		var white := flash > 0.0
		match type:
			"snake": _draw_snake(white)
			"vulture": _draw_vulture(white)
			"demon": _draw_demon(white)
			"drake": _draw_drake(white)
		# نوار جان
		if max_hp > 2 and hp < max_hp:
			draw_rect(Rect2(-r, -r - 10, r * 2, 4), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(-r, -r - 10, r * 2 * float(hp) / max_hp, 4), Color("7ce8dd"))

	func _draw_snake(white: bool) -> void:
		var col := Color.WHITE if white else Color("4caf50")
		var pts := PackedVector2Array()
		for i in 5:
			pts.append(Vector2(i * 8.0 - 8.0, sin(t * 6.0 + i * 1.2) * 5.0))
		draw_polyline(pts, col, 7.0, true)
		draw_circle(Vector2(-10, 0), 7.0, Color.WHITE if white else Color("66bb6a"))
		draw_circle(Vector2(-12, -2), 1.5, Color("ff5252"))
		draw_circle(Vector2(-12, 2), 1.5, Color("ff5252"))
		draw_line(Vector2(-17, 0), Vector2(-22, -2 + sin(t * 10.0)), Color("ff1744"), 1.5)

	func _draw_vulture(white: bool) -> void:
		var flap := sin(t * 8.0)
		var wing_col := Color.WHITE if white else Color("5d4037")
		for s in [-1.0, 1.0]:
			var w := PackedVector2Array([
				Vector2(0, 0), Vector2(8, s * (10 + flap * 10)),
				Vector2(16, s * (16 + flap * 14)), Vector2(4, s * 8),
			])
			draw_colored_polygon(w, wing_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.7, 1.0))
		draw_circle(Vector2.ZERO, 7.0, Color.WHITE if white else Color("795548"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(Vector2(-11, -2), 5.0, Color.WHITE if white else Color("d7ccc8"))
		var beak := PackedVector2Array([Vector2(-15, -3), Vector2(-21, -1), Vector2(-16, 3)])
		draw_colored_polygon(beak, Color("ffab00"))
		draw_circle(Vector2(-12, -3), 1.2, Color("1a1a2e"))

	func _draw_demon(white: bool) -> void:
		var col := Color.WHITE if white else Color("6b4e96")
		var pts := PackedVector2Array()
		for i in 8:
			var a := TAU * float(i) / 8.0
			var rr := 20.0 + sin(t * 3.0 + i * 2.0) * 2.5
			pts.append(Vector2(cos(a) * rr, sin(a) * rr))
		draw_colored_polygon(pts, col)
		draw_circle(Vector2(0, 0), 13.0, Color.WHITE if white else Color("9c7bd0"))
		# شاخ‌ها
		for s in [-1.0, 1.0]:
			var horn := PackedVector2Array([Vector2(s * 8, -16), Vector2(s * 13, -25), Vector2(s * 6, -23)])
			draw_colored_polygon(horn, Color.WHITE if white else Color("d4af6a"))
		# چشم‌های قرمز
		draw_circle(Vector2(-7, -4), 3.0, Color("ff3d3d"))
		draw_circle(Vector2(-7, 4), 3.0, Color("ff3d3d"))
		draw_circle(Vector2(-7.5, -4.5), 1.2, Color("ff8a80"))
		draw_circle(Vector2(-7.5, 3.5), 1.2, Color("ff8a80"))

	func _draw_drake(white: bool) -> void:
		var flap := sin(t * 7.0)
		for s in [-1.0, 1.0]:
			var w := PackedVector2Array([
				Vector2(-2, 0), Vector2(6, s * (14 + flap * 8)), Vector2(14, s * (6 + flap * 4)),
			])
			draw_colored_polygon(w, Color.WHITE if white else Color("8e2f2f"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.6, 1.0))
		draw_circle(Vector2.ZERO, 8.0, Color.WHITE if white else Color("c62828"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var head := PackedVector2Array([Vector2(-8, -6), Vector2(-20, -2), Vector2(-20, 2), Vector2(-8, 6)])
		draw_colored_polygon(head, Color.WHITE if white else Color("e53935"))
		draw_line(Vector2(-10, -6), Vector2(-14, -12), Color("ffd166"), 2.0)
		draw_circle(Vector2(-13, -1), 2.0, Color("ffee58"))


# ─── باس: اژدهای هفت‌سر ───

class Boss extends Node2D:
	var target_x := 0.0
	var r := 46.0
	var hp := 40
	var max_hp := 40
	var t := 0.0
	var dir := 1.0
	var shoot_timer := 2.0
	var burst_timer := 4.0
	var dead := false
	var dying := 0.0
	var flash := 0.0
	var game: Node

	func _init(w: float, h: float, wave: int, p_game: Node) -> void:
		game = p_game
		position = Vector2(w + 120.0, h * 0.5)
		target_x = w * 0.72
		max_hp = 40 + wave * 8
		hp = max_hp

	func _process(delta: float) -> void:
		t += delta
		flash = maxf(0.0, flash - delta)
		if dying > 0.0:
			dying -= delta
			if randf() < delta * 30.0 and game:
				game.burst_at(position + Vector2(randf_range(-40, 40), randf_range(-50, 50)), Color("ff8a4c"), 6)
			if dying <= 0.0:
				dead = true
				if game:
					game.on_boss_fully_dead()
				queue_free()
			queue_redraw()
			return
		# ورود و حرکت
		position.x = lerpf(position.x, target_x, minf(1.0, delta * 1.5))
		position.y += dir * 90.0 * delta
		if position.y > VIEW_H * 0.7:
			dir = -1.0
		if position.y < VIEW_H * 0.3:
			dir = 1.0

		shoot_timer -= delta
		if shoot_timer <= 0.0 and game and game.player:
			shoot_timer = 1.6
			for off in [-0.25, 0.0, 0.25]:
				var a: float = (game.player.position - position).angle() + off
				game.spawn_fireball(position + Vector2(-30, 0), Vector2(cos(a), sin(a)) * 210.0)
		burst_timer -= delta
		if burst_timer <= 0.0 and game:
			burst_timer = 4.5
			for i in 10:
				var a := TAU * float(i) / 10.0 + t
				game.spawn_fireball(position, Vector2(cos(a), sin(a)) * 150.0)
		queue_redraw()

	func damage() -> bool:
		hp -= 1
		flash = 0.08
		if hp <= 0:
			dying = 1.2
			return true
		return false

	func _draw() -> void:
		var white := flash > 0.0
		var wobble := Vector2(sin(t * 40.0) * 4.0, 0) if dying > 0.0 else Vector2.ZERO
		draw_set_transform(wobble, 0.0, Vector2.ONE)

		# بدن بزرگ
		draw_set_transform(wobble, 0.0, Vector2(0.84, 1.0))
		draw_circle(Vector2(6, 0), 50.0, Color.WHITE if white else Color("1f5424"))
		draw_set_transform(wobble, 0.0, Vector2.ONE)
		draw_circle(Vector2(-2, 0), 30.0, Color.WHITE if white else Color("2e7d32"))
		# فلس‌های طلایی روی شکم
		for i in range(-2, 3):
			draw_set_transform(wobble + Vector2(-2, i * 14.0), 0.0, Vector2(2.6, 1.0))
			draw_circle(Vector2.ZERO, 6.0, Color("c9a94e"))
			draw_set_transform(wobble, 0.0, Vector2.ONE)

		# هفت سر اژدها!
		for i in 7:
			var a := -1.4 + (float(i) / 6.0) * 2.8  # از بالا تا پایین، رو به چپ
			var sway := sin(t * 3.0 + i * 1.7) * 4.0
			var hpos := Vector2(-cos(a) * 52.0 - 12.0, sin(a) * 44.0 + sway)
			# گردن
			draw_polyline(PackedVector2Array([
				Vector2(0, sin(a) * 26.0), Vector2(hpos.x * 0.4, hpos.y * 0.5), hpos,
			]), Color.WHITE if white else Color("1b5e20"), 9.0, true)
			# سر
			var head := PackedVector2Array([
				hpos + Vector2(-12, 0), hpos + Vector2(0, -7),
				hpos + Vector2(6, 0), hpos + Vector2(0, 7),
			])
			draw_colored_polygon(head, Color.WHITE if white else Color("43a047"))
			# شاخ
			draw_line(hpos + Vector2(-2, -7), hpos + Vector2(2, -13), Color("ffd166"), 2.0)
			# چشم و دهان آتشین
			draw_circle(hpos + Vector2(-4, -2), 2.0, Color("ffeb3b"))
			if sin(t * 4.0 + i) > 0.85:
				var fpos := hpos + Vector2(-14, 0)
				for k in 3:
					var tt := float(k + 1) / 3.0
					draw_circle(fpos, 8.0 * tt, Color(1.0, 0.47, 0.16, 0.25 * (1.0 - tt)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ─── گوی آتش (تیر دشمن) ───

class Fireball extends Node2D:
	var vel := Vector2.ZERO
	var r := 6.0
	var dead := false
	var t := randf_range(0, TAU)

	func _init(pos: Vector2, p_vel: Vector2) -> void:
		position = pos
		vel = p_vel

	func _process(delta: float) -> void:
		position += vel * delta
		t += delta * 10.0
		if position.x < -20.0 or position.x > 500.0 or position.y < -20.0 or position.y > 740.0:
			dead = true
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var tt := float(i + 1) / 3.0
			draw_circle(Vector2.ZERO, 12.0 * tt, Color(1.0, 0.35, 0.24, 0.3 * (1.0 - tt)))
		draw_circle(Vector2.ZERO, r + sin(t) * 1.0, Color("ff7b3d"))
		draw_circle(Vector2.ZERO, r * 0.45, Color("ffe2b0"))


# ─── پاورآپ ───

class PowerUp extends Node2D:
	var type := "rapid"
	var r := 14.0
	var t := randf_range(0, TAU)
	var dead := false

	func _init(pos: Vector2, p_type: String) -> void:
		position = pos
		type = p_type

	func _process(delta: float) -> void:
		position.x -= 70.0 * delta
		t += delta * 3.0
		position.y += sin(t) * 0.5
		if position.x < -30.0:
			dead = true
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var info: Dictionary = POWERUP_INFO[type]
		var col: Color = info["color"]
		var pulse := 1.0 + sin(t * 4.0) * 0.12
		for i in 3:
			var tt := float(i + 1) / 3.0
			draw_circle(Vector2.ZERO, 22.0 * pulse * tt, Color(col.r, col.g, col.b, 0.3 * (1.0 - tt)))
		var frame := PackedVector2Array()
		for i in 6:
			var a := TAU * float(i) / 6.0 - PI / 2.0
			frame.append(Vector2(cos(a), sin(a)) * 13.0)
		draw_colored_polygon(frame, Color(0.04, 0.04, 0.1, 0.85))
		frame.append(frame[0])
		draw_polyline(frame, col, 2.5, true)
		var font: Font = ThemeDB.fallback_font
		var txt: String = info["icon"]
		var size := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 14)
		draw_string(font, Vector2(-size.x / 2.0, 5.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, col)
