class_name LeafHeaps
extends Node3D
## Heaps of fallen leaves lying about the road. A car going through one sends it flying: the leaves tumble, flutter
## down and stay where they land, to be stirred again by whoever comes next.

const TINTS := ["#d9822b", "#c4502a", "#e3a93a", "#b5392c", "#cf6a26", "#e8c04d", "#9c4a28", "#d99a35"]
const FALL := 2.6            # as fast as a leaf ever comes down
const MOST := 420            # in the air at once

var _track: Track
var _leaves: MultiMesh
var _heaps: Array = []       # {at, reach, from, to, hint}
var _home: Array[Transform3D] = []
var _pose: Array[Transform3D] = []
var _speed := PackedVector3Array()
var _spin := PackedVector3Array()
var _owner := PackedInt32Array()
var _aloft := PackedByteArray()
var _air: Array[int] = []
var _stirred := {}           # car: when it last made a noise
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func build(track: Track, mat: Material, spots: Array) -> void:
	_track = track
	_rng.seed = 21
	for spot: Array in spots:
		_heap(float(spot[0]), float(spot[1]), float(spot[2]) * 1.2)
	_leaves = MultiMesh.new()
	_leaves.transform_format = MultiMesh.TRANSFORM_3D
	_leaves.use_colors = true
	_leaves.mesh = _leaf()
	_leaves.instance_count = _home.size()
	for i in _home.size():
		_leaves.set_instance_color(i, PaperKit.lin(Color(TINTS[_rng.randi() % TINTS.size()]).darkened(_rng.randf() * 0.14)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _leaves
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(track.bounds.position.x - 20, -5, track.bounds.position.y - 20), Vector3(track.bounds.size.x + 40, 40, track.bounds.size.y + 40))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_speed.resize(_home.size())
	_spin.resize(_home.size())
	_aloft.resize(_home.size())
	reset()


## A mound with its leaves lying every way, thinning out at the skirts.
func _heap(s: float, lat: float, wide: float) -> void:
	var at := _track.pos_at(s, lat)
	var base := _track.height(s) + 0.05
	var count := int(34.0 * wide * wide)
	_heaps.append({"at": at, "reach": wide + 0.8, "wide": wide, "from": _home.size(), "to": _home.size() + count, "s": s})
	for k in count:
		var out := pow(_rng.randf(), 0.62) * wide * (1.0 if k % 5 else 1.35)
		var a := _rng.randf() * TAU
		var p := at + Vector2(cos(a) * 1.15, sin(a) * 0.9) * out
		var high := maxf(1.0 - pow(out / wide, 2.0), 0.0) * wide * 0.36
		var steep := (0.75 if out < wide else 0.15)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-steep, steep), _rng.randf() * TAU, _rng.randf_range(-steep, steep)))
		_home.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.85, 1.45)), Vector3(p.x, base + high * _rng.randf_range(0.72, 1.0), p.y)))
		_owner.append(_heaps.size() - 1)


## A pointed leaf folded down its middle, with a stalk.
func _leaf() -> Mesh:
	var b := PaperKit.Builder.new(3)
	var rim := [Vector3(0, 0, -0.34), Vector3(0.13, 0.05, -0.17), Vector3(0.20, 0.075, 0.02), Vector3(0.12, 0.05, 0.18), Vector3(0, 0, 0.26)]
	for side: float in [1.0, -1.0]:
		var ink := PaperKit.lin(Color("#ffffff") if side > 0.0 else Color("#d2c4b4"))
		for k in 3:
			var p: Vector3 = rim[k + 1] * Vector3(side, 1, 1)
			var q: Vector3 = rim[k + 2] * Vector3(side, 1, 1)
			b.tri3(rim[0], p, q, Vector3(-side * 0.35, 0.93, 0).normalized(), ink, ink, ink)
	var stalk := PaperKit.lin(Color("#8a5a3a"))
	b.tri3(Vector3(-0.02, 0.01, 0.24), Vector3(0.02, 0.01, 0.24), Vector3(0.03, 0.01, 0.42), Vector3.UP, stalk, stalk, stalk)
	return b.mesh()


func reset() -> void:
	_air.clear()
	_stirred.clear()
	_pose = _home.duplicate()
	for i in _home.size():
		_aloft[i] = 0
		_leaves.set_instance_transform(i, _home[i])
	for h: Dictionary in _heaps:
		h.reach = h.wide * 1.35 + 0.8


func update(delta: float, entries: Array, player: Car, sfx: Sfx, quiet: bool) -> void:
	if not visible or delta <= 0.0:
		return
	_t += delta
	for e: Dictionary in entries:
		var c: Car = e.car
		if c.airborne or c.speed() < 2.5:
			continue
		for h: Dictionary in _heaps:
			if c.pos.distance_squared_to(h.at) < pow(h.reach + 2.6, 2.0):
				_through(c, h, c == player and not quiet, sfx)
	var left: Array[int] = []
	for i in _air:
		if _drift(i, delta):
			left.append(i)
	_air = left


func _through(c: Car, h: Dictionary, heard: bool, sfx: Sfx) -> void:
	var fore := Vector2(sin(c.heading), cos(c.heading)) if c.vel.length() < 0.5 else c.vel.normalized()
	var side := fore.orthogonal()
	var fast := c.speed()
	var hit := 0
	for i in range(h.from, h.to):
		if _aloft[i] or _air.size() + hit >= MOST:
			continue
		var at := _pose[i].origin
		var rel := Vector2(at.x, at.z) - c.pos
		var along := rel.dot(fore)
		var across := rel.dot(side)
		var under := absf(along) < 2.3 and absf(across) < 1.15
		if not under and not (along < 0.0 and along > -4.5 and absf(across) < 1.9 and _rng.randf() < 0.05):   # the rest are drawn along behind
			continue
		hit += 1
		var push := fore * fast * _rng.randf_range(0.15, 0.72) + side * (signf(across) * _rng.randf_range(0.5, 4.0) + across) * clampf(fast * 0.07, 0.3, 1.5)
		if not under:
			push *= 0.45
		_speed[i] = Vector3(push.x, _rng.randf_range(1.6, 3.4) + fast * _rng.randf_range(0.04, 0.24), push.y)
		_spin[i] = Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6), _rng.randf_range(-9, 9))
		_aloft[i] = 1
		_air.append(i)
	if hit > 5 and heard and sfx and _t - float(_stirred.get(c, -9.0)) > 0.45:
		_stirred[c] = _t
		sfx.play("rustle", clampf(-13.0 + hit * 0.16, -12.0, -1.0), _rng.randf_range(0.85, 1.2))


## One leaf on its way down. False once it has settled.
func _drift(i: int, delta: float) -> bool:
	var v := _speed[i]
	var drag := exp(-2.1 * delta)
	v.x *= drag
	v.z *= drag
	v.y = maxf(v.y - 9.5 * delta, -FALL)
	v.x += sin(_t * 5.0 + i) * 3.2 * delta
	v.z += cos(_t * 4.3 + i * 1.7) * 3.2 * delta
	var pose := _pose[i]
	pose.origin += v * delta
	var r := _spin[i] * delta
	pose.basis = Basis.from_euler(r) * pose.basis
	var on := v.y < 0.0
	if on:
		var h: Dictionary = _heaps[_owner[i]]
		var p := Vector2(pose.origin.x, pose.origin.z)
		var near := _track.project(p, _track.index_at(h.s))
		var lat: float = near[2]
		var floor_y: float = _track.height(near[1]) if absf(lat) < Track.WIDTH * 0.5 else maxf(_track.ground(p), -0.1)
		if pose.origin.y <= floor_y + 0.07:
			pose.origin.y = floor_y + 0.05 + fmod(i * 0.013, 0.05)
			pose.basis = Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * _home[i].basis.x.length())
			h.reach = maxf(h.reach, minf(p.distance_to(h.at), h.wide + 14.0))
			_aloft[i] = 0
			_pose[i] = pose
			_leaves.set_instance_transform(i, pose)
			return false
	_speed[i] = v
	_pose[i] = pose
	_leaves.set_instance_transform(i, pose)
	return true
