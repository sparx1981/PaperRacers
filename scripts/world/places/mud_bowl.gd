extends Place
## Mud Bowl: a supercross pit dug out of the clay, with a bank of people all round it, floodlights, monster trucks
## and brown puddles.

const CLAY := [Color("#a3744a"), Color("#996b43"), Color("#ad7d52"), Color("#8c613c")]
const PAINT := [Color("#d8402c"), Color("#f0a92e"), Color("#2f7fa8"), Color("#5f9a45"), Color("#8a4fa0")]

var _mist: Array = []


static func look() -> Dictionary:
	return {"low": 0.12, "bank": 1.3, "strata": 0.35, "patchy": 0.2, "road": Color("#c4986a"), "loam": Color("#94683f"), "under": [Color("#86603c"), Color("#7a5635")], "ends": Color("#7a5635"), "mud": Color("#6b4527"),
		"boards": [Color("#a87a4c"), Color("#9a6d42"), Color("#b58656")], "kerb": [Color("#d8402c"), Color("#e8dcc4")], "wall": [Color("#d8402c"), Color("#e8dcc4"), Color("#f0a92e")], "legs": "timber", "rut": Color("#3a2413"), "dust": Color("#a07850"),
		"sky": {"rain": [Color("#f2dcb8"), 0.82, Color("#cfcbd0"), 0.50, Color("#8d8f98"), Color("#6a5a5c")]}}


static func rim(p: Vector2) -> float:      # how far outside the pit's floor
	return maxf(maxf(-66.0 - p.x, p.x - 192.0), maxf(-15.0 - p.y, p.y - 126.0))


static func land(p: Vector2, t: Terrain) -> float:
	var d := rim(p)
	var h := t.fine(p) * 0.5 + t.roll(p) * 0.7
	# Heaps left by the diggers between the lanes.
	for m: Array in [[20, 22, 9, 2.4], [48, 20, 8, 1.8], [104, 18, 8, 2.2], [30, 50, 9, 2.6], [-22, 40, 8, 2.2], [116, 54, 8, 2.0], [148, 54, 7, 1.8], [100, 90, 7, 1.8], [40, 92, 10, 2.8], [140, 90, 6, 1.6], [-22, 74, 7, 2.0]]:
		h = maxf(h, float(m[3]) * (1.0 - smoothstep(0.2, 1.0, p.distance_to(Vector2(m[0], m[1])) / float(m[2]))) + t.fine(p) * 0.3)
	# The bank, cut into three broad steps for the seats, then a rim with a road along it.
	var up := 0.0
	for k in 3:
		up += smoothstep(k * 7.5, k * 7.5 + 2.6, d) * 2.7
	h = lerpf(h, up, smoothstep(0.0, 1.0, d))
	return h - smoothstep(40.0, 80.0, d) * 7.0 + smoothstep(34.0, 60.0, d) * t.roll(p) * 6.0


func make() -> void:
	ground(_world.sand(), func(p: Vector2, h: float, n: Vector3) -> Color:
		var d := rim(p)
		if d > 26.0:
			return [Color("#6f7a3a"), Color("#7d8742"), Color("#646f34")][_rng.randi() % 3]
		if n.y < 0.72:
			return CLAY[3]
		if d > 1.0:
			return CLAY[2].lerp(Color("#7d8742"), 0.35 if _rng.randf() < 0.4 else 0.1)
		return CLAY[_rng.randi() % 3].lerp(CLAY[3], clampf(0.4 - h * 0.35, 0.0, 0.7)))
	# Standing water in the low places.
	var b := PaperKit.Builder.new(4)
	for q: Array in [[8, 30, 5.0], [60, 24, 4.2], [128, 20, 5.0], [90, 54, 4.4], [16, 56, 4.0], [156, 20, 3.4], [-26, 20, 4.4], [118, 90, 3.6], [60, 94, 4.0], [22, 88, 3.6], [-24, 92, 3.8], [-58, 60, 3.0]]:
		var c := Vector2(q[0], q[1])
		var y := -99.0
		for k in 8:
			y = maxf(y, _track.ground(c + Vector2.from_angle(TAU * k / 8.0) * float(q[2]) * 0.5))
		if _track.clearance(c) < Track.WIDTH * 0.5 + float(q[2]) + 0.5:
			continue
		var n := 14
		for k in n:
			var r0: float = float(q[2]) * (0.82 + 0.2 * sin(k * 2.1 + c.x))
			var r1: float = float(q[2]) * (0.82 + 0.2 * sin(((k + 1) % n) * 2.1 + c.x))
			var a := TAU * k / n
			var e := TAU * (k + 1) / n
			var col := PaperKit.lin(Color("#d8b48a"))
			b.tri3(Vector3(c.x, y + 0.08, c.y), Vector3(c.x + cos(a) * r0, y + 0.08, c.y + sin(a) * r0), Vector3(c.x + cos(e) * r1, y + 0.08, c.y + sin(e) * r1), Vector3.UP, col, col, col)
	_hoardings()
	var m := _world.sea(0.0)
	m.set_shader_parameter("bed_rect", Vector4.ZERO)
	add(b, m, false)


## Painted boards all round the foot of the bank, with stripes, stars and chequers, and flags above them.
func _hoardings() -> void:
	var b := PaperKit.Builder.new(5)
	var cream := Color("#e8dcc4")
	var ring := [Vector2(-64.5, -13.5), Vector2(190.5, -13.5), Vector2(190.5, 124.5), Vector2(-64.5, 124.5)]
	var n := 0
	for side in 4:
		var a: Vector2 = ring[side]
		var c: Vector2 = ring[(side + 1) % 4]
		var way := (c - a).normalized()
		var d := 3.0
		while d < a.distance_to(c) - 3.0:
			var p := a + way * d
			d += 6.2
			n += 1
			if _track.clearance(p) < Track.WIDTH * 0.5 + 2.5:
				continue
			var xf := Folds.at(p.x, _track.ground(p), p.y, atan2(-way.y, way.x))
			var col: Color = PAINT[n % 5]
			b.box(Vector3(0, 0.95, 0), Vector3(6.0, 1.9, 0.2), xf, col, col.lightened(0.15))
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(0, 0.95 + s * 0.82, 0), Vector3(6.04, 0.16, 0.26), xf, cream)
			match n % 4:
				0:
					for k in 12:
						for q in 2:
							b.box(Vector3(-2.75 + k * 0.5, 0.7 + q * 0.5, 0), Vector3(0.5, 0.5, 0.26), xf, cream if (k + q) % 2 else Color("#2f2c30"))
				1:
					for k in 5:
						b.box(Vector3(-2.2 + k * 1.1, 0.95, 0), Vector3(0.5, 1.3, 0.26), xf, cream)
				2:
					b.box(Vector3(0, 0.95, 0), Vector3(4.6, 0.7, 0.26), xf, cream)
					for k in 7:
						b.box(Vector3(-1.9 + k * 0.62, 0.95, 0), Vector3(0.4, 0.4 - 0.12 * (k % 2), 0.3), xf, col.darkened(0.15))
				3:
					for k in 3:      # tyres, one after another
						for s: float in [-0.14, 0.14]:
							Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * signf(s)), Vector3(-1.8 + k * 1.8, 0.95, s)), [[0.6, 0.0], [0.3, 0.02], [0.0, 0.03]], [cream, col.darkened(0.3)], 10, 0.0)
			if n % 2 == 0:
				Folds.strut(b, xf * Vector3(3.05, 0, 0), xf * Vector3(3.05, 4.6, 0), 0.1, Color("#c9ced2"))
				b.box(Vector3(3.75, 4.0, 0), Vector3(1.3, 0.9, 0.05), xf, PAINT[(n + 2) % 5])
				b.box(Vector3(3.75, 4.0, 0), Vector3(1.3, 0.28, 0.08), xf, cream)
	add(b)


func biomes() -> Array:
	return [{"tall": ["tyres1"], "low": ["tyres0", "clod0", "flag0", "cone", "clod2", "hay", "drum", "plank", "tread", "panel", "jack", "tuft1"], "open": 0.12}, {"tall": ["tyres1"], "low": ["tread", "clod0", "tuft1", "flag1", "clod2", "tuft0", "fern0", "wreck", "panel", "tyres0"], "open": 0.14}]


func biome_at(p: Vector2) -> Variant:
	var d := rim(p)
	if d > 26.0:
		return {"tall": ["spruce0", "oak0", "spruce1"], "low": ["bush5", "tuft0", "fern0"], "open": 0.0}
	return {} if d > -3.0 else null


func library(lib: Dictionary) -> void:
	for k in 3:
		lib["clod%d" % k] = Folds.heap(200 + k, 0.7 + 0.35 * k, 0.4 + 0.16 * k, CLAY)
	for k in 2:
		var b := PaperKit.Builder.new(k)
		for i in [3, 7][k]:
			_tyre(b, Vector3([0.0, 1.25, 0.6, 0.62, 0.0, 1.25, 0.62][i], [0.0, 0.0, 0.0, 0.42, 0.42, 0.42, 0.84][i], [0.0, 0.0, 1.05, 0.4, 0.0, 0.05, 0.4][i]), [Color("#2f2c30"), Color("#e0d6c4"), Color("#d8402c")][(i + k) % 3])
		lib["tyres%d" % k] = b.mesh()
	var c := PaperKit.Builder.new(9)
	c.box(Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.6), Folds.I, Color("#33302f"))
	Folds.lathe(c, Folds.I, [[0.24, 0.1], [0.17, 0.35], [0.12, 0.6], [0.05, 0.85], [0.0, 0.86]], [Color("#ee6a28"), Color("#ece4d2"), Color("#ee6a28")], 8)
	lib["cone"] = c.mesh()
	var h := PaperKit.Builder.new(10)
	h.box(Vector3(0, 0.35, 0), Vector3(1.4, 0.7, 0.75), Folds.I, Color("#c9a043"), Color("#dcb95a"))
	for x: float in [-0.35, 0.35]:
		h.box(Vector3(x, 0.355, 0), Vector3(0.07, 0.73, 0.78), Folds.I, Color("#8a5a3b"))
	lib["hay"] = h.mesh()
	var d := PaperKit.Builder.new(11)
	Folds.lathe(d, Folds.I, [[0.36, 0.0], [0.36, 0.34], [0.39, 0.38], [0.36, 0.42], [0.36, 0.95], [0.0, 0.94]], [Color("#2f7fa8"), Color("#26668a"), Color("#26668a"), Color("#2f7fa8"), Color("#4f97ba")], 11)
	lib["drum"] = d.mesh()
	for k in 2:
		var f := PaperKit.Builder.new(12)
		Folds.strut(f, Vector3.ZERO, Vector3(0, 2.6, 0), 0.09, Color("#e8dcc4"))
		for q in 3:
			f.box(Vector3(0.42, 2.35 - q * 0.42, 0), Vector3(0.8 - q * 0.06, 0.42, 0.04), Folds.I, [PAINT[k * 2], Color("#e8dcc4"), PAINT[k * 2 + 1]][q])
		lib["flag%d" % k] = f.mesh()
	var pl := PaperKit.Builder.new(13)
	for k in 5:
		pl.box(Vector3(0, 0.08 + 0.02 * (k % 2), -1.0 + k * 0.5), Vector3(2.8, 0.1, 0.44), Folds.at(0.1 * sin(k * 2.0), 0, 0, 0.06 * sin(k * 3.0)), Color("#b98a58").darkened(0.08 * (k % 3)))
	lib["plank"] = pl.mesh()
	var tr := PaperKit.Builder.new(14)      # a print left by a great tyre
	for k in 9:
		for s: float in [-1.0, 1.0]:
			tr.box(Vector3(s * 0.42, 0.03, -2.2 + k * 0.55), Vector3(0.75, 0.05, 0.22), Transform3D(Basis(Vector3.UP, s * 0.45), Vector3.ZERO), Color("#6d4a2c"))
	lib["tread"] = tr.mesh()
	var pa := PaperKit.Builder.new(15)      # a door and a bonnet that came off somebody's car
	pa.wear = 0.35
	pa.skin = PaperKit.TIN
	pa.box(Vector3.ZERO, Vector3(1.3, 0.08, 0.95), Transform3D(Basis.from_euler(Vector3(0.12, 0.4, 0.1)), Vector3(0, 0.14, 0)), PAINT[0], PAINT[0].lightened(0.1))
	pa.box(Vector3(0, 0.06, 0), Vector3(0.36, 0.05, 0.95), Transform3D(Basis.from_euler(Vector3(0.12, 0.4, 0.1)), Vector3(0, 0.14, 0)), Color("#e8dcc4"))
	pa.box(Vector3.ZERO, Vector3(1.1, 0.07, 0.7), Transform3D(Basis.from_euler(Vector3(-0.5, -0.7, 0.0)), Vector3(0.75, 0.32, 0.75)), PAINT[2])
	lib["panel"] = pa.mesh()
	var ja := PaperKit.Builder.new(16)      # tool chest, trolley jack and a wheel leaning on it
	ja.skin = PaperKit.TIN
	ja.box(Vector3(0, 0.45, 0), Vector3(1.1, 0.7, 0.55), Folds.I, Color("#c23a2c"), Color("#d8584a"))
	for y: float in [0.25, 0.45, 0.66]:
		ja.box(Vector3(0, y, 0.285), Vector3(0.95, 0.15, 0.03), Folds.I, Color("#a82f24"))
		ja.box(Vector3(0, y, 0.31), Vector3(0.4, 0.04, 0.04), Folds.I, Color("#c9ced2"))
	ja.box(Vector3(1.2, 0.14, 0.2), Vector3(0.4, 0.16, 1.1), Folds.I, Color("#2f7fa8"))
	Folds.strut(ja, Vector3(1.2, 0.2, 0.6), Vector3(1.2, 0.9, 1.3), 0.07, Color("#c9ced2"))
	ArenaKit.wheel(ja, Vector3(-0.85, 0.42, 0.1), 0.42, 0.28)
	lib["jack"] = ja.mesh()
	var wr := PaperKit.Builder.new(17)      # what is left of an old banger, up to its sills in it
	wr.wear = 0.15
	wr.skin = PaperKit.TIN
	var tilt := Transform3D(Basis.from_euler(Vector3(0.07, 0.0, -0.1)), Vector3(0, 0.3, 0))
	wr.prism([Vector2(-1.9, 0.0), Vector2(1.9, 0.0), Vector2(1.85, 0.5), Vector2(0.8, 0.62), Vector2(-1.2, 0.62), Vector2(-1.9, 0.55)], -0.8, 0.8, tilt, PAINT[3])
	wr.prism([Vector2(-1.1, 0.6), Vector2(0.75, 0.6), Vector2(0.2, 1.12), Vector2(-0.8, 1.12)], -0.7, 0.7, tilt, Color("#26242a"), {2: PAINT[3].darkened(0.1)})
	for x: float in [-0.72, 0.72]:
		for z: float in [0.75, -1.1]:
			Folds.strut(wr, tilt * Vector3(x, 0.6, z), tilt * Vector3(x, 1.14, 0.2 if z > 0.0 else -0.8), 0.09, PAINT[3])
	wr.box(Vector3(0.1, 0.72, 1.3), Vector3(1.4, 0.06, 0.95), tilt * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.35, -0.35)), PAINT[1])
	ArenaKit.wheel(wr, Vector3(-0.85, 0.3, 1.2), 0.36, 0.24)
	lib["wreck"] = wr.mesh()


static func _tyre(b: PaperKit.Builder, at: Vector3, col: Color) -> void:
	Folds.lathe(b, Transform3D(Basis(), at), [[0.34, 0.03], [0.5, 0.0], [0.62, 0.1], [0.62, 0.32], [0.5, 0.42], [0.32, 0.38], [0.28, 0.2]], [col.darkened(0.2), col.darkened(0.1), col, col.lightened(0.05), col.lightened(0.12), col.darkened(0.45)], 12, 0.08)


func dress() -> void:
	# The bank: bays of seats on each step, all the way round, facing in.
	var bays: Array = []
	for k in 9:
		bays.append(bleacher(3, 9.4, k, [Color("#8a6a4a"), Color("#6a7480")][k % 2], PAINT[k % PAINT.size()]))
	var n := 0
	var laid := [0]
	var lay := func(p: Vector2, yaw: float) -> void:
		var bay: Node3D = bays[laid[0] * 4 % 9].duplicate()
		var back := -Vector2(sin(yaw), cos(yaw))
		var y := -99.0      # high enough that no row is under the bank it stands on
		for r in 4:
			for x: float in [-4.6, 0.0, 4.6]:
				y = maxf(y, _track.ground(p + back * r * 0.95 + back.orthogonal() * x) - 0.45 - 0.62 * r)
		stand(bay, p, yaw, 5.0, 0.7, y)
		laid[0] += 1
	for tier in 2:
		var d := 3.2 + tier * 7.5
		var x := -58.0 + tier * 4.0
		while x < 188.0:
			if tier == 0 or n % 3 != 0:
				lay.call(Vector2(x, -15.0 - d), 0.0)
				lay.call(Vector2(x, 126.0 + d), PI)
			else:
				n += 1
			x += 10.8
		var z := -6.0
		while z < 122.0:
			lay.call(Vector2(-66.0 - d, z), PI * 0.5)
			lay.call(Vector2(192.0 + d, z), -PI * 0.5)
			z += 10.8
	for bay: Node3D in bays:
		bay.queue_free()
	for p: Vector2 in [Vector2(-22, 22), Vector2(34, 22), Vector2(90, 20), Vector2(144, 20), Vector2(20, 92), Vector2(92, 54), Vector2(130, 90), Vector2(-26, 58)]:
		put(_floodlight(), p, 0.0, 2.2, 0.85)
		glow(Vector3(p.x, _track.ground(p) + 13.0, p.y), 8.0, Color("#ffe9b8"), 2.8)
	for t: Array in [[Vector2(-10, 40), 0.5, 0], [Vector2(50, 100), -0.6, 1], [Vector2(180, 50), 1.2, 2], [Vector2(-24, 26), 2.2, 3], [Vector2(50, 30), 0.3, 4]]:
		var room := _track.clearance(t[0], true) > 17.0
		stand(kit("monster", t[2], room), t[0], t[1], 8.0 if room else 4.2, 0.8)
	stand(kit("lorry", 2), Vector2(34, -11.5), PI * 0.5, 4.0, 0.7)
	stand(kit("van", 4), Vector2(56, 21), 0.8, 3.0, 0.7)
	stand(kit("camera", 1), Vector2(100, 58), PI, 1.8, 0.8)
	stand(kit("camera", 3), Vector2(-26, 90), PI * 0.5, 1.8, 0.8)
	put(Works.digger(_mat, Color("#f0a92e"), 1.0, CLAY, 2.0), Vector2(24, 26), 0.8, 4.0, 0.8)
	put(Works.digger(_mat, Color("#d8702c"), 1.0, CLAY, 7.0), Vector2(118, 54), -2.2, 4.0, 0.8)
	# The pits in the middle: team tents in their colours, crushed cars, a ramp for show and gantries of flags.
	for t: Array in [[Vector2(12, 24), 0.2, 0], [Vector2(-2, 58), -0.3, 2], [Vector2(28, 56), 0.1, 3], [Vector2(132, 21), 0.0, 1], [Vector2(102, 88), 0.3, 4], [Vector2(-24, 52), 1.4, 1], [Vector2(150, 92), -0.4, 2], [Vector2(22, 96), 0.2, 0]]:
		put(_tent(PAINT[t[2]]), t[0], t[1], 5.0, 0.7)
	for t: Array in [[Vector2(48, 18), 0.3, 1], [Vector2(12, 40), 1.2, 4], [Vector2(104, 20), -0.4, 2], [Vector2(56, 90), 0.6, 5], [Vector2(-24, 74), 0.0, 3]]:
		put(_crushed(t[2]), t[0], t[1], 4.0, 0.7)
	put(_show_ramp(), Vector2(40, 40), 0.4, 5.0, 0.8)
	put(_show_ramp(), Vector2(132, 54), -1.2, 5.0, 0.8)
	put(_wheelmark(), Vector2(38, 91), 0.0, 5.0, 0.9)
	across(kit("arch", 2), 34, 0)
	across(kit("arch", 5), -46, 26)
	across(kit("arch", 3), 160, 108)
	var pal := scenery._palette(4)
	for k in 10:
		_small(scenery._variant("flag", pal, k), Vector2(62 + k * 6.4, 8.6), PI)
	trackside([[112, 10, PI], [60, 82, -0.6], [-12, 60, 0.4]], [])


## A team's pit: a peaked awning in its colour, a car's worth of tyres, tool chests and two mechanics.
func _tent(col: Color) -> Mesh:
	var b := PaperKit.Builder.new(24)
	var cream := Color("#e8dcc4")
	for x: float in [-3.0, 3.0]:
		for z: float in [-2.2, 2.2]:
			Folds.strut(b, Vector3(x, 0, z), Vector3(x, 2.5, z), 0.14, Color("#c9ced2"))
	Folds.hip(b, Folds.at(0, 2.5, 0), 6.8, 5.2, 2.0, [col, cream, col, cream], 0.0, 6)
	for k in 14:
		b.box(Vector3(-3.2 + k * 0.49, 2.36, 2.62), Vector3(0.47, 0.4 + 0.12 * (k % 2), 0.05), Folds.I, col if k % 2 else cream)
		b.box(Vector3(-3.2 + k * 0.49, 2.36, -2.62), Vector3(0.47, 0.4 + 0.12 * (k % 2), 0.05), Folds.I, col if k % 2 else cream)
	b.box(Vector3(0, 1.1, -2.2), Vector3(6.0, 2.2, 0.08), Folds.I, col.darkened(0.12))
	b.box(Vector3(0, 1.3, -2.14), Vector3(4.0, 0.8, 0.06), Folds.I, cream)
	b.box(Vector3(2.0, 0.5, -1.2), Vector3(1.4, 1.0, 0.7), Folds.I, Color("#c9402f"), Color("#d85a44"))
	for k in 3:
		b.box(Vector3(2.0, 0.25 + k * 0.28, -0.83), Vector3(1.2, 0.05, 0.04), Folds.I, cream)
		_tyre(b, Vector3(-2.2, k * 0.42, -0.9), Color("#2f2c30"))
		_tyre(b, Vector3(3.9, k * 0.42, 1.4), Color("#2f2c30"))
	for k in 2:
		Folds.person(b, Folds.at(-0.8 + k * 1.8, 0, 0.3 + k * 0.8, k * 1.4), col, Color("#3b4252"), Color("#e8bf98"), cream)
	Folds.strut(b, Vector3(-3.4, 0, 2.6), Vector3(-3.4, 5.4, 2.6), 0.1, Color("#c9ced2"))
	b.box(Vector3(-2.7, 4.7, 2.6), Vector3(1.4, 1.2, 0.05), Folds.I, col)
	b.box(Vector3(-2.7, 4.7, 2.6), Vector3(1.0, 0.3, 0.08), Folds.I, cream)
	return b.mesh()


## A row of flattened bangers for the monster trucks to climb over.
func _crushed(k: int) -> Mesh:
	var b := PaperKit.Builder.new(25)
	b.wear = 1.0
	for q in 3:
		var c: Color = PAINT[(k + q * 2) % 5].lerp(Color("#8a7a68"), 0.2)
		var xf := Folds.at(-2.5 + q * 2.5, 0.06 * q, 0.2 * sin(q * 3.0), 0.08 * sin(q * 2.0 + k))
		b.prism(PackedVector2Array([Vector2(-2.2, 0.35), Vector2(-2.2, 0.95), Vector2(-1.1, 1.0), Vector2(-0.6, 1.25), Vector2(0.5, 1.12), Vector2(1.0, 0.9), Vector2(2.2, 0.8), Vector2(2.2, 0.35)]), -0.95, 0.95, xf, c)
		b.box(Vector3(0, 1.13, 0.0), Vector3(1.5, 0.08, 1.0), xf * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), Color("#2f3a44"))
		for s: float in [-0.95, 0.95]:
			for z: float in [-1.4, 1.4]:
				ArenaKit.wheel(b, xf * Vector3(s, 0.34, z), 0.36, 0.24, Color("#8a8f96"))
			b.box(Vector3(s * 0.7, 0.75, 2.22), Vector3(0.34, 0.2, 0.06), xf, Color("#f0e2b8"))
	return b.mesh()


## A plank ramp up to a chequered top, for the show between races.
func _show_ramp() -> Mesh:
	var b := PaperKit.Builder.new(26)
	b.skin = PaperKit.PLANKS
	b.prism(PackedVector2Array([Vector2(-6.0, 0.0), Vector2(2.0, 3.0), Vector2(4.4, 3.0), Vector2(4.4, 0.0)]), -2.6, 2.6, Folds.I, Color("#8a5a34"))
	for k in 14:
		var u := (k + 0.5) / 14.0
		b.box(Vector3(0, 3.0 * u + 0.06, -6.0 + 8.0 * u), Vector3(5.4, 0.1, 0.55), Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3.ZERO), Color("#c49a66").darkened(0.07 * (k % 3)))
	for k in 8:
		for q in 3:
			b.box(Vector3(-2.36 + k * 0.675, 3.06, 2.4 + q * 0.8), Vector3(0.67, 0.08, 0.8), Folds.I, Color("#2f2c30") if (k + q) % 2 else Color("#e8dcc4"))
	for s: float in [-1.0, 1.0]:
		for k in 4:
			b.box(Vector3(s * 2.65, 0.4 + k * 0.62, 1.4 + k * 0.4), Vector3(0.08, 0.5, 5.6 - k * 1.1), Folds.I, PAINT[0] if k % 2 else Color("#e8dcc4"))
		Folds.strut(b, Vector3(s * 2.6, 3.0, 4.3), Vector3(s * 2.6, 6.2, 4.3), 0.12, Color("#c9ced2"))
	Folds.bunting(b, Vector3(-2.6, 6.1, 4.3), Vector3(2.6, 6.1, 4.3), 0.5, 7, PAINT)
	return b.mesh()


func _floodlight() -> Mesh:
	var b := PaperKit.Builder.new(21)
	b.wear = 0.5
	var steel := Color("#77828c")
	b.box(Vector3(0, 0.5, 0), Vector3(1.8, 1.2, 1.8), Folds.I, Color("#8f8a82"))
	for s: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		Folds.strut(b, Vector3(s[0] * 0.7, 0.8, s[1] * 0.7), Vector3(s[0] * 0.3, 12.0, s[1] * 0.3), 0.16, steel)
	for k in 7:
		var r := 0.66 - k * 0.05
		var y := 1.4 + k * 1.5
		Folds.strut(b, Vector3(-r, y, r), Vector3(r, y + 1.4, r), 0.08, steel.lightened(0.15))
		Folds.strut(b, Vector3(r, y, -r), Vector3(-r, y + 1.4, -r), 0.08, steel.lightened(0.15))
		Folds.strut(b, Vector3(r, y, r), Vector3(r, y + 1.4, -r), 0.08, steel.lightened(0.15))
	for side in 4:      # a rack facing each way
		var xf := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0, 13.0, 0)) * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0, 0.9))
		b.box(Vector3.ZERO, Vector3(2.6, 1.7, 0.2), xf, Color("#33363d"))
		for k in 6:
			b.box(Vector3(-0.8 + (k % 3) * 0.8, -0.38 + (k / 3) * 0.76, 0.14), Vector3(0.6, 0.56, 0.1), xf, Color("#fff4d8"), Color(-1, 0, 0), true)
	return b.mesh()


## The bowl's own monument: a giant golden tyre on a heap of clay.
func _wheelmark() -> Mesh:
	var b := PaperKit.Builder.new(23)
	Folds.lathe(b, Folds.I, [[4.2, -0.6], [3.4, 0.7], [2.2, 1.3], [0.0, 1.5]], [CLAY[1], CLAY[0], CLAY[2]], 9, 0.12)
	var xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.35), Vector3(0, 4.1, -0.6))
	Folds.lathe(b, xf, [[1.5, 0.1], [2.4, 0.0], [2.9, 0.3], [2.9, 1.1], [2.4, 1.4], [1.5, 1.3], [1.4, 0.7]], [Color("#dcae3c"), Color("#f0c23c"), Color("#c99a2e"), Color("#f0c23c"), Color("#ffd86a"), Color("#8a6a20")], 18, 0.1)
	for k in 18:
		var a := TAU * k / 18.0
		b.box(Vector3(cos(a) * 2.95, 0.7, sin(a) * 2.95), Vector3(0.4, 0.8, 0.4), xf * Transform3D(Basis(), Vector3.ZERO), Color("#a87f22"))
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["crowd", Sfx.loop("crowd")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	if _sounds.has("crowd"):
		_sounds.crowd.loud = move_toward(_sounds.crowd.loud, -80.0 if quiet else -15.0, delta * 40.0)
