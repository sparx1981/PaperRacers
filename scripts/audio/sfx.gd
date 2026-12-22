class_name Sfx
extends Node
## Crash, landing and button sounds. The thud and crunch are synthesised, as in Paper Rally.

const RATE := 22050

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()
var _srng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_srng.seed = 11
	_streams = {"impact": preload("res://audio/impact.ogg"), "land": preload("res://audio/land.ogg"),
		"click": preload("res://audio/toggle.ogg"), "thud": _wav(_make_thud(), false), "crunch": _wav(_make_crunch(), false),
		"splash": _wav(_make_splash(1.1, 1.6), false),
		"thunder": _wav(_make_thunder(), false)}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(id: String, db := 0.0, pitch := 1.0) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[id]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func impact(k: float, paper := false) -> void:
	play("impact", linear_to_db(clampf(k, 0.15, 1.0)) - 1.0, _rng.randf_range(0.8, 1.05) - k * 0.1)
	play("thud", linear_to_db(clampf(k, 0.15, 1.0)) - 4.0, _rng.randf_range(0.9, 1.1))
	if paper:
		play("crunch", linear_to_db(clampf(k, 0.2, 1.0)) - 6.0, _rng.randf_range(0.9, 1.2))


func land(k: float) -> void:
	play("land", linear_to_db(clampf(k, 0.2, 1.0)) + 2.0, 0.7)
	play("thud", linear_to_db(clampf(k, 0.2, 1.0)), 0.8)


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _buf(n: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n)
	return b


func _norm(out: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var m := 0.0001
	for v in out:
		m = maxf(m, absf(v))
	for i in out.size():
		out[i] = out[i] / m * peak
	return out


func _noise_band(n: int, lo_hz: float, hi_hz: float, env: Callable) -> PackedFloat32Array:
	var out := _buf(n)
	var a_hi := clampf(hi_hz / RATE * TAU, 0.0, 1.0)
	var a_lo := clampf(lo_hz / RATE * TAU, 0.0, 1.0)
	var l1 := 0.0
	var l2 := 0.0
	for i in n:
		var x := _srng.randf() * 2.0 - 1.0
		l1 += (x - l1) * a_hi
		l2 += (l1 - l2) * a_lo
		out[i] = (l1 - l2) * float(env.call(float(i) / RATE))
	return out


func _add_click(out: PackedFloat32Array, at: int, len: int, gain: float, bright: float) -> void:
	var lp := 0.0
	for i in len:
		if at + i >= out.size():
			return
		var x := (_srng.randf() * 2.0 - 1.0)
		lp += (x - lp) * bright
		out[at + i] += (x - lp) * gain * exp(-float(i) / (len * 0.25))


func _make_crunch() -> PackedFloat32Array:
	var n := int(RATE * 0.3)
	var out := _buf(n)
	for k in 22:
		_add_click(out, _srng.randi_range(0, int(RATE * 0.22)), _srng.randi_range(40, 160), _srng.randf_range(0.3, 1.0), 0.4)
	return _norm(out, 0.7)


func _make_thud() -> PackedFloat32Array:
	var n := int(RATE * 0.3)
	var out := _noise_band(n, 40.0, 500.0, func(t): return exp(-t * 18.0))
	for i in n:
		var t := float(i) / RATE
		out[i] += sin(TAU * (75.0 - t * 80.0) * t) * exp(-t * 14.0) * 0.9
	return _norm(out, 0.9)


## Rain: a soft hiss with drops pattering through it, looped.
func rain_loop() -> AudioStreamWAV:
	var n := RATE * 3
	var out := _noise_band(n, 500.0, 2600.0, func(_t): return 1.0)
	for k in 260:
		_add_click(out, _srng.randi_range(0, n - 200), _srng.randi_range(20, 90), _srng.randf_range(0.3, 1.1), 0.5)
	return _wav(_norm(out, 0.55), true)


## The two-tone wail of a police car, looped.
func siren_loop() -> AudioStreamWAV:
	var n := RATE * 2
	var out := _buf(n)
	var turn := 0.0
	for i in n:
		var t := float(i) / n
		turn += lerpf(660.0, 960.0, 0.5 - 0.5 * cos(TAU * t * 2.0)) / RATE
		out[i] = sin(TAU * turn) * 0.6 + sin(TAU * turn * 2.0) * 0.25 + sin(TAU * turn * 3.0) * 0.12
	return _wav(_norm(out, 0.6), true)


## Rotor blades beating the air, looped.
func rotor_loop() -> AudioStreamWAV:
	return _wav(_norm(_noise_band(RATE, 40.0, 420.0, func(t): return 0.15 + pow(0.5 + 0.5 * sin(TAU * t * 13.0), 5.0)), 0.8), true)


## Steel wheels over rail joints, looped.
func train_loop() -> AudioStreamWAV:
	return _wav(_norm(_noise_band(RATE * 2, 60.0, 900.0, func(t): return 0.4 + 0.6 * pow(maxf(sin(TAU * t * 2.0), sin(TAU * (t + 0.09) * 2.0)), 10.0)), 0.8), true)


## A crack, then a long low roll.
func _make_thunder() -> PackedFloat32Array:
	var n := int(RATE * 3.2)
	var out := _noise_band(n, 25.0, 240.0, func(t): return minf(1.0, t * 30.0) * exp(-t * 1.3) * (0.65 + 0.35 * sin(t * 11.0) * sin(t * 4.3)))
	for k in 7:
		_add_click(out, _srng.randi_range(0, int(RATE * 0.18)), _srng.randi_range(300, 900), 0.05, 0.3)
	return _norm(out, 0.95)


func _make_splash(dur: float, size: float) -> PackedFloat32Array:
	var n := int(RATE * dur)
	var out := _noise_band(n, 120.0, 1800.0 * size, func(t): return exp(-t * 6.0 / size) * minf(1.0, t * 80.0))
	# Droplets falling back: short pitched blips.
	for k in int(26 * size):
		var at := _srng.randi_range(int(RATE * 0.08), n - 900)
		var f := _srng.randf_range(700.0, 2200.0)
		var g := _srng.randf_range(0.1, 0.3)
		for i in 700:
			var tt := float(i) / RATE
			out[at + i] += sin(TAU * f * (1.0 + tt * 6.0) * tt) * g * exp(-tt * 70.0)
	return _norm(out, 0.9)
