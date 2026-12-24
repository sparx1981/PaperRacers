class_name Rig
extends Node3D
## A model with moving parts. Each part is a node hung on its own hinge; what it does is one line: turn, follow a list of
## poses round and round, stretch a ram between two joints, look at the player, or drive a loop on its wheels.
## Nothing moves while it is folded away or far from the player.

static var star := Vector2.ZERO          # where the player is, for those who look

const REACH := 115.0

var clock := 0.0
var card: Material
var _spins: Array = []       # [node, axis, radians a second]
var _anims: Array = []       # [node, what, [[time, value], ...], period, shift]
var _rams: Array = []        # [from node, point, to node, point, barrel, rod]
var _heads: Array = []       # [node, limit]
var _drive: Array = []       # [[node, how far behind, [axles], wheel radius], ...]
var _curve: Curve2D
var _speed := 0.0
var _ground: Callable
var _long := 0.0
var _set := false             # put in its first pose, wherever the player is


func _init(mat: Material, start := 0.0) -> void:
	card = mat
	clock = start


## Hang a mesh (or an empty joint) at a point of another part.
func part(mesh: Mesh, at := Vector3.ZERO, on: Node3D = null, shadow := true) -> Node3D:
	var n: Node3D
	if mesh:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = Boards.skin(mesh, card)
		if not shadow:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n = m
	else:
		n = Node3D.new()
	n.position = at
	(on if on else self).add_child(n)
	return n


func spin(node: Node3D, axis: Vector3, speed: float) -> void:
	_spins.append([node, axis, speed])


## what: rx ry rz x y z sy, or show. Between two keys it eases from one value to the next.
func anim(node: Node3D, what: String, keys: Array, period: float, shift := 0.0) -> void:
	_anims.append([node, what, keys, period, shift])


## A hydraulic ram: a fat barrel fixed to one part and a bright rod to another, always pointing at each other.
func ram(on: Node3D, a: Vector3, to: Node3D, c: Vector3, thick: float, paint: Color, barrel := 0.55) -> void:
	var b := PaperKit.Builder.new(3)
	b.wear = 0.5
	Folds.bar(b, Vector3.ZERO, Vector3(0, 0, 1), thick, thick, [paint, paint.lightened(0.08)], 6)
	var r := PaperKit.Builder.new(4)
	Folds.bar(r, Vector3.ZERO, Vector3(0, 0, -1), thick * 0.55, thick * 0.55, [Color("#d5dade"), Color("#f2f4f5")], 6)
	var one := part(b.mesh(), a, on, false)
	var two := part(r.mesh(), c, to, false)
	_rams.append([one, two, barrel])


## Turn to face the player's car, no further than `limit` either way.
func watch(node: Node3D, limit := PI) -> void:
	_heads.append([node, limit])


## Go round a closed loop. `train`: [[node, metres behind the first, [axles], wheel radius], ...].
func drive(train: Array, loop: PackedVector2Array, speed: float, ground: Callable) -> void:
	_curve = Curve2D.new()
	_curve.bake_interval = 0.5
	var n := loop.size()
	for k in n + 1:
		var p := loop[k % n]
		var way := (loop[(k + 1) % n] - loop[(k - 1 + n) % n]) / 6.0
		_curve.add_point(p, -way, way)
	_long = _curve.get_baked_length()
	_drive = train
	_speed = speed
	_ground = ground


func _value(keys: Array, t: float) -> float:
	for k in keys.size() - 1:
		if t < keys[k + 1][0]:
			return lerpf(keys[k][1], keys[k + 1][1], smoothstep(keys[k][0], keys[k + 1][0], t))
	return keys[-1][1]


func _process(delta: float) -> void:
	clock += delta
	if not is_visible_in_tree():
		return
	if _drive.is_empty():
		if _set and Vector2(global_position.x, global_position.z).distance_to(star) > REACH:
			return
	else:
		var head := _curve.sample_baked(fposmod(clock * _speed, _long))
		if _set and head.distance_to(star) > REACH:
			return
		_go(delta)
	_set = true
	for s: Array in _spins:
		(s[0] as Node3D).rotate_object_local(s[1], s[2] * delta)
	for m: Array in _anims:
		var v := _value(m[2], fposmod(clock + m[4], m[3]))
		var node: Node3D = m[0]
		match m[1]:
			"rx": node.rotation.x = v
			"ry": node.rotation.y = v
			"rz": node.rotation.z = v
			"x": node.position.x = v
			"y": node.position.y = v
			"z": node.position.z = v
			"sy": node.scale.y = maxf(v, 0.01)
			"show": node.visible = v > 0.5
	for h: Array in _heads:
		var node: Node3D = h[0]
		var up: Node3D = node.get_parent()
		var to := up.global_transform.affine_inverse() * Vector3(star.x, up.global_position.y, star.y)
		node.rotation.y = lerp_angle(node.rotation.y, clampf(atan2(to.x, to.z), -h[1], h[1]), 1.0 - exp(-4.0 * delta))
	for r: Array in _rams:
		var one: Node3D = r[0]
		var two: Node3D = r[1]
		var a := one.global_position
		var c := two.global_position
		var way := c - a
		var far := way.length()
		if far < 0.05:
			continue
		var up := Vector3.UP if absf(way.y) < far * 0.95 else global_basis.x
		var b := Basis.looking_at(-way / far, up)
		var size := global_basis.get_scale().x
		one.global_basis = b * Basis.from_scale(Vector3(size, size, far * r[2]))
		two.global_basis = b * Basis.from_scale(Vector3(size, size, far * 0.75))


func _go(delta: float) -> void:
	for t: Array in _drive:
		var s := fposmod(clock * _speed - float(t[1]), _long)
		var p := _curve.sample_baked(s)
		var q := _curve.sample_baked(fposmod(s + 1.6 * signf(_speed), _long))
		var node: Node3D = t[0]
		var g: float = _ground.call(p)
		var h: float = _ground.call(q)
		var y := lerpf(node.position.y, g, 1.0 - exp(-7.0 * delta)) if absf(node.position.y - g) < 3.0 else g
		node.position = Vector3(p.x, y, p.y)
		node.rotation = Vector3(lerp_angle(node.rotation.x, -atan2(h - g, maxf(p.distance_to(q), 0.1)), 1.0 - exp(-6.0 * delta)), atan2(q.x - p.x, q.y - p.y), 0)
		for axle: Node3D in t[2]:
			axle.rotate_object_local(Vector3.RIGHT, _speed * delta / float(t[3]) * (float(axle.get_meta("gear")) if axle.has_meta("gear") else 1.0))
