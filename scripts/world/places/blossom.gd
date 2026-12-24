extends Place
## Blossom Valley: cherry trees dropping petals, red gates over the road, paper lanterns, tea houses, a pagoda, stepped
## rice fields, a pond of carp and red arched bridges.

const WATER := -1.2
const RED := Color("#c23a2c")
const DARK := Color("#4a3a38")
const PAPER := Color("#e8dcc4")
const TILES := [Color("#4d5866"), Color("#5a6675"), Color("#434d5a")]
const PINK := [Color("#e89ab4"), Color("#f0b4c6"), Color("#dc7f9f")]
const POND := Vector2(6, 36)
const LAMP := Color("#ffb35a")

var _carp: Array = []
var _lanterns: Array = []


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.4, "sea": WATER, "patchy": 0.3, "road": Color("#66615f"), "loam": Color("#b8a88a"), "under": [Color("#8f8776"), Color("#827a6a")], "ends": Color("#827a6a"),
		"wall": [Color("#a89f8d"), Color("#989080"), Color("#bab09c")], "rail": "lacquer", "rail_cols": [RED, Color("#a82f24"), Color("#d9a53a")], "legs": "timber", "leg_col": Color("#a82f24"), "boards": [Color("#8c5044"), Color("#80463b"), Color("#96584a"), Color("#783f35")],
		"kerb": [RED, Color("#e8dcc4")], "rut": Color("#5a4630"), "dust": Color("#d8c4b0"),
		"sky": {"clear": [Color("#ffe6cf"), 0.92, Color("#ffe9ee"), 0.42, Color("#a8d0d8"), Color("#a8647a")]},
		"fall": {"speed": 1.7, "size": Vector2(0.17, 0.12), "sway": 1.1, "ink": Color(0.95, 0.66, 0.76, 0.95), "share": 0.5}}


static func brook(p: Vector2, t: Terrain) -> float:      # how far from the stream's edge
	var x := 4.0 + 2.0 * sin(p.y * 0.07)
	return absf(p.x - x) - 5.0 + t.fine(p) * 2.0


static func paddies(p: Vector2) -> bool:
	return p.x > -44.0 and p.x < 50.0 and p.y > 129.0 and p.y < 157.0 and absf(p.x - 3.0) > 13.0 or p.x > 172.0 and p.x < 226.0 and p.y > 70.0 and p.y < 120.0


static func land(p: Vector2, t: Terrain) -> float:
	var h := smoothstep(60.0, 200.0, p.y) * 5.0 + smoothstep(90.0, 160.0, p.x) * 3.2 * smoothstep(20.0, 90.0, p.y)
	h += maxf(t.roll(p), -0.2) * 4.5 + smoothstep(12.0, 95.0, t.out(p)) * (14.0 + t.roll(p * 0.7) * 14.0)
	h = maxf(h, -0.1)
	if paddies(p):      # flooded steps, each held by a low bank
		h = 2.7 + 0.55 * floorf((p.y - 129.0) / 9.0) if p.x < 100.0 else 2.6 + 0.8 * floorf((p.y - 70.0) / 15.0) - 0.7 * floorf(maxf(p.x - 172.0, 0.0) / 12.0)
	if p.distance_to(Vector2(132, 94)) < 18.0:
		h = lerpf(4.6, h, smoothstep(10.0, 18.0, p.distance_to(Vector2(132, 94))))
	if p.distance_to(Vector2(30, 28)) < 40.0:
		h = lerpf(0.2, h, smoothstep(22.0, 40.0, p.distance_to(Vector2(30, 28))))
	h = lerpf(-3.0, h, smoothstep(0.86, 1.08, ((p - POND) / Vector2(14.0, 9.0)).length() + t.fine(p) * 0.16))
	if p.y > 58.0:
		h = lerpf(-3.2, h, smoothstep(-2.5, 2.0, brook(p, t)))
	return h


func make() -> void:
	var grass := [Color("#7f9a56"), Color("#8aa45e"), Color("#748f4d"), Color("#95ad68")]
	ground(_world.woodland(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.6:
			return [Color("#8f8776"), Color("#827a6a")][_rng.randi() % 2]
		if h < WATER + 0.6:
			return Color("#a89a7a")
		if paddies(p):
			return Color("#8fae5a") if _rng.randf() < 0.5 else Color("#9ab868")
		var c: Color = grass[_rng.randi() % 4]
		return c.lerp(Color("#e0a2b4"), smoothstep(0.02, 0.26, _track.terrain.roll(p * 1.8 + Vector2(30, 0))) * 0.62))      # fallen petals
	water(WATER, func(p: Vector2) -> Color:
		return Color("#8fd6cc") if p.distance_to(POND) < 18.0 else Color("#7cc4cc"))
	var b := PaperKit.Builder.new(3)
	_garden(b)
	add(b)
	_rice()
	for k in 7:
		var c := PaperKit.Builder.new(20 + k)
		_fish(c, [Color("#f07a3a"), Color("#efe6d4"), Color("#e0a02e")][k % 3], [Color("#efe6d4"), Color("#d8402c"), Color("#efe6d4")][k % 3])
		_carp.append(add(c, null, false))


static func _fish(b: PaperKit.Builder, a: Color, c: Color) -> void:
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.8)), [[0.0, 0.0], [0.1, 0.3], [0.28, 0.8], [0.26, 1.2], [0.0, 1.6]], [a, c, a, c], 7, 0.1)
	for s: float in [-1.0, 1.0]:
		var col := PaperKit.lin(a.lightened(0.1))
		b.tri3(Vector3(0, 0, -0.75), Vector3(s * 0.3, 0.02, -1.25), Vector3(0, 0.02, -1.0), Vector3.UP, col, col, col)
		b.tri3(Vector3(s * 0.2, 0, 0.25), Vector3(s * 0.55, 0.02, -0.1), Vector3(s * 0.2, 0, -0.05), Vector3.UP, col, col, col)


## Round the pond: raked gravel, stepping stones, a bridge like a drum and stone lanterns.
func _garden(b: PaperKit.Builder) -> void:
	var g := _track.ground(Vector2(34, 36))
	b.skin = PaperKit.GRANITE
	Folds.lathe(b, Folds.at(34, g, 37), [[9.0, -0.3], [8.9, 0.16], [8.5, 0.16], [8.4, 0.1], [0.0, 0.1]], [Color("#7e7e7a"), Color("#8f8f8a"), Color("#7e7e7a"), Color("#b3a88f")], 28, 0.0)
	b.skin = PaperKit.CARD
	for k in 11:      # raked rings in the gravel
		Folds.lathe(b, Folds.at(34, g + 0.1, 37), [[8.2 - k * 0.7, 0.0], [8.02 - k * 0.7, 0.10], [7.84 - k * 0.7, 0.0]], [Color("#cfc4ab"), Color("#8d836d")], 28, 0.0)
	for q: Array in [[33, 36.4, 1.5], [35.6, 38, 1.0], [31.4, 38.4, 0.8]]:
		b.skin = PaperKit.GRANITE
		Folds.lathe(b, Folds.at(q[0], g, q[1], q[2]), [[q[2] * 0.9, 0.0], [q[2], q[2] * 0.5], [q[2] * 0.5, q[2] * 1.3], [0.0, q[2] * 1.45]], [Color("#6f6f6c"), Color("#7e7e7a"), Color("#8f9a78")], 7, 0.14)
		b.skin = PaperKit.CARD
	for k in 14:      # the drum bridge
		var a0 := PI * k / 14.0
		var a1 := PI * (k + 1) / 14.0
		var p := Vector3(POND.x, WATER + 1.0 + sin(a0) * 2.6, POND.y - cos(a0) * 10.4)
		var q := Vector3(POND.x, WATER + 1.0 + sin(a1) * 2.6, POND.y - cos(a1) * 10.4)
		var up := Vector3(0, 1, 0)
		b.skin = PaperKit.PLANKS
		b.quad(p + Vector3(-1.3, 0, 0), p + Vector3(1.3, 0, 0), q + Vector3(1.3, 0, 0), q + Vector3(-1.3, 0, 0), up, PaperKit.lin([Color("#a85a3e"), Color("#b36346")][k % 2]))
		b.skin = PaperKit.CARD
		for s: float in [-1.3, 1.3]:
			b.skin = PaperKit.PLANKS
			Folds.strut(b, p + Vector3(s, -0.2, 0), q + Vector3(s, -0.2, 0), 0.3, RED)
			Folds.strut(b, p + Vector3(s, 0.95, 0), q + Vector3(s, 0.95, 0), 0.13, RED)
			b.skin = PaperKit.CARD
			if k % 2 == 0:
				b.skin = PaperKit.PLANKS
				Folds.strut(b, p + Vector3(s, 0, 0), p + Vector3(s, 1.1, 0), 0.16, RED)
				b.skin = PaperKit.CARD
				b.box(p + Vector3(s, 1.2, 0), Vector3(0.24, 0.2, 0.24), Folds.I, Color("#d9a53a"))


## Young rice in rows in the flooded steps.
func _rice() -> void:
	var b := PaperKit.Builder.new(12)
	var wet := PaperKit.Builder.new(13)
	var banks := [Color("#8a7a52"), Color("#7d8f4c"), Color("#94835a")]
	for area: Rect2 in [Rect2(-43, 130, 32, 27), Rect2(17, 130, 32, 27), Rect2(174, 72, 50, 46)]:
		var z := area.position.y
		while z < area.end.y - 4.0:
			var x := area.position.x
			while x < area.end.x - 4.0:
				var size := Vector2(9.4, 7.0)
				var c := Vector2(x + 5.0, z + 4.0)
				x += 10.6
				var top := -INF
				var low := INF
				var free := true
				for e: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
					var p := c + e * size * 0.5
					free = free and _track.clearance(p) > Track.WIDTH * 0.5 + 5.0
					top = maxf(top, _track.ground(p))
					low = minf(low, _track.ground(p))
				if not free or top - low > 3.0:
					continue
				var y := lerpf(low, top, 0.8)
				for s: float in [-1.0, 1.0]:      # earth banks with a grassy top
					b.box(Vector3(c.x, y - 1.2, c.y + s * size.y * 0.5), Vector3(size.x + 1.1, 3.6, 0.9), Folds.I, banks[0], banks[1])
					b.box(Vector3(c.x + s * size.x * 0.5, y - 1.2, c.y), Vector3(0.9, 3.6, size.y + 0.2), Folds.I, banks[2], banks[1])
				var h := size * 0.5 - Vector2(0.4, 0.4)
				wet.quad(Vector3(c.x - h.x, y + 0.3, c.y - h.y), Vector3(c.x + h.x, y + 0.3, c.y - h.y), Vector3(c.x + h.x, y + 0.3, c.y + h.y), Vector3(c.x - h.x, y + 0.3, c.y + h.y), Vector3.UP, PaperKit.lin(Color("#b4ddd4")))
				for r in 4:
					for q in 7:
						var at := Vector3(c.x - 3.6 + q * 1.2 + _rng.randf_range(-0.12, 0.12), y + 0.28, c.y - 2.3 + r * 1.5 + _rng.randf_range(-0.1, 0.1))
						for l in 3:
							var a := l * 2.1 + q
							var ink := PaperKit.lin([Color("#7aa83e"), Color("#a4c85a"), Color("#8cb84a")][l])
							b.tri3(at + Vector3(cos(a + 1.4), 0, sin(a + 1.4)) * 0.12, at - Vector3(cos(a + 1.4), 0, sin(a + 1.4)) * 0.12, at + Vector3(cos(a) * 0.42, 0.72, sin(a) * 0.42), Vector3.UP, ink, ink, ink)
			z += 8.2
	add(b, null, false)
	var m := _world.sea(0.0)
	m.set_shader_parameter("bed_rect", Vector4.ZERO)
	add(wet, m, false)


func spacing() -> float:
	return 1.32


func biomes() -> Array:
	return [
		{"tall": ["cherry0", "cherry1", "cherry2", "maple"], "low": ["azalea0", "tuft0", "azalea1", "moss_rock", "petals", "fern0"], "open": -0.22},
		{"tall": ["cherry1", "pine_cloud", "cherry0"], "low": ["azalea1", "moss_rock", "petals", "tuft0"], "open": -0.08},
		{"tall": ["bamboo", "bamboo", "cherry2"], "low": ["fern0", "azalea0", "moss_rock", "petals"], "open": -0.12},
	]


func biome_at(p: Vector2) -> Variant:
	if paddies(p) or brook(p, _track.terrain) < 0.5 and p.y > 58.0 or ((p - POND) / Vector2(14.0, 9.0)).length() < 1.1 or p.distance_to(Vector2(34, 37)) < 10.0:
		return {}
	return null


func library(lib: Dictionary) -> void:
	for k in 3:
		lib["cherry%d" % k] = Folds.cloud_tree(500 + k, 3.4 + 0.5 * k, 2.4 + 0.2 * k, [PINK, [Color("#f3c6d2"), Color("#eaa6bc"), Color("#f6dade")], [Color("#dc7f9f"), Color("#cf6a8f"), Color("#e89ab4")]][k], Color("#5a4240"), 7, 0.5)
	lib["maple"] = Boards.broad(510, 3.4, 2.1, [Color("#d2502c"), Color("#e0763a"), Color("#b8402a")], Color("#5a4240"), 5, {"face": Boards.LEAF, "notch": 0.42})
	lib["pine_cloud"] = Folds.cloud_tree(511, 4.0, 2.6, [Color("#3f6b45"), Color("#4f7d4c"), Color("#34593c")], Color("#7a5538"), 6, 0.26)
	lib["azalea0"] = Folds.clump(512, 0.95, 0.8, [Color("#d8447f"), Color("#5f8f45"), Color("#e8689a"), Color("#4f7f3c")])
	lib["azalea1"] = Folds.clump(513, 0.9, 0.7, [Color("#efe0dc"), Color("#5f8f45"), Color("#e6b0c0"), Color("#4f7f3c")])
	lib["moss_rock"] = Folds.rock(514, 0.9, 0.8, [Color("#8f9a58"), Color("#7f8f4e")], [Color("#7e7e7a"), Color("#8a8a84"), Color("#6f6f6c")])
	var pt := PaperKit.Builder.new(5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 16:
		var p := Vector3(rng.randf_range(-1.4, 1.4), 0.07, rng.randf_range(-1.4, 1.4))
		pt.box(p, Vector3(0.24, 0.02, 0.16), Transform3D(), PINK[k % 3])
	lib["petals"] = pt.mesh()
	var bm := PaperKit.Builder.new(6)
	for k in 9:
		var a := k * 2.4
		var p := Vector3(cos(a), 0, sin(a)) * (0.25 + 0.12 * k)
		var h := 5.0 + 1.6 * sin(k * 1.9)
		var lean := Vector3(cos(a) * 0.5, 0, sin(a) * 0.5)
		for q in 4:
			Folds.bar(bm, p + lean * (q / 4.0) + Vector3(0, h * q / 4.0, 0), p + lean * ((q + 1) / 4.0) + Vector3(0, h * (q + 1) / 4.0 - 0.04, 0), 0.085, 0.075, [Color("#8fae4a"), Color("#7a9a3e")] if q % 2 == 0 else [Color("#9cba58"), Color("#86a446")], 5, false)
		Folds.fronds(bm, Folds.at(p.x + lean.x, h * 0.86, p.z + lean.z), k, 6, 0.95, 0.24, 0.3, [Color("#7aa03e"), Color("#93b850"), Color("#688c36")], 1.6)
	lib["bamboo"] = bm.mesh()


func dress() -> void:
	put(_pagoda(5), Vector2(132, 94), 0.0, 6.0, 1.0)
	put(_pagoda(3), Vector2(-74, 90), 0.4, 5.0, 0.9)
	put(_teahouse(), Vector2(38, 21), 0.0, 6.0, 0.8)
	put(_teahouse(), Vector2(80, 38), -PI * 0.5, 6.0, 0.8)
	put(_teahouse(), Vector2(24, 92), 0.0, 6.0, 0.8)
	put(_teahouse(), Vector2(120, 142), PI, 6.0, 0.8)
	for h: Array in [[-24, 92, 0.2], [196, 22, -0.4], [256, 100, -1.2], [70, 148, PI], [-20, 186, PI], [92, -18, 0.0], [-28, -16, 0.0]]:
		put(_farm(), Vector2(h[0], h[1]), h[2], 4.6, 0.7)
	for q: Array in [[24, 0], [60, 0], [178, -26], [231, 20], [98, 82], [170, 132], [234, 158], [36, 166], [-50, 142], [34, 120], [58, 92], [28, 66], [-24, 66]]:
		over_road(_torii(q[0] == 24), q[0], q[1])
	_lantern_strings()
	for p: Vector2 in [Vector2(-9, 30), Vector2(20, 31), Vector2(27, 46), Vector2(44, 45), Vector2(122, 84), Vector2(142, 84), Vector2(120, 104), Vector2(16, 78), Vector2(34, 78), Vector2(70, 100), Vector2(146, 58), Vector2(-12, 54)]:
		put(_stone_lantern(), p, 0.0, 1.0, 0.5)
		glow(Vector3(p.x, _track.ground(p) + 1.7, p.y), 2.4, LAMP, 2.0)
	put(_drum_stage(), Vector2(56, -15), 0.0, 4.4, 0.7)
	put(_carp_poles(), Vector2(76, -13), 0.0, 3.0, 0.9)
	put(_carp_poles(), Vector2(76, 118), 0.4, 3.0, 0.9)
	put(_bell(), Vector2(112, 58), 0.0, 3.0, 0.7)
	for k in 5:
		put(_parasol(k), [Vector2(28, 28.5), Vector2(48, 28.5), Vector2(66, 32), Vector2(66, 44), Vector2(18, 100)][k], k * 1.1, 1.4, 0.6)
	trackside([[122, -12, 0.4]], [[40, -9, 0.0, 3, 4.0, 0.0], [-20, 9, PI, 3, 4.0, 0.0], [106, 176, PI, 3, 5.0, 0.0], [64, 154, 0.0, 3, 5.0, 0.0]])


## A red gate over the road.
func _torii(grand: bool) -> Mesh:
	var b := PaperKit.Builder.new(31)
	b.skin = PaperKit.PLANKS
	var h := 7.0
	for x: float in [-8.2, 8.2]:
		Folds.bar(b, Vector3(x * 1.03, -0.4, 0), Vector3(x, h, 0), 0.5, 0.42, [RED, RED.darkened(0.08)], 10)
		b.skin = PaperKit.GRANITE
		Folds.lathe(b, Folds.at(x * 1.03, 0, 0), [[0.72, -0.4], [0.66, 0.9], [0.5, 0.95]], [Color("#33302f")], 10)
		b.skin = PaperKit.PLANKS
		if grand:
			for z: float in [-1.5, 1.5]:
				Folds.bar(b, Vector3(x * 1.05, -0.4, z), Vector3(x * 1.05, 3.2, z), 0.26, 0.22, [RED, RED.darkened(0.08)], 8)
			b.box(Vector3(x * 1.04, 2.5, 0), Vector3(0.3, 0.4, 3.6), Folds.I, RED)
	b.box(Vector3(0, h - 1.0, 0), Vector3(18.6, 0.55, 0.5), Folds.I, RED)
	b.box(Vector3(0, h - 0.4, 0), Vector3(1.4, 1.1, 0.3), Folds.I, Color("#33302f"))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, h - 0.4, 0.17), Vector3(1.1, 0.85, 0.05), Folds.I, Color("#d9a53a"))
	b.skin = PaperKit.PLANKS
	for k in 10:      # the top beam sweeps up at its ends
		var x0 := -10.4 + k * 2.08
		var x1 := x0 + 2.08
		var y0 := h + 0.3 + 0.012 * x0 * x0 * 0.9
		var y1 := h + 0.3 + 0.012 * x1 * x1 * 0.9
		for e: Array in [[0.0, 0.45, 0.95, RED], [0.42, 0.26, 0.6, Color("#4a4340")]]:
			Folds.strut(b, Vector3(x0, y0 + e[0], 0), Vector3(x1, y1 + e[0], 0), e[2], e[3])
	if grand:      # a straw rope with paper streamers
		for k in 12:
			var x0 := -7.6 + k * 1.27
			var y0 := h - 1.5 - 0.7 * (1.0 - pow(x0 / 7.6, 2.0))
			var x1 := x0 + 1.27
			var y1 := h - 1.5 - 0.7 * (1.0 - pow(x1 / 7.6, 2.0))
			b.skin = PaperKit.THATCH
			Folds.strut(b, Vector3(x0, y0, 0.1), Vector3(x1, y1, 0.1), 0.34, Color("#d8b45a"))
			b.skin = PaperKit.PLANKS
			if k % 3 == 1:
				for q in 3:
					b.skin = PaperKit.CARD
					b.box(Vector3(x0 + 0.14 * (q % 2), y0 - 0.45 - q * 0.34, 0.12), Vector3(0.3, 0.32, 0.03), Folds.I, PAPER)
					b.skin = PaperKit.PLANKS
	return b.mesh()


## Paper lanterns strung across the road from post to post.
func _lantern_strings() -> void:
	var k := 0
	for q: Array in [[12, 0], [42, 0], [80, 0], [150, -10], [226, 30], [98, 100], [200, 134], [44, 120], [-20, 120], [58, 78], [44, 66], [-30, 66], [60, 166], [-34, 166]]:
		var b := PaperKit.Builder.new(40 + k)
		for x: float in [-8.4, 8.4]:
			Folds.bar(b, Vector3(x, -0.4, 0), Vector3(x, 6.6, 0), 0.16, 0.12, [DARK, DARK.lightened(0.08)], 6)
			b.box(Vector3(x, 6.7, 0), Vector3(0.4, 0.2, 0.4), Folds.I, RED)
		var node := node_of(b.mesh())
		var s := PaperKit.Builder.new(41 + k)
		for n in 9:
			var t := (n + 0.5) / 9.0
			var x := lerpf(-8.4, 8.4, t)
			var y := 6.4 - 1.5 * 4.0 * t * (1.0 - t)
			var tint: Color = [Color("#e8503a"), Color("#f0d9a8"), Color("#ec8aa4")][(n + k) % 3]
			var t1 := (n + 1.5) / 9.0
			if n < 8:
				Folds.strut(s, Vector3(x, y, 0), Vector3(lerpf(-8.4, 8.4, t1), 6.4 - 6.0 * t1 * (1.0 - t1), 0), 0.04, DARK)
			_lantern(s, Folds.at(x, y - 0.75, 0), tint, 0.40)
		var line := node_of(s.mesh())
		node.add_child(line)
		_lanterns.append(line)
		across(node, q[0], q[1], 0.7)
		var i := _track.nearest(Vector2(q[0], q[1]))
		glow(Vector3(_track.pts[i].x, _track.elev[i] + 5.0, _track.pts[i].y), 6.0, LAMP, 1.8)
		k += 1


static func _lantern(b: PaperKit.Builder, xf: Transform3D, tint: Color, r: float) -> void:
	for q: Array in [[r * 0.5, -r * 1.1, r * 0.95, -r * 0.55], [r * 0.95, -r * 0.55, r, 0.0], [r, 0.0, r * 0.95, r * 0.55], [r * 0.95, r * 0.55, r * 0.5, r * 1.1]]:
		for k in 8:
			var a := TAU * k / 8.0
			var c := TAU * (k + 1) / 8.0
			var n := Vector3(cos((a + c) * 0.5), 0, sin((a + c) * 0.5))
			b.quad(xf * Vector3(cos(a) * q[0], q[1], sin(a) * q[0]), xf * Vector3(cos(c) * q[0], q[1], sin(c) * q[0]), xf * Vector3(cos(c) * q[2], q[3], sin(c) * q[2]), xf * Vector3(cos(a) * q[2], q[3], sin(a) * q[2]), n, PaperKit.lin(tint.darkened(0.07 * (k % 2)), 0.0))
	for y: float in [-r * 1.18, r * 1.18]:
		Folds.lathe(b, xf, [[r * 0.55, y - 0.05], [r * 0.55, y + 0.05], [0.0, y + 0.06]], [Color("#33302f")], 8)
	b.box(Vector3(0, -r * 1.7, 0), Vector3(0.08, r * 0.8, 0.08), xf, Color("#d9a53a"))


## Sweeping tiled roofs one above another, white walls, red posts and a gold spire.
func _pagoda(tiers: int) -> Mesh:
	var b := PaperKit.Builder.new(50 + tiers)
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 0.1, 0), Vector3(9.4, 1.4, 9.4), Folds.I, Color("#a89f8d"), Color("#bab09c"))
	b.skin = PaperKit.CARD
	for k in 4:
		for q in 3:
			b.skin = PaperKit.BLOCKS
			b.box(Vector3(0, 0.1 + 0.2 * (2 - q), 4.9 + q * 0.4), Vector3(2.6, 0.5, 0.42), Folds.at(0, 0, 0, k * PI * 0.5), Color("#bab09c"))
			b.skin = PaperKit.CARD
	var y := 0.8
	for t in tiers:
		var w := 6.2 - t * 0.62
		var h := 2.5 - t * 0.12
		b.skin = PaperKit.PLASTER
		b.box(Vector3(0, y + h * 0.5, 0), Vector3(w, h, w), Folds.I, PAPER)
		b.skin = PaperKit.CARD
		for f: Array in Folds.faces(w, w):
			for x: float in [-0.5, -0.18, 0.18, 0.5]:
				b.skin = PaperKit.PLANKS
				b.box(Vector3(x * w, 0, 0.04), Vector3(0.26, h, 0.18), Folds.on_wall(Folds.I, f, 0, y + h * 0.5), RED)
				b.skin = PaperKit.CARD
			b.box(Vector3(0, 0, 0.05), Vector3(w * 0.3, h * 0.72, 0.1), Folds.on_wall(Folds.I, f, 0, y + h * 0.42), Color("#ffdf9e"), Color(-1, 0, 0), true)
			for x: float in [-0.08, 0.0, 0.08]:
				b.box(Vector3(x * w, 0, 0.11), Vector3(0.05, h * 0.72, 0.03), Folds.on_wall(Folds.I, f, 0, y + h * 0.42), DARK)
			for x: float in [-0.34, 0.34]:
				b.box(Vector3(x * w, 0, 0.05), Vector3(w * 0.18, h * 0.42, 0.1), Folds.on_wall(Folds.I, f, 0, y + h * 0.55), Color("#ffdf9e"), Color(-1, 0, 0), true)
			b.skin = PaperKit.PLANKS
			b.box(Vector3(0, 0, 0.55), Vector3(w + 1.2, 0.09, 0.09), Folds.on_wall(Folds.I, f, 0, y + 0.65), RED)
			b.skin = PaperKit.CARD
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, y + h, 0), Vector3(w + 0.8, 0.3, w + 0.8), Folds.I, RED)
		b.skin = PaperKit.CARD
		Folds.hip(b, Folds.at(0, y + h + 0.1, 0), w + 3.4, w + 3.4, 1.5 if t < tiers - 1 else 2.4, TILES, 0.45 if t < tiers - 1 else 0.0, 5, 0.75)
		for k in 4:
			var a := PI * 0.25 + k * PI * 0.5
			var r := (w + 3.3) * 0.5 * 1.414
			b.box(Vector3(cos(a) * r, y + h + 0.4, sin(a) * r), Vector3(0.18, 0.36, 0.18), Folds.I, Color("#d9a53a"))
		y += h + 0.95
	Folds.lathe(b, Folds.at(0, y + 1.0, 0), [[0.24, 0.0], [0.14, 3.2], [0.0, 3.8]], [Color("#d9a53a")], 6)
	for k in 5:
		Folds.lathe(b, Folds.at(0, y + 1.5 + k * 0.42, 0), [[0.1, 0.0], [0.52 - k * 0.07, 0.05], [0.1, 0.14]], [Color("#e8bc52")], 9)
	return b.mesh()


## A low tea house on a deck, paper walls alight, with a deep curved roof.
func _teahouse() -> Mesh:
	var b := PaperKit.Builder.new(60)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.35, 0), Vector3(9.4, 0.3, 7.4), Folds.I, Color("#a87a4c"), Color("#b58656"))
	for x in 5:
		for z: float in [-3.4, 3.4]:
			b.box(Vector3(-4.4 + x * 2.2, 0.0, z), Vector3(0.24, 1.0, 0.24), Folds.I, DARK)
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 1.75, -0.2), Vector3(7.0, 2.5, 4.8), Folds.I, PAPER)
	b.skin = PaperKit.PLANKS
	for f: Array in Folds.faces(7.0, 4.8):
		var at := Transform3D(Basis(), Vector3(0, 0, -0.2))
		var n := 4 if float(f[2]) > 5.0 else 3
		for k in n:
			var x := (k - (n - 1) * 0.5) * float(f[2]) / n
			var w := float(f[2]) / n - 0.28
			var xf := Folds.on_wall(at, f, x, 1.6)
			b.box(Vector3(0, 0, 0.03), Vector3(w, 1.9, 0.06), xf, Color("#ffe6b4"), Color(-1, 0, 0), true)
			for q in 3:
				b.box(Vector3((q - 1) * w * 0.33, 0, 0.08), Vector3(0.05, 1.9, 0.03), xf, DARK)
			for q in 4:
				b.box(Vector3(0, -0.72 + q * 0.48, 0.08), Vector3(w, 0.05, 0.03), xf, DARK)
			b.box(Vector3(w * 0.5 + 0.14, 0.1, 0.05), Vector3(0.2, 2.3, 0.14), xf, DARK)
	for x: float in [-4.3, 4.3]:
		for z: float in [-3.2, 3.2]:
			b.box(Vector3(x, 1.7, z), Vector3(0.2, 2.6, 0.2), Folds.I, DARK)
	Folds.hip(b, Folds.at(0, 3.0, 0), 11.0, 8.8, 2.5, TILES, 0.42, 7, 0.7)
	b.box(Vector3(0, 5.55, 0), Vector3(5.0, 0.34, 0.4), Folds.I, TILES[2])
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 2.5, 5.75, 0), Vector3(0.24, 0.7, 0.45), Folds.I, Color("#d9a53a"))
		_lantern(b, Folds.at(s * 3.2, 2.3, 3.5), Color("#e8503a"), 0.38)
	for k in 2:
		b.skin = PaperKit.GRANITE
		b.box(Vector3(0, 0.15 - k * 0.2 + 0.05, 4.0 + k * 0.4), Vector3(2.2, 0.3, 0.44), Folds.I, Color("#a89f8d"))
		b.skin = PaperKit.PLANKS
	return b.mesh()


func _farm() -> Mesh:
	var b := PaperKit.Builder.new(61)
	b.skin = PaperKit.PLANKS
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 1.1, 0), Vector3(6.6, 2.6, 4.6), Folds.I, PAPER)
	b.skin = PaperKit.PLANKS
	for f: Array in Folds.faces(6.6, 4.6):
		var n := 3 if float(f[2]) > 5.0 else 2
		for k in n + 1:
			b.box(Vector3((k - n * 0.5) * float(f[2]) / n, 0, 0.03), Vector3(0.22, 2.6, 0.1), Folds.on_wall(Folds.I, f, 0, 1.1), DARK)
		b.box(Vector3(0, 0.75, 0.03), Vector3(float(f[2]), 0.2, 0.1), Folds.on_wall(Folds.I, f, 0, 1.1), DARK)
		b.box(Vector3(0, 0, 0.05), Vector3(1.3, 1.1, 0.06), Folds.on_wall(Folds.I, f, 0, 1.2), Color("#ffe6b4"), Color(-1, 0, 0), true)
	# Deep thatch, cut square at the ends.
	Folds.thatch(b, Folds.at(0, 2.2, 0), 8.6, 6.6, 3.7, [Color("#a8834f"), Color("#b8935c"), Color("#9c7846")], 0.78, 5, 0.42)
	b.box(Vector3(0, 6.0, 0), Vector3(8.0, 0.4, 0.7), Folds.I, Color("#7a5a36"))
	for k in 5:
		b.box(Vector3(-3.4 + k * 1.7, 6.05, 0), Vector3(0.24, 0.55, 1.2), Folds.I, Color("#6a4a2e"))
	return b.mesh()


func _stone_lantern() -> Mesh:
	var b := PaperKit.Builder.new(62)
	b.skin = PaperKit.GRANITE
	var stone := Color("#a89f8d")
	Folds.lathe(b, Folds.I, [[0.6, -0.1], [0.55, 0.2], [0.2, 0.3], [0.18, 1.1], [0.5, 1.3], [0.5, 1.42]], [stone.darkened(0.1), stone, stone, stone.darkened(0.05)], 6)
	b.box(Vector3(0, 1.7, 0), Vector3(0.55, 0.5, 0.55), Folds.I, Color("#ffcf7a"), Color(-1, 0, 0), true)
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.28, 0.28]:
			b.box(Vector3(x, 1.7, z), Vector3(0.12, 0.52, 0.12), Folds.I, stone)
	Folds.hip(b, Folds.at(0, 1.95, 0), 1.35, 1.35, 0.5, [stone.darkened(0.08), stone], 0.0, 3, 0.14, PaperKit.GRANITE)
	Folds.lathe(b, Folds.at(0, 2.4, 0), [[0.1, 0.0], [0.17, 0.14], [0.0, 0.34]], [stone.lightened(0.1)], 6)
	return b.mesh()


## Drummers on a stage under a striped cloth.
func _drum_stage() -> Mesh:
	var b := PaperKit.Builder.new(63)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.4, 0), Vector3(8.0, 1.0, 4.4), Folds.I, Color("#a87a4c"), Color("#b58656"))
	for k in 16:
		b.box(Vector3(-3.75 + k * 0.5, 0.35, 2.24), Vector3(0.5, 0.8, 0.05), Folds.I, RED if k % 2 == 0 else PAPER)
	for x: float in [-3.8, 3.8]:
		for z: float in [-2.0, 2.0]:
			b.box(Vector3(x, 2.4, z), Vector3(0.2, 3.4, 0.2), Folds.I, RED)
	Folds.hip(b, Folds.at(0, 4.0, 0), 9.4, 5.8, 1.6, TILES, 0.4, 5, 0.6)
	for k in 3:
		var x := -2.5 + k * 2.5
		var drum := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 1.9, -0.4))
		b.skin = PaperKit.CARD
		Folds.lathe(b, drum, [[0.0, -0.02], [0.72, 0.0], [0.86, 0.5], [0.72, 1.0], [0.0, 1.02]], [PAPER, Color("#a83226"), Color("#b83a2c"), PAPER], 12, 0.08)
		b.skin = PaperKit.PLANKS
		Folds.person(b, Folds.at(x, 0.9, -1.2), Color("#2f4a7a"), Color("#33302f"), Color("#e8bf98"), PAPER, {"hat": "wool", "pose": "cheer" if k == 1 else "hold"})
	for k in 5:
		_lantern(b, Folds.at(-3.2 + k * 1.6, 3.4, 2.3), [Color("#e8503a"), Color("#f0d9a8")][k % 2], 0.3)
	return b.mesh()


## Poles with cloth carp swimming in the wind.
func _carp_poles() -> Mesh:
	var b := PaperKit.Builder.new(64)
	Folds.bar(b, Vector3.ZERO, Vector3(0, 9.0, 0), 0.14, 0.09, [Color("#a87a4c")], 6)
	b.box(Vector3(0, 9.2, 0), Vector3(0.5, 0.5, 0.5), Folds.at(0, 0, 0), Color("#d9a53a"))
	for k in 3:
		var c: Color = [Color("#3a3f58"), RED, Color("#2f7fa8")][k]
		var xf := Transform3D(Basis(Vector3.BACK, -PI * 0.5 - 0.22), Vector3(0.2, 8.2 - k * 1.8, 0))
		var long := 3.6 - k * 0.6
		Folds.lathe(b, xf, [[0.52, 0.0], [0.58, long * 0.2], [0.5, long * 0.4], [0.4, long * 0.6], [0.24, long * 0.8], [0.12, long * 0.9]], [PAPER, c, c.lightened(0.14), c, c.lightened(0.14)], 8, 0.08)
		for s: float in [-1.0, 1.0]:
			var col := PaperKit.lin(c)
			b.tri3(xf * Vector3(0, long * 0.88, 0), xf * Vector3(s * 0.55, long * 1.12, 0.1), xf * Vector3(0, long, 0.05), Vector3.UP, col, col, col)
			b.box(Vector3(0.0, long * 0.1, s * 0.52), Vector3(0.22, 0.22, 0.08), xf, Color("#33302f"))
	return b.mesh()


func _bell() -> Mesh:
	var b := PaperKit.Builder.new(65)
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 0.2, 0), Vector3(4.6, 0.8, 4.6), Folds.I, Color("#a89f8d"), Color("#bab09c"))
	b.skin = PaperKit.CARD
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.7, 1.7]:
			b.skin = PaperKit.PLANKS
			b.box(Vector3(x, 2.2, z), Vector3(0.3, 3.4, 0.3), Folds.I, RED)
			b.skin = PaperKit.CARD
	Folds.lathe(b, Folds.at(0, 1.3, 0), [[0.95, 0.0], [0.88, 0.15], [0.8, 1.2], [0.5, 1.7], [0.0, 1.85]], [Color("#4a7a6a"), Color("#5a8c78"), Color("#4a7a6a"), Color("#6a9c86")], 12, 0.08)
	b.skin = PaperKit.PLANKS
	Folds.bar(b, Vector3(1.1, 2.0, 0.0), Vector3(3.0, 2.1, 0.0), 0.16, 0.16, [Color("#a87a4c")], 7)
	b.skin = PaperKit.CARD
	Folds.hip(b, Folds.at(0, 3.9, 0), 5.8, 5.8, 2.0, TILES, 0.0, 5, 0.7)
	return b.mesh()


func _parasol(k: int) -> Mesh:
	var b := PaperKit.Builder.new(66 + k)
	b.skin = PaperKit.PLANKS
	Folds.strut(b, Vector3.ZERO, Vector3(0, 2.6, 0), 0.09, DARK)
	b.skin = PaperKit.CARD
	b.skin = PaperKit.CANVAS
	Folds.lathe(b, Folds.at(0, 2.2, 0), [[1.8, 0.0], [1.2, 0.3], [0.6, 0.5], [0.0, 0.62]], [RED, PAPER, RED], 14, 0.1)
	b.skin = PaperKit.CARD
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.4, 0.9), Vector3(2.2, 0.16, 0.8), Folds.I, RED)
	b.skin = PaperKit.CARD
	for x: float in [-0.9, 0.9]:
		b.skin = PaperKit.PLANKS
		b.box(Vector3(x, 0.18, 0.9), Vector3(0.14, 0.4, 0.6), Folds.I, DARK)
		b.skin = PaperKit.CARD
	Folds.person(b, Folds.at(0.5, 0.0, -0.7, 0.3), PINK[k % 3], Color("#8a4f6a"), Color("#e8bf98"), Color("#33302f"), {"hat": "none", "pose": "chat"})
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["birds", Sfx.loop("garden")]]


func move(_delta: float, _car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for k in _lanterns.size():
		_lanterns[k].rotation.x = 0.05 * sin(_clock * 1.4 + k * 1.7)
	for k in _carp.size():
		var a := _clock * (0.28 + 0.03 * (k % 3)) + k * 0.9
		var r := 0.45 + 0.35 * sin(k * 2.3)
		var fish: Node3D = _carp[k]
		fish.position = Vector3(POND.x + cos(a) * 10.0 * r + 3.0 * signf(sin(k * 1.7)), WATER + 0.05, POND.y + sin(a) * 6.0 * r)
		fish.rotation.y = atan2(-sin(a) * 10.0, cos(a) * 6.0) + 0.2 * sin(_clock * 5.0 + k)
	if _sounds.has("birds"):
		_sounds.birds.loud = -80.0 if quiet else -12.0
