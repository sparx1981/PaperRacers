class_name EngineSound
extends Node
## What the player's car sounds like: its engine (scripts/audio/engines.gd has the four there are), the gearbox, the
## bangs from the exhaust, the tyres on whatever they are sliding over, and the nearest rival's engine beside them.

const BY_CAR := "car"
const LOUD := 0.58
## The engine shown off: seconds, revs, throttle. Two blips, then up through three gears and off the throttle.
const SHOW := [[0.0, 1050, 0.0], [0.4, 1050, 0.0], [0.45, 1300, 1.0], [0.75, 5400, 1.0], [0.8, 5400, 0.0], [1.35, 1500, 0.0], [1.4, 1700, 1.0],
	[1.75, 6000, 1.0], [1.8, 6000, 0.0], [2.4, 1700, 0.0], [2.45, 2300, 1.0], [4.1, 7000, 1.0], [4.2, 4700, 1.0], [5.9, 7000, 1.0], [6.0, 5100, 1.0],
	[7.6, 7000, 1.0], [7.65, 6900, 0.0], [9.3, 1300, 0.0], [9.8, 1050, 0.0]]
const BLIP := 1.35       # as much of it as trying the volume needs

var choice := BY_CAR     # one of the engines for every car, to compare them, or each car its own
var crackled := Callable()   # called when the exhaust bangs, so that it can spit a flame

var _sfx: Sfx
var _mine: LoopPlayer
var _rival: LoopPlayer
var _gearbox: LoopPlayer
var _tyres := {}
var _pack := ""
var _rival_pack := ""
var _revs := 1000.0
var _pull := 0.0
var _dip := 0.0
var _gear := 1
var _flat_out := 0.0     # how long the throttle has been open: letting go after that makes it bang
var _bangs: Array[float] = []
var _show := -1.0
var _show_end := 0.0
var _show_pack := ""
var _time := 0.0


func setup(sfx: Sfx) -> void:
	_sfx = sfx
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mine = _add(null)
	_rival = _add(null)
	_gearbox = _add(Engines.loop("gearbox"))
	for kind in ["gravel", "tarmac", "snow", "mud"]:
		_tyres[kind] = _add(Sfx.loop("skid_" + kind))


func _add(sound: AudioStream) -> LoopPlayer:
	var p := LoopPlayer.new(sound, &"Engine")
	add_child(p)
	if sound:
		p.play()
	return p


func _fit(pack: String) -> void:
	if pack != _pack:
		_pack = pack
		_mine.stream = Engines.stream(pack)
		_mine.play()


## Nothing to hear on the menus and while paused, but for an engine being shown off.
func hush(delta: float) -> void:
	for p: LoopPlayer in [_rival, _gearbox] + _tyres.values():
		p.loud = LoopPlayer.SILENT
	if _show < 0.0:
		_mine.loud = LoopPlayer.SILENT
		return
	_show += delta
	if _show > _show_end:
		_show = -1.0
		return
	_fit(_show_pack)
	var k := 1
	while k < SHOW.size() - 1 and float(SHOW[k][0]) < _show:
		k += 1
	var a: Array = SHOW[k - 1]
	var b: Array = SHOW[k]
	var t := clampf((_show - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var throttle: float = b[2]
	var changing := throttle > 0.0 and float(b[1]) < float(a[1])
	if changing and _dip <= 0.0:
		_change(true)
	_dip = maxf(_dip - delta, 0.0)
	_run(delta, lerpf(a[1], b[1], t), throttle, true)
	_mine.loud += linear_to_db(clampf((_show_end - _show) / 0.35, 0.001, 1.0))


## Plays an engine through its paces.
func show_off(pack: String) -> void:
	_begin(pack, float(SHOW[-1][0]))


func showing() -> bool:
	return _show >= 0.0


func stop_show() -> void:
	_show = -1.0
	_bangs.clear()


func taste(pack: String) -> void:
	_begin(pack, BLIP)


func _begin(pack: String, secs: float) -> void:
	_show_pack = pack
	_show = 0.0
	_show_end = secs
	_dip = 0.0
	_bangs.clear()


func update(delta: float, car: Car, track: Track, entries: Array, weather: String, snowy: bool) -> void:
	_show = -1.0
	_fit(Engines.of(car.stats) if choice == BY_CAR else choice)
	if car.gear > _gear and car.throttle > 0.5 and not car.airborne:
		_change(car.gear > 2)
	_gear = car.gear
	_dip = maxf(_dip - delta, 0.0)
	_run(delta, revs_of(car, _time), car.throttle * (1.0 - car.brake), false)
	var fast := clampf(car.speed() / 40.0, 0.0, 1.2)
	_gearbox.pitch_scale = clampf(0.45 + _revs / Engines.REDLINE * 0.7 + fast * 0.35, 0.3, 2.0)
	_gearbox.loud = linear_to_db(maxf(0.065 * float(Engines.PACKS[_pack].gears) * fast * (0.55 + 0.45 * _pull), 0.0001))
	_rivals(car, entries)
	_slide(car, track, weather, snowy)


## The revs that go with the car's speed and gear. Every gear ends at the red line, and the next takes over lower down.
static func revs_of(car: Car, time: float) -> float:
	if car.frozen:
		return 1050.0 + car.throttle * (5000.0 + 350.0 * sin(time * 9.0))
	var full: float = Car.GEARS[clampi(car.gear, 1, Car.GEARS.size() - 1)] * Car.RALLY_SCALE * float(car.stats["top"])
	var geared := Engines.REDLINE * car.speed() / full
	# Pulling away: the clutch slips, and the engine sings above what the wheels do.
	var slipping := lerpf(1050.0, 4300.0, car.throttle) + geared * 0.35
	var revs := maxf(geared, slipping) if car.gear == 1 else maxf(geared, 1050.0)
	if car.throttle > 0.5:
		revs += 550.0 * clampf(car.slip - 0.15, 0.0, 1.0)
		if car.airborne:       # nothing to push against: up to the limiter, which cuts in and out
			return lerpf(revs, 6900.0, 0.75) - 260.0 * absf(sin(time * 34.0))
	return minf(revs, 7150.0)


func _change(turbo: bool) -> void:
	_dip = 0.12
	_sfx.play("shift", -19.0, randf_range(0.92, 1.08))
	if turbo and Engines.PACKS[_pack].turbo:
		_sfx.play("turbo", -14.0, randf_range(0.9, 1.15))


func _run(delta: float, revs: float, throttle: float, exact: bool) -> void:
	_time += delta
	var p: Dictionary = Engines.PACKS[_pack]
	_revs = revs if exact else lerpf(_revs, revs, 1.0 - exp(-delta * (26.0 if revs < _revs else 17.0)))
	_pull = move_toward(_pull, 0.0 if _dip > 0.0 else throttle, delta * (14.0 if _dip > 0.0 else 9.0))
	# No engine runs like a clock: it hunts a little, most when it is ticking over.
	var hunt := 1.0 + (0.006 + 0.02 * (1.0 - smoothstep(1000.0, 2500.0, _revs))) * sin(_time * 7.3 + sin(_time * 3.1) * 2.0)
	var all: AudioStreamSynchronized = _mine.stream
	Engines.mix(_pack, all, _revs, _pull)
	_mine.pitch_scale = Engines.speed(_pack, _revs * hunt)
	var strong := lerpf(0.55, 1.0, _pull) * lerpf(0.6, 1.0, smoothstep(1000.0, 6500.0, _revs)) * (0.5 if _dip > 0.0 else 1.0)
	_mine.loud = linear_to_db(LOUD * strong)
	if throttle > 0.6:
		_flat_out += delta
	else:
		if throttle < 0.25 and _flat_out > 0.5 and _revs > 4000.0:
			var gap := 0.03
			for k in roundi(randf_range(1.0, 5.5) * float(p.crackle) + 0.3):
				_bangs.append(gap)
				gap += randf_range(0.05, 0.17)
		_flat_out = 0.0
	for k in range(_bangs.size() - 1, -1, -1):
		_bangs[k] -= delta
		if _bangs[k] <= 0.0:
			_bangs.remove_at(k)
			bang(-9.0 + randf_range(-5.0, 1.0))


func bang(db: float) -> void:
	_sfx.play("bang", db, randf_range(0.85, 1.35))
	if crackled.is_valid():
		crackled.call()


func _rivals(car: Car, entries: Array) -> void:
	var near: Car = null
	var best := 34.0
	for e: Dictionary in entries:
		if e.car != car and not e.has("rescue"):
			var d: float = e.car.pos.distance_to(car.pos)
			if d < best:
				best = d
				near = e.car
	_rival.loud = LoopPlayer.SILENT
	if not near:
		return
	var pack := Engines.of(near.stats)
	if pack != _rival_pack:      # another kind of engine: change over once the last one has died away
		if _rival.heard():
			return
		_rival_pack = pack
		_rival.stream = Engines.stream(pack)
		_rival.play()
	var revs := revs_of(near, _time + 1.7)
	var all: AudioStreamSynchronized = _rival.stream
	Engines.mix(pack, all, revs, near.throttle)
	_rival.pitch_scale = lerpf(_rival.pitch_scale, Engines.speed(pack, revs) * 0.985, 0.3)
	_rival.loud = linear_to_db(0.25 * pow(1.0 - best / 34.0, 1.5) + 0.0001)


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
