extends Node2D
## ─── موتور اصلی بازی «سیمرغ افسانه‌ای» — نسخه‌ی Godot 4.8 ───
## پرواز سیمرغ بر فراز ایران و نبرد با مارها، کرکس‌ها، دیوها و اژدهای هفت‌سر

const VIEW_W := 480.0
const VIEW_H := 720.0

const BackgroundScript := preload("res://scripts/background.gd")
const SimurghScript := preload("res://scripts/simurgh.gd")
const EnemiesScript := preload("res://scripts/enemies.gd")
const AudioScript := preload("res://scripts/audio.gd")
const UIStyle := preload("res://scripts/ui_style.gd")
const VIEW_CENTER := Vector2(240.0, 360.0)

enum State { MENU, PLAYING, PAUSED, GAMEOVER }

var state: int = State.MENU
var player: Node2D
var bg: Node2D
var audio: Node
var enemies: Array = []
var arrows: Array = []
var fireballs: Array = []
var powerups: Array = []
var boss: Node2D = null

var score = 0
var best = 0
var wave = 0
var wave_timer = 0.0
var spawn_queue: Array = []
var combo = 0
var combo_timer = 0.0
var shake = 0.0
var banner = ""
var banner_time = 0.0
var flash_alpha = 0.0
var menu_time = 0.0
var record_broken = false
var rng = RandomNumberGenerator.new()
var camera: Camera2D
var cam_shake = Vector2.ZERO

# لایه‌های رابط کاربری
var hud_layer: CanvasLayer
var overlay_layer: CanvasLayer
var hud_score: Label
var hud_wave: Label
var hud_best: Label
var hud_lives: Label
var hud_bombs: Label
var hud_buffs: Label
var hud_combo: Label
var overlay_box: CenterContainer
var hud_root: VBoxContainer


func _ready() -> void:
	rng.randomize()
	_load_best()

	# لرزش دوربین
	camera = Camera2D.new()
	camera.position = VIEW_CENTER
	add_child(camera)

	bg = BackgroundScript.new()
	add_child(bg)

	audio = AudioScript.new()
	add_child(audio)

	_build_hud()
	_build_overlay()
	_show_menu()


# ─── ساخت رابط کاربری فارسی با کد ───

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)

	hud_root = VBoxContainer.new()
	hud_root.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_root.offset_left = 12
	hud_root.offset_right = -12
	hud_root.offset_top = 8
	hud_root.add_theme_constant_override("separation", 5)
	hud_layer.add_child(hud_root)

	var row1 = HBoxContainer.new()
	var row2 = HBoxContainer.new()
	var row3 = HBoxContainer.new()
	for row in [row1, row2, row3]:
		row.add_theme_constant_override("separation", 6)
		hud_root.add_child(row)

	hud_score = _hud_box("🏆 ۰")
	hud_wave = _hud_box("موج ۱")
	hud_best = _hud_box("رکورد: ۰")
	row1.add_child(hud_score)
	row1.add_child(hud_wave)
	row1.add_child(hud_best)

	hud_lives = _hud_box("❤️❤️❤️")
	hud_bombs = _hud_box("💣 ۱")
	row2.add_child(hud_lives)
	row2.add_child(hud_bombs)

	hud_buffs = _hud_box("")
	hud_combo = _hud_box("")
	hud_combo.add_theme_color_override("font_color", Color("ff8a4c"))
	row3.add_child(hud_buffs)
	row3.add_child(hud_combo)
	hud_root.visible = false


func _hud_box(text: String) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("ffe9c4"))
	l.add_theme_color_override("font_shadow_color", Color(1.0, 0.7, 0.35, 0.6))
	l.add_theme_constant_override("shadow_outline_size", 5)
	var sb = UIStyle.hud_box_style()
	l.add_theme_stylebox_override("normal", sb)
	return l


func _build_overlay() -> void:
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 3
	add_child(overlay_layer)

	overlay_box = CenterContainer.new()
	overlay_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(overlay_box)


func _panel() -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.panel_style())
	return p


func _title(text: String, size: int = 42) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("ffd166"))
	l.add_theme_color_override("font_shadow_color", Color(1.0, 0.63, 0.35, 0.6))
	l.add_theme_constant_override("shadow_outline_size", 10)
	return l


func _line(text: String, size: int, col: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, primary: bool, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color("1a1026") if primary else Color("ffd166"))
	b.add_theme_stylebox_override("normal", UIStyle.button_style(primary))
	var hover = UIStyle.button_style(primary)
	hover.bg_color = Color("ffd166") if primary else Color(0.12, 0.1, 0.2, 0.8)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(cb)
	return b


func _clear_overlay() -> void:
	for c in overlay_box.get_children():
		c.queue_free()


func _show_menu() -> void:
	state = State.MENU
	hud_root.visible = false
	_clear_overlay()
	# پاک‌سازی بازی نیمه‌کاره (رفتن از توقف به منو)
	for arr in [enemies, arrows, fireballs, powerups]:
		for n in arr:
			if is_instance_valid(n):
				n.queue_free()
		arr.clear()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	shake = 0.0
	flash_alpha = 0.0
	banner_time = 0.0
	bg.wave = 1
	# سیمرغ نمایشی منو
	if not is_instance_valid(player):
		player = SimurghScript.new()
		add_child(player)
	var p = _panel()
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_title("سیمرغ افسانه‌ای"))
	v.add_child(_line("پرواز بر فراز ایران و نبرد با اژدهای هفت‌سر", 15, Color("b8a98a")))
	v.add_child(_line("حرکت: جهت‌دار یا WASD  |  پرواز: ماوس یا لمس", 13, Color("d8c9a8")))
	v.add_child(_line("بمب: Space  |  توقف: P  |  صدا: M", 13, Color("d8c9a8")))
	v.add_child(_button("آغاز پرواز", true, _start_game))
	if best > 0:
		v.add_child(_line("بهترین رکورد: " + _fa(best), 14, Color("7ce8dd")))
	overlay_box.add_child(p)


func _start_game() -> void:
	# حذف کامل همه‌ی نودهای بازی (حتی آن‌هایی که تازه ساخته شده‌اند)
	for arr in [enemies, arrows, fireballs, powerups]:
		for n in arr:
			if is_instance_valid(n):
				n.queue_free()
		arr.clear()
	for c in get_children():
		if c != bg and c != audio and c != camera and c != hud_layer and c != overlay_layer:
			c.queue_free()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	if is_instance_valid(player):
		player.queue_free()

	player = SimurghScript.new()
	player.position = Vector2(VIEW_W * 0.28, VIEW_H * 0.5)
	player.shot.connect(_on_player_shot)
	add_child(player)

	bg.wave = 1
	bg.scroll = 0.0
	score = 0
	wave = 0
	combo = 0
	combo_timer = 0.0
	shake = 0.0
	flash_alpha = 0.0
	record_broken = false
	state = State.PLAYING
	overlay_layer.visible = true
	_clear_overlay()
	hud_root.visible = true
	_next_wave()
	_update_hud()


func _next_wave() -> void:
	wave += 1
	bg.wave = wave
	for fb in fireballs:
		if is_instance_valid(fb):
			fb.queue_free()
	fireballs.clear()
	audio.levelup()
	if wave % 5 == 0:
		# موج باس — اژدهای هفت‌سر!
		spawn_queue = []
		boss = EnemiesScript.Boss.new(VIEW_W, VIEW_H, wave, self)
		add_child(boss)
		audio.boss()
		_show_banner("موج " + _fa(wave) + " — اژدهای هفت‌سر!")
	else:
		boss = null
		spawn_queue = []
		var count = 5 + wave * 2
		for i in count:
			var roll = rng.randf()
			var type = "snake"
			if wave >= 2 and roll > 0.65:
				type = "vulture"
			if wave >= 3 and roll > 0.82:
				type = "drake"
			if wave >= 4 and roll > 0.92:
				type = "demon"
			spawn_queue.append({"t": 1.0 + i * maxf(0.35, 1.1 - wave * 0.06), "type": type})
		_show_banner("موج " + _fa(wave))
	wave_timer = 0.0


func _show_banner(text: String) -> void:
	banner = text
	banner_time = 2.2


func _show_game_over() -> void:
	state = State.GAMEOVER
	audio.gameover()
	for arr in [enemies, fireballs, arrows, powerups]:
		for n in arr:
			if is_instance_valid(n):
				n.queue_free()
		arr.clear()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	var is_record = score > best
	if is_record:
		best = score
		_save_best()
	_clear_overlay()
	var p = _panel()
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_title("رکورد تازه!" if is_record else "پایان پرواز", 32))
	v.add_child(_line("امتیاز: " + _fa(score), 22, Color("ffe9c4")))
	v.add_child(_line("بهترین رکورد: " + _fa(best), 15, Color("7ce8dd")))
	v.add_child(_line("تا موج " + _fa(wave) + " پیش رفتی", 14, Color("b8a98a")))
	v.add_child(_button("پرواز دوباره", true, _start_game))
	v.add_child(_button("منوی اصلی", false, _show_menu))
	overlay_box.add_child(p)


func _pause_game() -> void:
	state = State.PAUSED
	_clear_overlay()
	var p = _panel()
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_title("توقف", 32))
	v.add_child(_button("ادامه‌ی پرواز", true, _resume_game))
	v.add_child(_button("منوی اصلی", false, _show_menu))
	overlay_box.add_child(p)


func _resume_game() -> void:
	state = State.PLAYING
	overlay_layer.visible = true
	_clear_overlay()


# ─── حلقه‌ی اصلی ───

func _process(delta: float) -> void:
	# میانبرهای سراسری
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()
	if Input.is_physical_key_pressed(KEY_M) and not _m_held:
		_m_held = true
		var m: bool = audio.toggle_mute()
		_show_banner("صدا خاموش 🔇" if m else "صدا روشن 🔊")
	elif not Input.is_physical_key_pressed(KEY_M):
		_m_held = false
	if Input.is_physical_key_pressed(KEY_P) and not _p_held:
		_p_held = true
		if state == State.PLAYING:
			_pause_game()
		elif state == State.PAUSED:
			_resume_game()
	elif not Input.is_physical_key_pressed(KEY_P):
		_p_held = false

	if state == State.MENU:
		menu_time += delta
		audio.music_on = true
		overlay_layer.visible = true
		if is_instance_valid(player):
			player.position = Vector2(VIEW_W * 0.5 + sin(menu_time * 0.7) * 30.0,
				VIEW_H * 0.62 + sin(menu_time * 1.5) * 14.0)
		banner_time = 0.0
		return

	if state != State.PLAYING:
		return

	_update_game(delta)
	_update_hud()
	queue_redraw()


var _m_held = false
var _p_held = false


func _update_game(delta: float) -> void:
	if not is_instance_valid(player):
		return
	# بمب
	if Input.is_physical_key_pressed(KEY_SPACE) and not _space_held:
		_space_held = true
		if player.bombs > 0:
			player.bombs -= 1
			audio.bomb()
			shake = 14.0
			flash_alpha = 0.8
			for e in enemies:
				score += e.score
				burst_at(e.position, Color("ff8a4c"), 14)
				e.dead = true
			for fb in fireballs.duplicate():
				if is_instance_valid(fb):
					fb.dead = true
					fb.queue_free()
			if boss != null and is_instance_valid(boss) and not boss.dead and boss.dying <= 0.0:
				for i in 15:
					boss.damage()
	elif not Input.is_physical_key_pressed(KEY_SPACE):
		_space_held = false

	player.update_player(delta)

	# دشمنان جدید از صف
	wave_timer += delta
	while spawn_queue.size() > 0 and spawn_queue[0]["t"] <= wave_timer:
		var cfg: Dictionary = spawn_queue.pop_front()
		var e = EnemiesScript.Enemy.new(VIEW_W, VIEW_H, cfg["type"], wave, self)
		enemies.append(e)
		add_child(e)

	# پاک‌سازی
	arrows = arrows.filter(func(a): return is_instance_valid(a) and not a.dead)
	fireballs = fireballs.filter(func(f): return is_instance_valid(f) and not f.dead)
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	powerups = powerups.filter(func(p): return is_instance_valid(p) and not p.dead)

	# برخوردها
	_check_collisions()

	# کمبو
	combo_timer -= delta
	if combo_timer <= 0.0:
		combo = 0

	# پایان موج؟
	if player.lives <= 0:
		_show_game_over()
		return
	var wave_done = spawn_queue.is_empty() and enemies.is_empty() and (boss == null or not is_instance_valid(boss))
	if wave_done:
		score += 100
		_next_wave()

	banner_time -= delta
	shake = maxf(0.0, shake - delta * 30.0)
	flash_alpha = maxf(0.0, flash_alpha - delta * 2.0)
	# لرزش دوربین
	if shake > 0.0:
		cam_shake = Vector2(randf_range(-shake, shake) * 0.5, randf_range(-shake, shake) * 0.5)
	else:
		cam_shake = Vector2.ZERO
	camera.offset = cam_shake


var _space_held = false


func _check_collisions() -> void:
	# تیر بازیکن با دشمن‌ها و باس
	for a in arrows:
		if a.dead:
			continue
		var hit = false
		for e in enemies:
			if not e.dead and _circles(a.position, a.r, e.position, e.r):
				a.dead = true
				hit = true
				burst_at(a.position, Color("ffd166"), 4, 120.0)
				if e.damage():
					e.dead = true
					combo += 1
					combo_timer = 2.5
					var mult = 1.0 + minf(combo - 1, 9) * 0.5
					score += int(e.score * mult)
					audio.explode()
					shake = maxf(shake, 3.0)
					burst_at(e.position, Color("ff8a4c"), 16)
					if randf() < 0.14:
						var pu_type: String = EnemiesScript.POWERUP_TYPES[rng.randi_range(0, EnemiesScript.POWERUP_TYPES.size() - 1)]
						_spawn_powerup(e.position, pu_type)
				else:
					audio.hit()
				break
		if hit:
			continue
		if is_instance_valid(boss) and not boss.dead and boss.dying <= 0.0 \
				and _circles(a.position, a.r, boss.position, boss.r):
			a.dead = true
			burst_at(a.position, Color("ffd166"), 4, 120.0)
			var killed: bool = boss.damage()
			if killed:
				audio.explode()
				shake = 16.0
				flash_alpha = 0.6
				score += 1000 + wave * 100
				burst_at(boss.position, Color("ffd166"), 40, 320.0)
				_show_banner("اژدها شکست خورد! 🏆")
				var pp = boss.position
				pp.x = clampf(pp.x, 30.0, VIEW_W - 30.0)
				pp.y = clampf(pp.y, 30.0, VIEW_H - 30.0)
				_spawn_powerup(pp, "life")
			else:
				audio.hit()

	# دشمن/گلوله با بازیکن
	if player.invuln <= 0.0:
		for e in enemies:
			if not e.dead and _circles(player.position, player.BODY_R, e.position, e.r):
				e.dead = true
				burst_at(e.position, Color("a1887f"), 12)
				_player_hurt()
				break
		if player.invuln <= 0.0:
			for fb in fireballs:
				if not fb.dead and player.invuln <= 0.0 \
						and _circles(player.position, player.BODY_R, fb.position, fb.r):
					fb.dead = true
					_player_hurt()
		if player.invuln <= 0.0 and is_instance_valid(boss) and not boss.dead and boss.dying <= 0.0 \
				and _circles(player.position, player.BODY_R, boss.position, boss.r * 0.8):
			_player_hurt()

	# گرفتن پاورآپ
	for p in powerups:
		if not p.dead and _circles(player.position, player.BODY_R, p.position, p.r):
			p.dead = true
			audio.powerup()
			var info: Dictionary = EnemiesScript.POWERUP_INFO[p.type]
			burst_at(p.position, info["color"], 10)
			_show_banner(info["icon"] + " " + info["label"])
			match p.type:
				"rapid": player.rapid_timer = 8.0
				"triple": player.triple_timer = 9.0
				"shield": player.shield = true
				"bomb": player.bombs = mini(5, player.bombs + 1)
				"life": player.lives = mini(player.max_lives, player.lives + 1)

	# باس مرده را پاک کن
	if boss != null and is_instance_valid(boss) and boss.dead:
		boss = null


func _player_hurt() -> void:
	var result: int = player.take_hit()
	if result == 2:
		audio.hurt()
		shake = 10.0
		flash_alpha = 0.3
		burst_at(player.position, Color("ffd166"), 12, 160.0)
	elif result == 1:
		audio.powerup()
		burst_at(player.position, Color("7ce8dd"), 16)


func on_boss_fully_dead() -> void:
	boss = null


func _circles(p1: Vector2, r1: float, p2: Vector2, r2: float) -> bool:
	return p1.distance_squared_to(p2) < (r1 + r2) * (r1 + r2)


# ─── کمک‌کننده‌ها ───

func _on_player_shot(arrow: Node2D) -> void:
	arrows.append(arrow)
	add_child(arrow)
	audio.shoot()


func spawn_fireball(pos: Vector2, vel: Vector2) -> void:
	var fb = EnemiesScript.Fireball.new(pos, vel)
	fireballs.append(fb)
	add_child(fb)


func _spawn_powerup(pos: Vector2, type: String) -> void:
	var p = EnemiesScript.PowerUp.new(pos, type)
	powerups.append(p)
	add_child(p)


func burst_at(pos: Vector2, col: Color, n: int, speed: float = 220.0) -> void:
	for i in n:
		var a = randf_range(0, TAU)
		var s = randf_range(speed * 0.3, speed)
		var spark = Spark.new(pos, Vector2(cos(a), sin(a)) * s, col)
		add_child(spark)


# ذره‌ی انفجار ساده
class Spark extends Node2D:
	var vel = Vector2.ZERO
	var life = 0.6
	var max_life = 0.6
	var r = 3.0
	var col = Color.WHITE

	func _init(pos: Vector2, p_vel: Vector2, p_col: Color) -> void:
		position = pos
		vel = p_vel
		col = p_col
		life = randf_range(0.3, 0.7)
		max_life = life
		r = randf_range(2.0, 4.0)

	func _process(delta: float) -> void:
		position += vel * delta
		vel *= pow(0.92, delta * 60.0)
		life -= delta
		if life <= 0.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var c = col
		var t = clampf(life / max_life, 0.0, 1.0)
		c.a = t
		draw_circle(Vector2.ZERO, r * t + 0.5, c)


# ─── HUD و رسم روی صفحه ───

func _update_hud() -> void:
	hud_score.text = "🏆 " + _fa(score)
	hud_wave.text = "موج " + _fa(wave)
	hud_best.text = "رکورد: " + _fa(maxi(best, score))
	var hearts = ""
	for i in clampi(player.lives, 0, 5):
		hearts += "❤️"
	hud_lives.text = hearts if hearts != "" else "—"
	hud_bombs.text = "💣 " + _fa(player.bombs)
	var buffs: Array = []
	if player.rapid_timer > 0.0:
		buffs.append("⚡ " + _fa(ceili(player.rapid_timer)))
	if player.triple_timer > 0.0:
		buffs.append("🔱 " + _fa(ceili(player.triple_timer)))
	if player.shield:
		buffs.append("🛡")
	hud_buffs.text = "  ".join(buffs)
	hud_combo.text = ("کمبو ×" + _fa(combo)) if combo > 1 else ""


func _draw() -> void:
	# لرزش و فلش بمب — در مختصات محلی main رسم می‌شوند
	if state != State.PLAYING:
		return

	# نوار جان باس بالای صفحه
	if boss != null and is_instance_valid(boss) and not boss.dead and boss.dying <= 0.0:
		var bw = VIEW_W * 0.7
		var bx = (VIEW_W - bw) / 2.0
		draw_rect(Rect2(bx, 14, bw, 12), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(bx + 2, 16, (bw - 4) * float(boss.hp) / boss.max_hp, 8), Color("d84343"))
		draw_rect(Rect2(bx, 14, bw, 12), Color("ffd166"), false, 1.5)

	# پیام میانه‌ی صفحه (موج، پاورآپ)
	if banner_time > 0.0 and banner != "":
		var a = clampf(banner_time / 0.5, 0.0, 1.0)
		var font: Font = ThemeDB.fallback_font
		var size = 26
		var ts = font.get_string_size(banner, HORIZONTAL_ALIGNMENT_CENTER, -1, size)
		var pos = Vector2((VIEW_W - ts.x) / 2.0, VIEW_H * 0.3)
		draw_string(font, pos + Vector2(2, 2), banner, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0, 0, 0, 0.4 * a))
		draw_string(font, pos, banner, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(1.0, 0.82, 0.4, a))

	# فلش سفید هنگام بمب/برخورد
	if flash_alpha > 0.0:
		draw_rect(Rect2(-20, -20, VIEW_W + 40, VIEW_H + 40), Color(1, 1, 1, flash_alpha * 0.5))



# ─── ذخیره‌ی رکورد و اعداد فارسی ───

func _load_best() -> void:
	var cfg = ConfigFile.new()
	if cfg.load("user://simurgh.cfg") == OK:
		best = int(cfg.get_value("record", "best", 0))


func _save_best() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("record", "best", best)
	cfg.save("user://simurgh.cfg")


func _fa(n: int) -> String:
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
