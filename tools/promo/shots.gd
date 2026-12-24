extends RefCounted
## The scenes of the marketing video. Each says where on which level the cars are, for how long it is filmed, and where the camera goes.
## `cam` is called for every picture with the film, the camera, the player's car, the seconds since the scene began and the step.

const BEAT := 60.0 / 118.0       # the title music
const SPARE := 0.3               # filmed before and after what is needed, for the joins
const PACK := [[0.0, 0.0], [8.0, 2.6], [15.0, -2.2], [23.0, 1.6], [31.0, -1.8], [40.0, 2.2], [-8.0, -2.2], [-15.0, 2.0]]
const CLOSE := [[0.0, 0.0], [8.0, 2.6], [15.0, -2.2], [-7.0, -2.4], [23.0, 1.6], [-14.0, 2.2], [33.0, -1.0], [-22.0, 0.0]]
const TRAIN := [[0.0, 0.0], [-9.0, 2.4], [-17.0, -2.4], [-26.0, 1.2], [-35.0, -1.6], [-45.0, 2.0], [-56.0, 0.0], [-68.0, 1.0]]

const BRIGHT := ["stiletto", "mirage", "nimbus", "vortex", "gazelle", "sandhopper", "marmot", "fennec"]
const OLD := ["verbena", "pip", "mirage", "stiletto", "scarab", "gazelle", "rook", "alder"]
const FAST := ["summit", "relay", "nimbus", "wedge", "vortex", "aurelia", "mirage", "halo"]


func all() -> Dictionary:
	return {
		# A flat sheet of a world, and then it stands up.
		"world": {"track": "blossom", "long": _beats(8), "s": 296.0, "speed": 21.0, "warm": 0.6, "popups": true, "field": OLD, "cars": TRAIN, "begin": flat, "tick": unfold.bind(0.25, 46.0),
			"cam": rail.bind([322.0, 0.0, 3.4], [350.0, 0.0, 9.0], [365.0, 0.0, 1.0], [410.0, 0.0, 3.0], 60.0)},
		# Six levels, two beats each.
		"m_beach": {"track": "beach", "long": _beats(2), "s": 540.0, "speed": 24.0, "field": BRIGHT, "cars": PACK, "cam": chase.bind(17.0, 8.0, -3.0, 3.0, 60.0)},
		"m_greek": {"track": "greek", "long": _beats(2), "s": 784.0, "speed": 24.0, "field": OLD, "cars": PACK, "cam": chase.bind(20.0, 9.0, -8.0, 0.0, 58.0)},
		"m_lakes": {"track": "lakes", "long": _beats(2), "s": 462.0, "speed": 24.0, "field": BRIGHT, "cars": PACK, "cam": chase.bind(18.0, 8.0, 3.0, -2.0, 60.0)},
		"m_jungle": {"track": "jungle", "long": _beats(2), "s": 1010.0, "speed": 24.0, "field": FAST, "cars": PACK, "cam": chase.bind(14.0, 5.0, 3.0, -2.0, 62.0)},
		"m_airfield": {"track": "airfield", "long": _beats(2), "s": 588.0, "speed": 27.0, "field": BRIGHT, "cars": PACK, "cam": chase.bind(16.0, 6.0, -4.0, -1.0, 60.0)},
		"m_aurora": {"track": "aurora", "night": true, "long": _beats(2), "s": 510.0, "speed": 24.0, "field": FAST, "cars": PACK, "cam": chase.bind(18.0, 7.0, 3.0, -3.0, 62.0)},
		# The two best jumps, slowed down while the cars are in the air.
		"leap_canyon": {"fps": 600, "track": "canyon", "long": _beats(6), "s": 880.0, "speed": 29.0, "warm": 0.4, "pace": [[0.0, 1.0], [0.75, 1.0], [1.25, 0.3], [2.7, 0.3], [3.2, 0.8]], "field": BRIGHT, "cars": TRAIN,
			"cam": orbit.bind(20.0, 158.0, 9.5, 2.2, 0.2, 58.0)},
		"leap_stadium": {"fps": 600, "track": "stadium", "night": true, "long": _beats(6), "s": 320.0, "speed": 29.0, "warm": 0.4, "pace": [[0.0, 1.0], [0.75, 1.0], [1.25, 0.3], [2.7, 0.3], [3.2, 0.8]], "field": FAST, "cars": TRAIN,
			"cam": orbit.bind(-10.0, -150.0, 6.8, 2.8, 1.3, 70.0)},
		# What the road is made of.
		"mud": {"track": "mud", "long": _beats(3), "s": 728.0, "speed": 22.0, "field": BRIGHT, "cars": TRAIN, "cam": ahead.bind(10.0, 2.0, 3.0, 52.0)},
		"sand": {"track": "beach", "long": _beats(2), "s": 914.0, "speed": 24.0, "field": ["scorpion", "jackrabbit", "sandhopper", "mule", "badger", "drover", "vortex", "marmot"], "cars": PACK, "cam": chase.bind(8.0, 2.8, 2.4, -1.0, 60.0)},
		"snow": {"track": "pass", "weather": "snow", "long": _beats(3), "s": 820.0, "speed": 22.0, "field": FAST, "cars": PACK, "cam": chase.bind(12.0, 4.6, -3.0, 2.0, 60.0)},
		# Things that give way.
		"smash": {"fps": 600, "track": "lake", "long": _beats(4), "s": 128.0, "speed": 0.0, "warm": 0.1, "pace": [[0.0, 1.0], [0.4, 1.0], [0.62, 0.2], [9.0, 0.2]], "field": ["nimbus", "verbena"], "cars": [[0.0, 0.0], [-70.0, 0.0]], "begin": at_the_gate, "tick": flat_out,
			"cam": by_the_gate},
		"leaves": {"track": "lake", "long": _beats(4), "s": 262.0, "speed": 24.0, "field": OLD, "cars": TRAIN, "cam": ahead.bind(9.0, 1.5, -2.6, 54.0)},
		# Weather.
		"wave": {"track": "harbour", "weather": "rain", "night": true, "long": _beats(5), "s": 466.0, "speed": 22.0, "warm": 1.3, "field": BRIGHT, "cars": PACK, "tick": storm, "cam": by_the_sea},
		"fog": {"track": "forest", "weather": "fog", "long": _beats(3), "s": 330.0, "speed": 22.0, "field": OLD, "cars": TRAIN, "cam": ahead.bind(11.0, 2.4, 3.0, 52.0)},
		# As the player sees it: the closest view from above, and the chase.
		"play_a": {"track": "quarry", "own": true, "view": 0, "long": _beats(4), "s": 575.0, "speed": 26.0, "clock": 74.0, "field": BRIGHT, "cars": [[0.0, 0.0], [8.0, 2.6], [15.0, -2.2], [-7.0, -2.4], [23.0, 1.6], [-14.0, 2.2], [33.0, -1.0], [-22.0, 0.0]]},
		"play_b": {"track": "hill", "own": true, "view": 5, "long": _beats(4), "s": 560.0, "speed": 26.0, "clock": 81.0, "field": FAST, "cars": [[0.0, 0.0], [9.0, 2.6], [16.0, -2.2], [-7.0, -2.4], [24.0, 1.6], [-14.0, 2.2], [35.0, -1.0], [-22.0, 0.0]]},
		# The same game from above, the race screen on.
		"above_venice": {"track": "venice", "own": true, "view": 0, "long": _beats(3), "s": 640.0, "speed": 25.0, "clock": 52.0, "field": BRIGHT, "cars": CLOSE},
		"above_stadium": {"track": "stadium", "night": true, "own": true, "view": 1, "long": _beats(3), "s": 300.0, "speed": 27.0, "clock": 63.0, "field": FAST, "cars": CLOSE},
		"above_pyramid": {"track": "pyramid", "own": true, "view": 0, "long": _beats(3), "s": 400.0, "speed": 26.0, "clock": 88.0, "field": OLD, "cars": CLOSE},
		"above_volcano": {"track": "volcano", "own": true, "view": 0, "long": _beats(3), "s": 402.0, "speed": 27.0, "clock": 95.0, "field": BRIGHT, "cars": CLOSE},
		# The World Tour.
		"t_venice": {"fps": 600, "track": "venice", "long": _beats(4), "s": 160.0, "speed": 27.0, "warm": 2.6, "pace": [[0.0, 1.0], [0.5, 1.0], [0.9, 0.4], [1.7, 0.4], [2.0, 0.8]], "field": BRIGHT, "cars": TRAIN,
			"cam": beside_jump.bind(0, -9.5, -1.6, 0.72, 58.0)},
		"t_west": {"track": "west", "long": _beats(4), "s": 78.0, "speed": 24.0, "warm": 0.6, "field": OLD, "cars": PACK, "cam": chase.bind(13.0, 4.0, -2.0, 1.0, 62.0)},
		"t_safari": {"track": "safari", "long": _beats(4), "s": 518.0, "speed": 23.0, "warm": 1.6, "field": ["sandhopper", "scorpion", "jackrabbit", "mule", "badger", "drover", "vortex", "marmot"], "cars": TRAIN, "cam": beside_the_herd.bind(13.5, -4.8, 3.4, 62.0)},
		"t_polar": {"track": "polar", "long": _beats(4), "s": 669.0, "speed": 24.0, "warm": 0.75, "field": FAST, "cars": TRAIN, "cam": chase.bind(12.0, 2.6, 2.5, -1.5, 74.0, 4.6)},
		"t_pyramid": {"track": "pyramid", "long": _beats(4), "s": 205.0, "speed": 26.0, "warm": 1.2, "field": BRIGHT, "cars": TRAIN, "cam": before_the_ball},
		# The Grand Final.
		"t_turbine": {"track": "turbine", "dusk": true, "long": _beats(3), "s": 262.0, "speed": 27.0, "warm": 0.8, "field": BRIGHT, "cars": PACK, "cam": chase.bind(12.0, 3.6, -3.0, 2.0, 66.0)},
		"t_chimney": {"track": "turbine", "dusk": true, "long": _beats(4), "s": 1546.0, "speed": 30.0, "warm": 0.45, "field": BRIGHT, "cars": [[0.0, 0.0], [31.0, 2.2], [42.0, -2.0], [54.0, 1.4], [68.0, -1.6], [-12.0, 2.0], [-22.0, -2.0], [80.0, 1.0]], "begin": last_lap, "cam": under_the_chimney},
		# Night.
		"city": {"track": "city", "night": true, "long": _beats(5), "s": 247.0, "speed": 24.0, "field": ["nimbus", "vortex", "mirage", "lynx", "relay", "alder", "marmot", "gazelle"], "cars": PACK, "cam": chase.bind(12.0, 4.0, -2.0, 3.0, 62.0)},
		"fair": {"track": "fair", "night": true, "long": _beats(3), "s": 850.0, "speed": 24.0, "field": BRIGHT, "cars": PACK, "cam": chase.bind(15.0, 5.5, 5.0, -1.0, 60.0)},
		"volcano": {"fps": 600, "track": "volcano", "long": _beats(8), "s": 6.0, "speed": 26.0, "warm": 0.4, "pace": [[0.0, 1.0], [1.4, 1.0], [2.0, 0.4], [3.2, 0.4], [3.8, 1.0]], "field": FAST, "cars": PACK, "tick": erupt, "cam": chase.bind(15.0, 6.0, -5.0, -1.0, 60.0)},
		# The garage, in two rows.
		"row_a": {"track": "airfield", "long": _beats(4), "s": 990.0, "speed": 0.0, "clock": -60.0, "field": ["vortex", "mirage", "stiletto", "nimbus", "gazelle", "marmot", "verbena", "relay"], "begin": parade, "cam": along_row.bind(1.0)},
		"row_b": {"track": "airfield", "long": _beats(4), "s": 990.0, "speed": 0.0, "clock": -60.0, "field": ["sandhopper", "scarab", "pip", "mule", "summit", "badger", "aurelia", "wedge"], "begin": parade, "cam": along_row.bind(-1.0)},
		"cup": {"track": "stadium", "night": true, "long": _beats(8), "s": 1002.0, "speed": 24.0, "warm": 2.4, "field": FAST, "cars": TRAIN, "tick": party, "cam": finish_line},
		"desk": {"track": "desk", "long": _beats(8), "s": 975.0, "speed": 24.0, "warm": 0.8, "field": BRIGHT, "cars": PACK, "cam": chase.bind(16.0, 6.5, -4.0, 4.0, 60.0)},
	}


func _beats(n: int) -> float:
	return n * BEAT + SPARE * 2.0


# ---- things that happen on cue ----

func flat(f) -> void:
	var sc = f.m.scenery
	sc.reset()
	sc._since = -1.0e9


## The world stands up from the camera outwards.
func unfold(f, t: float, from: float, quick: float) -> void:
	var r: float = (t - from) * quick
	if r <= 0.0:
		return
	var sc = f.m.scenery
	sc._since = -1.0e9
	var eye := Vector2(f.rig.position.x, f.rig.position.z)
	for piece: Dictionary in sc._pieces:
		if not piece.up and piece.pos.distance_to(eye) < r:
			sc._fold(piece, true, 0.0)
			sc._up.append(piece)


## The player's car heads for a gate beside the road.
func at_the_gate(f) -> void:
	var gates: Array = f.m._world.fences.filter(func(p): return p[0].begins_with("gate"))
	var p: Transform3D = gates[0][1]
	f.mem["gate"] = p.origin
	var car: Car = f.m.car
	f.m.race.player.driver = null
	var near: int = f.m.track.nearest(Vector2(p.origin.x, p.origin.z))
	car.place(near * 0.5 - 20.0, 0.0)
	var to := Vector2(p.origin.x, p.origin.z) - car.pos
	car.h = atan2(to.x, to.y)
	car.vel = car.fwd() * 24.0


func flat_out(_f, _t: float) -> void:
	Input.action_press("accelerate")


## At the roadside where the old chimney comes down.
func under_the_chimney(f, cam, _who: Car, t: float, _dt: float) -> void:
	var foot: Vector2 = f.m._world.place.OLD
	var on: float = f.m.track.length * f.m.track.nearest(foot) / f.m.track.pts.size()
	var near: Vector2 = f.m.track.pts[f.m.track.nearest(foot)]
	var side: float = signf((foot - near).dot(f.m.track.nrm[f.m.track.nearest(foot)]))
	var k: float = t / float(f.shot.long)
	_stand(f, cam, f.spot(on - lerpf(50.0, 46.0, k), -side * 7.2, 2.6))
	cam.fov = 66.0
	cam.look_at(Vector3(foot.x, lerpf(13.0, 6.0, smoothstep(0.35, 0.8, k)), foot.y).lerp(f.spot(on - 10.0, 0.0, 6.0), 0.3))


func by_the_gate(f, cam, who: Car, _t: float, dt: float) -> void:
	if not f.mem.has("gate"):
		return
	var gate: Vector3 = f.mem.gate
	var near: int = f.m.track.nearest(Vector2(gate.x, gate.z))
	var out: Vector2 = (Vector2(gate.x, gate.z) - f.m.track.pts[near]).normalized()
	var on: Vector2 = f.m.track.tang[near]
	_stand(f, cam, gate + Vector3(out.x, 0, out.y) * 7.0 + Vector3(on.x, 0, on.y) * 5.5 + Vector3.UP * 1.3)
	cam.fov = 56.0
	_look(f, cam, f.where(who, 0.7).lerp(gate + Vector3.UP, 0.45), dt, 9.0)


## On the land side of the road where the waves break over it.
func by_the_sea(f, cam, _who: Car, t: float, _dt: float) -> void:
	var at: Dictionary = f.m._world.harbour.breaker.spots[0]
	var sea: float = signf(f.m.track.nrm[f.m.track.index_at(at.s)].dot(at.out))
	var k: float = t / float(f.shot.long)
	_stand(f, cam, f.spot(at.s + lerpf(24.0, 19.0, k), sea * lerpf(-5.0, -3.5, k), 2.4))
	cam.fov = 58.0
	cam.look_at(f.spot(at.s - 4.0, sea * 3.0, 2.2))


func storm(f, t: float) -> void:
	if t > 0.9 and not f.mem.has("bolt"):
		f.mem["bolt"] = true
		f.m._weather._bolt = 0.0


## Two laps done, so that what waits for the last one happens.
func last_lap(f) -> void:
	for e: Dictionary in f.m.race.entries:
		e.car.progress = f.m.track.length * 2.0 + e.car.s


func erupt(f, _t: float) -> void:
	for q: Array in f.m._world.place._bombs:
		q[4] = minf(q[4], 0.35)


func party(f, t: float) -> void:
	if t > f.mem.get("next", 0.6):
		f.mem["next"] = t + 0.16
		var p: Vector3 = f.spot(randf_range(1040.0, 1160.0), randf_range(-34.0, 34.0), 0.0)
		f.m._world.stadium.fireworks.launch(p + Vector3.UP * randf_range(12.0, 20.0), randf_range(14.0, 24.0), 0.0)


## Cars side by side, turned a little toward the camera.
func parade(f) -> void:
	var k := 0
	var order: Array = f.m.race.entries.duplicate()
	order.sort_custom(func(a, b): return f._place_of(a) < f._place_of(b))
	for e: Dictionary in order:
		e.driver = null
		e.car.place(1000.0 + k * 4.2, 0.0)
		e.car.vel = Vector2.ZERO
		e.car.h += -1.05
		e.car.frozen = true
		k += 1


# ---- where the camera goes ----

func along_row(f, cam, _who: Car, t: float, _dt: float, way: float) -> void:
	var k: float = t / float(f.shot.long)
	var s: float = 1014.7 + way * lerpf(-15.0, 13.0, k)
	_stand(f, cam, f.spot(s, -7.2, 1.7))
	cam.fov = 48.0
	cam.look_at(f.spot(s + 1.5, 0.0, 0.7))


## Ahead of the car and the stone ball that rolls beside it, looking back at both.
func before_the_ball(f, cam, who: Car, _t: float, dt: float) -> void:
	var yaw := _heading(f, who, dt, 3.0)
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var ball: Vector3 = f.m._world.place._ball.position
	var off: Vector3 = ball - f.where(who, 0.0)
	off -= fw * off.dot(fw)
	f.mem["lead"] = lerpf(f.mem.get("lead", 8.0), (ball - f.where(who, 0.0)).dot(fw), 1.0 - exp(-4.0 * dt))
	_stand(f, cam, f.where(who, 2.2) + fw * (float(f.mem.lead) + 11.0) + off * 0.15)
	cam.fov = 64.0
	cam.look_at(f.where(who, 1.0) + fw * 3.0 + off * 0.52)


## Over the fence between the car and the herd that runs beside it, looking back at both.
func beside_the_herd(f, cam, who: Car, _t: float, dt: float, ahead: float, out: float, up: float, fov: float) -> void:
	var herd = f.m._world.place._herd
	var at: Vector2 = herd._spot(who.s + ahead, out)
	_stand(f, cam, Vector3(at.x, f.m.track.ground(at) + up, at.y))
	var heart: Vector2 = herd.heart()
	var mid: Vector3 = f.where(who, 0.8).lerp(Vector3(heart.x, f.m.track.ground(heart) + 1.0, heart.y), 0.5)
	cam.fov = fov
	_look(f, cam, mid, dt, 8.0)


## Over the line, then up to look at the sky.
func finish_line(f, cam, _who: Car, t: float, _dt: float) -> void:
	var k := smoothstep(0.0, 1.0, t / float(f.shot.long))
	_stand(f, cam, f.spot(lerpf(1068.0, 1052.0, k), lerpf(-3.5, -1.0, k), lerpf(2.2, 11.0, k)))
	cam.fov = lerpf(56.0, 66.0, k)
	cam.look_at(f.spot(1110.0, 0.0, lerpf(1.5, 14.0, k)))


## For finding good places: 16 stills round the lap, from 9 metres up. Asked for as scout_<level>, _night, _dusk, _rain, _snow or _fog after it.
func scout(name: String) -> Dictionary:
	var bits := name.split("_")
	var how := bits[2] if bits.size() > 2 else ""
	return {"track": bits[1], "night": how == "night" or how == "storm", "dusk": how == "dusk", "weather": how if how in ["rain", "snow", "fog"] else "rain" if how == "storm" else "clear",
		"s": 5.0, "speed": 0.0, "long": 16.0 / 60.0, "warm": 1.0, "cam": func(f, cam, _who, t: float, _dt):
			var s: float = roundf(t * 60.0) / 16.0 * f.m.track.length
			_stand(f, cam, f.spot(s, 0.0, 9.0))
			cam.fov = 60.0
			cam.look_at(f.spot(s + 45.0, 0.0, 1.0))}


## Beside a jump, turning to follow the car over it. `along` is how far across the gap it stands.
func beside_jump(f, cam, who: Car, _t: float, dt: float, k: int, lat: float, up: float, along: float, fov: float) -> void:
	var j: Dictionary = f.m.track.jumps[k]
	var p: Vector2 = f.m.track.pos_at(j.lip + j.gap * along, lat)
	cam.position = Vector3(p.x, f.m.track.deck(j.lip) + up, p.y)
	cam.fov = fov
	_look(f, cam, f.where(who, 0.6), dt, 10.0)


## Behind a car, sliding from one side to the other.
func chase(f, cam, who: Car, t: float, dt: float, back: float, up: float, lat: float, lat_to: float, fov: float, gaze := 0.8) -> void:
	var yaw := _heading(f, who, dt, 3.0)
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(fw.z, 0, -fw.x)
	var floor_y: float = f.m.track.deck(who.s) if who.airborne else who.y
	f.mem["floor"] = lerpf(f.mem.get("floor", floor_y), floor_y, 1.0 - exp(-5.0 * dt))
	var at := Vector3(who.pos.x, f.mem.floor, who.pos.y)
	_stand(f, cam, at + Vector3.UP * up - fw * back + side * lerpf(lat, lat_to, clampf(t / float(f.shot.long), 0.0, 1.0)))
	cam.fov = fov
	cam.look_at(at + fw * back * 0.9 + Vector3.UP * gaze)


## Round a car while it flies: `from` and `to` in degrees, 0 behind it, 90 to its right, 180 in front.
func orbit(f, cam, who: Car, t: float, dt: float, from: float, to: float, far: float, up: float, up_to: float, fov: float) -> void:
	var yaw := _heading(f, who, dt, 2.0)
	var k := clampf(t / float(f.shot.long), 0.0, 1.0)
	var a := yaw + PI - deg_to_rad(lerpf(from, to, lerpf(k, smoothstep(0.0, 1.0, k), 0.7)))
	f.mem["floor"] = lerpf(f.mem.get("floor", who.y), who.y, 1.0 - exp(-9.0 * dt))
	var at := Vector3(who.pos.x, f.mem.floor, who.pos.y)
	_stand(f, cam, at + Vector3(sin(a), 0, cos(a)) * far + Vector3.UP * lerpf(up, up_to, k))
	cam.fov = fov
	cam.look_at(at + Vector3.UP * 0.7)


## In front of a car, looking back at it and those behind.
func ahead(f, cam, who: Car, _t: float, dt: float, on: float, up: float, lat: float, fov: float) -> void:
	var yaw := _heading(f, who, dt, 3.0)
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(fw.z, 0, -fw.x)
	_stand(f, cam, f.where(who, up) + fw * on + side * lat)
	cam.fov = fov
	cam.look_at(f.where(who, 0.7) - fw * 2.0)


## From one place to another while it looks from one thing to another: [lap distance, side, height] each.
func rail(f, cam, _who: Car, t: float, _dt: float, from: Array, to: Array, look: Array, look_to: Array, fov: float) -> void:
	var k := clampf(t / float(f.shot.long), 0.0, 1.0)
	k = lerpf(k, smoothstep(0.0, 1.0, k), 0.6)
	_stand(f, cam, f.spot(from[0], from[1], from[2]).lerp(f.spot(to[0], to[1], to[2]), k))
	cam.fov = fov
	cam.look_at(f.spot(look[0], look[1], look[2]).lerp(f.spot(look_to[0], look_to[1], look_to[2]), k))


func _heading(f, who: Car, dt: float, quick: float) -> float:
	var to: float = atan2(who.vel.x, who.vel.y) if who.speed() > 3.0 else who.h
	f.mem["yaw"] = lerp_angle(f.mem.get("yaw", to), to, 1.0 - exp(-quick * dt))
	return f.mem.yaw


func _look(f, cam, at: Vector3, dt: float, quick: float) -> void:
	f.mem["at"] = (f.mem.get("at", at) as Vector3).lerp(at, 1.0 - exp(-quick * dt))
	cam.look_at(f.mem.at)


func _stand(f, cam, at: Vector3) -> void:
	at.y = maxf(at.y, f.m.track.ground(Vector2(at.x, at.z)) + 0.7)
	cam.position = at
