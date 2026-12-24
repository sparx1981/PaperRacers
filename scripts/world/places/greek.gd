extends Place
## Greek Cliffs: an island of white cube houses and blue domes above a deep blue sea, with windmills, olive terraces,
## a ruined temple on the headland and fishing boats in the harbour.

const WHITE := Color("#e4dccd")
const SHADE := Color("#d3cabb")
const BLUE := Color("#2f6fb3")
const SEA := -2.4
const TEMPLE := Vector2(116, 92)
const MILLS := [[Vector2(-22, 134), 0.4], [Vector2(8, 136), 0.1], [Vector2(36, 134), -0.3]]

var _sails: Array = []
var _dolphins: MultiMeshInstance3D


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 7.0, "sea": SEA, "strata": 0.9, "patchy": 0.0, "road": Color("#6a6765"), "loam": Color("#bfa783"), "under": [Color("#b7a688"), Color("#a99779")], "ends": Color("#a99779"),
		"wall": [WHITE, SHADE, Color("#efe8da")], "rail": "stone", "rail_cols": [WHITE, SHADE, Color("#efe8da")], "legs": "stone", "edge": Color("#efe8da"), "line": Color("#efe8da"),
		"kerb": [BLUE, Color("#efe8da")], "lamps": true, "rut": Color("#8a6f4a"), "dust": Color("#d9c7a2"), "open_sea": true}


static func coast(p: Vector2, t: Terrain) -> float:
	var rag := t.roll(p) * 9.0 + t.fine(p) * 4.0
	return minf(minf(p.y + 13.0 + maxf(rag, 0.0) * 0.3, 174.0 + 18.0 * smoothstep(112.0, 146.0, p.x) + rag - p.y), minf(p.x + 82.0 + rag, 250.0 + rag * 0.7 - p.x))


static func land(p: Vector2, t: Terrain) -> float:
	var steps := [[-20.0, -0.3], [8.0, 0.0], [42.0, 3.8], [78.0, 8.0], [114.0, 12.8], [154.0, 16.4], [190.0, 17.0]]
	var h: float = steps[-1][1]
	for k in steps.size() - 1:
		if p.y < steps[k + 1][0]:
			h = lerpf(steps[k][1], steps[k + 1][1], clampf(inverse_lerp(steps[k][0], steps[k + 1][0], p.y), 0.0, 1.0))
			break
	h += smoothstep(26.0, 0.0, p.distance_to(TEMPLE)) * 6.0
	h += t.roll(p) * 3.4 * smoothstep(12.0, 40.0, p.y)
	# The olive slopes are cut into terraces.
	if p.x > 72.0 and p.distance_to(TEMPLE) > 15.0:
		var k := h / 2.4
		h = (floorf(k) + smoothstep(0.62, 1.0, k - floorf(k))) * 2.4
	if p.distance_to(TEMPLE) < 15.0:
		h = lerpf(16.4, h, smoothstep(11.0, 15.0, p.distance_to(TEMPLE)))
	var d := coast(p, t)
	h = lerpf(-9.0, h, smoothstep(-3.5, 1.0, d))
	# Stacks of rock standing out in the sea.
	for s: Array in [[276, 40, 7, 9.0], [288, 96, 9, 13.0], [270, 150, 6, 7.0], [150, 232, 9, 10.0], [96, 226, 7, 8.0], [-20, 214, 8, 11.0], [-116, 120, 9, 9.0], [-112, 40, 6, 6.0], [30, -62, 7, 5.0], [140, -48, 8, 7.0]]:
		h = maxf(h, float(s[3]) + t.fine(p) * 3.0 - maxf(p.distance_to(Vector2(s[0], s[1])) - float(s[2]) + t.fine(p * 1.7) * 3.0, 0.0) * 6.0)
	return maxf(h, -9.0)


static func village(p: Vector2) -> bool:
	return p.x < 76.0 and p.y < 142.0 and p.y > -10.0


func make() -> void:
	var dry := [Color("#b9a878"), Color("#ad9c6b"), Color("#a5a064"), Color("#c3b083")]
	var rock := [Color("#b6a285"), Color("#a99578"), Color("#c2b094")]
	var paved := [Color("#cfc4ae"), Color("#c6baa3")]
	ground(_world.sand(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.72 or h < 0.2 and p.y > 0.0 or h < -0.6:
			return rock[_rng.randi() % 3].lerp(Color("#7d8a74"), smoothstep(-0.6, -2.4, h) * 0.6)
		if village(p):
			return paved[posmod(int(floorf(p.x / 3.0)) + int(floorf(p.y / 3.0)), 2)]
		return dry[_rng.randi() % 4])
	water(SEA, func(p: Vector2) -> Color:
		var d := -coast(p, _track.terrain)
		var c := Color("#7fe0d8").lerp(Color("#3fa8d0"), smoothstep(2.0, 16.0, d))
		return c.lerp(Color("#2f7fbf"), smoothstep(14.0, 60.0, d)))
	var b := PaperKit.Builder.new(9)
	_quay(b)
	_roofs(b)
	_temple(b)
	add(b)
	for mill: Array in MILLS:
		_mill(mill[0], mill[1])


## The harbour wall along the start, with steps and mooring posts.
func _quay(b: PaperKit.Builder) -> void:
	var was := b.skin
	b.skin = PaperKit.BLOCKS
	var x := -62.0
	while x < 76.0:
		var z := -11.0
		b.box(Vector3(x + 3.0, -1.6, z - 0.7), Vector3(6.0, 3.0, 2.0), Folds.I, SHADE if int(x / 6.0) % 2 else Color("#c9bda9"), Color("#d8cdb9"))
		b.box(Vector3(x + 3.0, -0.02, z - 1.6), Vector3(6.0, 0.24, 0.5), Folds.I, Color("#efe8da") if int(x / 6.0) % 2 else BLUE)
		if int(x / 6.0) % 2 == 0:
			b.skin = PaperKit.CARD
			Folds.lathe(b, Folds.at(x + 1.0, 0.0, z - 0.7), [[0.24, 0.0], [0.18, 0.5], [0.3, 0.62], [0.0, 0.7]], [Color("#4a4d52")], 8)
			b.skin = PaperKit.BLOCKS
		x += 6.0
	for jx: float in [4.0, 44.0]:      # two wooden jetties
		for k in 14:
			b.skin = PaperKit.PLANKS
			b.box(Vector3(jx, -1.1, -13.4 - k * 1.0), Vector3(3.0, 0.16, 0.86), Folds.I, [Color("#a87a4c"), Color("#9a6d42"), Color("#b58656")][k % 3])
			b.skin = PaperKit.BLOCKS
		for k in 4:
			for s: float in [-1.4, 1.4]:
				b.skin = PaperKit.PLANKS
				Folds.bar(b, Vector3(jx + s, -5.0, -14.0 - k * 4.0), Vector3(jx + s, -0.4, -14.0 - k * 4.0), 0.16, 0.14, [Color("#7a5538")], 6)
				b.skin = PaperKit.BLOCKS
	b.skin = was


## The white roofs the second jump flies over.
func _roofs(b: PaperKit.Builder) -> void:
	var j: Dictionary = _track.jumps[1]
	for k in 3:
		for side in 3:
			var p := _track.pos_at(j.lip + 4.4 + k * 6.6, -7.0 + side * 7.0)
			var top: float = _track.deck(j.lip + j.gap) - 0.7 - 0.55 * ((k + side) % 3)
			var xf := Folds.at(p.x, float(j.floor) - 0.5, p.y)
			_cube(b, xf, 6.2, 6.4, top - float(j.floor) + 0.5, k * 3 + side)
			_roof(b, xf * Folds.at(0, top - float(j.floor) + 0.5, 0), k * 3 + side, side != 1)


## What people keep on a flat roof. Only the outer ones may stand tall: the cars fly over the middle.
func _roof(b: PaperKit.Builder, xf: Transform3D, kind: int, tall: bool) -> void:
	var cloth := [Color("#6fa8c8"), Color("#e2b23c"), Color("#d8503c"), Color("#efe8da"), Color("#c24f9a")]
	if kind % 2 == 0:      # tiled in two colours
		for x in 4:
			for z in 4:
				if (x + z) % 2 == 0:
					b.box(Vector3(-2.02 + x * 1.35, 0.02, -2.1 + z * 1.4), Vector3(1.32, 0.05, 1.37), xf, [Color("#a9c6d4"), Color("#d9a27c")][(kind / 2) % 2])
	for q: Array in [[-2.4, -2.5], [2.45, 2.4], [2.4, -2.4]]:      # pots in the corners
		Folds.lathe(b, xf * Folds.at(q[0], 0, q[1]), [[0.2, 0.0], [0.32, 0.4], [0.0, 0.38]], [Color("#c0683e"), Color("#6a4a34")], 7)
		Folds.lathe(b, xf * Folds.at(q[0], 0.35, q[1], q[0]), [[0.18, 0.0], [0.5, 0.26], [0.0, 0.55]], [Color("#5f8f45"), [Color("#d8407a"), Color("#e8553a"), Color("#7ba352")][(kind + int(q[1])) % 3]], 7, 0.14)
	if not tall:
		for x: float in [-1.0, 0.2]:      # towels and a cushion in the sun
			b.skin = PaperKit.CANVAS
			b.box(Vector3(x, 0.09, 0.4), Vector3(0.85, 0.05, 1.8), xf, cloth[(kind + int(x * 2.0)) % 5])
			b.skin = PaperKit.CARD
			b.box(Vector3(x, 0.13, 1.0), Vector3(0.85, 0.05, 0.2), xf, WHITE)
			b.box(Vector3(x, 0.17, -0.3), Vector3(0.6, 0.14, 0.34), xf, cloth[(kind + 3) % 5])
		b.box(Vector3(1.6, 0.25, 0.2), Vector3(1.1, 0.5, 1.5), xf, WHITE, Color("#8fc4d8"))      # a skylight
		b.box(Vector3(1.6, 0.52, 0.2), Vector3(0.08, 0.04, 1.5), xf, BLUE)
		return
	match kind % 4:
		0, 1:
			_dome(b, xf * Folds.at(0.6, -0.05, -0.4), 1.5)
			b.box(Vector3(-1.9, 0.3, 1.2), Vector3(0.5, 0.6, 1.6), xf, BLUE, WHITE)
		2:      # washing, and the hatch with its steps
			for x: float in [-2.3, 2.3]:
				b.box(Vector3(x, 0.9, 0.9), Vector3(0.09, 1.8, 0.09), xf, Color("#a87a4c"))
			b.box(Vector3(0, 1.72, 0.9), Vector3(4.6, 0.04, 0.04), xf, Color("#efe8da"))
			for n in 5:
				b.skin = PaperKit.CANVAS
				b.box(Vector3(-1.75 + n * 0.86, 1.28, 0.9 + 0.05 * (n % 2)), Vector3(0.66, 0.86 - 0.14 * (n % 3), 0.05), xf, cloth[n])
				b.skin = PaperKit.CARD
			b.skin = PaperKit.PLASTER
			b.prism([Vector2(-2.4, 0.0), Vector2(-0.7, 0.0), Vector2(-0.7, 0.35), Vector2(-2.4, 1.5)], -0.7, 0.7, xf, WHITE, {2: BLUE})
			b.skin = PaperKit.CARD
		_:      # a parasol over a table, and a water tank
			b.box(Vector3(-0.8, 1.0, 0.4), Vector3(0.09, 2.0, 0.09), xf, Color("#efe8da"))
			b.skin = PaperKit.CANVAS
			Folds.lathe(b, xf * Folds.at(-0.8, 0, 0.4), [[1.35, 1.75], [0.75, 2.12], [0.0, 2.36]], [cloth[kind % 3], WHITE], 8, 0.06)
			b.skin = PaperKit.CARD
			Folds.lathe(b, xf * Folds.at(-0.8, 0, 0.4), [[0.55, 0.7], [0.55, 0.78], [0.0, 0.79]], [WHITE, Color("#e8dcc4")], 9)
			for w: float in [-1.0, 1.0]:
				b.box(Vector3(-0.8 + w * 0.95, 0.27, 0.4), Vector3(0.42, 0.5, 0.42), xf, BLUE)
			Folds.lathe(b, xf * Folds.at(1.5, 0, -1.4), [[0.6, 0.0], [0.6, 1.1], [0.0, 1.3]], [Color("#c9d4d8"), Color("#aebcc2")], 10)


func _dome(b: PaperKit.Builder, xf: Transform3D, r: float) -> void:
	var was := b.skin
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, xf, [[r * 1.02, 0.0], [r * 1.02, r * 0.45]], [WHITE], 12, 0.05)
	Folds.lathe(b, xf, [[r * 1.1, r * 0.42], [r * 1.1, r * 0.55]], [Color("#efe8da")], 12, 0.0)
	Folds.lathe(b, xf, [[r, r * 0.55], [r * 0.93, r * 0.98], [r * 0.7, r * 1.34], [r * 0.36, r * 1.56], [0.0, r * 1.62]], [BLUE, BLUE.lightened(0.07), BLUE.lightened(0.13), BLUE.lightened(0.18)], 12, 0.10)
	b.box(Vector3(0, r * 1.62 + 0.4, 0), Vector3(0.1, 0.9, 0.1), xf, Color("#efe8da"))
	b.box(Vector3(0, r * 1.62 + 0.55, 0), Vector3(0.44, 0.1, 0.1), xf, Color("#efe8da"))
	b.skin = was


## One white block of a house with a parapet round its flat roof.
func _cube(b: PaperKit.Builder, xf: Transform3D, w: float, d: float, h: float, seed_v: int) -> void:
	var was := b.skin
	b.skin = PaperKit.PLASTER
	var tone := [WHITE, SHADE.lightened(0.05), Color("#e8ddc8"), WHITE][seed_v % 4] as Color
	b.box(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, d), xf, tone, [Color("#d8cbb4"), Color("#cfc3ae"), Color("#c9d4d8")][seed_v % 3])
	for f: Array in Folds.faces(w, d):
		var e := Folds.on_wall(xf, f, 0.0, h + 0.2)
		b.box(Vector3(0, 0, -0.16), Vector3(float(f[2]), 0.45, 0.32), e, tone.lightened(0.03))
	b.skin = was


## A cube house: two or three blocks, blue doors and shutters, steps outside, pots of flowers and washing on the roof.
func cube_house(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var paint: Color = [BLUE, Color("#3f8fc0"), BLUE, Color("#c24f7a"), Color("#3f8a74")][seed_v % 5]
	var h := 2.9
	_cube(b, Folds.I, 6.4, 5.6, h, seed_v)
	var side := 1.0 if seed_v % 2 == 0 else -1.0
	if seed_v % 3 != 2:
		_cube(b, Folds.at(side * 1.4, h, -0.7), 3.6, 4.0, 2.3, seed_v + 1)
		Folds.window(b, Folds.at(side * 1.4, h + 1.2, 1.3), 0.8, 1.0, WHITE, true, paint)
		Folds.window(b, Folds.at(side * 3.2, h + 1.2, -0.7, side * PI * 0.5), 0.8, 1.0, WHITE, true, paint)
	else:
		_dome(b, Folds.at(side * 1.0, h + 0.1, -0.4), 1.7)
	Folds.door(b, Folds.at(-side * 1.5, 0.1, 2.8), 1.05, 1.9, paint, Color("#efe8da"))
	Folds.window(b, Folds.at(side * 1.3, 1.6, 2.8), 0.95, 1.05, WHITE, true, paint)
	for q: Array in [[3.2, PI * 0.5], [-3.2, -PI * 0.5]]:
		Folds.window(b, Folds.at(q[0], 1.6, -0.6, q[1]), 0.8, 1.0, WHITE, true, paint)
	Folds.window(b, Folds.at(0.6, 1.6, -2.8, PI), 0.8, 1.0, WHITE, true, paint)
	for k in 6:      # steps up the side to the roof
		b.skin = PaperKit.PLASTER
		b.box(Vector3(-side * (3.2 + 0.45), 0.25 + k * 0.46 - 0.6, 2.2 - k * 0.62), Vector3(0.9, 0.5 + k * 0.46 + 0.7, 0.64), Folds.I, SHADE, Color("#efe8da"))
		b.skin = PaperKit.CARD
	# Bougainvillea over the door.
	for k in 9:
		var p := Vector3(-side * 1.5 + rng.randf_range(-1.3, 1.3), rng.randf_range(2.0, 2.9), 2.95 + rng.randf_range(0.0, 0.25))
		var r := rng.randf_range(0.22, 0.40)
		Folds.lathe(b, Folds.at(p.x, p.y, p.z, rng.randf() * TAU), [[r * 0.6, -r * 0.6], [r, 0.0], [0.0, r * 0.8]], [[Color("#c22e78"), Color("#d94f92"), Color("#a82468"), Color("#5f8f45")][k % 4]], 6, 0.12)
	for k in 3:
		_pot(b, Folds.at(-side * 0.5 + side * k * 0.9 + side * 0.4, 0.0, 3.5), [Color("#d94f4a"), Color("#e8b04a"), Color("#e2dac8")][k])
	if seed_v % 3 == 0:      # washing
		Folds.strut(b, Vector3(-side * 2.6, h, 2.0), Vector3(-side * 2.6, h + 1.7, 2.0), 0.08, Color("#8a5a3b"))
		Folds.strut(b, Vector3(-side * 2.6, h, -2.2), Vector3(-side * 2.6, h + 1.7, -2.2), 0.08, Color("#8a5a3b"))
		Folds.strut(b, Vector3(-side * 2.6, h + 1.6, 2.0), Vector3(-side * 2.6, h + 1.6, -2.2), 0.03, Color("#3a3436"))
		for k in 5:
			b.skin = PaperKit.CANVAS
			b.box(Vector3(-side * 2.6, h + 1.1, 1.6 - k * 0.78), Vector3(0.05, 0.9 - 0.15 * (k % 3), 0.6), Folds.I, [Color("#e2dac8"), Color("#c4302b"), Color("#e8b04a"), Color("#6fa8c8"), Color("#e2dac8")][k])
			b.skin = PaperKit.CARD
	else:
		b.skin = PaperKit.PLASTER
		b.box(Vector3(-side * 2.0, h + 0.5, -1.6), Vector3(0.7, 1.1, 0.7), Folds.I, WHITE)
		b.skin = PaperKit.CARD
		b.skin = PaperKit.GRANITE
		Folds.lathe(b, Folds.at(-side * 2.0, h + 1.05, -1.6), [[0.45, 0.0], [0.3, 0.35], [0.0, 0.4]], [SHADE], 6)
		b.skin = PaperKit.CARD
	return b.mesh()


func _pot(b: PaperKit.Builder, xf: Transform3D, bloom: Color) -> void:
	Folds.lathe(b, xf, [[0.17, 0.0], [0.28, 0.42], [0.31, 0.5], [0.0, 0.48]], [Color("#c0683e"), Color("#a85530"), Color("#5a3b28")], 8)
	for k in 5:
		var a := TAU * k / 5.0
		Folds.lathe(b, xf * Folds.at(cos(a) * 0.16, 0.55, sin(a) * 0.16), [[0.1, -0.1], [0.17, 0.08], [0.0, 0.22]], [Color("#5f8f45"), bloom], 5, 0.1)


## A round mill, thatched, with eight cloth sails that turn.
func _mill(p: Vector2, yaw: float) -> void:
	var g := _track.terrain.at(p)
	var b := PaperKit.Builder.new(61)
	b.skin = PaperKit.PLASTER
	var xf := Folds.at(p.x, g, p.y, yaw + PI)
	Folds.lathe(b, xf, [[3.2, -2.0], [3.0, 1.4], [2.6, 5.6]], [SHADE, WHITE], 14, 0.05)
	b.skin = PaperKit.THATCH
	Folds.lathe(b, xf, [[3.1, 5.4], [2.4, 6.3], [1.2, 7.5], [0.0, 8.0]], [Color("#a8834f"), Color("#b99460"), Color("#c8a570")], 14, 0.10)
	b.skin = PaperKit.PLASTER
	Folds.door(b, xf * Folds.at(0, 0.2, 2.95), 1.1, 1.9, BLUE, WHITE)
	for a: float in [-0.9, 0.9, 2.4]:
		Folds.window(b, xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Folds.at(0, 3.9, 2.72), 0.6, 0.7, WHITE, true, BLUE)
	b.skin = PaperKit.PLANKS
	Folds.bar(b, xf * Vector3(0, 6.2, 1.6), xf * Vector3(0, 6.3, 3.9), 0.2, 0.17, [Color("#7a5538")], 7)
	b.skin = PaperKit.PLASTER
	var i := _track.nearest(p)
	if i < 0 or _track.clearance(p) > 10.0:
		add(b)
	var s := PaperKit.Builder.new(62)
	for k in 8:
		var turn := Transform3D(Basis(Vector3.BACK, TAU * k / 8.0), Vector3.ZERO)
		s.skin = PaperKit.PLANKS
		Folds.strut(s, Vector3.ZERO, turn * Vector3(0, 4.3, 0), 0.11, Color("#8a5a3b"))
		s.skin = PaperKit.CARD
		var c := PaperKit.lin([Color("#e8dfcc"), Color("#d8cdb8")][k % 2])
		for f: float in [0.03, -0.03]:
			s.skin = PaperKit.CANVAS
			s.tri3(turn * Vector3(0.05, 0.9, f), turn * Vector3(0.05, 4.1, f), turn * Vector3(1.75, 3.0, f - 0.25), Vector3(0, 0, signf(f)), c, c, c)
			s.skin = PaperKit.CARD
		Folds.strut(s, turn * Vector3(0, 4.2, 0), Transform3D(Basis(Vector3.BACK, TAU * (k + 1) / 8.0), Vector3.ZERO) * Vector3(0, 4.2, 0), 0.04, Color("#3a3436"))
	var sails := add(s)
	sails.transform = xf * Folds.at(0, 6.3, 3.9)
	_sails.append(sails)


## What is left of a temple: columns round three sides, some broken, steps, and a corner of the roof.
func _temple(b: PaperKit.Builder) -> void:
	var was := b.skin
	b.skin = PaperKit.BLOCKS
	var stone := Color("#d6c6a4")
	var xf := Folds.at(TEMPLE.x, _track.ground(TEMPLE) - 0.1, TEMPLE.y, 0.35)
	for k in 3:
		b.box(Vector3(0, 0.15 + k * 0.35 - 0.4, 0), Vector3(17.0 - k * 1.3, 1.1, 11.0 - k * 1.3), xf, stone.darkened(0.07 * (2 - k)), stone.lightened(0.04))
	for x in 6:
		for z: float in [-3.6, 3.6]:
			var gone := z > 0.0 and x in [2, 3]
			Folds.column(b, xf * Folds.at(-6.6 + x * 2.64, 0.85, z), 1.3 + 0.6 * (x % 2) if gone else 4.4, 0.42, stone, gone)
	for z: float in [-1.2, 1.2]:
		Folds.column(b, xf * Folds.at(-6.6, 0.85, z), 4.4, 0.42, stone)
		Folds.column(b, xf * Folds.at(6.6, 0.85, z), 1.6, 0.42, stone, true)
	b.box(Vector3(0, 5.75, -3.6), Vector3(14.6, 0.6, 1.2), xf, stone.lightened(0.05))
	b.box(Vector3(-6.6, 5.75, 0), Vector3(1.2, 0.6, 8.4), xf, stone.lightened(0.05))
	b.box(Vector3(-5.2, 5.75, 3.6), Vector3(4.0, 0.6, 1.2), xf, stone.lightened(0.05))
	var c := PaperKit.lin(stone)
	for x: float in [-6.0, -7.2]:      # the pediment at the standing end
		b.tri3(xf * Vector3(x, 6.05, -4.2), xf * Vector3(x, 6.05, 4.2), xf * Vector3(x, 7.7, 0), xf.basis * Vector3(1 if x > -7.0 else -1, 0, 0), c, c, c)
	b.quad(xf * Vector3(-7.3, 6.0, -4.4), xf * Vector3(-5.9, 6.0, -4.4), xf * Vector3(-5.9, 7.8, 0), xf * Vector3(-7.3, 7.8, 0), xf.basis * Vector3(0, 0.9, -0.4), PaperKit.lin(stone.lightened(0.08)))
	b.quad(xf * Vector3(-7.3, 6.0, 4.4), xf * Vector3(-5.9, 6.0, 4.4), xf * Vector3(-5.9, 7.8, 0), xf * Vector3(-7.3, 7.8, 0), xf.basis * Vector3(0, 0.9, 0.4), PaperKit.lin(stone.lightened(0.08)))
	for q: Array in [[2.0, 6.6, 0.5], [4.2, 7.4, 1.3], [9.6, 1.0, 2.2]]:      # drums fallen in the grass
		b.skin = PaperKit.GRANITE
		Folds.lathe(b, xf * Transform3D(Basis(Vector3.UP, q[2]) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(q[0], 0.35, q[1])), [[0.0, 0.0], [0.45, 0.0], [0.45, 1.3], [0.0, 1.31]], [stone, stone.darkened(0.08), stone], 9, 0.1)
		b.skin = PaperKit.BLOCKS
	b.skin = was


func biomes() -> Array:
	return [
		{"tall": ["olive0", "olive1", "cypress0"], "low": ["thyme0", "agave0", "stone0", "tuft1", "thyme1"], "open": 0.02},
		{"tall": ["cypress0", "cypress1", "olive2"], "low": ["thyme1", "tuft1", "stone2", "pear0", "thyme0"], "open": -0.08},
		{"tall": ["olive1", "olive2", "olive0"], "low": ["thyme0", "pear1", "tuft1", "stone1"], "open": -0.15},
	]


## Straw, bleached by the sun, in drifts between the olives.
func grass() -> Variant:
	var straw := [Color("#d6b866"), Color("#c9a754"), Color("#b8a75a"), Color("#e0c87c")]
	return {"gap": 0.8, "tall": 0.75, "wild": 0.95, "tone": func(p: Vector2) -> Color:
		var h := _track.ground(p)
		if village(p) or h < 1.2 or _track.terrain.normal(p).y < 0.8:
			return Color(0, 0, 0, 0)
		var c := PaperKit.lin(straw[int(absf(p.x * 7.1 + p.y * 3.7)) % 4])
		c.a = smoothstep(-0.06, 0.12, _track.terrain.roll(p * 2.1 + Vector2(30, 70)))
		return c}


func biome_at(p: Vector2) -> Variant:
	if village(p) and p.y < 128.0:
		return {"tall": [], "low": ["urn0", "urn1", "bougain0", "table", "bougain1", "urn2", "lemon"], "open": 9.0, "share": 0.34}
	return null


func library(lib: Dictionary) -> void:
	var olive := [Color("#7f9160"), Color("#93a372"), Color("#6b7d50")]
	for k in 3:
		lib["olive%d" % k] = Folds.cloud_tree(410 + k, 2.7 + 0.4 * k, 1.9 + 0.2 * k, olive, Color("#7a6550"), 5, 0.5)
		var b := PaperKit.Builder.new(420 + k)
		for q in [1, 3, 2][k]:
			_amphora(b, Folds.at(q * 0.85 - 0.5, 0.0, 0.3 * (q % 2)), 1.0 + 0.2 * (q % 2))
		lib["urn%d" % k] = b.mesh()
	for k in 2:
		lib["cypress%d" % k] = Folds.spire(430 + k, 6.4 + k, 0.85, [Color("#2f5c3a"), Color("#3b6b43"), Color("#4a7a4c")])
		lib["thyme%d" % k] = Folds.clump(440 + k, 0.8, 0.45, [Color("#8a7ab0"), Color("#7d8f5a"), Color("#a596c4"), Color("#6f8250")] if k == 0 else [Color("#c9b84a"), Color("#7d8f5a"), Color("#8f9a58")])
		lib["bougain%d" % k] = Folds.clump(450 + k, 1.2, 1.5, [Color("#c22e78"), Color("#d94f92"), Color("#5f8f45"), Color("#a82468")] if k == 0 else [Color("#e07a4a"), Color("#d94f4a"), Color("#5f8f45")], 8)
	lib["lemon"] = _lemon()
	lib["table"] = _table()


func _amphora(b: PaperKit.Builder, xf: Transform3D, k: float) -> void:
	var clay := Color("#c0683e")
	Folds.lathe(b, xf, [[0.16 * k, 0.0], [0.42 * k, 0.55 * k], [0.36 * k, 0.95 * k], [0.14 * k, 1.25 * k], [0.22 * k, 1.4 * k], [0.0, 1.36 * k]], [clay, clay.lightened(0.06), Color("#3a3034"), clay, Color("#8a4528")], 9)
	for s: float in [-1.0, 1.0]:
		Folds.strut(b, xf * Vector3(s * 0.2 * k, 1.3 * k, 0), xf * Vector3(s * 0.42 * k, 1.1 * k, 0), 0.07, clay)
		Folds.strut(b, xf * Vector3(s * 0.42 * k, 1.1 * k, 0), xf * Vector3(s * 0.38 * k, 0.85 * k, 0), 0.07, clay)


func _lemon() -> Mesh:
	var b := PaperKit.Builder.new(71)
	Folds.lathe(b, Folds.I, [[0.42, 0.0], [0.55, 0.7], [0.0, 0.66]], [Color("#c0683e"), Color("#5a3b28")], 9)
	Folds.bar(b, Vector3(0, 0.6, 0), Vector3(0, 1.5, 0), 0.08, 0.06, [Color("#7a6550")], 5, false)
	Folds.lathe(b, Folds.at(0, 1.4, 0), [[0.5, 0.0], [0.85, 0.5], [0.6, 1.1], [0.0, 1.4]], [Color("#3f7a3a"), Color("#4f8f45"), Color("#64a555")], 8, 0.14)
	for k in 9:
		var a := k * 2.4
		b.box(Vector3(cos(a) * 0.78, 1.7 + 0.08 * k, sin(a) * 0.78), Vector3(0.18, 0.22, 0.18), Folds.I, Color("#f0c62e"))
	return b.mesh()


## A cafe table under a blue parasol, with rush chairs.
func _table() -> Mesh:
	var b := PaperKit.Builder.new(72)
	b.skin = PaperKit.PLANKS
	Folds.strut(b, Vector3.ZERO, Vector3(0, 2.7, 0), 0.09, Color("#efe8da"))
	b.skin = PaperKit.CANVAS
	Folds.lathe(b, Folds.at(0, 2.15, 0), [[1.7, 0.0], [0.9, 0.42], [0.0, 0.66]], [BLUE, WHITE], 8, 0.30)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.78, 0), Vector3(1.2, 0.08, 1.2), Folds.I, Color("#6fa8c8"), WHITE)
	for k in 4:
		var xf := Folds.I * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		b.skin = PaperKit.THATCH
		b.box(Vector3(0, 0.45, 1.05), Vector3(0.5, 0.08, 0.5), xf, Color("#d8b25a"))
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, 0.8, 1.3), Vector3(0.5, 0.75, 0.07), xf, BLUE)
		for q: Array in [[-0.2, 0.85], [0.2, 0.85], [-0.2, 1.25], [0.2, 1.25]]:
			b.box(Vector3(q[0], 0.2, q[1]), Vector3(0.07, 0.45, 0.07), xf, BLUE)
	return b.mesh()


func dress() -> void:
	if _dolphins:
		_dolphins.queue_free()
	_dolphins = Herd.still("dolphin", 5, "", Herd.skin("dolphin", scenery.materials), 320.0)
	add_child(_dolphins)
	# The big things first, then houses wherever the lanes leave room, each facing the nearest road.
	put(_church(), Vector2(24, 60), 0.0, 6.5, 0.85)
	put(_church(), Vector2(-28, 60), 0.4, 6.5, 0.85, 0.85)
	put(_taverna(), Vector2(20, 17), PI, 6.0, 0.7)
	put(_taverna(), Vector2(62, 18), PI, 6.0, 0.7)
	for mill: Array in MILLS:
		keep(mill[0], 5.4)
	keep(TEMPLE, 13.0)
	var kinds: Array = []
	for k in 6:
		kinds.append(cube_house(500 + k))
	var j: Dictionary = _track.jumps[1]
	var hole := _track.pos_at(j.lip + j.gap * 0.5)
	var n := 0
	for gz in 14:
		for gx in 20:
			var p := Vector2(-70.0 + gx * 7.6 + 1.4 * sin(gz * 2.3), 15.0 + gz * 7.9)
			if not village(p) or p.distance_to(hole) < 17.0 or _track.terrain.in_gorge(p) or _track.clearance(p) < Track.WIDTH * 0.5 + 4.3 or _track.clearance(p) > 21.0 or _track.terrain.normal(p).y < 0.86:
				continue
			if scenery._keep_clear.any(func(c): return p.distance_to(c[0]) < c[1] + 3.6):
				continue
			var i := _track.nearest(p)
			var way := _track.pts[i] - p
			put(kinds[n % 6], p, snappedf(atan2(way.x, way.y), PI * 0.5), 4.2, 0.65)
			n += 1
	for k in 9:
		var at: Vector2 = [Vector2(9, -20), Vector2(-1, -25), Vector2(39, -19), Vector2(49, -26), Vector2(26, -34), Vector2(-28, -28), Vector2(84, -26), Vector2(74, 196), Vector2(268, 124)][k]
		var berth := Node3D.new()
		var boat := node_of(Folds.boat(80 + k, 5.0 + (k % 3), [BLUE, Color("#c4302b"), WHITE, Color("#3f8a74"), Color("#e8b04a")][k % 5], [WHITE, Color("#e8b04a"), BLUE, WHITE, BLUE][k % 5], k % 2 == 0))
		berth.add_child(boat)
		stand(berth, at, k * 1.1, 0.0, 0.6, SEA + 0.1)
		scenery._afloat.append([boat, 0.0, at.x])
	trackside([[92, -10, 0.0], [178, 8, -0.4]], [[78, -8.6, 0.0, 4, 4.0, 0.0], [-34, 9.6, PI, 4, 4.0, 0.0], [70, 142, PI, 3, -5.0, 0.0], [112, 168, 0.0, 2, 5.0, 0.0]])


## A chapel with a blue dome, a bell arch and a cross.
func _church() -> Mesh:
	var b := PaperKit.Builder.new(90)
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 1.4, 0), Vector3(6.0, 5.2, 8.4), Folds.I, WHITE, SHADE)
	b.box(Vector3(0, 1.4, 0), Vector3(9.4, 4.4, 4.0), Folds.I, WHITE, SHADE)
	Folds.lathe(b, Folds.at(0, 0, -4.2), [[1.9, -1.0], [1.9, 3.2], [0.0, 4.2]], [WHITE, BLUE], 12)
	_dome(b, Folds.at(0, 4.0, -0.2), 2.4)
	for k in 8:
		var a := TAU * k / 8.0
		b.box(Vector3(cos(a) * 2.44, 4.55, -0.2 + sin(a) * 2.44), Vector3(0.4, 0.75, 0.4), Folds.I, Color("#4b6f86"))
	Folds.door(b, Folds.at(0, 0.0, 4.2), 1.5, 2.4, BLUE, Color("#efe8da"))
	Folds.window(b, Folds.at(0, 3.1, 4.2), 0.7, 0.7, Color("#efe8da"))
	for x: float in [-1.6, 1.6]:      # the bell wall
		b.box(Vector3(x, 5.1, 4.0), Vector3(0.7, 2.4, 0.7), Folds.I, WHITE)
	b.box(Vector3(0, 5.1, 4.0), Vector3(0.6, 2.4, 0.7), Folds.I, WHITE)
	b.box(Vector3(0, 6.4, 4.0), Vector3(4.1, 0.5, 0.8), Folds.I, WHITE)
	b.box(Vector3(0, 7.0, 4.0), Vector3(1.8, 0.8, 0.7), Folds.I, WHITE)
	b.box(Vector3(0, 7.9, 4.0), Vector3(0.14, 1.2, 0.14), Folds.I, BLUE)
	b.box(Vector3(0, 8.05, 4.0), Vector3(0.6, 0.14, 0.14), Folds.I, BLUE)
	for x: float in [-0.8, 0.8]:
		b.skin = PaperKit.CARD
		Folds.lathe(b, Folds.at(x, 4.9, 4.0), [[0.36, 0.0], [0.24, 0.4], [0.0, 0.66]], [Color("#c99a3a"), Color("#dcb95a")], 8)
		b.skin = PaperKit.PLASTER
	for f: Array in [[4.7, PI * 0.5], [-4.7, -PI * 0.5]]:
		Folds.window(b, Folds.at(f[0], 1.9, 0, f[1]), 0.8, 1.5, Color("#efe8da"), true, BLUE)
	return b.mesh()


## A harbour taverna: a white front with a vine-covered pergola, tables and lanterns.
func _taverna() -> Mesh:
	var b := PaperKit.Builder.new(91)
	_cube(b, Folds.at(0, 0, -2.4), 11.0, 4.4, 3.2, 0)
	b.box(Vector3(0, 2.75, -0.1), Vector3(5.2, 0.62, 0.14), Folds.I, BLUE)
	# The roof terrace: tiles in two colours, a room at the back, parasols, pots, a tank and the washing.
	for x in 6:
		for z in 3:
			if (x + z) % 2 == 0:
				b.box(Vector3(-4.3 + x * 1.72, 3.22, -3.9 + z * 1.2), Vector3(1.68, 0.04, 1.16), Folds.I, Color("#6fa8c8").lerp(WHITE, 0.45))
	_cube(b, Folds.at(-3.4, 3.1, -3.1), 3.2, 2.8, 2.2, 3)
	_dome(b, Folds.at(-3.4, 5.3, -3.1), 1.1)
	Folds.door(b, Folds.at(-1.8, 3.2, -3.1, PI * 0.5), 0.9, 1.7, BLUE, Color("#efe8da"))
	for q: Array in [[0.6, -1.9, 0], [3.4, -2.6, 1]]:
		var at := Folds.at(q[0], 3.2, q[1])
		b.box(Vector3(0, 1.0, 0), Vector3(0.09, 2.0, 0.09), at, Color("#efe8da"))
		b.skin = PaperKit.CANVAS
		Folds.lathe(b, at, [[1.25, 1.75], [0.7, 2.12], [0.0, 2.36]], [Color("#e8dcc4") if q[2] else BLUE, WHITE if q[2] == 0 else Color("#d8703c")], 8, 0.06)
		b.skin = PaperKit.CARD
		Folds.lathe(b, at, [[0.5, 0.72], [0.5, 0.78], [0.0, 0.79]], [Color("#efe8da"), Color("#6fa8c8")], 8)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 0.85, 0.28, 0), Vector3(0.42, 0.5, 0.42), at, BLUE)
	Folds.lathe(b, Folds.at(4.7, 3.2, -4.0), [[0.5, 0.0], [0.5, 1.0], [0.0, 1.15]], [Color("#c9d4d8"), Color("#aebcc2")], 10)
	for k in 5:
		var at := Folds.at([-1.0, 1.8, 4.9, 4.9, -1.1][k], 3.2, [-0.75, -0.75, -0.9, -2.0, -4.2][k])
		Folds.lathe(b, at, [[0.2, 0.0], [0.3, 0.42], [0.0, 0.4]], [Color("#c0683e"), Color("#6a4a34")], 7)
		Folds.lathe(b, at * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), [[0.2, 0.0], [0.46, 0.3], [0.0, 0.66]], [Color("#5f8f45"), [Color("#d8407a"), Color("#e8553a"), Color("#c24f9a")][k % 3]], 7, 0.14)
	for k in 7:
		b.box(Vector3(-1.9 + k * 0.62, 2.75, 0.0), Vector3(0.36, 0.3 - 0.06 * (k % 2), 0.05), Folds.I, Color("#efe8da"))
	Folds.door(b, Folds.at(0, 0, -0.2), 1.2, 2.0, BLUE, Color("#efe8da"))
	for x: float in [-3.6, 3.6]:
		Folds.window(b, Folds.at(x, 1.5, -0.2), 1.5, 1.1, Color("#efe8da"), true, BLUE)
	for x in 5:
		var at := Vector3(-5.0 + x * 2.5, 0, 3.6)
		Folds.strut(b, at, at + Vector3(0, 2.6, 0), 0.16, Color("#efe8da"))
		b.skin = PaperKit.PLANKS
		Folds.strut(b, at + Vector3(0, 2.6, 0), at + Vector3(0, 2.8, -3.8), 0.12, Color("#a87a4c"))
		b.skin = PaperKit.CARD
	for z in 5:
		b.skin = PaperKit.PLANKS
		Folds.strut(b, Vector3(-5.4, 2.75, 3.6 - z * 0.9), Vector3(5.4, 2.75, 3.6 - z * 0.9), 0.08, Color("#a87a4c"))
		b.skin = PaperKit.CARD
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 26:      # vine leaves and grapes
		var p := Vector3(rng.randf_range(-5.2, 5.2), 2.86, rng.randf_range(0.0, 3.7))
		var r := rng.randf_range(0.3, 0.6)
		Folds.lathe(b, Folds.at(p.x, p.y, p.z, rng.randf() * TAU), [[r, 0.0], [0.0, 0.2]], [[Color("#5f8f45"), Color("#4f7f3a"), Color("#7aa352"), Color("#6a4a86")][k % 4]], 6, 0.12)
	for k in 3:
		var x := -3.6 + k * 3.6
		b.box(Vector3(x, 0.76, 2.0), Vector3(1.3, 0.08, 1.1), Folds.I, Color("#6fa8c8"), Color("#efe8da"))
		b.box(Vector3(x, 0.4, 2.0), Vector3(0.14, 0.75, 0.14), Folds.I, BLUE)
		for s: float in [-1.0, 1.0]:
			b.skin = PaperKit.THATCH
			b.box(Vector3(x + s * 1.0, 0.45, 2.0), Vector3(0.46, 0.09, 0.46), Folds.I, Color("#d8b25a"))
			b.skin = PaperKit.CARD
			b.box(Vector3(x + s * 1.22, 0.8, 2.0), Vector3(0.07, 0.75, 0.46), Folds.I, BLUE)
		Folds.lathe(b, Folds.at(x, 0.8, 2.0), [[0.1, 0.0], [0.13, 0.22], [0.05, 0.36], [0.0, 0.37]], [Color("#c0683e")], 6)
	Folds.festoon(b, Vector3(-5.0, 2.6, 3.7), Vector3(5.0, 2.6, 3.7), 0.25, 8, [Color("#ffe0a0")])
	return b.mesh()


func loops(_kit: Sfx) -> Array:
	return [["waves", Sfx.loop("waves")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for k in _sails.size():
		_sails[k].rotate_object_local(Vector3.BACK, delta * (0.55 + 0.1 * k))
	if _dolphins:      # a school of them, leaping one after another across the cove and round the point
		for k in 5:
			var t := fposmod(_clock * 0.42 - k * 0.13, 4.0)
			var base := Vector3(74, SEA, 206) if int(floorf((_clock * 0.42 - k * 0.13) / 4.0)) % 2 == 0 else Vector3(268, SEA, 70)
			var up := cos(PI * t) * 0.95
			var turn := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -up)
			var at := base + Vector3((t - 0.5) * 11.0 + (k % 2) * 1.5, sin(PI * t) * 3.4 - 1.1 if t < 1.0 else -40.0, k * 1.7 - 3.0)
			Herd.pose(_dolphins, k, Transform3D(turn.scaled(Vector3.ONE * (1.25 - 0.1 * (k % 3))), at), t * TAU * 1.5, 1.0, 0.35 - 0.7 * clampf(t, 0.0, 1.0))
	near_sound("waves", car, Vector2(car.pos.x, -14.0) if car.pos.y < 60.0 else Vector2(74, 176) if car.pos.x < 150.0 else Vector2(250, car.pos.y), 60.0, -15.0, quiet, delta)
