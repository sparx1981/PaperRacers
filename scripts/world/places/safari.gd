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
		"tide": LEVEL, "paving": {"ford": {"cols": [Color("#96805f"), Color("#927c5b"), Color("#99845f")], "long": 1.4, "side": Color("#7f6d5c"), "grip": 0.86}}}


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
	var r := _track.terrain.area
	var ford := Rect2()      # fine water where the road goes through, on the same six-metre grid
	for i in _track.pts.size():
		if _track.awash(i * _track.length / _track.pts.size()):
			ford = ford.expand(_track.pts[i]) if ford.has_area() else Rect2(_track.pts[i], Vector2.ONE)
	ford = ford.grow(18.0)
	var from := ((ford.position - r.position) / 6.0).floor() * 6.0 + r.position
	ford = Rect2(from, ((ford.end - from) / 6.0).ceil() * 6.0)
	var flood := Flood.new(_world, LEVEL, ford)
	flood.mat.set_shader_parameter("murk", 0.42)
	flood.mat.set_shader_parameter("sky", Color("#a8cfd0"))
	var hue := func(q: Vector2) -> Color: return PaperKit.lin(Color("#7fa488").lerp(Color("#4f8a84"), smoothstep(0.0, -9.0, shore(q, _track.terrain))))
	var b := PaperKit.Builder.new(4)
	flood.sheet(b, hue)
	var x := r.position.x
	while x < r.end.x:
		var z := r.position.y
		while z < r.end.y:
			var c := [Vector2(x, z), Vector2(x + 6, z), Vector2(x + 6, z + 6), Vector2(x, z + 6)]
			if not ford.has_point(Vector2(x + 3.0, z + 3.0)) and c.any(func(q): return _track.terrain.at(q) < LEVEL + 0.25 and shore(q, _track.terrain) < 3.0):
				var v := c.map(func(q): return Vector3(q.x, LEVEL, q.y))
				var tone := c.map(hue)
				b.quad4(v[0], v[1], v[2], v[3], Vector3.UP, tone[0], tone[1], tone[2], tone[3])
			z += 6.0
		x += 6.0
	add(b, flood.mat, false)


# --- the baobab --------------------------------------------------------------------------------------------------

## How deep a fold of the bark is at angle a: 1 on the ridges, 0 in the clefts between them.
static func _fold(a: float, y: float) -> float:
	return pow(absf(cos(a * 4.5 + 0.35 * sin(y * 0.33 + a * 2.0))), 0.55)


## Half of a tree broad enough to drive through. s is 1 for the half toward +x.
func _half(s: float) -> Node3D:
	var b := PaperKit.Builder.new(12)
	b.skin = PaperKit.BARK
	var rows := [0.0, 0.7, 1.6, 2.8, 4.2, 5.4, 6.4, 7.2, 7.8, 8.3, 9.4, 11.0, 12.6, 14.2, 15.7, 17.0]
	var wide := func(y: float) -> float: return 7.4 if y <= 4.2 else 7.4 * sqrt(maxf(1.0 - pow((y - 4.2) / 4.1, 2.0), 0.0))
	var round_ := func(y: float, a: float) -> float:      # roots spread at the foot, a swollen middle, and deep folds down the bark
		var r := 11.6 + 1.0 * exp(-y * 0.7) + 1.1 * sin(clampf(y / 15.0, 0.0, 1.0) * PI) - 3.6 * smoothstep(10.5, 17.0, y)
		return r + (_fold(a, y) - 0.35) * (1.15 + 2.6 * exp(-y * 0.62)) + 0.22 * sin(y * 1.7 + a * 3.0)
	var many := 30
	var angle := func(r: int, k: int) -> float:
		var most := acos(clampf((wide.call(rows[r]) as float) / 12.6, 0.0, 1.0))
		return lerpf(-most, most, k / float(many))
	var at := func(r: int, k: int) -> Vector3:
		var y: float = rows[r]
		var a: float = angle.call(r, k)
		var far: float = round_.call(y, a)
		return Vector3(maxf(cos(a) * far, wide.call(y)) * s, y - 0.4, sin(a) * far)
	var pale := Color("#b3a398")
	var dark := Color("#5f5049")
	for r in rows.size() - 1:
		for k in many:
			var p0: Vector3 = at.call(r, k)
			var p1: Vector3 = at.call(r, k + 1)
			var p2: Vector3 = at.call(r + 1, k + 1)
			var p3: Vector3 = at.call(r + 1, k)
			var n := (p1 - p0).cross(p3 - p0).normalized()
			if n.dot(Vector3(p0.x + p1.x, 0, p0.z + p1.z)) < 0.0:
				n = -n
			var a: float = (angle.call(r, k) + angle.call(r, k + 1)) * 0.5
			var deep: float = _fold(a, rows[r])
			var tone := dark.lerp(pale, smoothstep(0.15, 0.95, deep)).lerp(Color("#8a6a52"), 0.35 * exp(-(rows[r] as float) * 0.7)).darkened(0.05 * ((k * 5 + r * 3) % 3))
			b.quad(p0, p1, p2, p3, n, PaperKit.lin(tone))
		# Inside: the hollow the road runs through, and above it the cut face with its rings.
		for k in 9:
			var ends: Array = []
			for rr: int in [r, r + 1]:
				var lo: Vector3 = at.call(rr, 0)
				var hi: Vector3 = at.call(rr, many)
				for kk: int in [k, k + 1]:
					ends.append(Vector3((wide.call(rows[rr]) + (0.4 * sin(kk * 2.3 + rr * 0.8) if rows[rr] < 8.0 and kk > 0 and kk < 9 else 0.0)) * s, rows[rr] - 0.4, lerpf(lo.z, hi.z, kk / 9.0)))
			var hollow: bool = rows[r] < 8.0
			var tone := Color("#8a6d55").darkened(0.09 * ((k * 2 + r) % 4)) if hollow else [Color("#d8bb92"), Color("#c9a97e")][(k + int(absf(k - 4.0))) % 2] as Color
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
	# On the outside: honey hunters' pegs up the bark, a ranger's balcony with a door behind it, and bees.
	var spot := func(a: float, y: float, off: float) -> Transform3D:
		var far: float = round_.call(y, a) + off
		return Transform3D(Basis(Vector3.UP, atan2(cos(a) * s, sin(a))), Vector3(cos(a) * far * s, y - 0.4, sin(a) * far))
	for q in 9:
		b.box(Vector3.ZERO, Vector3(0.7, 0.13, 0.9), spot.call(0.98 + 0.03 * (q % 2), 1.4 + q * 1.05, 0.0), Color("#8a5f3c"))
	for a: float in [-0.75, 0.75]:
		var hut: Transform3D = spot.call(a, 10.2, -0.1)
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, 0, 0.6), Vector3(4.4, 0.24, 2.6), hut, Color("#8f6f52"), Color("#a5835f"))
		b.box(Vector3(0, 1.45, -0.2), Vector3(2.0, 2.7, 0.9), hut, Color("#7a5a42"))
		b.skin = PaperKit.CARD
		b.box(Vector3(0, 1.3, 0.28), Vector3(1.1, 2.1, 0.06), hut, Color("#ffd98a"), Color(-1, 0, 0), true)
		for e: float in [-1.0, 1.0]:
			b.box(Vector3(e * 0.68, 1.3, 0.3), Vector3(0.24, 2.4, 0.14), hut, Color("#5a4434"))
			Folds.strut(b, hut * Vector3(e * 2.05, 0.1, 1.75), hut * Vector3(e * 2.05, 3.1, 1.75), 0.16, Color("#6b5240"))
			Folds.strut(b, hut * Vector3(e * 1.7, -0.1, 1.5), hut * Vector3(e * 1.0, -2.2, -0.2), 0.2, Color("#6b5240"))
			b.box(Vector3(e * 2.05, 1.05, 0.9), Vector3(0.1, 0.1, 1.8), hut, Color("#6b5240"))
		for y: float in [0.6, 1.05]:
			b.box(Vector3(0, y, 1.75), Vector3(4.1, 0.1, 0.1), hut, Color("#6b5240"))
		Folds.thatch(b, hut * Folds.at(0, 2.9, 0.7), 5.2, 3.6, 1.5, THATCH, 0.55, 2, 0.2)
		_guest(b, hut * Folds.at(1.2 * s, 0.12, 1.1), 1 if a > 0.0 else 3, "wave" if a > 0.0 else "point")
	for q in 3:
		Folds.lathe(b, (spot.call(-0.25 + q * 0.22, 7.4 + 0.8 * (q % 2), 0.35) as Transform3D), [[0.0, -0.75], [0.42, -0.4], [0.5, 0.05], [0.3, 0.5], [0.0, 0.7]], [Color("#d8a94e"), Color("#c9963f"), Color("#e2b860"), Color("#b5863a")], 8, 0.05)
	var node := Node3D.new()
	node.add_child(node_of(b.mesh()))
	# A thick lip of healed bark round both mouths of the hollow, and stubby boughs like roots with a small flat tuft at each end.
	var t := Boards.new(77 if s > 0.0 else 78)
	for side: int in [0, many]:
		var line: Array = []
		for r in 10:
			var p: Vector3 = at.call(r, side)
			var w: float = wide.call(rows[r])
			line.append([Vector3((w + 0.55) * s if r < 9 else 0.0, p.y + (0.5 if r > 5 else 0.0), p.z + signf(p.z) * 0.1), 0.62 + 0.1 * sin(r * 2.1)])
		t.trunk(line, [Color("#a3948a"), Color("#8f8077"), Color("#b3a398")], 7, 2)
	for k in 7:
		var a := lerpf(-1.45, 1.45, k / 6.0)
		var out := Vector3(cos(a) * s, 0, sin(a))
		var foot := out * 5.4 + Vector3(0, 14.6, 0)
		var elbow := out * (10.5 + 1.5 * (k % 2)) + Vector3(0, 18.0 + 1.5 * (k % 3), 0)
		var tip := out * (13.5 + 1.8 * (k % 2)) + Vector3(0, 21.5 + 1.4 * ((k + 1) % 3), 0)
		t.trunk([[foot - out * 2.0, 2.2], [elbow, 1.0], [tip, 0.45]], BARK, 8, 3)
		for q in 3:
			var turn := a * s + (q - 1) * 0.8 + (PI if s < 0.0 else 0.0)
			var way := Vector3(cos(turn), 0.35 + 0.2 * q, sin(turn))
			var end := elbow.lerp(tip, 0.5 + 0.25 * q) + way * (2.4 + 0.5 * q)
			t.limb(elbow.lerp(tip, 0.3 + 0.3 * q), end, 0.3, 0.14, BARK)
			t.sheet(Boards._lying(end, turn, out * 0.1), 2.7 + 0.3 * q, 7, (LEAF[(k + q) % 4] as Color).darkened(0.12), {"notch": 0.62, "belly": 0.8, "thick": 0.3, "droop": 0.7, "shade": 0.5})
			t.sheet(Boards._lying(end + Vector3(0, 0.42, 0), turn + 0.5), 1.7, 6, LEAF[(k + q) % 4], {"notch": 0.6, "belly": 0.8, "thick": 0.26, "droop": 0.3, "shade": 0.9})
			if (k + q) % 2 == 0:      # the fruit hangs on long strings
				t.limb(end, end - Vector3(0, 1.6, 0), 0.04, 0.03, BARK, 3)
				t.limb(end - Vector3(0, 1.5, 0), end - Vector3(0, 2.4, 0), 0.26, 0.1, [Color("#a8a06a"), Color("#8f8856")], 5)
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
		Folds.hewn(piece, k * 20 + n, Vector3(size, size * rng.randf_range(0.75, 1.0), size * 0.9), [-0.5, -0.1, 0.3, 0.7, 1.1, PI * 0.5], [Color("#c2ad92"), Color("#b5a28c")], STONES, PaperKit.GRANITE)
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
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, Folds.I, [[2.5, -0.2], [2.45, 1.0]], [wall], 14, 0.03)
	Folds.lathe(b, Folds.I, [[2.47, 1.0], [2.47, 1.35]], [trim], 14, 0.12)
	Folds.lathe(b, Folds.I, [[2.45, 1.35], [2.4, 2.4]], [wall.lightened(0.05)], 14, 0.03)
	b.skin = PaperKit.CARD
	for q in 14:      # a zigzag round it
		var a := TAU * q / 14.0
		b.box(Vector3.ZERO, Vector3(0.32, 0.32, 0.1), Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.BACK, PI * 0.25), Vector3(cos(a) * 2.42, 1.75, sin(a) * 2.42)), trim)
	b.skin = PaperKit.THATCH
	for r in 4:      # thatch in layers, each with a thick ragged lower edge
		var y := 2.1 + r * 0.72
		var wide := 3.4 - r * 0.82
		Folds.lathe(b, Folds.at(0, y, 0, r * 0.3), [[wide - 0.55, -0.12], [wide, -0.1], [wide - 0.06, 0.2], [wide - 0.95, 1.05], [0.0, 1.15]], [(THATCH[1] as Color).darkened(0.4), (THATCH[1] as Color).darkened(0.18), THATCH[r % 3], THATCH[(r + 1) % 3]], 15, 0.1)
	b.skin = PaperKit.CARD
	Folds.lathe(b, Folds.at(0, 5.0, 0), [[0.3, 0.0], [0.36, 0.3], [0.0, 0.6]], [trim], 7)
	for q in 9:      # poles under the eaves
		var a := TAU * (q + 0.5) / 9.0
		Folds.strut(b, Vector3(cos(a) * 3.05, -0.3, sin(a) * 3.05), Vector3(cos(a) * 3.0, 2.3, sin(a) * 3.0), 0.13, BARK[q % 3])
	b.box(Vector3(0, 0.9, 2.42), Vector3(1.0, 1.8, 0.2), Folds.I, Color("#4a3628"))
	b.box(Vector3(0, 1.86, 2.46), Vector3(1.3, 0.16, 0.3), Folds.I, trim)
	return b.mesh()


## Canvas on poles: an inner tent with its flaps tied back, a sagging fly sheet over it, a bed and a lamp inside, chairs in front.
static func tent(k: int) -> Mesh:
	var b := PaperKit.Builder.new(410 + k)
	var c: Color = CANVAS[k % 3]
	var wood := Color("#7f6d5c")
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.15, 0.8), Vector3(6.4, 0.4, 7.8), Folds.I, Color("#8f7c6a"), Color("#a5907a"))
	for q in 3:
		b.box(Vector3(0, 0.05 - q * 0.02, 4.95 + q * 0.4), Vector3(1.8, 0.24 - q * 0.08, 0.42), Folds.I, Color("#8f7c6a"), Color("#a5907a"))
	b.skin = PaperKit.CANVAS
	b.box(Vector3(0, 1.4, -2.4), Vector3(4.4, 2.2, 0.1), Folds.I, c.darkened(0.12))
	b.box(Vector3(0, 0.37, -0.4), Vector3(4.3, 0.04, 4.0), Folds.I, Color("#a8584a"))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 2.2, 1.4, -0.4), Vector3(0.1, 2.2, 4.0), Folds.I, c.darkened(0.06))
		b.quad(Vector3(s * 2.2, 2.5, 1.58), Vector3(0, 3.5, 1.58), Vector3(0, 2.4, 1.58), Vector3(s * 0.9, 2.5, 1.58), Vector3(0, 0, 1), PaperKit.lin(c.darkened(0.1)))
		for q in 2:      # the flap, gathered and tied to its pole
			Folds.lathe(b, Folds.at(s * (1.55 + 0.32 * q), 0.35, 1.66), [[0.2, 0.0], [0.24, 0.6], [0.1, 1.05], [0.2, 1.5], [0.24, 2.15]], [c.lightened(0.05), c, c.darkened(0.08)], 7, 0.12)
		b.box(Vector3(s * 1.7, 1.4, 1.68), Vector3(0.7, 0.12, 0.5), Folds.I, Color("#a8584a"))
		for q in 7:      # the fly sheet: it sags between the poles, and has a scalloped hem
			var z0 := -3.1 + q * 0.96
			var z1 := z0 + 0.96
			var sag := func(z: float) -> float: return 0.22 * sin(PI * clampf((z + 3.1) / 6.72, 0.0, 1.0))
			var a := [Vector3(s * 3.1, 2.25 - sag.call(z0) * 0.6, z0), Vector3(s * 3.1, 2.25 - sag.call(z1) * 0.6, z1), Vector3(s * 1.5, 2.98 - sag.call(z1), z1), Vector3(s * 1.5, 2.98 - sag.call(z0), z0), Vector3(0, 4.05 - sag.call(z1) * 0.7, z1), Vector3(0, 4.05 - sag.call(z0) * 0.7, z0)]
			var tone := c.lightened(0.05).darkened(0.05 * (q % 2))
			b.quad(a[0], a[1], a[2], a[3], Vector3(s * 0.42, 0.9, 0), PaperKit.lin(tone.darkened(0.04)))
			b.quad(a[3], a[2], a[4], a[5], Vector3(s * 0.58, 0.81, 0), PaperKit.lin(tone))
			var low := Vector3(0, -0.05, 0)
			b.quad(a[0] + low, a[1] + low, a[2] + low, a[3] + low, Vector3(-s * 0.42, -0.9, 0), PaperKit.lin(c.darkened(0.34)))
			b.quad(a[3] + low, a[2] + low, a[4] + low, a[5] + low, Vector3(-s * 0.58, -0.81, 0), PaperKit.lin(c.darkened(0.3)))
			var mid: Vector3 = ((a[0] + a[1]) as Vector3) * 0.5
			var hem := PaperKit.lin(Color("#a8584a") if k % 2 == 0 else Color("#5f7a68"))
			b.quad(a[0], a[1], mid + Vector3(0, -0.34, 0.3), mid + Vector3(0, -0.34, -0.3), Vector3(s, 0, 0), hem)
			b.quad(a[0], a[1], mid + Vector3(0, -0.34, 0.3), mid + Vector3(0, -0.34, -0.3), Vector3(-s, 0, 0), hem)
	b.skin = PaperKit.CARD
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.95, 0.2, 3.45]:
			Folds.strut(b, Vector3(s * 3.0, 0.2, z), Vector3(s * 3.0, 2.34, z), 0.12, wood)
			Folds.strut(b, Vector3(s * 3.05, 2.25, z), Vector3(s * 4.5, 0.0, z * 1.1), 0.045, Color("#efe3c8"))
			Folds.strut(b, Vector3(s * 4.45, -0.1, z * 1.1), Vector3(s * 4.62, 0.3, z * 1.12), 0.1, wood)
		# a folding chair each side of a low table
		var chair := Folds.at(s * 1.75, 0.35, 3.3, -s * 0.5)
		b.box(Vector3(0, 0.45, 0), Vector3(0.75, 0.08, 0.65), chair, Color("#7f9a68"))
		b.box(Vector3(0, 0.92, -0.36), Vector3(0.75, 0.7, 0.08), chair * Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3.ZERO), Color("#8fa878"))
		for e: float in [-0.36, 0.36]:
			Folds.strut(b, chair * Vector3(e, 0.0, -0.34), chair * Vector3(e, 0.75, 0.32), 0.07, wood)
			Folds.strut(b, chair * Vector3(e, 0.0, 0.32), chair * Vector3(e, 1.2, -0.4), 0.07, wood)
			b.box(Vector3(e, 0.76, -0.02), Vector3(0.1, 0.06, 0.7), chair, wood)
	for z: float in [-2.95, 3.45]:
		Folds.strut(b, Vector3(0, 0.2, z), Vector3(0, 4.5, z), 0.13, wood)
	Folds.lathe(b, Folds.at(0, 0.35, 3.3), [[0.3, 0.0], [0.08, 0.1], [0.08, 0.6], [0.5, 0.62], [0.5, 0.68], [0.0, 0.7]], [wood, wood, wood, Color("#c9a97e"), Color("#c9a97e")], 9)
	b.box(Vector3(0, 1.2, 3.3), Vector3(0.2, 0.32, 0.2), Folds.I, Color("#ffd98a"), Color(-1, 0, 0), true)
	b.box(Vector3(0, 1.4, 3.3), Vector3(0.3, 0.08, 0.3), Folds.I, Color("#4a3a2c"))
	b.box(Vector3(0, 2.6, -0.4), Vector3(0.26, 0.36, 0.26), Folds.I, Color("#ffd98a"), Color(-1, 0, 0), true)
	b.box(Vector3(0, 0.75, -1.2), Vector3(1.9, 0.5, 2.0), Folds.I, Color("#f4ead2"))
	b.box(Vector3(0, 0.98, -0.8), Vector3(1.96, 0.1, 1.2), Folds.I, Color("#4f7a7a"))
	for s: float in [-0.5, 0.5]:
		b.box(Vector3(s, 1.08, -1.9), Vector3(0.8, 0.22, 0.44), Folds.I, Color("#fbf5e8"))
	b.box(Vector3(1.55, 0.7, -1.7), Vector3(0.8, 0.7, 1.1), Folds.I, Color("#7a4a33"), Color("#8a5a3f"))      # a trunk with brass corners
	b.box(Vector3(1.55, 0.95, -1.13), Vector3(0.24, 0.2, 0.06), Folds.I, Color("#d8b04e"))
	return b.mesh()


## The lodge: a long thatched roof over a veranda full of guests.
func lodge() -> Mesh:
	var b := PaperKit.Builder.new(420)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.4, 0), Vector3(22, 1.2, 10), Folds.I, Color("#7f6d5c"), Color("#a5907a"))
	b.box(Vector3(0, 2.8, -2.0), Vector3(19, 3.8, 5.2), Folds.I, Color("#c9a97e"))
	b.skin = PaperKit.CARD
	Folds.thatch(b, Folds.at(0, 4.0, 0), 25.2, 13.6, 5.6, THATCH, 0.68, 6, 0.36)
	for s: float in [-1.0, 1.0]:      # windows in the roof, each under a brow of thatch
		var up := Folds.at(s * 5.6, 6.3, 4.6)
		b.box(Vector3(0, 0, -0.5), Vector3(2.4, 1.9, 1.8), up, Color("#c9a97e"))
		Folds.window(b, up * Folds.at(0, 0.0, 0.42), 1.5, 1.1, Color("#f4ead2"), true)
		Folds.thatch(b, up * Folds.at(0, 0.85, -0.5), 3.4, 3.2, 1.3, THATCH, 0.5, 2, 0.22)
	for k in 7:
		Folds.strut(b, Vector3(-10.2 + k * 3.4, 0.9, 4.6), Vector3(-10.2 + k * 3.4, 4.9, 4.9), 0.3, BARK[k % 3])
	b.box(Vector3(0, 1.9, 4.7), Vector3(20.6, 0.14, 0.14), Folds.I, BARK[1])
	for k in 5:
		Folds.window(b, Folds.at(-7.4 + k * 3.7, 2.8, 0.62), 1.5, 1.6, Color("#f4ead2"), true, Color("#6f8a5a")) if k != 2 else Folds.door(b, Folds.at(0, 1.0, 0.62), 1.8, 2.6, Color("#6b4a33"), Color("#f4ead2"))
		_guest(b, Folds.at(-8.6 + k * 4.2, 1.0, 3.5, 0.2 * (k - 2)), k, ["wave", "phone", "cheer", "point", "chat"][k])
	b.box(Vector3(0, 5.2, 6.4), Vector3(9.4, 1.4, 0.2), Folds.I, Color("#6b4a33"), Color("#8f7c6a"))
	Folds.letters(b, Folds.at(0, 5.2, 6.54), "SAFARI CAMP", 0.92, Color("#ffe6a8"), 0.08)
	b.hearths.append([Vector3(9.6, 10.9, -2.0), 0.7])
	b.skin = PaperKit.STONE
	Folds.lathe(b, Folds.at(9.6, -0.2, -2.0, PI * 0.25), [[1.9, 0.0], [1.6, 4.0], [1.15, 5.6], [1.05, 10.4]], [STONES[1], STONES[0], STONES[2]], 4)
	b.box(Vector3(9.6, 10.35, -2.0), Vector3(1.9, 0.3, 1.9), Folds.I, STONES[2])
	b.skin = PaperKit.CARD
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
	b.skin = PaperKit.CANVAS
	b.box(Vector3(0, 2.76, -0.5), Vector3(2.0, 0.12, 3.8), Folds.I, CANVAS[1], CANVAS[2])
	b.skin = PaperKit.CARD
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
	Folds.thatch(b, Folds.at(0, 7.3, 0), 5.6, 5.6, 2.3, THATCH, 0.0, 3, 0.24)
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
			if _track.terrain.at(p) > LEVEL - 1.1 or _wet.any(func(w: Array) -> bool: return p.distance_to(w[2]) < 4.0) or _track.clearance(p) < Track.WIDTH * 0.5 + 5.4:
				continue
			_wet.append([node, k, p, rng.randf() * TAU, (1.25 if kind == "hippo" else 1.3) * rng.randf_range(0.85, 1.1), rng.randf() * TAU, 1.12 if kind == "hippo" else 0.42])
			k += 1
		while k < many:
			Herd.pose(node, k, Herd.AWAY, 0.0, 0.0, 0.0)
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
	_tree.chased = chased
	_tree.update(delta, car)
	_herd.update(delta, car, quiet)
	near_sound("hooves", car, _herd.heart(), 70.0, -6.0 - 40.0 * (1.0 - _herd.thunder()), quiet, delta)
	if _balloon:
		_balloon.position = Vector3(40.0 + sin(_clock * 0.021) * 150.0, 24.0 + sin(_clock * 0.3) * 1.2, 66.0 + cos(_clock * 0.027) * 18.0)
		_balloon.rotation.y = _clock * 0.05
	if car.pos.distance_to(Vector2(130, 130)) < 170.0:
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
