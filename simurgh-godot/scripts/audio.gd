extends Node
## موتور صدا — سنتز کامل با AudioStreamGenerator، بدون هیچ فایل صوتی
## موسیقی بر اساس مقیاس ایرانی «ماهور» + ریتم تنبک

const SAMPLE_RATE := 22050.0
const MAHUR: Array = [0.0, 2.0, 4.5, 5.5, 7.0, 9.0, 11.0, 12.0]

# ملودی ماهور — درجه‌های مقیاس
const MELODY: Array = [0, 1, 2, 3, 4, 3, 2, 1, 0, 2, 4, 5, 4, 3, 2, 1]

var muted = false
var music_on = true
var active = true  # false یعنی در منو هستیم و فقط موسیقی ملایم پخش شود

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var voices: Array = []
var _music_clock = 0.0
var _music_step = 0
var _rng = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	add_child(_player)
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.15
	_player.stream = gen
	_player.play()
	var pb = _player.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		_playback = pb


func _process(delta: float) -> void:
	if _playback == null:
		return
	# زمان‌بندی موسیقی
	_music_clock -= delta
	if _music_clock <= 0.0 and music_on and not muted:
		_music_clock += 0.3
		_music_tick()
	# پر کردن بافر صدا
	var frames: int = _playback.get_frames_available()
	if frames <= 0:
		return
	var buf = PackedVector2Array()
	buf.resize(frames)
	for i in frames:
		var v = _next_sample()
		buf[i] = Vector2(v, v)
	_playback.push_buffer(buf)


func _exit_tree() -> void:
	if _player:
		_player.stop()


func toggle_mute() -> bool:
	muted = not muted
	return muted


# ─── ساخت صداها ───

func _mahur_freq(deg: int, octave: int) -> float:
	var d = posmod(deg, 8)
	var semis: float = MAHUR[d] + 12.0 * (octave + floori(deg / 8.0))
	return 220.0 * pow(2.0, semis / 12.0)  # پایه: نت لا


func _add_voice(type: String, freq: float, freq_end: float, dur: float, vol: float, delay: float = 0.0) -> void:
	voices.append({
		"type": type, "freq": freq, "freq_end": freq_end,
		"dur": dur, "vol": vol, "t": 0.0, "delay": delay, "phase": 0.0,
	})


func _music_tick() -> void:
	var s = _music_step
	_music_step += 1
	var deg: int = MELODY[s % MELODY.size()]
	var oct = 1 if (s % 32) >= 16 else 0
	# ملودی شبیه صدای سنتور
	_add_voice("triangle", _mahur_freq(deg, oct), 0.0, 0.35, 0.10)
	# باس
	if s % 4 == 0:
		_add_voice("sine", _mahur_freq(0, -1), 0.0, 0.5, 0.12)
	# تنبک: بم و زیر
	if s % 4 == 0:
		_add_voice("sine", 70.0, 40.0, 0.15, 0.22)
	if s % 4 == 2:
		_add_voice("noise", 2500.0, 0.0, 0.05, 0.10)


func shoot() -> void:
	_add_voice("triangle", 900.0, 200.0, 0.10, 0.18)


func hit() -> void:
	_add_voice("square", 220.0, 80.0, 0.08, 0.20)


func explode() -> void:
	_add_voice("noise", 500.0, 0.0, 0.35, 0.40)
	_add_voice("sine", 120.0, 30.0, 0.30, 0.40)


func hurt() -> void:
	_add_voice("saw", 400.0, 100.0, 0.25, 0.35)
	_add_voice("noise", 1200.0, 0.0, 0.15, 0.20)


func powerup() -> void:
	var notes = [523.0, 659.0, 784.0, 1046.0]
	for i in notes.size():
		_add_voice("triangle", notes[i], 0.0, 0.12, 0.25, i * 0.07)


func bomb() -> void:
	_add_voice("noise", 300.0, 0.0, 0.80, 0.60)
	_add_voice("sine", 80.0, 20.0, 0.70, 0.50)


func boss() -> void:
	var notes = [130.0, 123.0, 116.0, 98.0]
	for i in notes.size():
		_add_voice("saw", notes[i], 0.0, 0.30, 0.30, i * 0.25)


func levelup() -> void:
	var notes = [392.0, 494.0, 587.0, 784.0]
	for i in notes.size():
		_add_voice("triangle", notes[i], 0.0, 0.18, 0.28, i * 0.1)


func gameover() -> void:
	var notes = [440.0, 392.0, 349.0, 261.0, 220.0]
	for i in notes.size():
		_add_voice("sine", notes[i], 0.0, 0.30, 0.30, i * 0.22)


# ─── سنتز نمونه‌به‌نمونه ───

func _next_sample() -> float:
	if muted:
		return 0.0
	var mix = 0.0
	var i = 0
	while i < voices.size():
		var v: Dictionary = voices[i]
		if v["delay"] > 0.0:
			v["delay"] -= 1.0 / SAMPLE_RATE
			i += 1
			continue
		var t: float = v["t"]
		var dur: float = v["dur"]
		if t >= dur:
			voices.remove_at(i)
			continue
		var env: float = v["vol"] * (1.0 - t / dur)
		var freq: float = v["freq"]
		var fend: float = v["freq_end"]
		if fend > 0.0 and freq > 0.0:
			freq = freq * pow(fend / freq, t / dur)
		var phase: float = v["phase"]
		var s = 0.0
		match v["type"]:
			"triangle":
				s = 2.0 * absf(2.0 * (phase - floorf(phase + 0.5))) - 1.0
				phase += freq / SAMPLE_RATE
			"sine":
				s = sin(TAU * phase)
				phase += freq / SAMPLE_RATE
			"square":
				s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				phase += freq / SAMPLE_RATE
			"saw":
				s = 2.0 * (phase - floorf(phase + 0.5))
				phase += freq / SAMPLE_RATE
			"noise":
				var prev: float = v.get("prev", 0.0)
				prev += (_rng.randf_range(-1.0, 1.0) - prev) * clampf(freq / SAMPLE_RATE, 0.01, 1.0)
				s = prev
				v["prev"] = prev
		v["phase"] = phase
		v["t"] = t + 1.0 / SAMPLE_RATE
		mix += s * env
		i += 1
	return clampf(mix * 0.6, -1.0, 1.0)
