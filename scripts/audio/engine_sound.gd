class_name EngineSound
extends Node
## What the player's car sounds like: an engine in three layers (ticking over, pulling, flat out) that melt into one
## another as the revs climb, the tyres on whatever they are sliding over, and the nearest rival's engine beside them.

const HIGH := 136.8      # the note each recording was made at: they are kept in tune with one another
const LOW := 117.3
const IDLE := 123.0

var _sfx: Sfx
var _idle: LoopPlayer
var _low: LoopPlayer
var _high: LoopPlayer
var _rival: LoopPlayer
var _tyres := {}
var _pull := 0.0
var _dip := 0.0
var _gear := 1
var _taste := 0.0


func setup(sfx: Sfx) -> void:
	_sfx = sfx
	process_mode = Node.PROCESS_MODE_ALWAYS
	_idle = _add("engine_idle")
	_low = _add("engine_low")
	_high = _add("engine_high")
	_rival = _add("engine_low")
	for kind in ["gravel", "tarmac", "snow", "mud"]:
		_tyres[kind] = _add("skid_" + kind)


func _add(name: String) -> LoopPlayer:
	var p := LoopPlayer.new(Sfx.loop(name), &"Engine")
	add_child(p)
	p.play()
	return p


## Nothing to hear: on the menus and while paused, but for a blip of the throttle to try the volume with.
func hush(delta: float) -> void:
	for p: LoopPlayer in [_idle, _low, _high, _rival] + _tyres.values():
		p.loud = LoopPlayer.SILENT
	if _taste > 0.0:
		_taste -= delta
		var r := sin(clampf(_taste / 1.1, 0.0, 1.0) * PI)
		_low.pitch_scale = HIGH / LOW * _turn(r, 2)
		_high.pitch_scale = _turn(r, 2)
		_low.loud = linear_to_db(0.26)
		_high.loud = linear_to_db(0.02 + 0.26 * r)


func taste() -> void:
	_taste = 1.1


func update(delta: float, car: Car, track: Track, entries: Array, weather: String, snowy: bool) -> void:
	var r := clampf((car.rpm - 900.0) / 6100.0, 0.0, 1.0)
	_pull = move_toward(_pull, car.throttle, delta * 6.0)
	if car.gear > _gear and car.throttle > 0.5 and not car.airborne:
		_dip = 0.13
		if car.gear > 2:
			_sfx.play("turbo", -13.0, randf_range(0.9, 1.15))
	_gear = car.gear
	_dip = maxf(_dip - delta, 0.0)
	var note := HIGH * (_turn(r, car.gear) + (0.06 if car.airborne else 0.0))
	var gain := 0.34 * (0.5 if _dip > 0.0 else 1.0)
	_idle.pitch_scale = clampf(note / IDLE, 0.4, 3.0) * 1.2
	_low.pitch_scale = clampf(note / LOW, 0.4, 3.0)
	_high.pitch_scale = clampf(note / HIGH, 0.4, 3.0)
	_idle.loud = linear_to_db(maxf(gain * (1.0 - smoothstep(0.02, 0.25, r)) * 0.9, 0.0001))
	_low.loud = linear_to_db(maxf(gain * smoothstep(0.0, 0.18, r) * (1.0 - 0.55 * smoothstep(0.45, 0.95, r)) * (0.55 + 0.45 * _pull), 0.0001))
	_high.loud = linear_to_db(maxf(gain * smoothstep(0.12, 0.7, r) * (0.28 + 0.72 * _pull) * 0.8, 0.0001))
	_rivals(car, entries)
	_slide(car, track, weather, snowy)


## One turn of the recordings' own note is 1. The revs sweep it, and each gear up sits a little higher.
func _turn(r: float, gear: int) -> float:
	return lerpf(0.52, 1.4, r) + gear * 0.022


func _rivals(car: Car, entries: Array) -> void:
	var near: Car = null
	var best := 34.0
	for e: Dictionary in entries:
		if e.car != car and not e.has("rescue"):
			var d: float = e.car.pos.distance_to(car.pos)
			if d < best:
				best = d
				near = e.car
	if near:
		_rival.pitch_scale = clampf(HIGH / LOW * _turn(clampf((near.rpm - 900.0) / 6100.0, 0.0, 1.0), near.gear) * 0.92, 0.4, 3.0)
	_rival.loud = linear_to_db(0.17 * pow(1.0 - best / 34.0, 1.5) + 0.0001) if near else LoopPlayer.SILENT


func _slide(car: Car, track: Track, weather: String, snowy: bool) -> void:
	var off := absf(car.lat) > Track.WIDTH * 0.5 + 0.3
	var on := "snow" if snowy else "mud" if track.on_mud(car.s) or weather == "rain" and track.loose(car.s) else "gravel" if off or track.loose(car.s) else "tarmac"
	var skid := clampf((car.slip - 0.12) * 2.5, 0.0, 1.0)
	var rolling := clampf(car.speed() / 40.0, 0.0, 1.0)
	for kind: String in _tyres:
		var want := 0.0
		if kind == on and not car.airborne:
			# Loose ground is always heard under the wheels; tarmac only squeals.
			want = skid * (0.16 if weather == "rain" else 0.3) if kind == "tarmac" else skid * 0.42 + rolling * 0.09
		var p: LoopPlayer = _tyres[kind]
		p.loud = linear_to_db(maxf(want, 0.0001))
		if want > 0.0:
			p.pitch_scale = 0.88 + rolling * 0.24
