class_name Mountain
extends Node3D
## What makes the snowy pass a mountain: folded hills, the frozen gorge, ice on the road, a tunnel whose
## roof folds open round the player's car, and a ski lift up from the village.

const LID := 5.0           # metres of tunnel under each folding roof panel
const ROOF := 5.4
const LIFT_FROM := Vector2(50, -15)
const LIFT_TO := Vector2(36, 131)
const CHAIRS := 18

var _track: Track
var _world: World
var _ice: ShaderMaterial
var chased := false         # the camera is a low one, which the arches would come between
var _gates: Array = []     # the halves of the arches: {node, s, open, axis, turn}
var _lids: Array = []      # {node, s, open}
var _cable: Array = []     # points along the lift, at cable height
var _cable_len := 0.0
var _chairs: MultiMesh
var _run := 0.0


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_ice = ShaderMaterial.new()
	_ice.shader = preload("res://shaders/ice.gdshader")
	_ice.set_shader_parameter("decal_tex", load("res://assets/textures/fx_roaddecals.png"))
	_ice.set_shader_parameter("grain_tex", load("res://assets/textures/surf_road.png"))
	_land()
	_patches()
	_river()
	_tunnel()
	_lift()


func _mesh(b: PaperKit.Builder, mat: Material, shadows := true, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Alpha is how bright a fold's snow is.
func _land() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rock := [Color("#6d6f7a"), Color("#7d7c84"), Color("#5d6270")]
	_track.terrain.build_mesh(self, _world.snowfield, func(_at: Vector3, n: Vector3) -> Color:
		var lit := clampf(n.dot(Vector3(-0.44, 0.77, -0.46)) + 0.18, 0.0, 1.0)   # folds facing away from the sun are deeper blue
		return PaperKit.lin(rock[rng.randi() % 3], lerpf(0.72, 1.0, lit) * rng.randf_range(0.94, 1.0)))


func _patches() -> void:
	var b := PaperKit.Builder.new(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k: Dictionary in _track.ice:
		var rim := Color(0, 0, 0)
		var core := Color(1, 0, 0)
		var steps := int(k.len * 2.0)
		var prev: Array = []
		for n in steps + 1:
			var u := -1.0 + 2.0 * n / steps
			var at_s: float = k.s + u * k.len
			var half: float = k.wid * sqrt(maxf(1.0 - u * u, 0.0)) * rng.randf_range(0.86, 1.08)
			var row: Array = []
			for w: float in [-1.0, -0.72, 0.72, 1.0]:
				var p := _track.pos_at(at_s, clampf(k.lat + w * half, -Track.WIDTH * 0.5 + 0.95, Track.WIDTH * 0.5 - 0.95))
				row.append(Vector3(p.x, _track.deck(at_s) + 0.05, p.y))
			if n > 0:
				for w in 3:
					var a := core if w == 1 or (w == 0) else rim
					var z := core if w == 1 or (w == 2) else rim
					# Inner edges are full ice; the outermost run out to white.
					var la := rim if w == 0 else core
					var lz := rim if w == 2 else core
					b.quad4(prev[w], row[w], row[w + 1], prev[w + 1], Vector3.UP, la, la, lz, lz)
			prev = row
	_mesh(b, _ice, false)


## The frozen river along the floor of the gorge, and the icicles of the fall at its closed end.
func _river() -> void:
	for j: Dictionary in _track.jumps:
		if not j.get("gorge", false):
			continue
		var a := _track.pos_at(j.lip)
		var c := _track.pos_at(j.lip + j.gap)
		var x0 := minf(a.x, c.x) - 4.0
		var x1 := maxf(a.x, c.x) + 4.0
		var z0 := a.y - 18.0
		var z1 := _track.terrain.area.end.y
		var y: float = j.floor + 0.02
		var b := PaperKit.Builder.new(4)
		b.quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, Color(1, 0, 0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		var mid := (x0 + x1) * 0.5
		var top := _track.ground(Vector2(mid, z0 - 4.0))
		for k in 13:
			var x := mid - 6.0 + k + rng.randf_range(-0.3, 0.3)
			var w := rng.randf_range(0.5, 0.95)
			var foot := rng.randf_range(y, y + (top - y) * 0.35)
			var z := z0 + 1.6 + rng.randf_range(-0.3, 0.5)
			b.quad(Vector3(x - w, top + 0.2, z - 2.8), Vector3(x + w, top + 0.2, z - 2.8), Vector3(x + w * 0.35, foot, z), Vector3(x - w * 0.35, foot, z),
				Vector3(rng.randf_range(-0.3, 0.3), 0.35, 1.0).normalized(), Color(rng.randf_range(0.4, 1.0), 0, 0))
		_mesh(b, _ice, false)


# --- the tunnel ----------------------------------------------------------------------------------

func _edge(s: float, lat: float, y: float) -> Vector3:
	var p := _track.pos_at(s, lat)
	return Vector3(p.x, _track.deck(s) + y, p.y)


func _tunnel() -> void:
	if _track.tunnel.x < 0.0:
		return
	var from := _track.tunnel.x
	var to := _track.tunnel.y
	var count := int(round((to - from) / LID))
	var each := (to - from) / count
	var i := _track.index_at((from + to) * 0.5)
	var half := Track.WIDTH * 0.5 + 0.5
	var walls := PaperKit.Builder.new(61)
	var grey := PaperKit.lin(Color("#6c6f7b"))
	var pale := PaperKit.lin(Color("#8b8f9b"))
	for k in count:
		var s0 := from + k * each
		var s1 := s0 + each
		for side: float in [-1.0, 1.0]:
			var into := Vector3(_track.nrm[i].x, 0, _track.nrm[i].y) * -side
			# A creased rock wall, leaning out a little toward the top.
			var foot0 := _edge(s0, side * half, 0.0)
			var foot1 := _edge(s1, side * half, 0.0)
			var knee0 := _edge(s0, side * (half + (0.2 if k % 2 == 0 else 0.75)), 2.4)
			var knee1 := _edge(s1, side * (half + (0.75 if k % 2 == 0 else 0.2)), 2.4)
			var top0 := _edge(s0, side * (half + 0.5), ROOF)
			var top1 := _edge(s1, side * (half + 0.5), ROOF)
			walls.quad(foot0, foot1, knee1, knee0, into, grey)
			walls.quad(knee0, knee1, top1, top0, (into - Vector3.UP * 0.2).normalized(), pale)
			# The hillside either hand, from the top of the wall out into the land.
			for step: Array in [[0.5, ROOF, 3.2, ROOF + 1.0], [3.2, ROOF + 1.0, 8.5, 1.5]]:
				var a := _edge(s0, side * (half + step[0]), step[1])
				var c := _edge(s1, side * (half + step[0]), step[1])
				var d := _edge(s1, side * (half + step[2]), step[3])
				var e := _edge(s0, side * (half + step[2]), step[3])
				var n := (c - a).cross(e - a).normalized()
				walls.quad(a, c, d, e, n if n.y > 0.0 else -n, pale)
		_lids.append({"node": _lid(s0, each, half + 0.5, k), "s": (s0 + s1) * 0.5, "open": 0.0})
	for mouth: float in [from, to]:
		_portal(mouth, -1.0 if mouth == from else 1.0, half)
	_mesh(walls, _world.snowfield)


## A panel of roof hinged along the uphill side: two folds of rock with snow on top.
func _lid(s: float, long: float, half: float, k: int) -> Node3D:
	var i := _track.index_at(s + long * 0.5)
	var hinge := Node3D.new()
	add_child(hinge)
	hinge.position = _edge(s + long * 0.5, half, ROOF)
	hinge.rotation.y = atan2(_track.tang[i].x, _track.tang[i].y)   # +z along the road, so -x is across it
	var b := PaperKit.Builder.new(70 + k)
	var w := half * 2.0
	var hump := 1.5 + 0.5 * (k % 2)
	var zs := [-long * 0.5 - 0.03, long * 0.5 + 0.03]
	var pts := [Vector2(0, 0), Vector2(-w * 0.32, hump), Vector2(-w * 0.66, hump * 0.85), Vector2(-w, 0)]
	for f in 3:
		var p: Vector2 = pts[f]
		var q: Vector2 = pts[f + 1]
		var n := Vector3(q.y - p.y, p.x - q.x, 0).normalized()
		if n.y < 0.0:
			n = -n
		var thick := n * 0.35
		var a := Vector3(p.x, p.y, zs[0])
		var c := Vector3(q.x, q.y, zs[0])
		var d := Vector3(q.x, q.y, zs[1])
		var e := Vector3(p.x, p.y, zs[1])
		b.quad(a + thick, c + thick, d + thick, e + thick, n, PaperKit.lin(Color("#9aa0ac"), 0.97 if f % 2 == 0 else 1.0))
		b.quad(a, c, d, e, -n, PaperKit.lin(Color("#5b5e6a")))
		b.quad(a, c, c + thick, a + thick, Vector3(0, 0, -1), PaperKit.lin(Color("#c9b79a")))
		b.quad(e, d, d + thick, e + thick, Vector3(0, 0, 1), PaperKit.lin(Color("#c9b79a")))
	var m := _mesh(b, _world.snowfield, true, hinge)
	# _edge puts +lat on the left of the road; the model's +x is also its left, so the panel spans to -x.
	m.position = Vector3.ZERO
	return hinge


## The stone arch over a mouth of the tunnel, in two halves that can swing apart.
func _portal(s: float, way: float, half: float) -> void:
	var i := _track.index_at(s)
	var road := Vector3(_track.tang[i].x, 0, _track.tang[i].y)
	var left := Vector3(_track.nrm[i].x, 0, _track.nrm[i].y)
	var face := road * way
	var arch: Array = []
	for k in 9:
		var a := PI * k / 8.0
		arch.append([Vector2(cos(a) * (half - 0.1), 1.8 + sin(a) * (ROOF - 1.9)), Vector2(cos(a) * (half + 3.4), 1.8 + sin(a) * (ROOF + 1.4))])
	arch.push_front([Vector2(half - 0.1, 0.0), Vector2(half + 3.4, 0.0)])
	arch.append([Vector2(-half + 0.1, 0.0), Vector2(-half - 3.4, 0.0)])
	for side: float in [1.0, -1.0]:
		var b := PaperKit.Builder.new(61)
		b.skin = PaperKit.BLOCKS
		var gate := Node3D.new()
		gate.position = _edge(s, side * (half + 3.4), 0.0)
		add_child(gate)
		var at := func(v: Vector2, out: float) -> Vector3: return _edge(s, v.x, v.y) + face * out - gate.position
		for k in range(0, 5) if side > 0.0 else range(5, 10):
			var stone := PaperKit.lin([Color("#a39a8c"), Color("#8f887b"), Color("#b3aa9b")][k % 3])
			var q: Array = [arch[k][0], arch[k][1], arch[k + 1][1], arch[k + 1][0]]
			b.quad(at.call(q[0], 0.7), at.call(q[1], 0.7), at.call(q[2], 0.7), at.call(q[3], 0.7), face, stone)
			var top: Vector3 = (_edge(s, q[1].x, q[1].y) - _edge(s, 0.0, 0.0)).normalized()
			b.quad(at.call(q[1], -0.7), at.call(q[2], -0.7), at.call(q[2], 0.7), at.call(q[1], 0.7), (top + Vector3.UP * 0.5).normalized(), PaperKit.lin(Color("#c9c4ba")))
		_mesh(b, _world.snowfield, true, gate)
		_gates.append({"node": gate, "s": s, "open": 0.0, "axis": road, "turn": 1.75 * side * signf(road.cross(Vector3.UP).dot(left))})


# --- the ski lift --------------------------------------------------------------------------------

func _lift() -> void:
	var b := PaperKit.Builder.new(81)
	var steel := Color("#4a5a6e")
	var red := Color("#c4302b")
	var way := (LIFT_TO - LIFT_FROM).normalized()
	var side := Vector3(way.y, 0, -way.x)
	var yaw := atan2(way.x, way.y)
	var total := LIFT_FROM.distance_to(LIFT_TO)
	var d := 0.0
	var last := -99.0
	while d <= total:
		var p := LIFT_FROM + way * d
		if (d - last >= 24.0 or d == 0.0 or d > total - 1.0) and _track.clearance(p) > Track.WIDTH * 0.5 + 2.6:
			var g := _track.ground(p)
			var h := 9.5 if d > 0.0 and d < total - 1.0 else 5.0
			var turn := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, g, p.y))
			b.box(Vector3(0, h * 0.5 - 0.5, 0), Vector3(0.5, h + 1.0, 0.5), turn, steel)
			b.box(Vector3(0, h, 0), Vector3(4.6, 0.35, 0.45), turn, steel)
			for x: float in [-1.9, 1.9]:
				b.box(Vector3(x, h + 0.05, 0), Vector3(0.35, 0.3, 1.3), turn, red)
			_cable.append(Vector3(p.x, g + h + 0.2, p.y))
			last = d
		d += 1.0
	for k in _cable.size() - 1:
		for x: float in [-1.9, 1.9]:
			var a: Vector3 = _cable[k] + side * x
			var c: Vector3 = _cable[k + 1] + side * x
			var up := Vector3(0, 0.07, 0)
			b.quad(a - up, c - up, c + up, a + up, side, PaperKit.lin(Color("#2b2f38")))
			b.quad(a - up, c - up, c + up, a + up, -side, PaperKit.lin(Color("#2b2f38")))
			b.quad(a - side * 0.07, c - side * 0.07, c + side * 0.07, a + side * 0.07, Vector3.UP, PaperKit.lin(Color("#2b2f38")))
		_cable_len += _cable[k].distance_to(_cable[k + 1])
	# A hut at each end.
	for e: Array in [[LIFT_FROM - way * 3.5, 0.0], [LIFT_TO + way * 3.5, PI]]:
		var p: Vector2 = e[0]
		var turn := Transform3D(Basis(Vector3.UP, yaw + e[1]), Vector3(p.x, _track.ground(p), p.y))
		b.box(Vector3(0, 1.3, 0), Vector3(5.4, 3.4, 3.6), turn, Color("#86592f"))
		b.box(Vector3(0, 3.2, 0), Vector3(6.4, 0.4, 4.6), turn, red)
	_mesh(b, _world.wood)
	var c := PaperKit.Builder.new(82)
	c.wear = 0.4
	c.box(Vector3(0, -0.9, 0), Vector3(0.09, 1.8, 0.09), Transform3D(), steel)
	c.box(Vector3(0, -2.2, 0), Vector3(1.7, 0.12, 0.6), Transform3D(), red)
	c.box(Vector3(0, -1.85, -0.3), Vector3(1.7, 0.7, 0.1), Transform3D(), red)
	for x: float in [-0.4, 0.42]:   # two skiers to a chair
		var coat: Color = Color("#2f6fb0") if x < 0.0 else Color("#e8b04a")
		Folk.add(c, Transform3D(Basis(), Vector3(x, -2.56, 0.04)), coat, Color("#38425a") if x < 0.0 else Color("#7a3b30"), Folk.SKINS[0 if x < 0.0 else 1], {"sit": true, "pose": "hold", "hat": "wool" if x < 0.0 else "helmet", "hat_col": Color("#c4302b") if x < 0.0 else Color("#2f8f8a")})
		for f: float in [-0.12, 0.12]:      # skis, turned up at the tips
			c.box(Vector3(x + f, -2.62, 0.62), Vector3(0.10, 0.03, 1.6), Transform3D(), Color("#f4ede0") if x < 0.0 else Color("#e8604a"))
			c.box(Vector3(x + f, -2.56, 1.47), Vector3(0.10, 0.03, 0.2), Transform3D(), Color("#f4ede0"))
	c.box(Vector3(0, -1.72, 0.36), Vector3(1.7, 0.06, 0.06), Transform3D(), steel)      # the bar across their laps
	for x: float in [-0.84, 0.84]:
		c.box(Vector3(x, -1.75, 0.02), Vector3(0.06, 0.06, 0.7), Transform3D(), steel)
	_chairs = MultiMesh.new()
	_chairs.transform_format = MultiMesh.TRANSFORM_3D
	_chairs.mesh = c.mesh()
	_chairs.instance_count = CHAIRS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _chairs
	node.material_override = Boards.skin(_chairs.mesh, _world.wood)
	node.custom_aabb = AABB(Vector3(-20, -5, -40), Vector3(140, 60, 200))
	add_child(node)


func _along_cable(d: float) -> Vector3:
	for k in _cable.size() - 1:
		var l: float = _cable[k].distance_to(_cable[k + 1])
		if d <= l:
			return _cable[k].lerp(_cable[k + 1], d / l) - Vector3(0, sin(PI * d / l) * 0.5, 0)
		d -= l
	return _cable[-1]


## The chairs go round, and the tunnel's roof folds open over the car and shut behind it.
func update(delta: float, car: Car) -> void:
	_run = fposmod(_run + delta * 3.2, _cable_len * 2.0)
	var way := (LIFT_TO - LIFT_FROM).normalized()
	var side := Vector3(way.y, 0, -way.x)
	var yaw := atan2(way.x, way.y)
	for k in CHAIRS:
		var d := fposmod(_run + k * _cable_len * 2.0 / CHAIRS, _cable_len * 2.0)
		var up := d < _cable_len
		var at := _along_cable(d if up else _cable_len * 2.0 - d) + side * (1.9 if up else -1.9)
		var swing := sin(_run * 0.9 + k) * 0.05
		_chairs.set_instance_transform(k, Transform3D(Basis(Vector3.UP, yaw + (0.0 if up else PI)) * Basis(Vector3.RIGHT, swing), at))
	for l: Dictionary in _lids:
		var ahead: float = wrapf(l.s - car.s, -_track.length * 0.5, _track.length * 0.5)
		var want := 1.0 if ahead > -13.0 and ahead < 13.0 and _track.in_tunnel(car.s, 34.0) else 0.0
		l.open = move_toward(l.open, want, delta * (4.5 if want > 0.0 else 1.6))
		var e: float = l.open
		# Swings up past upright and over on to the hillside, with a little spring at the end.
		(l.node as Node3D).rotation.z = -2.75 * (e * e * (3.0 - 2.0 * e) + sin(e * PI) * 0.06)
	for g: Dictionary in _gates:
		var past := wrapf(car.s - float(g.s), -_track.length * 0.5, _track.length * 0.5)
		var want := 1.0 if chased and past > -9.0 and past < 25.0 else 0.0
		g.open = move_toward(g.open, want, delta * (4.5 if want > 0.0 else 1.6))
		var e: float = g.open
		(g.node as Node3D).basis = Basis(g.axis, float(g.turn) * (e * e * (3.0 - 2.0 * e) + sin(e * PI) * 0.06))
