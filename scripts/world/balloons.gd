class_name Balloons
extends Node3D
## Bunches of paper balloons tied to little weights beside the road. They sway in the wind, and now and then one gets
## away and climbs out of sight. All of it happens in the shader, so a whole level of them costs one drawing each.

const COLS := ["#d8402f", "#2f7fb0", "#efb230", "#38a08a", "#7a4fa8", "#f0e6d4", "#d86a9a", "#e8772e"]

var _ties: Array = []       # [where, length, turn, seconds between escapes, size, colour]
var _weights: Array = []
var _rng := RandomNumberGenerator.new()


## `n` balloons tied together at a point on the ground. One in the bunch gets away every so often.
func bunch(at: Vector3, n := 6, cols: Array = COLS) -> void:
	_weights.append(at)
	for k in n:
		var a := k * 2.4 + _rng.randf()
		var foot := at + Vector3(cos(a), 0, sin(a)) * 0.05 * k + Vector3(0, 0.3, 0)
		_ties.append([foot, 2.4 + 0.42 * k + _rng.randf() * 0.5, _rng.randf(), _rng.randf_range(22.0, 38.0) if k == n - 1 else 0.0, _rng.randf_range(1.5, 1.95), Color(cols[(k + _weights.size() * 3) % cols.size()])])


## A bunch every `gap` metres or so along the lap, on one side or the other, where there is room.
func along(track: Track, gap := 70.0, cols: Array = COLS, blocked := Callable()) -> void:
	_rng.seed = 77
	var s := 9.0
	while s < track.length - 6.0:
		var i := track.index_at(s)
		var first := _rng.randi() % 2
		for q in 2:
			var k := (first + q) % 2
			var off: float = Track.WIDTH * 0.5 + track.extra[k][i] + track.soft[k][i] + _rng.randf_range(2.0, 3.2)
			var p: Vector2 = track.pts[i] + track.nrm[i] * off * (1.0 if k == 0 else -1.0)
			if track.in_gap(s) or track.clearance(p) < Track.WIDTH * 0.5 + 1.6 or track.over_water(p) or blocked.is_valid() and blocked.call(p):
				continue
			var y := track.ground(p)
			if absf(y - track.elev[i]) > 1.6:
				continue
			bunch(Vector3(p.x, y, p.y), _rng.randi_range(6, 9), cols)
			break
		s += gap * _rng.randf_range(0.75, 1.3)


## Put them on the stage: call once, when all are tied.
func raise_all(materials: Array, card: Material) -> void:
	if _ties.is_empty():
		return
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/balloon.gdshader")
	materials.append(m)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _balloon()
	many.instance_count = _ties.size()
	var box := AABB(_ties[0][0], Vector3.ZERO)
	for k in _ties.size():
		var t: Array = _ties[k]
		many.set_instance_transform(k, Transform3D(Basis(), t[0]))
		many.set_instance_color(k, (t[5] as Color).srgb_to_linear())
		many.set_instance_custom_data(k, Color(t[1], t[2], t[3], t[4]))
		box = box.expand(t[0])
	many.custom_aabb = box.grow(36.0)
	_show(many, m)
	var feet := MultiMesh.new()
	feet.transform_format = MultiMesh.TRANSFORM_3D
	var b := PaperKit.Builder.new(3)
	b.box(Vector3(0, 0.16, 0), Vector3(0.44, 0.32, 0.44), Folds.I, Color("#c9402f"), Color("#e8dcc4"))
	b.box(Vector3(0, 0.17, 0), Vector3(0.46, 0.08, 0.46), Folds.I, Color("#e8dcc4"))
	feet.mesh = b.mesh()
	feet.instance_count = _weights.size()
	for k in _weights.size():
		feet.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3), _weights[k]))
	_show(feet, card)


func _show(what: MultiMesh, m: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = what
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The balloon hangs from its own knot at the end of the string: ten gores, folded alternately, and the string itself.
static func _balloon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.07, -0.05], [0.09, 0.04], [0.36, 0.28], [0.40, 0.52], [0.26, 0.78], [0.0, 0.87]]
	var sides := 8
	for r in rings.size() - 1:
		for k in sides:
			var q: Array = []
			for e: Array in [[r, k], [r, k + 1], [r + 1, k + 1], [r + 1, k]]:
				var a := TAU * float(e[1]) / sides
				var wide: float = rings[e[0]][0] * (1.0 if int(e[1]) % 2 == 0 else 0.93)
				q.append(Vector3(cos(a) * wide, rings[e[0]][1], sin(a) * wide))
			var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0] if (q[1] - q[0]).length() > 0.001 else q[3] - q[0]).normalized()
			var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25 - Vector3(0, 0.42, 0)
			n = -n if n.dot(mid) < 0.0 else n
			var tone := Color.WHITE.darkened(0.10 if k % 2 == 0 else 0.0)
			for v: Vector3 in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				st.set_normal((n + mid.normalized() * 0.5).normalized())
				st.set_color(tone)
				st.set_uv(Vector2(1, 1))
				st.add_vertex(v)
	for k in 6:      # the string
		var t0 := k / 6.0
		var t1 := (k + 1) / 6.0
		for v: Array in [[-1, t0], [1, t0], [1, t1], [-1, t0], [1, t1], [-1, t1]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(Vector3(0.018 * v[0], 0, 0))
	return st.commit()
