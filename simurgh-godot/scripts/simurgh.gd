extends Node2D
## سیمرغ — قهرمان بازی، کاملاً با کد مدلینگ و رسم می‌شود

class_name Simurgh

const VIEW_W := 480.0
const VIEW_H := 720.0
const BODY_R := 18.0

signal shot(arrow: Node2D)

var lives := 3
var max_lives := 5
var shoot_timer := 0.0
var shoot_delay := 0.24
var rapid_timer := 0.0   # شلیک سریع
var triple_timer := 0.0  # شلیک سه‌تایی
var shield := false
var invuln := 0.0        # مصونیت پس از برخورد
var bombs := 1
var wing := 0.0          # فاز بال‌زدن
var tilt := 0.0
var is_menu_bird := false


func _process(delta: float) -> void:
	wing += delta * 12.0


func _draw() -> void:
	var flap := sin(wing)
	draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE)
	if invuln > 0.0 and int(invuln * 12.0) % 2 == 0:
		modulate.a = 0.35
	else:
		modulate.a = 1.0

	# هاله‌ی گرم سیمرغ
	_glow(Vector2.ZERO, 34.0, Color(1.0, 0.63, 0.35, 0.28))

	# بال‌ها (بال زدن)
	for side in [-1.0, 1.0]:
		var wy: float = side * (8.0 + flap * 8.0)
		var wpoly := PackedVector2Array([
			Vector2(2, 0),
			Vector2(-4, wy * 0.9),
			Vector2(-16, wy * 1.4),
			Vector2(-10, wy * 0.2),
			Vector2(-10, 0),
		])
		draw_colored_polygon(wpoly, Color("e0563e"))
		# نوک طلایی بال
		var tip := PackedVector2Array([
			Vector2(-12, wy * 1.25),
			Vector2(-17, wy * 1.45),
			Vector2(-16, wy * 1.05),
		])
		draw_colored_polygon(tip, Color("ffd166"))

	# دم بلند و رنگارنگ
	var tail_colors := [Color("ff5c8a"), Color("ff8a4c"), Color("ffd166"), Color("7ce8dd")]
	for i in 4:
		var y_end := (i - 1.5) * 6.0
		var sway := sin(wing * 0.5 + i) * 2.0
		draw_polyline(PackedVector2Array([
			Vector2(-12, 0), Vector2(-22, (i - 1.5) * 4.0 + sway), Vector2(-30, y_end),
		]), tail_colors[i], 3.0, true)

	# بدن
	var bpoly := PackedVector2Array()
	var steps := 18
	for i in steps:
		var a := TAU * float(i) / steps
		bpoly.append(Vector2(cos(a) * 14.0, sin(a) * 8.0))
	draw_colored_polygon(bpoly, Color("ff8a4c"))
	draw_circle(Vector2(-6, 0), 7.0, Color("c23a4e"))
	draw_circle(Vector2(6, 0), 7.0, Color("ffb066"))

	# سر و تاج
	draw_circle(Vector2(11, -3), 6.0, Color("ffd166"))
	draw_circle(Vector2(13, -5), 3.0, Color("e0563e"))
	# منقار
	var beak := PackedVector2Array([Vector2(16, -4), Vector2(22, -2), Vector2(16, 0)])
	draw_colored_polygon(beak, Color("fff3d6"))
	# چشم
	draw_circle(Vector2(12, -4), 1.4, Color("1a1a2e"))
	# پرهای تاج
	for i in 3:
		draw_polyline(PackedVector2Array([
			Vector2(10 + i * 2, -8),
			Vector2(8 + i * 3, -13 - i * 2),
		]), Color("ff5c8a"), 2.0, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# سپر
	if shield:
		_draw_shield()


func _draw_shield() -> void:
	var r := BODY_R + 10.0
	var dashes := 14
	for i in dashes:
		if i % 2 == 0:
			var a0 := TAU * float(i) / dashes - wing * 0.35
			var a1 := TAU * float(i + 1) / dashes - wing * 0.35
			draw_line(Vector2(cos(a0), sin(a0)) * r, Vector2(cos(a1), sin(a1)) * r,
				Color(0.49, 0.91, 0.87, 0.8), 2.5, true)


func _glow(pos: Vector2, r: float, col: Color) -> void:
	var rings := 4
	for i in rings:
		var t := float(i + 1) / rings
		var c := col
		c.a = col.a * (1.0 - t) * 0.6
		draw_circle(pos, r * t, c)


# ─── منطق بازی (توسط main.gd صدا زده می‌شود) ───

func update_player(delta: float) -> void:
	var speed := 340.0
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		dir.y += 1.0
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mp := get_global_mouse_position()
		var d := mp - position
		if d.length() > 4.0:
			dir = d.normalized()
	elif dir.x != 0.0 and dir.y != 0.0:
		dir *= 0.707

	position.x = clampf(position.x + dir.x * speed * delta, BODY_R, VIEW_W - BODY_R)
	position.y = clampf(position.y + dir.y * speed * delta, BODY_R + 6.0, VIEW_H - BODY_R - 6.0)
	tilt = lerpf(tilt, dir.y * 0.4, minf(1.0, delta * 8.0))

	rapid_timer = maxf(0.0, rapid_timer - delta)
	triple_timer = maxf(0.0, triple_timer - delta)
	invuln = maxf(0.0, invuln - delta)
	shoot_timer -= delta

	# شلیک خودکار
	if shoot_timer <= 0.0:
		shoot_timer = shoot_delay * 0.45 if rapid_timer > 0.0 else shoot_delay
		shot.emit(Arrow.new(position + Vector2(18, 0), 0.0))
		if triple_timer > 0.0:
			shot.emit(Arrow.new(position + Vector2(14, -6), -0.22))
			shot.emit(Arrow.new(position + Vector2(14, 6), 0.22))

	# ردّ پَرها پشت سیمرغ
	if randf() < delta * 20.0:
		var trail := FeatherParticle.new(position + Vector2(-16, randf_range(-6, 6)))
		get_parent().add_child(trail)


func take_hit() -> int:
	# 0 = مصون، 1 = سپر شکست، 2 = جان کم شد
	if invuln > 0.0:
		return 0
	if shield:
		shield = false
		invuln = 1.0
		return 1
	lives -= 1
	invuln = 2.0
	return 2


# ─── تیر نورانی سیمرغ ───

class Arrow extends Node2D:
	var vel := Vector2.ZERO
	var r := 4.0
	var dead := false

	func _init(pos: Vector2, angle: float) -> void:
		position = pos
		vel = Vector2(cos(angle), sin(angle)) * 560.0
		rotation = angle

	func _process(delta: float) -> void:
		position += vel * delta
		if position.x > 500.0 or position.y < -20.0 or position.y > 740.0:
			dead = true
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var t := float(i + 1) / 3.0
			draw_circle(Vector2.ZERO, 12.0 * t, Color(1.0, 0.82, 0.4, 0.25 * (1.0 - t)))
		var poly := PackedVector2Array([Vector2(8, 0), Vector2(-4, -3), Vector2(-1, 0), Vector2(-4, 3)])
		draw_colored_polygon(poly, Color("ffd166"))


# ─── ذره‌ی پَر (ردّ سیمرغ) ───

class FeatherParticle extends Node2D:
	var vel := Vector2(randf_range(-70, -30), randf_range(-20, 30))
	var life := 0.5
	var rot := randf_range(0, TAU)
	var col: Color

	func _init(pos: Vector2) -> void:
		position = pos
		col = [Color("ff8a4c"), Color("ffd166"), Color("ff5c8a")][randi() % 3]

	func _process(delta: float) -> void:
		position += vel * delta
		vel *= pow(0.95, delta * 60.0)
		rot += delta * 5.0
		life -= delta
		if life <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var c := col
		c.a = clampf(life / 0.5, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, rot, Vector2(3, 1.2))
		draw_circle(Vector2.ZERO, 1.0, c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
