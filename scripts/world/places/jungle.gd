extends Place
## Jungle Temple: green rain, a brown river far below a rope bridge, a stepped temple swallowed by leaves, great stone
## heads, burning braziers, and a road that runs behind a waterfall.

const RIVER := -1.6
const STONE := [Color("#b0a88c"), Color("#9f987e"), Color("#c0b89c")]
const MOSS := Color("#6d8a3e")
const LEAF := [Color("#3f8a45"), Color("#2f7340"), Color("#5aa04a")]
const FALL := Vector2(75, 54)

var _veils: Array = []      # [material, x from, x to, z]
var _flames: Array = []
var _birds: Array = []


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 2.6, "sea": RIVER, "strata": 0.4, "patchy": 0.4, "road": Color("#8b7452"), "loam": Color("#6f5c38"), "under": [Color("#7d7560"), Color("#6f6854")], "ends": Color("#6f6854"), "mud": Color("#5e4526"),
		"rail": "rope", "rail_cols": [Color("#a8834f"), Color("#8a6a3f"), Color("#c2a06a")], "legs": "none", "leg_col": Color("#6f4a2c"), "boards": [Color("#9a7248"), Color("#8a6540"), Color("#a87e52"), Color("#7d5a38"), Color("#93703f")],
		"wall": [Color("#8d8f7c"), Color("#7e8270"), Color("#9b9c88")], "kerb": [Color("#b5563a"), Color("#d8c9a0")], "rut": Color("#3f2c16"), "dust": Color("#8f7d55"), "lamps": false,
		"paving": {"flags": {"cols": [Color("#8a8b78"), Color("#7f816e"), Color("#949580"), Color("#77796a")], "long": 1.5, "joint": Color("#56604a"), "grip": 0.95}},
		"sky": {"rain": [Color("#e4e8c8"), 0.70, Color("#b6d0bc"), 0.50, Color("#6f9088"), Color("#4f6858")]}}


static func river(p: Vector2, t: Terrain) -> float:     # how far from the river's edge; less than nothing in it
	var x := 76.0 + sin(p.y * 0.045) * 4.0
	var half := 12.0 + smoothstep(100.0, 80.0, p.y) * 4.0
	if p.y < 68.0:
		return maxf(absf(p.x - x) - half, 66.0 - p.y + t.fine(p) * 3.0)
	return absf(p.x - x) - half + t.fine(p) * 4.0


static func land(p: Vector2, t: Terrain) -> float:
	var steps := [[-40.0, 1.0], [0.0, 0.0], [54.0, 2.2], [84.0, 6.0], [108.0, 8.6], [154.0, 10.2], [186.0, 15.0], [230.0, 20.0]]
	var h: float = steps[-1][1]
	for k in steps.size() - 1:
		if p.y < steps[k + 1][0]:
			h = lerpf(steps[k][1], steps[k + 1][1], clampf(inverse_lerp(steps[k][0], steps[k + 1][0], p.y), 0.0, 1.0))
			break
	h += maxf(t.roll(p), -0.3) * 6.0 + smoothstep(14.0, 80.0, t.out(p)) * (9.0 + t.roll(p * 0.8) * 8.0)
	h = maxf(h, -0.4)
	if p.distance_to(Vector2(28, 27)) < 34.0:
		h = lerpf(0.2, h, smoothstep(18.0, 34.0, p.distance_to(Vector2(28, 27))))
	if p.distance_to(Vector2(132, 131)) < 26.0:
		h = lerpf(9.6, h, smoothstep(14.0, 26.0, p.distance_to(Vector2(132, 131))))
	return lerpf(-4.0, h, smoothstep(-2.0, 2.6, river(p, t)))


func make() -> void:
	var green := [Color("#5f8a3c"), Color("#547f38"), Color("#6c9644"), Color("#4b7534")]
	var rock := [Color("#857c66"), Color("#776f5b"), Color("#938a72")]
	ground(_world.woodland(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.62:
			return rock[_rng.randi() % 3].lerp(MOSS, 0.25 if _rng.randf() < 0.3 else 0.0)
		if h < RIVER + 0.7:
			return Color("#9a8557")
		return green[_rng.randi() % 4].lerp(Color("#8a7443"), smoothstep(0.16, 0.3, _track.terrain.roll(p * 2.0)) * 0.6))
	water(RIVER, func(p: Vector2) -> Color:
		return Color("#a8d4b0").lerp(Color("#7cc0b4"), smoothstep(0.0, -9.0, river(p, _track.terrain))))
	var b := PaperKit.Builder.new(3)
	_fall_rock(b)
	_river_head(b)
	add(b)
	var m := curtain(Vector3(66, 13.6, 48.6), Vector3(86, 13.6, 48.6), Vector3(0, 0, 19), RIVER + 0.1, Color("#9fd4cc"))
	_veils.append(m)
	for q: Array in [[Vector3(63.6, 11.2, 183), Vector3(90.4, 11.2, 183), Vector3(0, 0, -4)]]:
		curtain(q[0], q[1], q[2], RIVER + 0.1, Color("#9fd4cc"))
	# Side falls into the ravine below the rope bridge.
	for z: float in [132.0, 171.0]:
		var x := 76.0 + sin(z * 0.045) * 4.0
		curtain(Vector3(x - 15.5, 9.0, z - 2.5), Vector3(x - 15.5, 9.0, z + 2.5), Vector3(4, 0, 0), RIVER + 0.1, Color("#9fd4cc"))
	_foam([Vector4(76, 68.5, 11, 2.4), Vector4(77, 178, 14, 2.6), Vector4(64, 132, 3, 3), Vector4(66, 171, 3, 3)])


## White paper ripples where falling water lands.
func _foam(at: Array) -> void:
	var b := PaperKit.Builder.new(4)
	for f: Vector4 in at:
		for k in int(f.z * 2.6):
			var p := Vector2(f.x + _rng.randf_range(-f.z, f.z), f.y + _rng.randf_range(-f.w, f.w))
			Folds.lathe(b, Folds.at(p.x, RIVER + 0.02, p.y), [[_rng.randf_range(0.5, 1.3), 0.0], [_rng.randf_range(0.2, 0.5), 0.25], [0.0, 0.3]], [Color("#dcebe4"), Color("#c4ded8")], 7, 0.08)
	add(b, null, false)


## The overhang the road runs under: heaped rock on the right with a lip that throws the water clear over the cars.
func _fall_rock(b: PaperKit.Builder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for r in 5:
		for k in 9:
			var x := 56.0 + k * 4.8 + rng.randf_range(-0.8, 0.8)
			var edge_in := absf(x - 76.0) / 22.0
			var top := 13.2 - 7.0 * edge_in * edge_in - r * 0.5 + rng.randf_range(-0.6, 0.6)
			var z := 44.2 - r * 4.2 + rng.randf_range(-0.4, 0.4)
			var tone: Color = [Color("#7f7762"), Color("#8c846d"), Color("#736b57")][(k + r) % 3]
			var xf := Folds.at(x, 0, z, rng.randf_range(-0.2, 0.2))
			b.box(Vector3(0, top * 0.5 - 1.0, 0), Vector3(5.6, top + 2.0, 5.2), xf, tone, MOSS.lerp(tone, 0.25))
			b.box(Vector3(0.2, top * 0.32, 0.9), Vector3(5.0, top * 0.64, 4.4), xf, tone.darkened(0.08), tone.lightened(0.08))
	for k in 5:      # the lip
		var x := 66.0 + k * 5.0
		b.box(Vector3(x, 12.6 + 0.3 * (k % 2), 46.4), Vector3(5.3, 1.5, 5.6), Folds.at(0, 0, 0), [Color("#8c846d"), Color("#7f7762")][k % 2], MOSS)
	for k in 40:      # the top is broken rock and leaves, not a table
		var x := rng.randf_range(55.0, 97.0)
		var z := rng.randf_range(26.0, 45.0)
		if x > 64.5 and x < 87.5 and z > 28.0:
			continue
		var y := 13.2 - 7.0 * pow((x - 76.0) / 22.0, 2.0) - (44.2 - z) * 0.12
		if k % 2 == 0:
			Folds.lathe(b, Folds.at(x, y - 0.8, z, k), [[1.9, 0.0], [1.5, 1.2], [0.6, 1.9], [0.0, 2.0]], [Color("#8c846d"), Color("#736b57"), MOSS], 6, 0.14)
		else:
			Folds.fronds(b, Folds.at(x, y, z), k, 8, 2.4, 0.8, 1.6, LEAF, 1.5)
	var top := ShaderMaterial.new()      # the stream that feeds it
	top.shader = preload("res://shaders/water.gdshader")
	_world.materials.append(top)
	var w := PaperKit.Builder.new(5)
	w.quad(Vector3(68, 13.75, 26), Vector3(84, 13.75, 26), Vector3(86.5, 13.75, 49), Vector3(65.5, 13.75, 49), Vector3.UP, PaperKit.lin(Color("#a8d8cc")))
	add(w, top, false)
	for k in 14:      # creepers hanging from it
		var x := 57.0 + k * 2.9
		if x > 64.0 and x < 88.0:
			continue
		for q in 5:
			b.box(Vector3(x + 0.15 * sin(q), 6.6 - q * 0.9, 47.1), Vector3(0.5, 0.8, 0.12), Folds.I, LEAF[(k + q) % 3])


func _river_head(b: PaperKit.Builder) -> void:
	for k in 9:
		var x := 58.0 + k * 4.6
		var h := 11.0 + 2.0 * sin(k * 2.0) if k > 0 and k < 8 else 13.5
		b.box(Vector3(x, h * 0.5 - 2.0, 187.0 + 0.8 * cos(k * 3.0)), Vector3(4.9, h + 4.0, 7.0), Folds.I, [Color("#7f7762"), Color("#8c846d")][k % 2], MOSS)


func biomes() -> Array:
	return [
		{"tall": ["kapok0", "palm0", "banana0", "kapok1", "palm1"], "low": ["fern_big", "leafy0", "orchid0", "leafy1", "rubble", "fern_big"], "open": -0.32},
		{"tall": ["banana0", "palm1", "banana1"], "low": ["leafy0", "orchid1", "fern_big", "leafy1", "orchid0"], "open": -0.12},
		{"tall": ["kapok1", "kapok0", "banana1"], "low": ["fern_big", "rubble", "leafy1", "column"], "open": -0.2},
	]


func biome_at(p: Vector2) -> Variant:
	var d := river(p, _track.terrain)
	return {} if d < 0.5 else {"tall": [], "low": ["leafy0", "reed0", "fern_big"], "open": 9.0, "share": 0.7} if d < 5.0 and p.y < 100.0 else null


func spacing() -> float:
	return 1.35


func library(lib: Dictionary) -> void:
	for k in 2:
		lib["kapok%d" % k] = _kapok(k)
		var p := PaperKit.Builder.new(20 + k)
		var top := Vector3(0.7 - k * 1.2, 5.2 + k * 1.2, 0.3)
		Folds.bar(p, Vector3.ZERO, top * 0.5 + Vector3(0.25, 0, 0), 0.24, 0.18, [Color("#8a6a48"), Color("#7a5c3e")], 6, false)
		Folds.bar(p, top * 0.5 + Vector3(0.25, 0, 0), top, 0.18, 0.14, [Color("#94734e"), Color("#7a5c3e")], 6, false)
		Folds.fronds(p, Transform3D(Basis(), top), 30 + k, 9, 3.0, 0.85, 1.0, LEAF, 2.0)
		for q in 3:
			p.box(top + Vector3(cos(q * 2.1) * 0.3, -0.25, sin(q * 2.1) * 0.3), Vector3(0.32, 0.36, 0.32), Folds.I, Color("#7a4a28"))
		lib["palm%d" % k] = p.mesh()
		var n := PaperKit.Builder.new(40 + k)
		Folds.bar(n, Vector3.ZERO, Vector3(0, 1.7 + k * 0.6, 0), 0.22, 0.17, [Color("#7f9a4a"), Color("#6d8740")], 6, false)
		Folds.fronds(n, Folds.at(0, 1.6 + k * 0.6, 0), 50 + k, 7, 2.5, 0.95, 1.5, [Color("#6fb04a"), Color("#58994a"), Color("#86c055")], 1.4)
		for q in 5:
			n.box(Vector3(0.3, 1.5 + k * 0.6 - q * 0.13, 0.1 * (q % 2)), Vector3(0.4, 0.12, 0.34), Folds.at(0, 0, 0, q), Color("#e8c23a"))
		lib["banana%d" % k] = n.mesh()
		var l := PaperKit.Builder.new(60 + k)
		Folds.fronds(l, Folds.at(0, 0.05, 0), 70 + k, 7, 1.2 + 0.4 * k, 0.8, 0.9, [Color("#3f8a45"), Color("#57a04c"), Color("#2f7340")] if k == 0 else [Color("#7a3f6a"), Color("#4f8a4a"), Color("#96507e")], 1.1)
		lib["leafy%d" % k] = l.mesh()
		var o := PaperKit.Builder.new(80 + k)
		Folds.fronds(o, Folds.I, 90 + k, 5, 0.7, 0.3, 0.5, LEAF, 1.0)
		for q in 5:
			var a := q * 1.3
			Folds.strut(o, Vector3.ZERO, Vector3(cos(a) * 0.3, 0.9 + 0.1 * q, sin(a) * 0.3), 0.05, LEAF[1])
			Folds.lathe(o, Folds.at(cos(a) * 0.3, 0.85 + 0.1 * q, sin(a) * 0.3), [[0.05, 0.0], [0.26, 0.2], [0.0, 0.1]], [[Color("#e2508f"), Color("#f0803a")][k], Color("#f2d24a")], 5, 0.15)
		lib["orchid%d" % k] = o.mesh()
	var f := PaperKit.Builder.new(99)
	Folds.fronds(f, Folds.I, 98, 11, 1.7, 0.42, 1.1, [Color("#4f9a45"), Color("#3f8540"), Color("#69ad50")], 1.3)
	lib["fern_big"] = f.mesh()
	var r := PaperKit.Builder.new(97)
	for q in 5:
		Folds.block(r, Folds.at(cos(q * 1.9) * 0.9, 0.3 + 0.1 * (q % 2), sin(q * 1.9) * 0.8, q * 0.7), Vector3(1.0, 0.7, 0.8), STONE[q % 3], q)
	Folds.fronds(r, Folds.at(0.2, 0.5, 0.2), 96, 5, 0.8, 0.3, 0.5, LEAF, 1.0)
	lib["rubble"] = r.mesh()
	var c := PaperKit.Builder.new(95)
	_pillar(c, Folds.I, 3.2, true)
	lib["column"] = c.mesh()
	var w := PaperKit.Builder.new(94)
	Folds.fronds(w, Folds.I, 93, 9, 0.7, 0.13, 1.9, [Color("#7fa04a"), Color("#6a8f42")], 0.4)
	lib["reed0"] = w.mesh()


## A giant of the forest: fin-like roots, a tall pale trunk, a flat many-storeyed crown and hanging creepers.
func _kapok(k: int) -> Mesh:
	var b := PaperKit.Builder.new(10 + k)
	var bark := [Color("#9a8a70"), Color("#87785f")]
	var h := 7.0 + k * 1.4
	Folds.bar(b, Vector3.ZERO, Vector3(0.2, h, 0), 0.5, 0.3, bark, 8, false)
	for q in 5:
		var a := TAU * q / 5.0 + k
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP) * 0.12
		for s: float in [-1.0, 1.0]:
			var c := PaperKit.lin(bark[0] if s > 0.0 else bark[1])
			b.tri3(way * 0.3 + side * s + Vector3(0, 2.2, 0), way * 1.8 + side * s - Vector3(0, 0.2, 0), way * 0.2 + side * s - Vector3(0, 0.2, 0), side.normalized() * s, c, c, c)
	for q in 8:
		var a := q * 2.4 + k
		var far := 0.0 if q == 0 else 1.9 if q < 4 else 2.7
		var y := h + (0.8 if q == 0 else 0.2 - 0.5 * (q % 3))
		var r := 2.1 if q == 0 else 1.5 + 0.2 * (q % 2)
		var at := Vector3(cos(a) * far, y, sin(a) * far)
		if q > 0:
			Folds.strut(b, Vector3(0.15, h - 1.4, 0), at, 0.16, bark[1])
		Folds.lathe(b, Transform3D(Basis(Vector3.UP, a), at), [[r * 0.6, -0.35], [r, 0.0], [r * 0.7, 0.55], [0.0, 0.85]], [LEAF[1].darkened(0.15), LEAF[q % 3], (LEAF[q % 3] as Color).lightened(0.10)], 8, 0.13)
		if q % 2 == 1:
			for e in 4:
				b.box(at + Vector3(0.1 * sin(e), -0.7 - e * 0.7, 0), Vector3(0.22, 0.62, 0.05), Folds.I, LEAF[(e + q) % 3])
	return b.mesh()


static func _pillar(b: PaperKit.Builder, xf: Transform3D, h: float, broken := false) -> void:
	Folds.block(b, xf * Folds.at(0, 0.25, 0), Vector3(1.5, 0.6, 1.5), STONE[0], 1)
	var n := int(h / 0.8)
	for k in n:
		Folds.block(b, xf * Folds.at(0.03 * sin(k * 2.0), 0.9 + k * 0.8, 0), Vector3(1.0, 0.78, 1.0), STONE[k % 3], k)
		if k % 2 == 1:
			for a in 4:
				b.box(Vector3(0, 0, 0.52), Vector3(0.45, 0.4, 0.08), xf * Folds.at(0, 0.9 + k * 0.8, 0, a * PI * 0.5), Color("#b5563a"))
	if not broken:
		Folds.block(b, xf * Folds.at(0, 0.7 + n * 0.8, 0), Vector3(1.6, 0.5, 1.6), STONE[2], 3)
	else:
		b.box(Vector3(0.1, 0.62 + n * 0.8, 0.1), Vector3(0.7, 0.35, 0.8), xf, MOSS)


func dress() -> void:
	put(_pyramid(5, 24.0), Vector2(28, 27), 0.0, 14.0, 1.0)
	put(_pyramid(4, 17.0), Vector2(132, 131), 0.0, 10.5, 0.9)
	keep(Vector2(76, 40), 24.0)
	keep(Vector2(58, 40), 9.0)
	keep(Vector2(96, 40), 9.0)
	for h: Array in [[Vector2(108, 26), 0.0, 1.0], [Vector2(152, 80), -PI * 0.5, 1.1], [Vector2(100, 90), PI, 0.9], [Vector2(24, 131), 0.2, 1.1], [Vector2(-60, 26), PI * 0.5, 1.2], [Vector2(146, 170), PI, 1.0]]:
		put(_head(), h[0], h[1], 4.0, 0.8, h[2])
	over_road(_gate(), 170, 84)
	over_road(_gate(), 24, 108)
	over_road(_gate(), 6, 0)
	for q: Array in [[Vector2(14, 42), 3.4], [Vector2(42, 42), 3.4], [Vector2(14, 12), 3.4], [Vector2(42, 12), 3.4], [Vector2(120, 118), 2.6], [Vector2(144, 118), 2.6]]:
		var b := PaperKit.Builder.new(6)
		_pillar(b, Folds.I, q[1])
		put(b.mesh(), q[0], 0.0, 1.2, 0.6)
	# Braziers that burn in the rain.
	for p: Vector2 in [Vector2(20, 41), Vector2(36, 41), Vector2(158, 70), Vector2(182, 70), Vector2(158, 98), Vector2(182, 98), Vector2(2, 97), Vector2(34, 97), Vector2(126, 119.5), Vector2(138, 119.5), Vector2(56, 141), Vector2(98, 141), Vector2(58, 64), Vector2(96, 64)]:
		_brazier(p)
	for k in 6:
		put(_idol(k), [Vector2(62, -11), Vector2(94, -11), Vector2(150, 40), Vector2(182, 122), Vector2(110, 142), Vector2(2, 66)][k], [0.0, 0.0, -1.0, -PI * 0.5, 0.0, PI][k], 1.8, 0.6)
	for k in 9:
		var bird := _parrot(k)
		add_child(bird)
		_birds.append(bird)
	put(_camp(), Vector2(66, 12), PI, 3.6, 0.6)
	trackside([], [[-14, -9, 0.0, 3, 4.0, 0.0], [44, -9.5, 0.0, 3, 4.0, 0.0]])


## A stepped temple with a stair up the front, a carved band on every step and a shrine on top.
func _pyramid(tiers: int, wide: float) -> Mesh:
	var b := PaperKit.Builder.new(50 + tiers)
	var y := -0.6
	var w := wide
	for t in tiers:
		var h := 2.0
		var tone: Color = STONE[t % 3]
		b.box(Vector3(0, y + h * 0.5, 0), Vector3(w, h, w), Folds.I, tone, MOSS.lerp(tone, 0.45))
		b.box(Vector3(0, y + h - 0.2, 0), Vector3(w + 0.5, 0.4, w + 0.5), Folds.I, tone.lightened(0.1), tone.lightened(0.05))
		for f: Array in Folds.faces(w, w):
			var n := int(w / 1.7)
			for k in n:
				var xf := Folds.on_wall(Folds.I, f, (k - (n - 1) * 0.5) * 1.7, y + 0.85)
				Folds.block(b, xf, Vector3(1.55, 0.72, 0.14), STONE[(k + t) % 3], k * 3 + t)
				if (k + t) % 3 == 0:      # a carved sun
					Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0.05)), [[0.34, 0.0], [0.34, 0.12], [0.0, 0.16]], [Color("#b5563a"), Color("#c9793f")], 8, 0.14)
		y += h
		w -= wide / (tiers + 1.6)
	var top := y
	for f in 2:      # stairs, front and back
		var xf := Folds.at(0, 0, 0, f * PI)
		var steps := int(top / 0.4)
		for k in steps:
			var t := float(k) / steps
			var z := lerpf(wide * 0.5 + 1.2, (w + wide / (tiers + 1.6)) * 0.5 - 0.4, t)
			b.box(Vector3(0, k * 0.4 * 0.5 - 0.3, z - 0.4), Vector3(4.0, k * 0.4 + 0.8, 0.95), xf, STONE[k % 2], STONE[2])
		for s: float in [-1.0, 1.0]:
			for k in tiers:
				var t := (k + 0.5) / tiers
				var z := lerpf(wide * 0.5 + 1.0, (w + wide / (tiers + 1.6)) * 0.5 - 0.4, t)
				Folds.block(b, xf * Folds.at(s * 2.5, top * t - 0.5, z), Vector3(0.9, 2.0, 1.4), STONE[1], k)
	var s0 := w * 0.62
	b.box(Vector3(0, top + 1.5, 0), Vector3(s0, 3.2, s0), Folds.I, STONE[2])
	for f: Array in Folds.faces(s0, s0):
		b.box(Vector3(0, 0, 0.03), Vector3(1.3, 2.2, 0.1), Folds.on_wall(Folds.I, f, 0, top + 1.1), Color("#2d3028"))
		b.box(Vector3(0, 0, 0.08), Vector3(0.8, 0.9, 0.08), Folds.on_wall(Folds.I, f, 0, top + 0.6), Color("#ffb347"), Color(-1, 0, 0), true)
	b.box(Vector3(0, top + 3.3, 0), Vector3(s0 + 0.8, 0.6, s0 + 0.8), Folds.I, Color("#b5563a"), MOSS)
	Folds.hip(b, Folds.at(0, top + 3.6, 0), s0, s0, 2.2, [STONE[0], STONE[2]], 0.5, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = tiers
	for k in tiers * 9:      # leaves growing out of the joints
		var t := rng.randi() % tiers
		var edge_w := (wide - t * wide / (tiers + 1.6)) * 0.5
		var a := rng.randf() * TAU
		var p := Vector2(cos(a), sin(a))
		p *= edge_w / maxf(absf(p.x), absf(p.y)) * 0.93
		if absf(p.x) < 3.2 and absf(p.y) > edge_w * 0.8:
			continue
		Folds.fronds(b, Folds.at(p.x, t * 2.0 + 1.4, p.y), k, 6, rng.randf_range(0.7, 1.3), 0.35, 0.7, LEAF, 1.3)
	return b.mesh()


## A great stone head, half buried, one side gone green.
func _head() -> Mesh:
	var b := PaperKit.Builder.new(60)
	var s: Color = STONE[0]
	b.box(Vector3(0, 2.1, 0), Vector3(4.0, 5.2, 3.6), Folds.I, s, MOSS)
	b.box(Vector3(0, 4.9, -0.1), Vector3(4.6, 1.2, 4.2), Folds.I, STONE[1], MOSS)
	b.box(Vector3(0, 4.5, 1.95), Vector3(4.2, 0.45, 0.3), Folds.I, Color("#b5563a"))
	for k in 5:
		b.box(Vector3(-1.6 + k * 0.8, 5.0, 2.05), Vector3(0.5, 0.7, 0.2), Folds.I, STONE[2])
	b.box(Vector3(0, 3.75, 1.95), Vector3(3.7, 0.5, 0.7), Folds.I, STONE[2])
	b.box(Vector3(0, 2.7, 2.05), Vector3(0.9, 1.9, 0.9), Folds.I, STONE[2])
	b.box(Vector3(0, 2.0, 2.2), Vector3(1.4, 0.6, 0.9), Folds.I, STONE[2])
	for x: float in [-1.05, 1.05]:
		b.box(Vector3(x, 3.15, 1.82), Vector3(1.0, 0.55, 0.14), Folds.I, Color("#3a3e34"))
		b.box(Vector3(x, 3.12, 1.9), Vector3(0.42, 0.4, 0.1), Folds.I, Color("#ffb347"), Color(-1, 0, 0), true)
		b.box(Vector3(x * 1.95, 2.8, 0.2), Vector3(0.5, 2.6, 1.2), Folds.I, STONE[1])
		Folds.lathe(b, Transform3D(Basis(Vector3.BACK, -signf(x) * PI * 0.5), Vector3(x * 2.1, 1.5, 0.2)), [[0.6, 0.0], [0.6, 0.35], [0.0, 0.4]], [Color("#b5563a"), Color("#c9793f")], 9)
	b.box(Vector3(0, 1.1, 1.95), Vector3(2.1, 0.75, 0.5), Folds.I, STONE[2])
	b.box(Vector3(0, 1.1, 2.22), Vector3(1.8, 0.16, 0.08), Folds.I, Color("#3a3e34"))
	for k in 6:
		Folds.fronds(b, Folds.at(cos(k * 1.05) * 2.0, 5.4 if k % 2 == 0 else 0.2, sin(k * 1.05) * 1.9), k, 6, 1.0, 0.32, 0.7, LEAF, 1.4)
	for k in 5:
		b.box(Vector3(-1.7 + 0.15 * sin(k * 2.0), 4.4 - k * 0.55, 2.05), Vector3(0.45, 0.5, 0.08), Folds.I, LEAF[k % 3])
	return b.mesh()


func _gate() -> Mesh:
	var b := PaperKit.Builder.new(61)
	for x: float in [-8.6, 8.6]:
		for k in 6:
			Folds.block(b, Folds.at(x, 0.5 + k * 1.1, 0), Vector3(2.3 - k * 0.1, 1.08, 2.3 - k * 0.1), STONE[k % 3], k)
		b.box(Vector3(x, 3.6, 1.1), Vector3(1.2, 1.2, 0.3), Folds.I, Color("#b5563a"))
	for k in 9:
		Folds.block(b, Folds.at(-9.4 + k * 2.35, 7.2 + 0.05 * sin(k * 2.0), 0), Vector3(2.32, 1.1, 2.2), STONE[(k + 1) % 3], k)
	b.box(Vector3(0, 8.1, 0), Vector3(14.0, 0.7, 1.8), Folds.I, STONE[2], MOSS)
	for x: float in [-2.6, 2.6]:
		b.box(Vector3(x, 8.8, 0), Vector3(1.4, 0.8, 1.2), Folds.I, STONE[0], MOSS)
	b.box(Vector3(0, 9.2, 0.1), Vector3(2.4, 2.0, 1.6), Folds.I, STONE[0], MOSS)
	for x: float in [-0.55, 0.55]:
		b.box(Vector3(x, 9.4, 0.93), Vector3(0.55, 0.4, 0.1), Folds.I, Color("#ffb347"), Color(-1, 0, 0), true)
	for k in 12:
		var x := -8.8 + k * 1.6
		for q in 1 + (k * 5) % 3:
			b.box(Vector3(x, 6.5 - q * 0.55, 1.12), Vector3(0.45, 0.5, 0.08), Folds.I, LEAF[(k + q) % 3])
		if k % 3 == 0:
			Folds.fronds(b, Folds.at(x, 7.7, 0.4), k, 6, 1.0, 0.3, 0.6, LEAF, 1.4)
	return b.mesh()


## A painted wooden guardian with a feathered crown.
func _idol(k: int) -> Mesh:
	var b := PaperKit.Builder.new(62 + k)
	var paints := [Color("#c4502f"), Color("#e0b03a"), Color("#2f8a86"), Color("#d8c9a0")]
	Folds.block(b, Folds.at(0, 0.3, 0), Vector3(1.6, 0.8, 1.6), STONE[0], k)
	for q in 3:
		var y := 1.35 + q * 1.35
		b.box(Vector3(0, y, 0), Vector3(1.05, 1.3, 1.0), Folds.I, paints[(q + k) % 3])
		for x: float in [-0.26, 0.26]:
			b.box(Vector3(x, y + 0.2, 0.52), Vector3(0.34, 0.3, 0.06), Folds.I, paints[3])
			b.box(Vector3(x, y + 0.2, 0.56), Vector3(0.14, 0.16, 0.04), Folds.I, Color("#2d2a28"))
		b.box(Vector3(0, y - 0.05, 0.58), Vector3(0.22, 0.4, 0.2), Folds.I, paints[(q + k + 1) % 3])
		b.box(Vector3(0, y - 0.4, 0.52), Vector3(0.7, 0.2, 0.06), Folds.I, paints[3])
		if q == 1:
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * 1.1, y + 0.2, 0), Vector3(1.2, 0.5, 0.14), Transform3D(Basis(Vector3.BACK, s * 0.3), Vector3(0, 0, 0)), paints[(k + 2) % 3])
	for q in 5:
		b.box(Vector3(0, 0.75, 0), Vector3(0.26, 1.2, 0.08), Transform3D(Basis(Vector3.BACK, -0.8 + q * 0.4), Vector3(0, 4.6, 0)), paints[q % 3])
	return b.mesh()


func _brazier(p: Vector2) -> void:
	var i := _track.nearest(p)
	if i >= 0 and _track.clearance(p) < Track.WIDTH * 0.5 + 1.0:
		p += (p - _track.pts[i]).normalized() * 2.0
	var b := PaperKit.Builder.new(70)
	Folds.lathe(b, Folds.I, [[0.5, -0.2], [0.3, 0.3], [0.24, 1.2], [0.75, 1.6], [0.85, 1.85], [0.0, 1.75]], [STONE[1], STONE[0], STONE[2], Color("#b5563a"), Color("#3a3230")], 8)
	var node := node_of(b.mesh())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	stand(node, p, 0.0, 1.0, 0.5)
	var f := PaperKit.Builder.new(71)
	for k in 5:
		var a := TAU * k / 5.0
		var c0 := PaperKit.lin(Color("#ff8a2a"), 0.0)
		var c1 := PaperKit.lin(Color("#ffd65a"), 0.0)
		var o := Vector3(cos(a), 0, sin(a)) * 0.42
		var s := Vector3(-sin(a), 0, cos(a)) * 0.34
		f.tri3(o - s, o + s, o * 0.2 + Vector3(0, 1.5, 0), o.normalized(), c0, c0, c1)
		f.tri3(o * 0.4 - s * 0.6, o * 0.4 + s * 0.6, Vector3(0, 1.1, 0), Vector3.UP, c1, c1, c1)
	var fire := node_of(f.mesh())
	fire.position = Vector3(0, 1.75, 0)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(fire)
	_flames.append(fire)
	glow(Vector3(p.x, _track.ground(p) + 2.4, p.y), 3.2, Color("#ff9a3c"), 2.6)


func _parrot(k: int) -> Node3D:
	var red: Color = [Color("#e0402c"), Color("#2f8ac0"), Color("#f0b52e")][k % 3]
	var wing: Color = [Color("#2f8ac0"), Color("#f0b52e"), Color("#3f9a4a")][k % 3]
	var b := PaperKit.Builder.new(k)
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.9)), [[0.0, 0.0], [0.08, 0.6], [0.2, 1.0], [0.16, 1.4], [0.0, 1.6]], [wing, red, red], 6, 0.12)
	b.box(Vector3(0, 0.02, 0.72), Vector3(0.12, 0.12, 0.2), Folds.I, Color("#f0dfb8"))
	var node := node_of(b.mesh())
	for s: float in [-1.0, 1.0]:
		var w := PaperKit.Builder.new(2)
		for q: Array in [[red, 0.0, 0.7, 0.0], [wing, 0.6, 1.35, -0.12]]:
			for f: float in [-1.0, 1.0]:
				w.quad(Vector3(s * q[1], 0.02 * f, 0.3), Vector3(s * q[2], 0.02 * f, 0.15 + q[3]), Vector3(s * q[2], 0.02 * f, -0.35 + q[3]), Vector3(s * q[1], 0.02 * f, -0.3), Vector3(0, f, 0), PaperKit.lin(q[0]))
		var arm := node_of(w.mesh())
		node.add_child(arm)
	return node


## The explorers' camp: a tent, crates, a lantern on a pole and a map table.
func _camp() -> Mesh:
	var b := PaperKit.Builder.new(72)
	var cloth := Color("#c2a86a")
	for s: float in [-1.0, 1.0]:
		b.quad(Vector3(-1.8, 0, s * 1.7), Vector3(1.8, 0, s * 1.7), Vector3(1.8, 2.3, 0), Vector3(-1.8, 2.3, 0), Vector3(0, 0.6, s * 0.8), PaperKit.lin(cloth if s > 0 else cloth.darkened(0.12)))
	for x: float in [-1.8, 1.8]:
		var c := PaperKit.lin(cloth.darkened(0.25))
		b.tri3(Vector3(x, 0, -1.7), Vector3(x, 0, 1.7), Vector3(x, 2.3, 0), Vector3(signf(x), 0, 0), c, c, c)
	for k in 4:
		Folds.block(b, Folds.at(3.0 + (k % 2) * 1.0, 0.4 + (0.8 if k == 3 else 0.0), -0.6 + (k / 2) * 1.0, k * 0.3), Vector3(0.9, 0.8, 0.9), Color("#a87a4c"), k)
	b.box(Vector3(-3.2, 0.8, 0.4), Vector3(1.6, 0.1, 1.0), Folds.I, Color("#8a5a3b"), Color("#e2d3a8"))
	b.box(Vector3(-3.2, 0.4, 0.4), Vector3(0.2, 0.8, 0.2), Folds.I, Color("#8a5a3b"))
	Folds.person(b, Folds.at(-3.2, 0, -0.7), Color("#c2a86a"), Color("#8a7a4a"), Color("#e8bf98"), Color("#c2a86a"))
	Folds.person(b, Folds.at(2.2, 0, 1.6, PI), Color("#7a8f5a"), Color("#8a7a4a"), Color("#b98a62"), Color("#c2a86a"))
	return b.mesh()


func loops(kit_sfx: Sfx) -> Array:
	return [["fall", kit_sfx.fall_loop()], ["birds", kit_sfx.birds_loop([[0.1, 0.5, 1500, 500, 5, 0.6], [1.4, 0.18, 2500, -900, 12, 0.5], [1.7, 0.18, 2500, -900, 12, 0.5], [2.6, 0.9, 4100, 60, 32, 0.14], [3.6, 0.4, 900, 900, 7, 0.5], [4.6, 0.8, 4300, 60, 30, 0.14], [5.2, 0.2, 2100, 700, 12, 0.4]])]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	var under := smoothstep(20.0, 9.0, absf(car.pos.x - 74.0)) * smoothstep(22.0, 12.0, absf(car.pos.y - FALL.y))
	_veils[0].set_shader_parameter("veil", lerpf(1.0, 0.22, under))
	for k in _flames.size():
		var f: MeshInstance3D = _flames[k]
		f.scale = Vector3(1.0 + 0.12 * sin(_clock * 11.0 + k), 1.0 + 0.24 * sin(_clock * 9.0 + k * 2.0) + 0.1 * sin(_clock * 23.0 + k), 1.0)
		f.rotation.y = _clock * 2.0 + k
	for k in _birds.size():
		var flock := k / 3
		var a := _clock * (0.16 + 0.02 * flock) + k * 0.13 + flock * 2.0
		var c: Vector3 = [Vector3(28, 15, 27), Vector3(120, 22, 100), Vector3(60, 25, 140)][flock]
		var r := 26.0 + 6.0 * flock
		var b: Node3D = _birds[k]
		b.position = c + Vector3(cos(a) * r, 2.0 * sin(_clock * 0.7 + k), sin(a) * r * 0.7)
		b.rotation.y = atan2(-sin(a), cos(a) * 0.7)
		var flap := sin(_clock * 9.0 + k * 1.3) * 0.6 + 0.15
		b.get_child(0).rotation.z = -flap
		b.get_child(1).rotation.z = flap
	near_sound("fall", car, FALL if car.pos.y < 100.0 else Vector2(76, 180), 75.0, -10.0, quiet, delta)
	if _sounds.has("birds"):
		_sounds.birds.volume_db = -80.0 if quiet else -28.0
