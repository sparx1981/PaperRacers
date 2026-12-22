class_name RallyEngine
extends Node
signal popped
## The "Rally" car sounds (a test, chosen in Settings): engine loops on and off the throttle at five engine
## speeds, blended and pitched to the car's revs, with turbo flutter, exhaust pops and tyre scrub.
## Rendered from Trollvei 84 by @matthewabides, CC BY 4.0: see audio/rally/CREDITS.md.

const RPM := [1100.0, 2400.0, 4000.0, 5600.0, 7200.0]   # engine speeds the loops were made at
const LOUD := 0.6

var _on: Array[AudioStreamPlayer] = []
var _off: Array[AudioStreamPlayer] = []
var _skid: AudioStreamPlayer
var _shots: Array[AudioStreamPlayer] = []
var _pops: Array = []
var _flutter: AudioStream
var _next := 0
var _load := 0.0       # throttle, smoothed
var _boost := 0.0      # builds while the throttle is open
var _cut := 0.0        # seconds of ignition cut left, while a higher gear goes in
var _gear := 1
var _later: Array = [] # [seconds to go, stream, volume, pitch]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for i in RPM.size():
		_on.append(_looped("res://audio/rally/on_%d.wav" % i))
		_off.append(_looped("res://audio/rally/off_%d.wav" % i))
	_skid = _looped("res://audio/rally/skid.wav")
	_flutter = load("res://audio/rally/flutter.wav")
	for i in 3:
		_pops.append(load("res://audio/rally/pop_%d.wav" % i))
	for i in 4:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_shots.append(p)


func _looped(path: String) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -80.0
	add_child(p)
	p.play()
	return p


func silence() -> void:
	for p: AudioStreamPlayer in _on + _off + [_skid]:
		p.volume_db = -80.0
	for p in _shots:
		p.stop()
	_later.clear()
	_load = 0.0
	_boost = 0.0


func update(car: Car, delta: float) -> void:
	# The game's revs run from about 1100 to 6900; the sounded engine revs a little higher.
	var rpm := clampf(remap(car.rpm, 1100.0, 6900.0, RPM[0], RPM[-1]), 900.0, 7600.0)
	var was := _load
	_load = move_toward(_load, car.throttle, delta * 9.0)
	_boost = move_toward(_boost, _load * clampf((rpm - 1800.0) / 2800.0, 0.0, 1.0), delta * (1.4 if _load > 0.5 else 4.0))
	if car.gear != _gear:
		if car.gear > _gear and _load > 0.5 and car.gear > 1:
			_cut = 0.09
			_later.append([0.04, _pops[_rng.randi() % 3], -9.0, _rng.randf_range(0.95, 1.1)])
		_gear = car.gear
	# Lifting off a spinning turbo: it flutters, and often there is a shot or two in the exhaust.
	if was > 0.5 and _load <= 0.5 and _boost > 0.55:
		_later.append([0.02, _flutter, -5.0 + _boost * 2.0, _rng.randf_range(0.93, 1.07)])
		for k in _rng.randi_range(0, 2):
			_later.append([0.12 + k * _rng.randf_range(0.07, 0.16), _pops[_rng.randi() % 3], -8.0 - k * 3.0, _rng.randf_range(0.9, 1.15)])
		_boost = 0.0
	for k in range(_later.size() - 1, -1, -1):
		_later[k][0] -= delta
		if _later[k][0] <= 0.0:
			var p := _shots[_next]
			_next = (_next + 1) % _shots.size()
			p.stream = _later[k][1]
			p.volume_db = _later[k][2]
			p.pitch_scale = _later[k][3]
			p.play()
			if _later[k][1] != _flutter:
				popped.emit()
			_later.remove_at(k)
	_cut = maxf(0.0, _cut - delta)
	var level := LOUD * (0.3 if _cut > 0.0 else 1.0)
	var i := 0
	while i < RPM.size() - 2 and rpm > RPM[i + 1]:
		i += 1
	var across := clampf(inverse_lerp(RPM[i], RPM[i + 1], rpm), 0.0, 1.0) * PI * 0.5
	for n in RPM.size():
		var near := cos(across) if n == i else (sin(across) if n == i + 1 else 0.0)
		var pitch := clampf(rpm / RPM[n], 0.5, 2.0)
		_on[n].pitch_scale = pitch
		_off[n].pitch_scale = pitch
		_on[n].volume_db = linear_to_db(maxf(level * near * sin(_load * PI * 0.5), 0.0001))
		_off[n].volume_db = linear_to_db(maxf(level * near * cos(_load * PI * 0.5), 0.0001))
	var skid := 0.0 if car.airborne else clampf((car.slip - 0.12) * 2.5, 0.0, 1.0)
	_skid.volume_db = linear_to_db(maxf(skid * 0.22, 0.0001))
	_skid.pitch_scale = 0.85 + clampf(car.speed() / 30.0, 0.0, 1.0) * 0.3
