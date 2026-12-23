extends Place
## The plains: golden grass, flat-topped thorn trees and heaps of old boulders. The road goes through a hollow baobab, fords a
## river full of hippos and jumps the water hole where the elephants bathe; then the herds run with you.

const LEVEL := -0.15
const BARK := [Color("#9a9086"), Color("#8f857b"), Color("#a59b90")]
const THATCH := [Color("#b8a67e"), Color("#ab9971"), Color("#c4b38c")]
const CANVAS := [Color("#d9cda8"), Color("#cbbd94"), Color("#e4dab8")]
const STONES := [Color("#a5917c"), Color("#95826e"), Color("#b5a28c")]
const LEAF := [Color("#7f9448"), Color("#6f863f"), Color("#93a556"), Color("#a3a85a")]
const EARTH := Color("#a3806a")
const HOLE := Vector2(54, 140)
const KOPJES := [[182, 66, 15, 11], [262, 96, 14, 12], [120, 52, 9, 7], [-20, 74, 11, 9], [-120, 40, 12, 8], [-250, 100, 14, 10], [10, 182, 13, 10], [226, -14, 11, 8], [-96, 128, 10, 7]]
const VILLAGE := Vector2(-104, -34)

var _tree: Burrow
var _herd: Drove
var _wet: Array = []         # [multimesh, k, place, yaw, size, own, how high it floats]
var _spouts: Array = []      # [particles, where, own]
var _bathers: Array = []     # [multimesh, k, xform, own]
var _balloon: Node3D



static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.1, "sea": LEVEL, "strata": 0.15, "patchy": 0.35, "road": Color("#ab9a84"), "loam": Color("#a3987a"), "under": [Color("#94775a"), Color("#876b50")], "ends": Color("#94775a"),
		"wall": [Color("#8f7c6a"), Color("#a08c78"), Color("#7f6d5c")], "kerb": [Color("#b5502f"), Color("#efe3c8")], "rail": "timber", "rail_cols": [Color("#a08c78"), Color("#8f7c6a"), Color("#b09c86")], "legs": "timber", "leg_col": Color("#7f6d5c"),
		"rut": Color("#7a5236"), "dust": Color("#d8b48a"), "line": Color("#efe3c8"), "props": "keg", "lamp_col": Color("#5a4a3a"), "lamp_glow": Color("#ffd28a"),
		"paving": {"ford": {"cols": [Color("#96805f"), Color("#8b7556"), Color("#a08a69")], "long": 1.4, "side": Color("#7f6d5c"), "joint": Color("#6f5c44"), "grip": 0.86, "water": true}}}


## How far from the water's edge; less than nothing in it. A river comes down from the hills, is forded by the road, and winds
## off to a lake in the middle. The water hole is a bay of its own.
static func shore(p: Vector2, t: Terrain) -> float:
	var x := 133.0 + sin((p.y - 140.0) * 0.045) * 9.0 - smoothstep(120.0, 60.0, p.y) * 34.0
	var d := absf(p.x - x) - (14.0 + 5.0 * smoothstep(30.0, 0.0, absf(p.y - 140.0)))
	if p.y < 76.0:
		d = maxf(d, 76.0 - p.y)
	var q := (p - Vector2(82, 74)) / Vector2(30, 17)
	d = minf(d, (q.length() - 1.0) * 17.0)
	q = (p - HOLE) / Vector2(18, 25)
	d = minf(d, (q.length() - 1.0) * 18.0)
	return d + t.fine(p) * 3.0


static func land(p: Vector2, t: Terrain) -> float:
	var h := 0.75 + maxf(t.roll(p * 0.8), -0.35) * 2.6 + t.fine(p) * 0.3
	h += smoothstep(10.0, 80.0, t.out(p)) * (8.0 + t.roll(p * 0.7) * 9.0)
	for q: Array in KOPJES:
		var away := p.distance_to(Vector2(q[0], q[1])) - float(q[2]) * 0.55
		h = maxf(h, float(q[3]) * 0.55 * (1.0 - smoothstep(0.0, float(q[2]) * 0.8, away)))
	h = lerpf(0.05, h, smoothstep(4.0, 16.0, maxf(maxf(-70.0 - p.x, p.x - 62.0), maxf(-30.0 - p.y, p.y - 22.0))))
	h = lerpf(0.4, h, smoothstep(18.0, 30.0, p.distance_to(VILLAGE)))
	return lerpf(-2.4, h, smoothstep(-6.0, 4.0, shore(p, t)))


func make() -> void:
	var straw := [Color("#bfb083"), Color("#b7a87a"), Color("#c8ba90"), Color("#afa276")]
	ground(_world.woodland(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.62:
			return STONES[_rng.randi() % 3]
		var c: Color = straw[_rng.randi() % 4]
		var d := shore(p, _track.terrain)
		if d < 9.0:      # green where there is water, trodden mud at its edge
			c = c.lerp(Color("#87965c"), 0.75 * smoothstep(9.0, 4.0, d))
			c = c.lerp(Color("#8a745a"), smoothstep(3.5, 1.0, d))
		return c.lerp(Color("#ab957a"), smoothstep(0.16, 0.34, _track.terrain.roll(p * 2.2)) * 0.6))
	_river()
	_tree = Burrow.new()
	add_child(_tree)
	_tree.split(self, _track.def.tree, _half(1.0), _half(-1.0), Vector2(7.4, 0.0), 1.05)
	var b := PaperKit.Builder.new(9)
	for k in KOPJES.size():
		_kopje(b, k)
	add(b)
	_far_mountain()
	for q: Array in [[24, 9.4], [-24, -9.6], [-48, -9.4], [46, 9.0]]:
		smash.append([["crates", "barrels"][int(q[0]) % 2 if q[0] > 0 else 1], edge(s_near(q[0], 0), 0.0) + Vector3(0, 0, q[1]), q[0]])


func _river() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flood.gdshader")
	var from := _world.sea(LEVEL)
	for k: String in ["relief", "bed", "bed_rect"]:
		m.set_shader_parameter(k, from.get_shader_parameter(k))
	m.set_shader_parameter("level", LEVEL)
	m.set_shader_parameter("murk", 0.42)
	m.set_shader_parameter("sky", Color("#a8cfd0"))
	_world.materials.append(m)
	var b := PaperKit.Builder.new(4)
	var r := _track.terrain.area
	var x := r.position.x
	while x < r.end.x:
		var z := r.position.y
		while z < r.end.y:
			var c := [Vector2(x, z), Vector2(x + 6, z), Vector2(x + 6, z + 6), Vector2(x, z + 6)]
			if c.any(func(q): return _track.terrain.at(q) < LEVEL + 0.25 and shore(q, _track.terrain) < 3.0):
				var v := c.map(func(q): return Vector3(q.x, LEVEL, q.y))
				var tone := c.map(func(q): return PaperKit.lin(Color("#7fa488").lerp(Color("#4f8a84"), smoothstep(0.0, -9.0, shore(q, _track.terrain)))))
				b.quad4(v[0], v[1], v[2], v[3], Vector3.UP, tone[0], tone[1], tone[2], tone[3])
			z += 6.0
		x += 6.0
	add(b, m, false)


# --- the baobab --------------------------------------------------------------------------------------------------

## Half of a tree broad enough to drive through. s is 1 for the half toward +x.
func _half(s: float) -> Node3D:
	var b := PaperKit.Builder.new(12)
	b.skin = PaperKit.BARK
	var rows := [0.0, 1.4, 2.8, 4.2, 5.4, 6.4, 7.2, 7.8, 8.3, 10.0, 12.5, 15.0, 17.0]
	var wide := func(y: float) -> float: return 7.4 if y <= 4.2 else 7.4 * sqrt(maxf(1.0 - pow((y - 4.2) / 4.1, 2.0), 0.0))
	var round_ := func(y: float, a: float) -> float:      # roots spread at the foot, a swollen middle, and folds down the bark
		var r := 12.2 + 1.6 * exp(-y * 0.8) + 0.8 * sin(clampf(y / 15.0, 0.0, 1.0) * PI) - 3.4 * smoothstep(10.0, 17.0, y)
		return r + 0.5 * cos(a * 9.0) * (0.4 + exp(-y * 0.5))
	var many := 14
	var at := func(r: int, k: int) -> Vector3:
		var y: float = rows[r]
		var w: float = wide.call(y)
		var most := acos(clampf(w / 12.6, 0.0, 1.0))
		var a := lerpf(-most, most, k / float(many))
		var far: float = round_.call(y, a)
		return Vector3(maxf(cos(a) * far, w) * s, y - 0.4, sin(a) * far)
	for r in rows.size() - 1:
		for k in many:
			var p0: Vector3 = at.call(r, k)
			var p1: Vector3 = at.call(r, k + 1)
			var p2: Vector3 = at.call(r + 1, k + 1)
			var p3: Vector3 = at.call(r + 1, k)
			var n := (p1 - p0).cross(p3 - p0).normalized()
			if n.dot(Vector3(p0.x + p1.x, 0, p0.z + p1.z)) < 0.0:
				n = -n
			b.quad(p0, p1, p2, p3, n, PaperKit.lin((BARK[0] as Color).lerp(BARK[2], r / 12.0).darkened(0.07 * (k % 2) + 0.03 * absf(sin(k * 2.0 + r * 0.6)))))
		# Inside: the hollow the road runs through, and above it the cut face with its rings.
		for k in 5:
			var ends: Array = []
			for rr: int in [r, r + 1]:
				var lo: Vector3 = at.call(rr, 0)
				var hi: Vector3 = at.call(rr, many)
				for kk: int in [k, k + 1]:
					ends.append(Vector3((wide.call(rows[rr]) + (0.35 * sin(kk * 2.0 + rr) if rows[rr] < 8.0 and kk > 0 and kk < 5 else 0.0)) * s, rows[rr] - 0.4, lerpf(lo.z, hi.z, kk / 5.0)))
			var hollow: bool = rows[r] < 8.0
			var tone := Color("#7a6350").darkened(0.08 * ((k + r) % 3)) if hollow else [Color("#d8bb92"), Color("#c9a97e")][(k + int(absf(k - 2.0))) % 2] as Color
			var n := ((ends[1] - ends[0]) as Vector3).cross(ends[2] - ends[0]).normalized()
			b.quad(ends[0], ends[1], ends[3], ends[2], n if n.x * s < 0.0 else -n, PaperKit.lin(tone))
	b.skin = PaperKit.CARD
	for r in 5:      # rings drawn on the cut, for when the tree stands open
		var rad := 1.0 + r * 1.35
		for k in 7:
			var a := PI * k / 7.0
			var c := PI * (k + 1) / 7.0
			var p := func(t: float, more: float) -> Vector3: return Vector3(-0.03 * s, clampf(8.6 + sin(t) * (rad + more) * 1.15, 8.4, 16.4), cos(t) * (rad + more))
			b.quad(p.call(a, 0.0), p.call(c, 0.0), p.call(c, 0.16), p.call(a, 0.16), Vector3(-s, 0, 0), PaperKit.lin(Color("#9c7a56")))
	for q in 3:      # lanterns and little doors in the wall of the hollow
		b.box(Vector3(6.95 * s, 3.3, -6.0 + q * 6.0), Vector3(0.4, 0.6, 0.4), Folds.I, Color("#ffd98a"), Color(-1, 0, 0), true)
		b.box(Vector3(6.95 * s, 3.7, -6.0 + q * 6.0), Vector3(0.6, 0.16, 0.6), Folds.I, Color("#4a3a2c"))
	var node := Node3D.new()
	node.add_child(node_of(b.mesh()))
	# Stubby boughs like roots, with a small flat tuft at the end of each.
	var t := Boards.new(77 if s > 0.0 else 78)
	for k in 7:
		var a := lerpf(-1.45, 1.45, k / 6.0)
		var out := Vector3(cos(a) * s, 0, sin(a))
		var foot := out * 5.4 + Vector3(0, 14.6, 0)
		var elbow := out * (10.5 + 1.5 * (k % 2)) + Vector3(0, 18.0 + 1.5 * (k % 3), 0)
		var tip := out * (13.5 + 1.8 * (k % 2)) + Vector3(0, 21.5 + 1.4 * ((k + 1) % 3), 0)
		t.trunk([[foot - out * 2.0, 2.0], [elbow, 1.0], [tip, 0.45]], BARK, 6, 3)
		for q in 3:
			var turn := a * s + (q - 1) * 0.8 + (PI if s < 0.0 else 0.0)
			var way := Vector3(cos(turn), 0.35 + 0.2 * q, sin(turn))
			var end := elbow.lerp(tip, 0.5 + 0.25 * q) + way * (2.4 + 0.5 * q)
			t.limb(elbow.lerp(tip, 0.3 + 0.3 * q), end, 0.3, 0.14, BARK)
			t.sheet(Boards._lying(end, turn, out * 0.1), 2.7 + 0.3 * q, 7, (LEAF[(k + q) % 4] as Color).darkened(0.12), {"notch": 0.62, "belly": 0.8, "thick": 0.3, "droop": 0.7, "shade": 0.5})
			t.sheet(Boards._lying(end + Vector3(0, 0.42, 0), turn + 0.5), 1.7, 6, LEAF[(k + q) % 4], {"notch": 0.6, "belly": 0.8, "thick": 0.26, "droop": 0.3, "shade": 0.9})
	node.add_child(node_of(t.mesh()))
	return node


# --- pieces ------------------------------------------------------------------------------------------------------

## A heap of great round boulders, some balanced on others.
func _kopje(b: PaperKit.Builder, k: int) -> void:
	var q: Array = KOPJES[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = k * 13 + 5
	var c := Vector2(q[0], q[1])
	var r: float = q[2]
	var foot := _track.ground(c)
	var heap := SurfaceTool.new()
	for n in 11:
		var a := n * 2.4
		var far := r * sqrt(n / 11.0) * 0.85
		var p := c + Vector2(cos(a), sin(a)) * far
		if _track.clearance(p) < Track.WIDTH * 0.5 + 8.5 or shore(p, _track.terrain) < 2.0:
			continue
		var size := r * lerpf(0.42, 0.22, far / r) * rng.randf_range(0.85, 1.2)
		var piece := PaperKit.Builder.new(n)
		Folds.hewn(piece, k * 20 + n, Vector3(size, size * rng.randf_range(0.75, 1.0), size * 0.9), [-0.5, -0.1, 0.3, 0.7, 1.1, PI * 0.5], [Color("#c2ad92"), Color("#b5a28c")], STONES)
		var mesh := piece.mesh()
		var xf := Folds.at(p.x, maxf(_track.ground(p), foot - 2.0) + size * 0.25, p.y, rng.randf() * TAU)
		heap.append_from(mesh, 0, xf)
	add_child(node_of(heap.commit()))
	if k in [0, 3, 5]:      # lions keep watch from the top
		var pride := Herd.still("lion", 3, "", Herd.skin("lion", _world.materials), 8.0)
		var top := maxf(foot, 0.0) + r * 0.62
		b.skin = PaperKit.ROCK
		b.box(Vector3(c.x, top - 0.6, c.y), Vector3(r * 0.9, 1.2, r * 0.6), Folds.I, STONES[0], Color("#c2ad92"))
		b.skin = PaperKit.CARD
		for n in 3:
			Herd.pose(pride, n, Transform3D(Basis(Vector3.UP, [0.3, -1.2, 2.2][n]).scaled(Vector3.ONE * [1.5, 1.35, 1.35][n]), Vector3(c.x - 3.0 + n * 3.0, top, c.y - 0.6 + n * 0.6)), 0.0, 0.0, 0.15 * n)
		add_child(pride)


## A great snow-topped mountain, far beyond the end of the first straight.
func _far_mountain() -> void:
	var b := PaperKit.Builder.new(14)
	b.skin = PaperKit.ROCK
	var rings := [[128.0, -4.0], [96.0, 14.0], [64.0, 31.0], [40.0, 44.0], [24.0, 52.0], [13.0, 55.0], [0.0, 53.0]]
	var cols := [Color("#7f8f8a"), Color("#77869a"), Color("#8494ab"), Color("#eef3f8"), Color("#f8fbff"), Color("#dfe8f2")]
	var sides := 22
	var at := func(r: int, k: int) -> Vector3:
		var a := TAU * k / sides
		var rough := 1.0 + 0.10 * sin(k * 2.7 + r * 1.9) + 0.06 * sin(k * 5.1)
		return Vector3(420.0 + cos(a) * rings[r][0] * rough, rings[r][1] + (3.5 * sin(k * 3.3 + r) if r > 0 and r < 5 else 0.0), 10.0 + sin(a) * rings[r][0] * rough)
	for r in rings.size() - 1:
		for k in sides:
			var p: Array = [at.call(r, k), at.call(r, k + 1), at.call(r + 1, k + 1), at.call(r + 1, k)]
			var n: Vector3 = ((p[3] - p[0]) as Vector3).cross(p[1] - p[0]).normalized()
			b.quad(p[0], p[1], p[2], p[3], n if n.y > 0.0 else -n, PaperKit.lin((cols[r] as Color).darkened(0.06 * (k % 3))))
	add(b, null, false)


static func acacia(seed_v: int, h: float, wide: float) -> Mesh:
	var b := Boards.new(seed_v)
	var wood := [Color("#7f6a56"), Color("#6f5b49"), Color("#8f7a64")]
	var knee := Vector3(b.rng.randf_range(-0.3, 0.3), h * 0.42, b.rng.randf_range(-0.3, 0.3))
	b.limb(Vector3(0, -0.3, 0), knee, 0.26, 0.19, wood, 6)
	for k in 5:
		var a := TAU * k / 5.0 + b.rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var p := out * wide * 0.5 + Vector3(0, h * b.rng.randf_range(0.88, 0.96), 0)
		b.limb(knee, p - Vector3(0, 0.15, 0), 0.13, 0.05, wood, 4)
		var tone: Color = LEAF[(k + seed_v) % 4]
		b.sheet(Boards._lying(p, a, out * 0.05), wide * 0.56, 8, tone.darkened(0.14), {"notch": 0.72, "belly": 0.82, "thick": 0.24, "droop": 0.22, "shade": 0.5})
		b.sheet(Boards._lying(p + Vector3(0, 0.34, 0) - out * 0.2, a + 0.4), wide * 0.36, 7, tone, {"notch": 0.7, "belly": 0.82, "thick": 0.22, "droop": 0.12, "shade": 0.85})
	var top: Color = LEAF[(seed_v + 2) % 4]
	b.sheet(Boards._lying(Vector3(0, h, 0), 0.4), wide * 0.6, 9, top.lightened(0.05), {"notch": 0.74, "belly": 0.82, "thick": 0.24, "droop": 0.2, "shade": 0.9})
	return b.mesh()


static func baobab(seed_v: int) -> Mesh:
	var b := Boards.new(seed_v)
	b.trunk([[Vector3(0, -0.3, 0), 1.25], [Vector3(0.1, 1.6, 0), 1.05], [Vector3(-0.05, 3.4, 0.05), 0.95], [Vector3(0, 4.6, 0), 0.62]], BARK, 9, 3)
	for k in 7:
		var a := TAU * k / 7.0 + b.rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var tip := out * b.rng.randf_range(1.6, 2.4) + Vector3(0, b.rng.randf_range(5.4, 6.6), 0)
		b.trunk([[out * 0.3 + Vector3(0, 4.1, 0), 0.34], [out * 1.2 + Vector3(0, 5.0, 0), 0.2], [tip, 0.09]], BARK, 5, 2)
		b.sheet(Boards._lying(tip, a), 0.95, 6, LEAF[(k + seed_v) % 4], {"notch": 0.6, "belly": 0.8, "thick": 0.2, "droop": 0.2, "shade": 0.7})
	return b.mesh()


static func termites(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.skin = PaperKit.ROCK
	for k in 3:
		var h: float = [2.6, 1.7, 1.2][k] * (1.0 + 0.15 * sin(seed_v * 2.0 + k))
		Folds.lathe(b, Folds.at([0.0, 0.75, -0.6][k], -0.1, [0.0, 0.35, 0.5][k], k + seed_v), [[0.75 * h / 2.6 + 0.2, 0.0], [0.55 * h / 2.6 + 0.12, h * 0.4], [0.3, h * 0.75], [0.0, h]], [EARTH, EARTH.lightened(0.08), EARTH.darkened(0.06)], 7, 0.13)
	return b.mesh()


## Round, plastered and painted, under a thick hat of thatch.
static func hut(k: int) -> Mesh:
	var b := PaperKit.Builder.new(400 + k)
	var wall: Color = [Color("#d8b48a"), Color("#c99a72"), Color("#e2cba4")][k % 3]
	var trim: Color = [Color("#a8442f"), Color("#f4ead2"), Color("#4f6f7a")][k % 3]
	Folds.lathe(b, Folds.I, [[2.5, -0.2], [2.45, 1.0]], [wall], 14, 0.03)
	Folds.lathe(b, Folds.I, [[2.47, 1.0], [2.47, 1.35]], [trim], 14, 0.12)
	Folds.lathe(b, Folds.I, [[2.45, 1.35], [2.4, 2.4]], [wall.lightened(0.05)], 14, 0.03)
	for q in 14:      # a zigzag round it
		var a := TAU * q / 14.0
		b.box(Vector3.ZERO, Vector3(0.32, 0.32, 0.1), Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.BACK, PI * 0.25), Vector3(cos(a) * 2.42, 1.75, sin(a) * 2.42)), trim)
	b.skin = PaperKit.PLANKS
	for r in 4:      # thatch in layers, each with a ragged lower edge
		var y := 2.1 + r * 0.72
		var wide := 3.4 - r * 0.82
		Folds.lathe(b, Folds.at(0, y, 0, r * 0.3), [[wide, 0.0], [wide - 0.95, 0.95], [0.0, 1.1]], [THATCH[r % 3], THATCH[(r + 1) % 3]], 13, 0.12)
		Folds.lathe(b, Folds.at(0, y, 0, r * 0.3), [[wide - 0.5, 0.05], [wide, 0.0]], [THATCH[1].darkened(0.25)], 13, 0.12)
	b.skin = PaperKit.CARD
	Folds.lathe(b, Folds.at(0, 5.0, 0), [[0.3, 0.0], [0.36, 0.3], [0.0, 0.6]], [trim], 7)
	b.box(Vector3(0, 0.9, 2.42), Vector3(1.0, 1.8, 0.2), Folds.I, Color("#4a3628"))
	b.box(Vector3(0, 1.86, 2.46), Vector3(1.3, 0.16, 0.3), Folds.I, trim)
	return b.mesh()


## Canvas on poles with its flaps tied back, a bed and a lamp inside, two chairs in front.
static func tent(k: int) -> Mesh:
	var b := PaperKit.Builder.new(410 + k)
	var c: Color = CANVAS[k % 3]
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.15, 0.8), Vector3(5.6, 0.4, 7.6), Folds.I, Color("#8f7c6a"), Color("#a5907a"))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 1.4, -2.4), Vector3(4.4, 2.2, 0.1), Folds.I, c.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 2.2, 1.4, -0.4), Vector3(0.1, 2.2, 4.0), Folds.I, c.darkened(0.06))
		b.quad(Vector3(s * 2.9, 2.2, -2.9), Vector3(s * 2.9, 2.2, 3.4), Vector3(0, 3.9, 3.4), Vector3(0, 3.9, -2.9), Vector3(s * 0.5, 0.86, 0), PaperKit.lin(c.lightened(0.06 if s > 0.0 else 0.0)))
		b.quad(Vector3(s * 2.9, 2.16, -2.9), Vector3(s * 2.9, 2.16, 3.4), Vector3(0, 3.86, 3.4), Vector3(0, 3.86, -2.9), Vector3(-s * 0.5, -0.86, 0), PaperKit.lin(c.darkened(0.3)))
		for z: float in [-2.9, 3.4]:
			b.tri3(Vector3(s * 2.9, 2.2, z), Vector3(0, 3.9, z), Vector3(0, 2.2, z), Vector3(0, 0, signf(z)), PaperKit.lin(c), PaperKit.lin(c), PaperKit.lin(c))
			Folds.strut(b, Vector3(s * 2.7, 0.2, z * 0.94), Vector3(s * 2.7, 2.3, z * 0.94), 0.12, Color("#7f6d5c"))
			Folds.strut(b, Vector3(s * 2.9, 2.2, z), Vector3(s * 4.0, 0.0, z * 1.16), 0.04, Color("#efe3c8"))
		b.box(Vector3(s * 1.5, 1.4, 1.62), Vector3(1.2, 2.2, 0.16), Folds.I, c.lightened(0.04))
		b.box(Vector3(s * 1.4, 0.62, 3.6), Vector3(0.8, 0.1, 0.7), Folds.I, Color("#6f8a5a"))      # chairs
		b.box(Vector3(s * 1.4, 1.0, 3.28), Vector3(0.8, 0.8, 0.1), Folds.I, Color("#7f9a68"))
	b.box(Vector3(0, 0.75, -1.2), Vector3(1.9, 0.5, 2.0), Folds.I, Color("#f4ead2"))
	b.box(Vector3(0, 1.0, -1.9), Vector3(1.6, 0.24, 0.5), Folds.I, Color("#b5502f"))
	return b.mesh()


## The lodge: a long thatched roof over a veranda full of guests.
func lodge() -> Mesh:
	var b := PaperKit.Builder.new(420)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.4, 0), Vector3(22, 1.2, 10), Folds.I, Color("#7f6d5c"), Color("#a5907a"))
	b.box(Vector3(0, 2.8, -2.0), Vector3(19, 3.8, 5.2), Folds.I, Color("#c9a97e"))
	b.skin = PaperKit.CARD
	for r in 5:      # thatch laid in courses from the eaves to the ridge
		var t := r / 5.0
		for s: float in [-1.0, 1.0]:
			var z0 := lerpf(6.6, 0.0, t)
			var z1 := lerpf(6.6, 0.0, t + 0.24)
			var y0 := lerpf(4.0, 9.4, t)
			var y1 := lerpf(4.0, 9.4, t + 0.24) + 0.2
			var w0 := lerpf(12.6, 9.0, t)
			var w1 := lerpf(12.6, 9.0, t + 0.24)
			for k in 12:
				var u0 := -1.0 + k / 6.0
				var u1 := -1.0 + (k + 1) / 6.0
				b.quad(Vector3(u0 * w0, y0, s * z0), Vector3(u1 * w0, y0 + 0.12 * (k % 2), s * z0), Vector3(u1 * w1, y1, s * z1), Vector3(u0 * w1, y1, s * z1), Vector3(0, 0.77, s * 0.63), PaperKit.lin((THATCH[r % 3] as Color).darkened(0.03 * (k % 2))))
	for s: float in [-1.0, 1.0]:
		b.tri3(Vector3(s * 12.4, 4.0, -6.5), Vector3(s * 12.4, 4.0, 6.5), Vector3(s * 9.0, 9.4, 0), Vector3(s * 0.85, 0.5, 0), PaperKit.lin(THATCH[1]), PaperKit.lin(THATCH[0]), PaperKit.lin(THATCH[2]))
	b.box(Vector3(0, 9.5, 0), Vector3(18.4, 0.5, 1.0), Folds.I, THATCH[1].darkened(0.2))
	for k in 7:
		Folds.strut(b, Vector3(-10.2 + k * 3.4, 0.9, 4.6), Vector3(-10.2 + k * 3.4, 4.9, 4.9), 0.3, BARK[k % 3])
	b.box(Vector3(0, 1.9, 4.7), Vector3(20.6, 0.14, 0.14), Folds.I, BARK[1])
	for k in 5:
		Folds.window(b, Folds.at(-7.4 + k * 3.7, 2.8, 0.62), 1.5, 1.6, Color("#f4ead2"), true, Color("#6f8a5a")) if k != 2 else Folds.door(b, Folds.at(0, 1.0, 0.62), 1.8, 2.6, Color("#6b4a33"), Color("#f4ead2"))
		_guest(b, Folds.at(-8.6 + k * 4.2, 1.0, 3.5, 0.2 * (k - 2)), k, ["wave", "phone", "cheer", "point", "chat"][k])
	b.box(Vector3(0, 5.2, 6.4), Vector3(9.4, 1.4, 0.2), Folds.I, Color("#6b4a33"), Color("#8f7c6a"))
	Folds.letters(b, Folds.at(0, 5.2, 6.54), "SAFARI CAMP", 0.92, Color("#ffe6a8"), 0.08)
	b.hearths.append([Vector3(7.0, 9.8, -2.0), 0.7])
	b.box(Vector3(7.0, 8.2, -2.0), Vector3(1.2, 3.2, 1.2), Folds.I, STONES[0])
	return b.mesh()


static func _guest(b: PaperKit.Builder, xf: Transform3D, k: int, pose := "wave", sit := false) -> void:
	Folds.person(b, xf, [Color("#c9b88a"), Color("#a8b08a"), Color("#d8cba8"), Color("#8fa0a8")][posmod(k, 4)], [Color("#8f7c5a"), Color("#6b6a4a")][posmod(k, 2)], Folk.SKINS[posmod(k * 2 + 1, 5)], [Color("#d8c89a"), Color("#c2ab74"), Color("#efe3c8")][posmod(k, 3)], {"pose": pose, "sit": sit, "hat": ["pith", "sun", "pith", "cap"][posmod(k, 4)]})


## An open truck full of people with cameras.
static func jeep(k: int) -> Mesh:
	var b := PaperKit.Builder.new(430 + k)
	b.wear = 0.5
	var c: Color = [Color("#8a9468"), Color("#c2b083"), Color("#7f8f8a")][k % 3]
	b.box(Vector3(0, 0.95, -0.5), Vector3(1.9, 0.75, 3.7), Folds.I, c)
	b.box(Vector3(0, 1.0, 1.95), Vector3(1.8, 0.62, 1.4), Folds.I, c, c.lightened(0.08))
	b.box(Vector3(0, 0.98, 2.68), Vector3(1.3, 0.46, 0.08), Folds.I, Color("#33302f"))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 0.74, 1.02, 2.68), Vector3(0.26, 0.26, 0.12), Folds.I, Color("#fff3c8"), Color(-1, 0, 0), true)
		b.box(Vector3(s * 0.98, 0.92, 1.75), Vector3(0.36, 0.14, 1.3), Folds.I, c.darkened(0.15))
		b.box(Vector3(s * 0.98, 0.92, -1.45), Vector3(0.36, 0.14, 1.3), Folds.I, c.darkened(0.15))
		for z: float in [1.75, -1.45]:
			Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.92, 0.46, z)), [[0.0, 0.15], [0.26, 0.15], [0.46, 0.13], [0.46, -0.13], [0.26, -0.15], [0.0, -0.15]], [Color("#c9c2b0"), Color("#33302f"), Color("#26252a"), Color("#33302f"), Color("#c9c2b0")], 11, 0.04)
		for z: float in [1.2, -0.5, -2.2]:
			Folds.strut(b, Vector3(s * 0.88, 1.3, z), Vector3(s * 0.84, 2.7, z), 0.08, Color("#4a4a42"))
	b.box(Vector3(0, 1.62, 1.24), Vector3(1.7, 0.62, 0.06), Folds.I, Color("#bcd8dc"), Color(-1, 0, 0), true)
	b.box(Vector3(0, 2.76, -0.5), Vector3(2.0, 0.12, 3.8), Folds.I, CANVAS[1], CANVAS[2])
	b.box(Vector3(0, 0.7, 2.86), Vector3(1.9, 0.2, 0.2), Folds.I, Color("#4a4a42"))
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.15, -2.62)), [[0.0, 0.1], [0.42, 0.1], [0.42, -0.12], [0.0, -0.12]], [Color("#c9c2b0"), Color("#26252a"), Color("#c9c2b0")], 11, 0.04)
	for q in 6:
		_guest(b, Folds.at(-0.45 if q % 2 else 0.45, 0.72, 0.75 - (q / 2) * 1.25, 0.0 if q < 2 else (0.9 if q % 2 == 0 else -0.9)), q + k, "hold" if q == 0 else ["phone", "point", "phone", "wave"][q % 4], true)
	return b.mesh()


## A lookout on stilts with a ranger in it.
static func lookout() -> Mesh:
	var b := PaperKit.Builder.new(440)
	b.skin = PaperKit.PLANKS
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 1.9, -0.3, z * 1.9), Vector3(s * 1.5, 7.6, z * 1.5), 0.26, BARK[0])
		Folds.strut(b, Vector3(s * 1.85, 0.6, -1.85), Vector3(s * 1.6, 5.0, 1.6), 0.13, BARK[1])
		Folds.strut(b, Vector3(-1.85, 0.6, s * 1.85), Vector3(1.6, 5.0, s * 1.6), 0.13, BARK[1])
	b.box(Vector3(0, 5.2, 0), Vector3(4.2, 0.24, 4.2), Folds.I, BARK[2])
	for k in 4:
		var xf := Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		b.box(Vector3(0, 6.2, 2.0), Vector3(4.2, 0.14, 0.14), xf, BARK[1])
		b.box(Vector3(0, 5.75, 2.0), Vector3(4.0, 0.7, 0.08), xf, THATCH[1])
	for k in 9:
		b.box(Vector3(0, 0.5 + k * 0.55, 2.2 - k * 0.04), Vector3(0.9, 0.09, 0.12), Folds.I, BARK[2])
	for r in 3:
		Folds.lathe(b, Folds.at(0, 7.4 + r * 0.6, 0, PI * 0.25), [[3.4 - r * 0.9, 0.0], [2.4 - r * 0.9, 0.8], [0.0, 0.9]], [THATCH[r], THATCH[(r + 1) % 3]], 8, 0.1)
	b.skin = PaperKit.CARD
	_guest(b, Folds.at(0.4, 5.3, 0.9), 2, "point")
	return b.mesh()


# --- setting out -------------------------------------------------------------------------------------------------

func grass() -> Variant:
	var gold := [Color("#cdbd88"), Color("#c0b07a"), Color("#b5a872"), Color("#d8ca9c")]
	return {"gap": 1.12, "tall": 1.2, "wild": 0.95, "tone": func(p: Vector2) -> Color:
		var d := shore(p, _track.terrain)
		if d < 1.2 or p.distance_to(VILLAGE) < 17.0 or _track.terrain.normal(p).y < 0.74 or p.y < -11.0 and p.x > -70.0 and p.x < 62.0:
			return Color(0.55, 0.47, 0.24, 0)
		var c := PaperKit.lin((gold[int(absf(p.x * 7.1 + p.y * 3.7)) % 4] as Color).lerp(Color("#98a656"), smoothstep(10.0, 3.0, d)))
		c.a = smoothstep(-0.22, 0.02, _track.terrain.roll(p * 2.1 + Vector2(30, 70)))
		return c}


func biome_at(p: Vector2) -> Variant:
	var d := shore(p, _track.terrain)
	if d < 0.8:
		return {}
	if d < 6.0:
		return {"tall": ["palm0"], "low": ["reed0", "reed1", "bush0"], "open": 0.2, "share": 0.7}
	return null


func biomes() -> Array:
	return [
		{"tall": ["acacia0", "acacia1", "acacia2"], "low": ["bush0", "termites0", "bush1", "stone0"], "open": 0.16, "share": 0.36},
		{"tall": ["acacia1", "baobab0", "acacia3"], "low": ["bush1", "stone1", "bush0", "termites1", "aloe"], "open": 0.22, "share": 0.4},
		{"tall": ["acacia0", "acacia2"], "low": ["bush1", "bush0", "stone0", "aloe"], "open": 0.3, "share": 0.3}]


func library(lib: Dictionary) -> void:
	for k in 4:
		lib["acacia%d" % k] = acacia(450 + k, 4.6 + 0.5 * k, 2.7 + 0.25 * (k % 3))
	lib["baobab0"] = baobab(460)
	lib["palm0"] = Boards.palm(461, [Color("#7f9a48"), Color("#6f8a3f"), Color("#93a858")], Color("#94806a"))
	for k in 2:
		lib["termites%d" % k] = termites(470 + k)
		lib["bush%d" % k] = Folds.clump(472 + k, 1.1, 0.95, [Color("#a3a35e"), Color("#8f934f"), Color("#b8b070")] if k == 0 else [Color("#c9ae68"), Color("#b89c58"), Color("#d8c07c")], 8)
		lib["stone%d" % k] = Folds.rock(474 + k, 1.2 + 0.5 * k, 1.0 + 0.4 * k, [Color("#c2ad92"), Color("#b5a28c")], STONES)
		var b := PaperKit.Builder.new(476 + k)
		Folds.fronds(b, Folds.I, 476 + k, 11, 1.5, 1.9, 0.12, [Color("#8fa050"), Color("#a3b060"), Color("#7f9048")], 0.5)
		lib["reed%d" % k] = b.mesh()
	lib["aloe"] = Canyon.agave(480, false)


func dress() -> void:
	keep(Vector2(79, 0), 24.0)
	put(lodge(), Vector2(8, -25), 0.0, 13.0, 1.0)
	for q: Array in [[-24, -21, 0.2, 0], [-38, -23, -0.1, 1], [-54, -20, 0.15, 2], [42, -23, -0.25, 1]]:
		put(tent(q[3]), Vector2(q[0], q[1]), q[2], 5.0, 0.8)
	for q: Array in [[-10, 14.6, 1.5708, 0], [30, 14.2, 1.8, 1], [100, 122, 2.0, 2], [162, 120, -2.2, 0], [-150, 66, 0.4, 1], [186, 20, 0.6, 2]]:
		put(jeep(q[3]), Vector2(q[0], q[1]), q[2], 3.6, 0.7)
	put(lookout(), Vector2(98, 160), 2.9, 3.4, 1.0)
	put(lookout(), Vector2(-166, 108), 2.6, 3.4, 1.0)
	put(lookout(), Vector2(150, -20), 0.0, 3.4, 1.0)
	for k in 8:      # the village, in a ring round its tree
		var a := TAU * k / 8.0 + 0.2
		put(hut(k), VILLAGE + Vector2(cos(a), sin(a)) * 13.0, -a - PI * 0.5, 3.4, 0.9)
	put(baobab(490), VILLAGE, 0.0, 3.0, 1.0, 1.5)
	# The water hole: elephants on both banks throwing water over whoever jumps.
	var skin := Herd.skin("elephant", _world.materials)
	for q: Array in _spouts:
		(q[0] as Node3D).queue_free()
	_spouts.clear()
	_bathers.clear()
	var gap: Dictionary = _track.jumps[0]
	for k in 6:
		var side := 1.0 if k % 2 else -1.0
		var s: float = gap.lip + gap.gap * (0.18 + 0.32 * (k / 2))
		var at := _track.pos_at(s, side * (15.5 + 1.6 * (k % 3)))
		var bed := maxf(_track.ground(at), LEVEL - 0.7)
		var aim := _track.pos_at(s + 2.0) - at
		var one := Herd.still("elephant", 1, "", skin, 5.0)
		var size := 1.3 if k % 3 else 0.9
		var node := Node3D.new()
		node.add_child(one)
		stand(node, at, 0.0, 4.0, 1.0, bed)
		_bathers.append([one, Basis(Vector3.UP, atan2(aim.x, aim.y)).scaled(Vector3.ONE * size), k * 0.37])
		if k % 3:
			var p := _world.puffs(80, 0.36, 1.35)
			p.color = Color(1.6, 1.75, 1.85, 0.9)
			var way := aim.normalized()
			p.position = Vector3(at.x + way.x * 3.4 * size, bed + 2.5 * size, at.y + way.y * 3.4 * size)
			p.direction = Vector3(way.x, 1.15, way.y)
			p.spread = 9.0
			p.initial_velocity_min = 9.5
			p.initial_velocity_max = 13.0
			p.gravity = Vector3(0, -13.0, 0)
			_spouts.append([p, at, k * 0.7])
	_swimmers()
	if _herd:
		_herd.free()
	_herd = Drove.new()
	add_child(_herd)
	_herd.gather(self, [[-22, 134], [-190, 88]], 1.0, [["zebra", 7], ["stag", 6, "sand"], ["giraffe", 3], ["zebra", 3]], {"off": 3.6, "wide": 9.0, "gap": 2.7})
	if _balloon == null:
		_balloon = _hot_air()
	for q: Array in [[Vector2(-58, 58), 5], [Vector2(34, 60), 4]]:
		for k in int(q[1]):
			put(baobab(500 + k), q[0] + Vector2(cos(k * 1.7), sin(k * 1.7)) * 11.0, k, 3.0, 0.9, 1.1 + 0.2 * (k % 2))
	trackside([[-86, -9.6, 0.0], [214, 118, -2.2], [-60, 120, 2.6]], [[-68, -11.4, 0.0, 3, 3.2, 0.0], [54, 12.0, PI, 2, 3.2, 0.0], [20, 126.0, 0.0, 3, 3.2, 0.0], [178, 153.6, PI, 3, 3.2, 0.0]])


## Hippos and crocodiles, up to their eyes in it on both sides of the ford.
func _swimmers() -> void:
	for w: Array in _wet:
		if is_instance_valid(w[0]) and w[1] == 0:
			(w[0] as Node3D).queue_free()
	_wet.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for kind: String in ["hippo", "crocodile"]:
		var many := 11 if kind == "hippo" else 7
		var node := Herd.still(kind, many, "", Herd.skin(kind, _world.materials))
		node.custom_aabb = AABB(Vector3(40, -4, 40), Vector3(140, 10, 170))
		add_child(node)
		var k := 0
		var tries := 0
		while k < many and tries < 400:
			tries += 1
			var p := Vector2(rng.randf_range(108, 158), 140.0 + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(9.5, 26.0)) if k < many - 3 else Vector2(rng.randf_range(60, 106), rng.randf_range(62, 86))
			if _track.terrain.at(p) > LEVEL - 1.1 or _wet.any(func(w: Array) -> bool: return p.distance_to(w[2]) < 4.0) or _track.clearance(p) < Track.WIDTH * 0.5 + 3.0:
				continue
			_wet.append([node, k, p, rng.randf() * TAU, (1.25 if kind == "hippo" else 1.3) * rng.randf_range(0.85, 1.1), rng.randf() * TAU, 1.12 if kind == "hippo" else 0.42])
			k += 1
		while k < many:
			Herd.pose(node, k, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)), 0.0, 0.0, 0.0)
			k += 1


## A striped balloon drifting over the plains with a basket of sightseers.
func _hot_air() -> Node3D:
	var b := PaperKit.Builder.new(495)
	var stripes := [Color("#c4402f"), Color("#f4ead2"), Color("#e2a93c"), Color("#3f7f86")]
	var rings := [[1.0, 2.4], [3.0, 4.6], [4.7, 7.4], [5.3, 10.0], [4.9, 12.4], [3.6, 14.4], [1.6, 15.6], [0.0, 15.9]]
	for r in rings.size() - 1:
		for k in 16:
			var a := TAU * k / 16.0
			var c := TAU * (k + 1) / 16.0
			var p := func(t: float, q: Array) -> Vector3: return Vector3(cos(t) * q[0], q[1], sin(t) * q[0])
			var n := Vector3(cos((a + c) * 0.5), (rings[r][0] - rings[r + 1][0]) / (rings[r + 1][1] - rings[r][1]), sin((a + c) * 0.5)).normalized()
			b.quad(p.call(a, rings[r]), p.call(c, rings[r]), p.call(c, rings[r + 1]), p.call(a, rings[r + 1]), n, PaperKit.lin((stripes[(k / 2 + (1 if r == 3 else 0)) % 4] as Color).darkened(0.05 * (k % 2))))
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, -0.2, 0), Vector3(1.7, 1.1, 1.7), Folds.I, Color("#a5794a"))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 0.4, 0), Vector3(1.9, 0.16, 1.9), Folds.I, Color("#6b4a33"))
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 0.8, 0.4, z * 0.8), Vector3(s * 0.75, 2.6, z * 0.75), 0.05, Color("#efe3c8"))
	_guest(b, Folds.at(-0.35, -0.7, 0.2, 0.5), 1, "wave")
	_guest(b, Folds.at(0.4, -0.7, -0.1, -0.6), 2, "phone")
	b.box(Vector3(0, 1.9, 0), Vector3(0.4, 0.5, 0.4), Folds.I, Color("#ffd98a"), Color(-1, 0, 0), true)
	var node := node_of(b.mesh())
	add_child(node)
	return node


func loops(_kit: Sfx) -> Array:
	return [["hooves", Sfx.loop("hooves")]] if ResourceLoader.exists("res://audio/loops/hooves.ogg") else []


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	_clock += delta
	_tree.chased = chased
	_tree.update(delta, car)
	_herd.update(delta, car, quiet)
	near_sound("hooves", car, _herd.heart(), 70.0, -6.0 - 40.0 * (1.0 - _herd.thunder()), quiet, delta)
	if _balloon:
		_balloon.position = Vector3(40.0 + sin(_clock * 0.021) * 150.0, 24.0 + sin(_clock * 0.3) * 1.2, 66.0 + cos(_clock * 0.027) * 18.0)
		_balloon.rotation.y = _clock * 0.05
	if car.pos.distance_to(Vector2(130, 130)) < 130.0:
		for w: Array in _wet:      # drifting, sinking to the nostrils and coming up to blow
			var t: float = _clock * 0.35 + w[5]
			var p: Vector2 = (w[2] as Vector2) + Vector2(sin(t * 0.6), cos(t * 0.47)) * 1.2
			var up := LEVEL - float(w[6]) * float(w[4]) + 0.22 * sin(t * 2.0) - (0.35 * smoothstep(0.6, 1.0, sin(t * 0.9)) if w[6] > 1.0 else 0.0)
			Herd.pose(w[0], w[1], Transform3D(Basis(Vector3.UP, float(w[3]) + sin(t * 0.5) * 0.5).scaled(Vector3.ONE * float(w[4])), Vector3(p.x, up, p.y)), t * 2.0, 0.4, 0.0)
	var near := car.pos.distance_to(HOLE)
	for q: Array in _spouts:
		(q[0] as CPUParticles3D).emitting = near < 95.0 and sin(_clock * 1.7 + float(q[2]) * 4.0) > -0.55
	if near < 130.0:
		for q: Array in _bathers:
			Herd.pose(q[0], 0, Transform3D(q[1], Vector3.ZERO), _clock * 2.0 + float(q[2]) * 9.0, 0.0, -0.55 + 0.35 * sin(_clock * 1.7 + float(q[2]) * 4.0))
