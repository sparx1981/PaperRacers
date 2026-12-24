class_name Drove
extends Node3D
## A herd that runs beside the road with the player: it stands about until the car comes, sets off, keeps level for as long as
## its ground lasts, then slows to a walk and grazes. Once nobody is looking it is back where it began.

var _track: Track
var _from := 0.0
var _long := 0.0
var _side := 1.0
var _rim := PackedFloat32Array()      # how far out they run, every four metres
var _wide := 8.0
var _beasts: Array = []      # {node, k, lead, lat, own, size, beat, yaw}
var _kinds: Array = []
var _d := 0.0
var _v := 0.0
var _going := false
var _done := false
var _still := false
var _clock := 0.0
var _puffs: CPUParticles3D


## `ends`: from and to in tracks.gd's own [x, z]. `side`: 1 for the left of the lap as it is drawn. `herd`: [[kind, how many, coat], ...].
## `gap`: metres from one to the next, `wide`: how broad a band they run in, `off`: metres beyond what a car can reach.
func gather(place: Place, ends: Array, side: float, herd: Array, how := {}) -> void:
	_track = place._track
	var run := _track._stretch(ends)
	_side = side * _track.hand
	_wide = how.get("wide", 8.0)
	_from = run.x
	_long = run.y - run.x
	var hand := 0 if _side > 0.0 else 1
	var reach := PackedFloat32Array()
	for k in int(_long / 4.0) + 12:
		var i := _track.index_at(run.x - 16.0 + k * 4.0)
		reach.append(_track.extra[hand][i] + _track.soft[hand][i])
	for k in reach.size():      # clear of anything a car can reach nearby, and changing gently
		var sum := 0.0
		for q in range(-4, 5):
			var most := 0.0
			for r in range(-4, 5):
				most = maxf(most, reach[clampi(k + q + r, 0, reach.size() - 1)])
			sum += most / 9.0
		_rim.append(sum + Track.WIDTH * 0.5 + float(how.get("off", 3.0)))
	var s := run.x - 12.0
	while s < run.y + 12.0:
		place.keep(_spot(s, _wide * 0.5), _wide * 0.5 + 1.5)
		s += 6.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run.x) + 5
	var gap: float = how.get("gap", 3.2)
	var total := 0
	for h: Array in herd:
		var skin := Herd.skin(h[0], place._world.materials)
		var node := Herd.still(h[0], h[1], h[2] if h.size() > 2 else "", skin)
		node.custom_aabb = AABB(Vector3(-600, -40, -600), Vector3(1500, 120, 1500))
		add_child(node)
		_kinds.append(h[0])
		for k in int(h[1]):
			var size: float = Herd.big(h[0]) * (rng.randf_range(0.92, 1.08) if k % 5 < 4 else 0.7)
			var c := Herd.tint(h[2] if h.size() > 2 else "")
			var tone := rng.randf_range(0.9, 1.07)
			node.multimesh.set_instance_color(k, Color(c.r * tone, c.g * tone, c.b * tone, c.a))
			_beasts.append({"node": node, "k": k, "kind": h[0], "lead": total * gap + rng.randf_range(-0.8, 0.8), "lat": _wide * fposmod(total * 0.618 + 0.2, 1.0), "own": rng.randf(), "size": size, "beat": rng.randf() * TAU, "yaw": rng.randf() * TAU, "eat": 0.0})
			total += 1
	_long -= total * gap
	_puffs = place._world.puffs(26, 3.0, 1.5)
	_puffs.color = Color(place._track.look.get("dust", Color("#e0c79c")), 0.8)
	_puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_puffs.emission_box_extents = Vector3(_wide * 0.4, 0.2, total * gap * 0.4)
	_puffs.direction = Vector3.UP
	_puffs.spread = 50.0
	_puffs.initial_velocity_min = 0.6
	_puffs.initial_velocity_max = 2.4
	_puffs.emitting = false


## `lat` is counted from the inner edge of their ground.
func _spot(s: float, lat: float) -> Vector2:
	var k := clampf((s - _from + 16.0) / 4.0, 0.0, _rim.size() - 1.001)
	var i := int(k)
	var n := _track.pts.size()
	var at := fposmod(s, _track.length) / _track.length * n
	var q := int(at) % n
	var far := (lerpf(_rim[i], _rim[i + 1], k - i) + lat) * _side
	return (_track.pts[q] + _track.nrm[q] * far).lerp(_track.pts[(q + 1) % n] + _track.nrm[(q + 1) % n] * far, at - floorf(at))


func update(delta: float, car: Car, quiet: bool) -> void:
	_clock += delta
	var middle: float = _from + _d + float(_beasts[-1].lead) * 0.5
	var ahead := wrapf(middle - car.s, -_track.length * 0.5, _track.length * 0.5)
	if absf(ahead) > 135.0:
		_puffs.emitting = false
		if _done or _d > 0.0:
			_done = false
			_going = false
			_d = 0.0
			_v = 0.0
			_still = false
		if _still:
			return
	elif not _going and not _done and ahead < 34.0 and ahead > -20.0 and car.speed() > 5.0:
		_going = true
	if _going:
		var left := _long - _d
		var want := clampf(car.speed() + (3.0 - ahead) * 0.7, 7.0, 40.0)
		want = minf(want, sqrt(maxf(left, 0.0) * 2.0 * 7.0) + 0.3)
		_v = move_toward(_v, want, delta * (20.0 if want > _v else 40.0))
		_d = minf(_d + _v * delta, _long)
		if left < 0.4:
			_going = false
			_done = true
	else:
		_v = move_toward(_v, 0.0, delta * 9.0)
	_puffs.emitting = _v > 6.0 and not quiet
	if _v > 0.0:
		var p := _spot(middle, _wide * 0.5)
		var i := _track.index_at(middle)
		_puffs.position = Vector3(p.x, _track.ground(p) + 0.4, p.y)
		_puffs.rotation.y = atan2(_track.tang[i].x, _track.tang[i].y)
	for b: Dictionary in _beasts:
		var bob := sin(_clock * 0.7 + b.own * 20.0)
		var s: float = _from + _d + b.lead + bob * minf(_v * 0.09, 1.6)
		var lat: float = b.lat + sin(_clock * 0.45 + b.own * 9.0) * minf(_v * 0.05, 0.8)
		var p := _spot(s, lat)
		var i := _track.index_at(s)
		var way := _track.tang[i]
		var run := clampf(_v / 6.0, 0.0, 1.0)
		if _v > 0.5:
			b.yaw = rotate_toward(b.yaw, atan2(way.x, way.y), delta * 7.0)
			b.eat = move_toward(b.eat, 0.0, delta * 4.0)
		else:
			b.eat = move_toward(b.eat, 1.0 if sin(_clock * 0.5 + b.own * 20.0) > -0.3 and absf(ahead) > 45.0 else 0.0, delta)
		var pace := 0.0 if _v < 0.5 else 2.0 if _v > 4.0 else 1.0
		b.beat = fposmod(b.beat + delta * _v * Herd.stride(b.kind, b.size, pace > 1.5) * 0.72, TAU)
		var y := _track.ground(p)
		var nose := Vector2(sin(b.yaw), cos(b.yaw))
		var lean := clampf(atan2(_track.ground(p + nose) - _track.ground(p - nose), 2.0), -0.5, 0.5)
		var hop: float = absf(sin(float(b.beat) * 0.5)) * 0.3 * run
		var turn := Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, -lean + sin(float(b.beat)) * 0.05 * run)
		Herd.pose(b.node, b.k, Transform3D(turn.scaled(Vector3.ONE * float(b.size)), Vector3(p.x, y + hop, p.y)), b.beat, pace, b.eat)
	_still = true


## Where the thick of it is, and how loud its feet are (0 to 1).
func heart() -> Vector2:
	return _spot(_from + _d + float(_beasts[-1].lead) * 0.5, _wide * 0.5)


func thunder() -> float:
	return clampf(_v / 16.0, 0.0, 1.0)
