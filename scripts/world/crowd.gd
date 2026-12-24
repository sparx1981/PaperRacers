class_name Crowd
extends RefCounted
## Everybody who comes to watch. One paper figure with hinges is drawn once per person; what each wears and holds is in their
## own few numbers, and all the moving is done by shaders/crowd.gdshader. A whole stand is a single drawing.

const CLOTH := [Color("#e85a48"), Color("#3f8fc4"), Color("#f2b63c"), Color("#5fae72"), Color("#9a62bc"), Color("#f4ecdc"), Color("#ef8fb0"), Color("#38a3a0"), Color("#46516b")]

const SMOKE := 1.25      # what somebody holds: a smoke canister, straight up (see smoke_fan.gd)

static var _figure: ArrayMesh
static var _finer: ArrayMesh
static var _mat: ShaderMaterial


## The one material for them all; a new one for each world, which lights it.
static func fresh() -> ShaderMaterial:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/crowd.gdshader")
	_mat.set_shader_parameter("cards", preload("res://assets/textures/crowd_cards.png"))
	return _mat


## Add somebody to a list. `home`: how many of them come in the team's colour.
static func add(list: Array, xf: Transform3D, rng: RandomNumberGenerator, team: Color, seated := true, home := 0.45, holds := 0.34) -> void:
	var ours := rng.randf() < home
	var shirt: Color = team if ours else CLOTH[rng.randi() % CLOTH.size()]
	shirt = shirt.lightened(rng.randf() * 0.12) if rng.randf() < 0.5 else shirt.darkened(rng.randf() * 0.12)
	var tall := rng.randf_range(0.92, 1.10)
	var print := float(rng.randi_range(1, 5)) if rng.randf() < 0.55 else 0.0
	var held := 0.0
	var luck := rng.randf()
	if luck < holds:
		held = 1.0 if luck < holds * 0.36 else 2.0 if luck < holds * 0.78 else 3.0
	list.append([xf.scaled_local(Vector3(rng.randf_range(0.94, 1.06), tall, 1.0)), PaperKit.lin(shirt), Color(rng.randf_range(0.002, 0.998), print, held, 1.0 if seated else 0.0)])


## The people of a list as one drawing.
static func gather(list: Array, fine := false) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = figure(fine)
	many.instance_count = list.size()
	var box := AABB((list[0][0] as Transform3D).origin, Vector3.ZERO)
	for k in list.size():
		many.set_instance_transform(k, list[k][0])
		many.set_instance_color(k, list[k][1])
		many.set_instance_custom_data(k, list[k][2])
		box = box.expand((list[k][0] as Transform3D).origin)
	many.custom_aabb = AABB(box.position - Vector3(1.4, 0.2, 1.4), box.size + Vector3(2.8, 4.0, 2.8))
	return many


static func node(many: MultiMesh) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = many
	n.material_override = _mat if _mat else fresh()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static var _groups := {}

## A knot of friends standing by the road, facing +z, with a picnic rug's worth of their things about them.
static func group(seed_v: int, card: Material) -> Node3D:
	var key := seed_v % 12
	if not _groups.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 4000 + key * 17
		var team: Color = CLOTH[key % CLOTH.size()]
		var list: Array = []
		var n := 4 + key % 4
		for k in n:
			var x := (k - (n - 1) * 0.5) * 0.66 + rng.randf_range(-0.1, 0.1)
			add(list, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(x, 0, rng.randf_range(-0.35, 0.35))), rng, team, false, 0.35, 0.5)
		var b := PaperKit.Builder.new(key)
		for k in n:      # a dark footprint, so they stand on the ground
			var o: Vector3 = (list[k][0] as Transform3D).origin
			b.box(o + Vector3(0, 0.03, 0.02), Vector3(0.44, 0.05, 0.34), Transform3D(), Color("#3c342c"))
		var x := n * 0.33 + 0.5
		if key % 3 == 0:        # a cool box
			b.box(Vector3(x, 0.24, 0.0), Vector3(0.62, 0.42, 0.42), Transform3D(), Color("#3f8fc4"))
			b.box(Vector3(x, 0.49, 0.0), Vector3(0.66, 0.10, 0.46), Transform3D(), Color("#f4ecdc"))
		elif key % 3 == 1:      # a folding chair
			b.box(Vector3(x, 0.42, 0.0), Vector3(0.52, 0.06, 0.46), Transform3D(), team)
			b.box(Vector3(x, 0.74, -0.24), Vector3(0.52, 0.44, 0.06), Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3.ZERO), team.lightened(0.1))
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(x + s * 0.23, 0.21, 0.0), Vector3(0.05, 0.42, 0.40), Transform3D(), Color("#5d6873"))
		else:                    # a windbreak behind them
			for k in 5:
				b.box(Vector3((k - 2) * 0.62, 0.55, -0.75), Vector3(0.60, 0.85, 0.05), Transform3D(), team if k % 2 == 0 else Color("#f4ecdc"))
			for k in 6:
				b.box(Vector3((k - 2.5) * 0.62, 0.58, -0.75), Vector3(0.07, 1.16, 0.09), Transform3D(), Color("#a87a4c"))
		_groups[key] = [gather(list, true), b.mesh()]
	var root := MeshInstance3D.new()
	root.mesh = _groups[key][1]
	root.material_override = card
	root.add_child(node(_groups[key][0]))
	return root


## The figure itself, about 80 triangles. Each part hangs from its own hinge at the origin. Those who stand beside the road,
## where you pass within a few metres, are the finer one: round in the body, with a chin, eyes, hands and shoes.
static func figure(fine := false) -> ArrayMesh:
	if fine and _finer or not fine and _figure:
		return _finer if fine else _figure
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if fine:
		_round_body(st)
	for s: float in [-1.0, 1.0] if not fine else []:
		_slab(st, 0, s, 0.19, 0.17, 0.0, -0.80, 0.22, 0.20, true)
		_slab(st, 3, s, 0.13, 0.11, 0.03, -0.58, 0.14, 0.12, true)
	if not fine:
		_slab(st, 1, 0.0, 0.40, 0.50, 0.0, 0.60, 0.24, 0.27, false)
	var sides := 6 if not fine else 0
	for k in sides:      # the head: x of UV2 says how much it faces front
		var a := TAU * (k + 0.5) / sides
		var c := TAU * (k + 1.5) / sides
		var q := [Vector3(sin(a) * 0.145, 0.0, cos(a) * 0.145), Vector3(sin(c) * 0.145, 0.0, cos(c) * 0.145), Vector3(sin(c) * 0.165, 0.27, cos(c) * 0.165), Vector3(sin(a) * 0.165, 0.27, cos(a) * 0.165)]
		var n := Vector3(sin((a + c) * 0.5), 0, cos((a + c) * 0.5))
		var front := cos((a + c) * 0.5)
		_quad(st, 2, 0.0, q, n, [Vector2(front, 0), Vector2(front, 0), Vector2(front, 1), Vector2(front, 1)])
		for v: Array in [[Vector3(0, 0.335, 0), 0], [q[2], 0], [q[3], 0]]:
			_vertex(st, 2, 0.0, v[0], (Vector3.UP + n * 0.35).normalized(), Vector2(-1.0, 1.0))
	_quad(st, 6, 0.0, [Vector3(-0.14, 0.20, 0.12), Vector3(0.14, 0.20, 0.12), Vector3(0.12, 0.185, 0.32), Vector3(-0.12, 0.185, 0.32)], Vector3.UP, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	for k in 4:          # a strip that is a flag, a scarf, a card or a phone
		var u0 := k / 4.0
		var u1 := (k + 1) / 4.0
		_quad(st, 4, 0.0, [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], Vector3.BACK, [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)])
	_quad(st, 5, 0.0, [Vector3(-0.022, -0.12, 0), Vector3(0.022, -0.12, 0), Vector3(0.022, 1.16, 0), Vector3(-0.022, 1.16, 0)], Vector3.BACK, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	for k in 3:          # paper to throw
		_quad(st, 5, 1.0 + k, [Vector3(-0.07, -0.05, 0), Vector3(0.07, -0.05, 0), Vector3(0.07, 0.05, 0), Vector3(-0.07, 0.05, 0)], Vector3.UP, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var made := st.commit()
	if fine:
		_finer = made
	else:
		_figure = made
	return made


## Rings with eight sides, one over the other: [height, half as wide, half as deep, how far forward, how far along the part].
static func _round(st: SurfaceTool, part: int, side: float, rings: Array, face := false) -> void:
	var at := func(r: Array, k: int) -> Vector3:
		var a := TAU * (k + 0.5) / 8.0
		return Vector3(sin(a) * r[1] * 1.06, r[0], cos(a) * r[2] * 1.06 + r[3])
	var uv := func(r: Array, k: int) -> Vector2:
		var a := TAU * (k + 0.5) / 8.0
		return Vector2(cos(a), r[4]) if face else Vector2(clampf(sin(a) * 0.54 + 0.5, 0.0, 1.0), r[4])
	for q in rings.size() - 1:
		for k in 8:
			var a := TAU * (k + 1.0) / 8.0
			var tilt: float = (rings[q][1] - rings[q + 1][1]) / maxf(absf(rings[q + 1][0] - rings[q][0]), 0.01) * signf(rings[q + 1][0] - rings[q][0])
			var n := Vector3(sin(a), clampf(tilt, -2.0, 2.0), cos(a)).normalized()
			_quad(st, part, side, [at.call(rings[q], k), at.call(rings[q], k + 1), at.call(rings[q + 1], k + 1), at.call(rings[q + 1], k)], n,
				[uv.call(rings[q], k), uv.call(rings[q], k + 1), uv.call(rings[q + 1], k + 1), uv.call(rings[q + 1], k)])


static func _round_body(st: SurfaceTool) -> void:
	for s: float in [-1.0, 1.0]:
		_round(st, 0, s, [[0.02, 0.095, 0.105, 0.0, 0.0], [-0.38, 0.080, 0.088, 0.0, 0.48], [-0.72, 0.066, 0.074, 0.0, 0.84]])
		_round(st, 0, s, [[-0.71, 0.062, 0.075, 0.0, 0.9], [-0.755, 0.075, 0.125, 0.035, 0.95], [-0.80, 0.078, 0.135, 0.04, 1.0], [-0.80, 0.0, 0.0, 0.04, 1.0]])
		_round(st, 3, s, [[0.05, 0.035, 0.04, 0.0, 0.0], [0.01, 0.068, 0.068, 0.0, 0.05], [-0.27, 0.055, 0.056, 0.0, 0.40], [-0.47, 0.046, 0.046, 0.0, 0.80]])
		_round(st, 3, s, [[-0.46, 0.036, 0.040, 0.0, 0.85], [-0.53, 0.042, 0.050, 0.0, 0.95], [-0.59, 0.024, 0.030, 0.0, 1.0], [-0.59, 0.0, 0.0, 0.0, 1.0]])
	_round(st, 1, 0.0, [[-0.05, 0.195, 0.125, 0.0, 0.0], [0.04, 0.190, 0.125, 0.0, 0.1], [0.20, 0.172, 0.112, 0.0, 0.36], [0.42, 0.212, 0.130, 0.0, 0.72], [0.54, 0.205, 0.115, 0.0, 0.92], [0.60, 0.085, 0.080, 0.0, 1.0], [0.63, 0.060, 0.060, 0.0, 1.0]])
	_round(st, 2, 0.0, [[0.0, 0.052, 0.055, 0.0, 0.0], [0.045, 0.075, 0.085, 0.012, 0.04], [0.11, 0.108, 0.115, 0.004, 0.25], [0.20, 0.116, 0.124, 0.0, 0.6], [0.27, 0.098, 0.108, -0.004, 0.92], [0.315, 0.045, 0.05, -0.008, 1.0], [0.322, 0.0, 0.0, -0.008, 1.0]], true)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.043
		_quad(st, 2, 2.0, [Vector3(x - 0.012, 0.150, 0.128), Vector3(x + 0.012, 0.150, 0.128), Vector3(x + 0.012, 0.178, 0.128), Vector3(x - 0.012, 0.178, 0.128)], Vector3.BACK, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	for q: Array in [[Vector3(-0.018, 0.105, 0.118), Vector3(0.018, 0.105, 0.118), Vector3(0.0, 0.150, 0.120)], [Vector3(-0.018, 0.105, 0.118), Vector3(0.0, 0.110, 0.158), Vector3(0.0, 0.150, 0.120)], [Vector3(0.0, 0.110, 0.158), Vector3(0.018, 0.105, 0.118), Vector3(0.0, 0.150, 0.120)]]:
		for v: Vector3 in q:
			_vertex(st, 2, 0.0, v, Vector3(signf(q[1].x + q[0].x) * 0.5, 0.2, 0.8).normalized(), Vector2(1, 0.1))


## A tapered box from y0 to y1 without the end nobody sees. UV2: across the front, and along from y0 to y1.
static func _slab(st: SurfaceTool, part: int, side: float, w0: float, w1: float, y0: float, y1: float, d0: float, d1: float, down: bool) -> void:
	var ring := func(w: float, d: float, y: float) -> Array: return [Vector3(-w, y, d) * Vector3(0.5, 1, 0.5), Vector3(w, y, d) * Vector3(0.5, 1, 0.5), Vector3(w, y, -d) * Vector3(0.5, 1, 0.5), Vector3(-w, y, -d) * Vector3(0.5, 1, 0.5)]
	var lo: Array = ring.call(w0, d0, y0)
	var hi: Array = ring.call(w1, d1, y1)
	var across := [[0.0, 1.0], [1.0, 1.0], [1.0, 0.0], [0.0, 0.0]]
	for k in 4:
		var e := (k + 1) % 4
		_quad(st, part, side, [lo[k], lo[e], hi[e], hi[k]], [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][k],
			[Vector2(across[k][0], 0), Vector2(across[k][1], 0), Vector2(across[k][1], 1), Vector2(across[k][0], 1)])
	if down:      # the hand or the shoe
		_quad(st, part, side, hi, Vector3.DOWN, [Vector2(0.5, 1), Vector2(0.5, 1), Vector2(0.5, 1), Vector2(0.5, 1)])
	else:         # the shoulders
		_quad(st, part, side, hi, Vector3.UP, [Vector2(0, 0.95), Vector2(1, 0.95), Vector2(1, 1), Vector2(0, 1)])


static func _quad(st: SurfaceTool, part: int, side: float, q: Array, n: Vector3, uv: Array) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		_vertex(st, part, side, q[k], n, uv[k])


static func _vertex(st: SurfaceTool, part: int, side: float, v: Vector3, n: Vector3, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_uv(Vector2(part, side))
	st.set_uv2(uv)
	st.add_vertex(v)
