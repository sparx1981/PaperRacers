extends Place
## French Lakes: a chateau with its garden, vineyards in rows, lavender and sunflowers, poplar avenues, and an old
## stone bridge over a lake with swans and rowing boats.

const LAKE := -1.0
const CREAM := Color("#dfd2b6")
const SLATE := [Color("#4d5c72"), Color("#5a697f"), Color("#435268")]
const TILE := [Color("#a35a42"), Color("#96503a"), Color("#b0674e")]
const VILLAGE := Vector2(36, 86)

var _spray: Array = []


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.1, "sea": LAKE, "patchy": 0.3, "road": Color("#5f5e62"), "loam": Color("#a8946f"), "under": [Color("#b3a48a"), Color("#a5967c")], "ends": Color("#a5967c"),
		"wall": [Color("#c9bca2"), Color("#b8aa8e"), Color("#dbcfb6")], "rail": "stone", "rail_cols": [Color("#cbbd9f"), Color("#b9ab8d"), Color("#ddd1b7")], "legs": "stone", "leg_col": Color("#bfb091"), "boards": [Color("#8f8574"), Color("#857b6a"), Color("#998f7d"), Color("#8a806f"), Color("#7e7564")],
		"kerb": [Color("#3a5fa0"), Color("#e8e0d0")], "rut": Color("#6a5232"), "dust": Color("#cbb68c"),
		"paving": {"pont": {"cols": [Color("#a89d8a"), Color("#9a8f7d"), Color("#b3a896")], "long": 1.6, "joint": Color("#7d7464"), "grip": 0.96}}}


static func lake(p: Vector2, t: Terrain) -> float:      # how far inside the shore, less than nothing on land
	var q := (p - Vector2(62, 139)) / Vector2(56, 36)
	return (1.0 - q.length()) * 36.0 + t.fine(p) * 3.0


static func land(p: Vector2, t: Terrain) -> float:
	var east := smoothstep(120.0, 172.0, p.x) * 3.6
	var south := smoothstep(166.0, 190.0, p.y) * 3.6
	var h := maxf(east, south * smoothstep(20.0, 100.0, p.x)) + maxf(t.roll(p), -0.2) * 5.0
	var out: float = t.out(p)
	h += smoothstep(12.0, 95.0, out) * (13.0 + t.roll(p * 0.7) * 13.0)
	if p.distance_to(Vector2(40, 30)) < 48.0:
		h = lerpf(0.3, h, smoothstep(26.0, 48.0, p.distance_to(Vector2(40, 30))))
	if p.distance_to(VILLAGE) < 26.0:
		h = lerpf(0.5, h, smoothstep(14.0, 26.0, p.distance_to(VILLAGE)))
	return lerpf(maxf(h, -0.2), -4.0, smoothstep(-3.0, 5.0, lake(p, t)))


const LAVENDER := Rect2(-46, 76, 26, 26)
const SUNS := Rect2(140, 76, 22, 28)
const BAY := 3.0
const VINES := [Rect2(150, 40, 44, 26), Rect2(160, 112, 38, 44), Rect2(40, 226, 80, 30), Rect2(238, 60, 40, 60), Rect2(100, 170, 80, 30)]


func make() -> void:
	var grass := [Color("#6f8f42"), Color("#78964a"), Color("#66863c"), Color("#829d52")]
	var stone := [Color("#b3a48a"), Color("#a5967c")]
	ground(_world.woodland(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.55:
			return stone[_rng.randi() % 2]
		if h < LAKE + 0.5:
			return Color("#a8946a") if h > LAKE - 0.6 else Color("#7d8a68")
		if LAVENDER.has_point(p) or VINES.any(func(r): return r.has_point(p)) or SUNS.has_point(p):
			return Color("#9a7f55") if int(floorf(p.x / 3.0)) % 2 == 0 else Color("#8f754d")
		if absf(p.x - 40.0) < 25.0 and absf(p.y - 30.0) < 19.0:
			return Color("#86a848") if (int(floorf(p.x / 6.0)) + int(floorf(p.y / 6.0))) % 2 == 0 else Color("#7b9c40")
		var c: Color = grass[_rng.randi() % 4]
		var field := _track.terrain.roll(p * 1.7 + Vector2(40, 90))
		return c.lerp(Color("#b9a35c"), smoothstep(0.16, 0.26, field) * 0.6))
	water(LAKE, func(p: Vector2) -> Color:
		return Color("#8fd0c0").lerp(Color("#4f9fc0"), smoothstep(-1.0, 14.0, lake(p, _track.terrain))))
	var b := PaperKit.Builder.new(3)
	_garden(b)
	add(b)
	var pads := PaperKit.Builder.new(7)
	for k in 46:      # water lilies by the shore
		var a := _rng.randf() * TAU
		var p := Vector2(62, 139) + Vector2(cos(a) * 56.0, sin(a) * 36.0) * _rng.randf_range(0.70, 0.88)
		if absf(p.y - 118.0) < 9.0 or _track.terrain.at(p) > LAKE - 0.3:
			continue
		for q in 4:
			var c := p + Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.6, 1.6))
			Folds.lathe(pads, Folds.at(c.x, LAKE + 0.04, c.y), [[_rng.randf_range(0.4, 0.75), 0.0], [0.0, 0.05]], [Color("#5f9a4a") if q % 2 else Color("#4f8a44")], 7, 0.12)
			if q == 0:
				Folds.lathe(pads, Folds.at(c.x, LAKE + 0.1, c.y), [[0.12, 0.0], [0.32, 0.22], [0.0, 0.12]], [Color("#e79ab8"), Color("#f3d36a")], 6, 0.12)
	add(pads, null, false)


## The formal garden behind the chateau: gravel walks, clipped hedges, beds of flowers and a fountain that plays.
func _garden(b: PaperKit.Builder) -> void:
	var y := 0.36
	var gravel := Color("#d9c7a0")
	for q: Array in [[40, 40, 40, 2.4], [40, 40, 2.4, 15], [40, 47, 40, 2.0], [40, 33.6, 40, 2.2], [21, 40, 2.0, 15], [59, 40, 2.0, 15]]:
		b.box(Vector3(q[0], y - 0.3, q[1]), Vector3(q[2], 0.72, q[3]), Folds.I, gravel)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := Vector2(40.0 + sx * 10.0, 40.2 + sz * 3.6)
			for e: Array in [[0, 2.0, 15.0, 0.5], [0, -2.0, 15.0, 0.5], [7.3, 0, 0.5, 4.4], [-7.3, 0, 0.5, 4.4]]:
				b.box(Vector3(c.x + e[0], y + 0.3, c.y + e[1]), Vector3(e[2], 0.75, e[3]), Folds.I, Color("#4c7a35"), Color("#639243"))
			for k in 11:
				for r in 2:
					var bloom: Color = [Color("#d9455a"), Color("#f0c23c"), Color("#e8e0d0"), Color("#9a6cc0")][(k + r * 2) % 4]
					Folds.lathe(b, Folds.at(c.x - 6.2 + k * 1.24, y, c.y - 0.75 + r * 1.5, k), [[0.42, 0.1], [0.5, 0.3], [0.0, 0.62]], [Color("#5f8f45"), bloom], 6, 0.12)
			for x: float in [-7.3, 7.3]:      # clipped cones at the corners
				Folds.lathe(b, Folds.at(c.x + x, y, c.y + sz * 2.0), [[0.75, 0.2], [0.55, 1.3], [0.0, 2.6]], [Color("#3f6f35"), Color("#558541")], 8, 0.12)
	b.skin = PaperKit.GRANITE
	Folds.lathe(b, Folds.at(40, y, 40.2), [[3.0, 0.0], [3.0, 0.6], [2.6, 0.62], [2.6, 0.3]], [CREAM, CREAM.lightened(0.08), CREAM.darkened(0.2)], 14)
	b.skin = PaperKit.CARD
	Folds.lathe(b, Folds.at(40, y, 40.2), [[2.6, 0.42], [0.0, 0.44]], [Color("#6cc0cc")], 14, 0.05)
	b.skin = PaperKit.GRANITE
	Folds.lathe(b, Folds.at(40, y, 40.2), [[0.4, 0.3], [0.25, 1.4], [1.2, 1.8], [0.0, 1.76]], [CREAM.darkened(0.1), CREAM, Color("#6cc0cc")], 10)
	b.skin = PaperKit.CARD
	for k in 6:
		var a := TAU * k / 6.0
		curtain(Vector3(40 + cos(a) * 0.9, y + 1.9, 40.2 + sin(a) * 0.9), Vector3(40 + cos(a + 0.7) * 0.9, y + 1.9, 40.2 + sin(a + 0.7) * 0.9), Vector3(cos(a + 0.35), 0.4, sin(a + 0.35)) * 1.1, y + 0.45, Color("#c4ecf0"), 0.85, false)


func spacing() -> float:
	return 1.45


func biomes() -> Array:
	return [
		{"tall": ["oak0", "poplar0", "elm0", "oak1"], "low": ["sward0", "poppy", "hedge0", "daisy", "poppy"], "open": 0.18},
		{"tall": ["poplar0", "poplar1"], "low": ["sward0", "poppy", "daisy", "bale", "sward1"], "open": 0.26},
		{"tall": ["oak1", "elm1", "oak0"], "low": ["hedge1", "fern0", "daisy", "sward0"], "open": 0.04},
	]


func biome_at(p: Vector2) -> Variant:
	if LAVENDER.has_point(p) or SUNS.has_point(p) or VINES.any(func(r): return r.has_point(p)) or absf(p.x - 40.0) < 26.0 and p.y > 9.0 and p.y < 51.0:
		return {}
	if _track.ground(p) < LAKE + 0.15:
		return {"tall": [], "low": ["bulrush0"], "open": 9.0, "share": 0.4} if lake(p, _track.terrain) < 5.0 else {}
	return null


func library(lib: Dictionary) -> void:
	for k in 2:
		lib["poplar%d" % k] = Folds.spire(600 + k, 8.6 + k * 1.2, 1.15, [Color("#5d8a3a"), Color("#6f9c44"), Color("#86ad4e")], Color("#7a6550"), 1.3)
		lib["oak%d" % k] = Folds.cloud_tree(610 + k, 4.0 + k * 0.5, 2.5, [Color("#5f8a3a"), Color("#739e42"), Color("#88b04c")] if k == 0 else [Color("#7a9a3c"), Color("#93ad48"), Color("#a8bd58")], Color("#6f543c"), 7, 0.7)
	for k in 2:
		lib["elm%d" % k] = Folds.cloud_tree(640 + k, 5.0 + k, 2.7, [[Color("#4f7f38"), Color("#5f8f3f"), Color("#75a34a")], [Color("#c4a03c"), Color("#d6b54c"), Color("#b08c34")]][k], Color("#6f543c"), 8, 0.85)
		lib["hedge%d" % k] = Folds.clump(650 + k, 1.3 + 0.3 * k, 1.1, [Color("#5a8438"), Color("#6f9a42"), Color("#84ac4c"), Color("#4f7834")])
		lib["sward%d" % k] = Folds.clump(660 + k, 0.75, 0.6, [Color("#7ea548"), Color("#6b9140"), Color("#94b858"), Color("#a8a452")], 5)
	lib["poppy"] = Folds.clump(620, 0.7, 0.5, [Color("#d8402c"), Color("#6f9a3e"), Color("#e8553a"), Color("#5f8a3a")], 4)
	lib["daisy"] = Folds.clump(621, 0.6, 0.42, [Color("#ece3cc"), Color("#6f9a3e"), Color("#f0c23c"), Color("#5f8a3a")], 4)
	lib["bale"] = _roll()


func _roll() -> Mesh:
	var b := PaperKit.Builder.new(8)
	Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.7, 0.75, 0)), [[0.0, 0.0], [0.76, 0.0], [0.76, 1.4], [0.0, 1.4]], [Color("#c49a45"), Color("#d8b45a"), Color("#c49a45")], 12, 0.09)
	for x: float in [-0.35, 0.35]:
		Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.05, 0.75, 0)), [[0.78, 0.0], [0.78, 0.09]], [Color("#a87f35")], 12)
	return b.mesh()


func dress() -> void:
	put(_chateau(), Vector2(40, 25), 0.0, 13.0, 0.9)
	keep(Vector2(28, 40), 11.0)
	keep(Vector2(52, 40), 11.0)
	put(_village_church(), VILLAGE + Vector2(-2, 4), PI, 6.0, 0.9)
	var walls := [CREAM, Color("#d9b98c"), Color("#d8c9b4"), Color("#cfa98a")]
	var shut := [Color("#5f86a8"), Color("#6f9a6a"), Color("#a84d4a"), Color("#4f7a86")]
	var n := 0
	for h: Array in [[18, 78, 0.0], [30, 77, 0.0], [48, 78, 0.0], [60, 79, 0.1], [16, 92, 0.7], [52, 92, PI], [-28, 26, PI * 0.5], [-28, 38, PI * 0.5], [74, 30, -0.6], [148, 56, 0.4], [146, 168, 0.3], [-34, 128, 1.4], [-32, 146, 1.7], [0, 192, 0.0], [156, 100, -PI * 0.5]]:
		var b := PaperKit.Builder.new(70 + n)
		Folds.house(b, Folds.I, 6.4 + (n % 3), 4.8, 1 + (n + 1) % 2, walls[n % 4], TILE if n % 3 else SLATE, Color("#ece4d2"), shut[n % 4], 2.1, Color("#b3a48a"))
		put(b.mesh(), Vector2(h[0], h[1]), h[2], 4.6, 0.7)
		n += 1
	# Poplars down both sides of the long straight, and planes along the start.
	var spires := [Folds.spire(600, 8.6, 1.15, [Color("#5d8a3a"), Color("#6f9c44"), Color("#86ad4e")], Color("#7a6550"), 1.3), Folds.spire(601, 9.8, 1.25, [Color("#557f36"), Color("#668f40"), Color("#7da24a")], Color("#7a6550"), 1.3)]
	for k in 13:
		for left: bool in [true, false]:
			beside(spires[k % 2], s_near(206, 34) + k * 11.0 * _track.hand, left, 2.4, 1.7, 0.7)
	_rows()
	put(_wine_cart(), Vector2(190, 56), -1.2, 2.6, 0.6)
	put(_market(), Vector2(0, -14), 0.0, 4.6, 0.6)
	put(_market(), Vector2(22, -14.5), 0.0, 4.6, 0.6)
	put(_fete(), Vector2(66, -15), 0.0, 5.0, 0.7)
	for k in 3:
		beside(_signpost(["LAC", "VIN", "PONT"][k]), [s_near(120, 0), s_near(220, 70), s_near(30, 198)][k], _track.back, 2.0, 1.2, 0.5)
	for k in 7:
		var at: Vector2 = [Vector2(28, 134), Vector2(74, 150), Vector2(92, 132), Vector2(56, 106), Vector2(20, 142), Vector2(80, 104), Vector2(50, 158)][k]
		var berth := Node3D.new()
		var boat := node_of(Folds.boat(30 + k, 4.4 + k % 2, [Color("#a84d4a"), Color("#4f7a86"), Color("#e0d6c0"), Color("#5f8a4a")][k % 4], Color("#ece4d2"), false))
		berth.add_child(boat)
		stand(berth, at, k * 0.9, 0.0, 0.5, LAKE + 0.06)
		scenery._afloat.append([boat, 0.0, at.x])
	add_child(Herd.Swans.new([[Vector2(38, 134), 5.0, 4], [Vector2(84, 140), 6.5, 5], [Vector2(60, 104), 8.0, 4]], LAKE, Herd.skin("swan", scenery.materials)))
	trackside([[96, -11, 0.0], [146, 12, -PI * 0.5]], [[-24, -9, 0.0, 4, 4.0, 0.0], [44, -9, 0.0, 4, 4.4, 0.0], [120, 128, PI, 3, 4.0, 0.0], [100, 72, PI, 3, 4.0, 0.0]])


## Vines, lavender and sunflowers, in rows.
func _rows() -> void:
	for r: Rect2 in VINES:
		var bays: Array[Transform3D] = []
		var z := r.position.y
		while z < r.end.y:
			var x := r.position.x + BAY * 0.5
			while x < r.end.x:
				var p := Vector2(x, z)
				if _track.clearance(p) > 10.0 and _track.terrain.normal(p).y > 0.86 and minf(_track.terrain.normal(p + Vector2(BAY * 0.7, 0)).y, _track.terrain.normal(p - Vector2(BAY * 0.7, 0)).y) > 0.82 and lake(p, _track.terrain) < -2.0:
					var l := _track.ground(p - Vector2(BAY * 0.5, 0))
					var h := _track.ground(p + Vector2(BAY * 0.5, 0))
					var way := Vector3(BAY, h - l, 0) / BAY      # follows the slope, posts upright
					bays.append(Transform3D(Basis(way, Vector3.UP, Vector3.BACK), Vector3(x, (l + h) * 0.5, z)))
				x += BAY
			z += 3.4
		for part in 3:
			_sow(_vine(part), bays.filter(func(t: Transform3D) -> bool: return part == 0 or (int(t.origin.x / BAY) + int(t.origin.z / 3.4)) % 2 == part - 1), r, part > 0)
	var b := PaperKit.Builder.new(13)
	var lav := LAVENDER.position.x
	while lav < LAVENDER.end.x:
		var z := LAVENDER.position.y
		while z < LAVENDER.end.y:
			if _track.clearance(Vector2(lav, z)) > 9.0:
				var k := int(lav * 2.0 + z)
				Folds.lathe(b, Folds.at(lav, _track.ground(Vector2(lav, z)), z, k), [[0.45, 0.0], [0.62, 0.3], [0.0, 0.78]], [Color("#7f8f62"), [Color("#8a6cc4"), Color("#9f80d6"), Color("#7a5cb4")][k % 3]], 7, 0.12)
			z += 1.05
		lav += 2.2
	add(b, null, false)
	b = PaperKit.Builder.new(14)
	var sx := SUNS.position.x
	while sx < SUNS.end.x:
		var z := SUNS.position.y
		while z < SUNS.end.y:
			if _track.clearance(Vector2(sx, z)) > 9.0:
				var y := _track.ground(Vector2(sx, z))
				Folds.strut(b, Vector3(sx, y, z), Vector3(sx, y + 1.5, z), 0.09, Color("#5f8f3a"))
				b.box(Vector3(sx, y + 0.7, z), Vector3(0.7, 0.06, 0.28), Folds.at(0, 0, 0), Color("#6f9f42"))
				var face := Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(sx, y + 1.55, z))
				Folds.lathe(b, face, [[0.42, 0.0], [0.2, 0.08], [0.0, 0.12]], [Color("#f2bf2c"), Color("#6a4226")], 9, 0.16)
			z += 1.7
		sx += 1.9
	add(b, null, false)


## The same piece many times over in one field, in one go.
func _sow(mesh: Mesh, at: Array, field: Rect2, leafy := false) -> void:
	if at.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	var low := INF
	var high := -INF
	for k in at.size():
		mm.set_instance_transform(k, at[k] if not leafy else at[k] * Transform3D(Basis.from_scale(Vector3(1.5, 1.0, 0.8)), Vector3(0, 0.35, 0)))
		low = minf(low, at[k].origin.y)
		high = maxf(high, at[k].origin.y)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Boards.skin(mesh, _mat)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(field.position.x - 2, low - 1, field.position.y - 2), Vector3(field.size.x + 4, high - low + 4, field.size.y + 4))
	add_child(node)


## One bay of a vineyard: 0 posts, wires, stems and grapes; 1 and 2 the leaves that climb along them.
func _vine(part: int) -> Mesh:
	if part > 0:
		return Boards.shrub(660 + part, 1.15, 1.5, [Color("#5f8f3a"), Color("#7fab48"), Color("#4f7f36"), Color("#96b850") if part == 1 else Color("#b8a044")], 9)
	var b := PaperKit.Builder.new(12)
	b.skin = PaperKit.BARK
	var wood := Color("#8a6a4a")
	Folds.strut(b, Vector3(-BAY * 0.5, -0.3, 0), Vector3(-BAY * 0.5, 2.05, 0), 0.13, wood)
	for x: float in [-0.7, 0.75]:
		Folds.strut(b, Vector3(x, -0.2, 0), Vector3(x + 0.12, 0.6, 0.05), 0.15, Color("#6a4a34"))
	b.skin = PaperKit.CARD
	for y: float in [0.9, 1.75]:
		b.box(Vector3(0, y, 0), Vector3(BAY, 0.04, 0.04), Folds.I, Color("#c9c0b0"))
	for g: Array in [[-1.0, 0.62], [0.1, -0.66], [1.05, 0.6]]:
		Folds.lathe(b, Folds.at(g[0], 0.42, g[1]), [[0.0, 0.0], [0.13, 0.14], [0.19, 0.42], [0.0, 0.5]], [Color("#6a3a86"), Color("#7f4a9c"), Color("#5a3074")], 6, 0.1)
	return b.mesh()


## The chateau: a long pale front, slate roofs, round towers with pointed caps and a double stair.
func _chateau() -> Mesh:
	var b := PaperKit.Builder.new(40)
	b.skin = PaperKit.BLOCKS
	var trim := Color("#ece4d2")
	var quoin := Color("#c4b594")
	for q: Array in [[0.0, 0.0, 7.4, 6.4, 8.4, 4.4], [-8.2, 0.2, 9.4, 5.4, 6.4, 3.4], [8.2, 0.2, 9.4, 5.4, 6.4, 3.4]]:
		var xf := Folds.at(q[0], 0, q[1])
		b.box(Vector3(0, q[4] * 0.5 - 0.4, 0), Vector3(q[2], q[4] + 0.8, q[3]), xf, CREAM)
		b.skin = PaperKit.STONE
		b.box(Vector3(0, 0.25, 0), Vector3(q[2] + 0.3, 1.3, q[3] + 0.3), xf, quoin)
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(0, 3.35, 0), Vector3(q[2] + 0.2, 0.22, q[3] + 0.2), xf, trim)
		b.box(Vector3(0, q[4] - 0.1, 0), Vector3(q[2] + 0.5, 0.36, q[3] + 0.5), xf, trim)
		Folds.hip(b, Folds.at(q[0], q[4], q[1]), q[2] + 0.6, q[3] + 0.6, q[5], SLATE, 0.62, 6)
		for f: Array in Folds.faces(q[2], q[3]):
			var n := 2 if float(f[2]) < 6.0 else 3 if q[0] == 0.0 else 4
			for k in n:
				var x := (k - (n - 1) * 0.5) * float(f[2]) / n
				for y: float in ([2.0, 4.9, 7.2] if q[0] == 0.0 else [2.0, 4.9]):
					if y < 3.0 and q[0] == 0.0 and k == 1 and f[0] == 0.0:
						continue
					Folds.window(b, Folds.on_wall(xf, f, x, y), 0.8, 1.5 if y < 7.0 else 1.0, trim)
	for x: float in [-10.6, -5.8, 5.8, 10.6]:      # dormers in the wings' roofs
		b.skin = PaperKit.PLASTER
		b.box(Vector3(x, 7.3, 2.0), Vector3(1.1, 1.3, 1.6), Folds.I, CREAM)
		b.skin = PaperKit.BLOCKS
		Folds.window(b, Folds.at(x, 7.3, 2.82), 0.55, 0.8, trim)
		Folds.hip(b, Folds.at(x, 7.95, 2.0), 1.5, 2.0, 0.9, SLATE, 0.0, 3)
	for x: float in [-13.4, 13.4, -4.4, 4.4]:
		var big := absf(x) > 10.0
		var r := 2.3 if big else 1.25
		var h := 8.4 if big else 9.6
		var z := 0.4 if big else 3.1
		Folds.lathe(b, Folds.at(x, 0, z), [[r + 0.25, -0.8], [r + 0.2, 1.0], [r, 1.05], [r, h], [r + 0.35, h + 0.2], [r + 0.35, h + 0.55]], [quoin, trim, CREAM, trim, trim], 14, 0.06)
		b.skin = PaperKit.TILES
		Folds.lathe(b, Folds.at(x, 0, z), [[r + 0.55, h + 0.5], [r * 0.62, h + 2.4 * r * 0.55], [0.0, h + 5.2 * r * 0.55]], SLATE, 14, 0.10)
		b.skin = PaperKit.BLOCKS
		b.skin = PaperKit.CARD
		Folds.lathe(b, Folds.at(x, 0, z), [[0.08, h + 5.0 * r * 0.55], [0.2, h + 5.4 * r * 0.55], [0.0, h + 6.4 * r * 0.55]], [Color("#dcae3c")], 6)
		b.skin = PaperKit.BLOCKS
		for y: float in [2.2, 5.2, 7.6]:
			for a: float in [-0.7, 0.0, 0.7]:
				if y < h - 0.6 and (big or a == 0.0):
					Folds.window(b, Transform3D(Basis(Vector3.UP, a), Vector3(x, 0, z)) * Folds.at(0, y, r - 0.02), 0.55, 1.1, trim)
	for x: float in [-9.4, -2.4, 2.4, 9.4]:      # chimneys
		b.skin = PaperKit.BRICK
		b.box(Vector3(x, 10.8 if absf(x) < 5.0 else 8.6, -1.6), Vector3(0.9, 4.4, 0.8), Folds.I, Color("#b5684a"))
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(x, 13.0 if absf(x) < 5.0 else 10.8, -1.6), Vector3(1.1, 0.24, 1.0), Folds.I, trim)
	b.hearths = [[Vector3(-9.4, 11.0, -1.6), 1.0], [Vector3(2.4, 13.2, -1.6), 1.1]]
	Folds.door(b, Folds.at(0, 0.9, 3.2), 1.7, 2.7, Color("#7a3f32"), trim)
	for k in 6:
		b.box(Vector3(0, 0.75 - k * 0.15 - 0.4, 3.7 + k * 0.42), Vector3(4.4 + k * 0.7, 0.9, 0.44), Folds.I, trim.darkened(0.05), trim)
	return b.mesh()


func _village_church() -> Mesh:
	var b := PaperKit.Builder.new(41)
	b.skin = PaperKit.STONE
	var wall := Color("#cdbd9c")
	var trim := Color("#ece4d2")
	b.box(Vector3(0, 2.0, 0), Vector3(5.6, 5.6, 10.0), Folds.I, wall)
	Folds.gable(b, Folds.at(0, 4.8, 0, PI * 0.5), 10.0, 5.6, 3.0, SLATE, 0.4, 6, wall)
	b.box(Vector3(0, 5.0, 5.4), Vector3(3.8, 11.0, 3.8), Folds.I, wall)
	for y: float in [3.6, 7.0, 10.4]:
		b.box(Vector3(0, y, 5.4), Vector3(4.1, 0.25, 4.1), Folds.I, trim)
	Folds.hip(b, Folds.at(0, 10.5, 5.4), 4.4, 4.4, 7.0, SLATE, 0.0, 6)
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 18.2, 5.4), Vector3(0.12, 1.6, 0.12), Folds.I, Color("#dcae3c"))
	b.box(Vector3(0, 18.4, 5.4), Vector3(0.7, 0.12, 0.12), Folds.I, Color("#dcae3c"))
	b.skin = PaperKit.STONE
	for f: Array in Folds.faces(3.8, 3.8):
		var at := Transform3D(Basis(), Vector3(0, 0, 5.4))
		for x: float in [-0.7, 0.7]:
			b.skin = PaperKit.CARD
			b.box(Vector3(x, 0, 0.02), Vector3(0.75, 1.9, 0.08), Folds.on_wall(at, f, 0, 8.8), Color("#3a3436"))
			b.skin = PaperKit.STONE
			for k in 4:
				b.box(Vector3(x, -0.7 + k * 0.45, 0.07), Vector3(0.75, 0.12, 0.08), Folds.on_wall(at, f, 0, 8.8), wall.darkened(0.15))
		Folds.lathe(b, Folds.on_wall(at, f, 0, 5.7) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[0.85, -0.02], [0.85, 0.12], [0.0, 0.13]], [trim, Color("#efe6d4")], 14, 0.0)
		b.skin = PaperKit.CARD
		b.box(Vector3(0, 0.25, 0.16), Vector3(0.08, 0.6, 0.03), Folds.on_wall(at, f, 0, 5.7), Color("#33302f"))
		b.box(Vector3(0.18, 0, 0.16), Vector3(0.42, 0.08, 0.03), Folds.on_wall(at, f, 0, 5.7), Color("#33302f"))
		b.skin = PaperKit.STONE
	Folds.door(b, Folds.at(0, 0, 7.3), 1.5, 2.6, Color("#7a4a30"), trim)
	for k in 4:
		for s: float in [-1.0, 1.0]:
			var w := Folds.at(s * 2.8, 2.5, -3.6 + k * 2.2, s * PI * 0.5)
			Folds.window(b, w, 0.8, 2.0, trim)
			b.skin = PaperKit.BLOCKS
			b.box(Vector3(s * 3.1, 1.6, -4.7 + k * 2.2), Vector3(0.7, 4.0, 0.5), Folds.I, wall.darkened(0.08), trim)
			b.skin = PaperKit.STONE
	return b.mesh()


func _wine_cart() -> Mesh:
	var b := PaperKit.Builder.new(42)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.95, 0), Vector3(1.9, 0.2, 3.6), Folds.I, Color("#a06a40"))
	for s: float in [-1.0, 1.0]:
		ArenaKit.wheel(b, Vector3(s * 1.1, 0.8, -0.2), 0.8, 0.16, Color("#a06a40"))
		Folds.strut(b, Vector3(s * 0.6, 0.9, 1.7), Vector3(s * 0.45, 0.3, 4.2), 0.12, Color("#8a5a3b"))
		for k in 2:
			_barrel(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 0.46, 1.5, -1.6 + k * 1.6)))
	_barrel(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.2, -0.8)))
	_barrel(b, Folds.at(2.4, 0, 0.6))
	return b.mesh()


static func _barrel(b: PaperKit.Builder, xf: Transform3D) -> void:
	var was := b.skin
	b.skin = PaperKit.PLANKS
	Folds.lathe(b, xf, [[0.0, 0.02], [0.36, 0.0], [0.42, 0.25], [0.46, 0.5], [0.46, 0.75], [0.42, 1.0], [0.36, 1.25], [0.0, 1.23]], [Color("#c29a6d"), Color("#9a6238"), Color("#5a5f66"), Color("#a86c3e"), Color("#5a5f66"), Color("#9a6238"), Color("#c29a6d")], 10, 0.1)
	b.skin = was


## A market stall: striped awning, crates of fruit, cheeses and bread.
func _market() -> Mesh:
	var b := PaperKit.Builder.new(43)
	b.skin = PaperKit.PLANKS
	var stripe := [Color("#a84d4a"), Color("#ece4d2")]
	for x: float in [-3.4, 0.0, 3.4]:
		for z: float in [-1.2, 1.2]:
			Folds.strut(b, Vector3(x, 0, z), Vector3(x, 2.3 + (0.6 if z < 0 else 0.0), z), 0.1, Color("#8a5a3b"))
	for k in 14:
		var x := -3.6 + k * 0.515
		var c := PaperKit.lin(stripe[k % 2])
		b.skin = PaperKit.CANVAS
		b.quad(Vector3(x, 2.25, 1.7), Vector3(x + 0.515, 2.25, 1.7), Vector3(x + 0.515, 3.0, -1.4), Vector3(x, 3.0, -1.4), Vector3(0, 0.95, 0.25), c)
		b.skin = PaperKit.PLANKS
		b.skin = PaperKit.CANVAS
		b.box(Vector3(x + 0.257, 2.1, 1.7), Vector3(0.5, 0.32, 0.04), Folds.I, stripe[k % 2])
		b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.45, 0.4), Vector3(7.0, 0.9, 1.3), Folds.I, Color("#a87a4c"), Color("#c29a6d"))
	var goods := [Color("#d8402c"), Color("#f0a02e"), Color("#7aa352"), Color("#f0c23c"), Color("#6a3a78"), Color("#d8a860")]
	for k in 6:
		b.box(Vector3(-2.9 + k * 1.16, 1.0, 0.5), Vector3(1.0, 0.24, 0.9), Folds.I, Color("#8a5a3b"))
		for q in 9:
			b.skin = PaperKit.CARD
			Folds.lathe(b, Folds.at(-3.2 + k * 1.16 + (q % 3) * 0.3, 1.08, 0.22 + (q / 3) * 0.28), [[0.13, 0.0], [0.15, 0.12], [0.0, 0.26]], [goods[k], (goods[k] as Color).lightened(0.12)], 5, 0.1)
			b.skin = PaperKit.PLANKS
	for k in 2:
		Folds.person(b, Folds.at(-1.6 + k * 3.0, 0, -0.7), [Color("#5f86a8"), Color("#ece4d2")][k], Color("#3b4252"), Color("#e8bf98"), [Color("#33302f"), Color("#d8b45a")][k], {"hat": ["cap", "sun"][k], "pose": ["chat", "wave"][k]})
	return b.mesh()


## A little bandstand for the race-day fete.
func _fete() -> Mesh:
	var b := PaperKit.Builder.new(44)
	b.skin = PaperKit.BLOCKS
	Folds.lathe(b, Folds.I, [[3.6, -0.6], [3.6, 0.7], [0.0, 0.72]], [Color("#c4b594"), Color("#a87a4c")], 8)
	b.skin = PaperKit.CARD
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var c := TAU * (k + 1.5) / 8.0
		Folds.strut(b, Vector3(cos(a) * 3.2, 0.7, sin(a) * 3.2), Vector3(cos(a) * 3.2, 3.5, sin(a) * 3.2), 0.13, Color("#ece4d2"))
		if k != 1:
			Folds.strut(b, Vector3(cos(a) * 3.2, 1.6, sin(a) * 3.2), Vector3(cos(c) * 3.2, 1.6, sin(c) * 3.2), 0.09, Color("#5f86a8"))
		Folds.bunting(b, Vector3(cos(a) * 3.7, 3.5, sin(a) * 3.7), Vector3(cos(c) * 3.7, 3.5, sin(c) * 3.7), 0.3, 4, [Color("#3a5fa0"), Color("#ece4d2"), Color("#c4302b")])
	b.skin = PaperKit.CANVAS
	Folds.lathe(b, Folds.at(0, 3.4, 0), [[4.0, 0.0], [2.2, 1.0], [0.9, 2.0], [0.0, 2.9]], [Color("#5f86a8"), Color("#ece4d2"), Color("#5f86a8")], 8, 0.12)
	b.skin = PaperKit.CARD
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		Folds.person(b, Folds.at(cos(a) * 1.7, 0.7, sin(a) * 1.7, PI * 0.5 - a), Color("#a84d4a"), Color("#ece4d2"), Folk.SKINS[k], Color("#33302f"), {"hat": "cap", "pose": "phone"})
		Folds.bar(b, Vector3(cos(a) * 2.0, 1.7, sin(a) * 2.0), Vector3(cos(a) * 2.5, 1.9, sin(a) * 2.5), 0.05, 0.22, [Color("#dcae3c")], 7)
	return b.mesh()


func _signpost(_word: String) -> Mesh:
	var b := PaperKit.Builder.new(45)
	b.box(Vector3(0, 1.1, 0), Vector3(0.16, 2.2, 0.16), Folds.I, Color("#ece4d2"))
	b.box(Vector3(0, 2.0, 0.1), Vector3(2.0, 0.6, 0.08), Folds.I, Color("#ece4d2"))
	b.box(Vector3(0, 2.0, 0.15), Vector3(1.8, 0.44, 0.03), Folds.I, Color("#3a5fa0"))
	b.box(Vector3(0, 2.0, 0.17), Vector3(1.1, 0.12, 0.03), Folds.I, Color("#ece4d2"))
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["birds", Sfx.loop("birds")]]


func move(delta: float, _car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	if _sounds.has("birds"):
		_sounds.birds.loud = -80.0 if quiet else -9.0
