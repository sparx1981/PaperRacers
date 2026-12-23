extends Place
## Quarry: stepped stone faces in the dust, conveyor belts carrying rock overhead, giant yellow trucks at work, a
## crushing plant, and a face that is blown down every half minute.

const STONE := [Color("#a39c92"), Color("#948d84"), Color("#b3aca0"), Color("#857e77")]
const BEDS := [Color("#9a8f80"), Color("#b98d5c"), Color("#8b8a8c"), Color("#c0a878"), Color("#a2694a"), Color("#97938d")]      # the bands down a face
const YELLOW := Color("#e8a828")
const STEEL := Color("#5d6873")
const DARK := Color("#2f2f36")
const LAMP := Color("#ffe9b8")
const POOL := Vector2(24, 56)
const FACES := [Vector2(116, 196), Vector2(30, 194), Vector2(266, 84), Vector2(-90, 60), Vector2(80, -34), Vector2(60, 150)]

var _belts: Array = []       # [from, to, multimesh, count, offset]
var _trucks: Array = []
var _dust: CPUParticles3D
var _rubble: Array = []
var _blast := 9.0
var _face := 0
var _keeps: Array = [[Vector2(66, 34), 11.0]]


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 3.0, "ledges": true, "strata": 0.9, "patchy": 0.1, "road": Color("#b59a76"), "loam": Color("#9c8361"), "under": [Color("#8d7f6b"), Color("#81735f")], "ends": Color("#81735f"),
		"wall": [Color("#c9bfae"), Color("#b5aa98"), YELLOW], "kerb": [YELLOW, DARK], "legs": "timber", "leg_col": STEEL, "rut": Color("#6a5a45"), "dust": Color("#cbbb9f"), "line": Color("#e2d8c4"), "props": "straw"}


static func land(p: Vector2, t: Terrain) -> float:
	var rag := t.fine(p) * 5.0 + t.roll(p) * 7.0
	var z := p.y + rag * 0.5
	var h := 0.0
	for s: Array in [[80.0, 3.0], [106.0, 3.6], [118.0, 2.4], [146.0, 4.0], [158.0, 3.0]]:      # one bench above another
		h += float(s[1]) * smoothstep(float(s[0]), float(s[0]) + 2.4, z)
	h *= lerpf(0.35, 1.0, smoothstep(-60.0, -8.0, p.x + rag)) if p.y < 146.0 else 1.0
	h = maxf(h, 4.5 * smoothstep(154.0, 157.0, p.x + rag * 0.4) * smoothstep(18.0, 40.0, p.y) + 4.0 * smoothstep(166.0, 169.0, p.x + rag * 0.4) * smoothstep(60.0, 90.0, p.y))
	var out: float = t.out(p) + rag
	for k in 4:
		h += 5.2 * smoothstep(14.0 + k * 13.0, 17.0 + k * 13.0, out)
	return lerpf(-2.6, h + t.fine(p) * 0.4, smoothstep(0.72, 1.06, ((p - POOL) / Vector2(15.0, 10.0)).length() + t.fine(p) * 0.14))


func make() -> void:
	ground(_world.sand(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.7:
			return (BEDS[posmod(int(floorf(h / 1.7)), 6)] as Color).darkened(0.05 * (_rng.randi() % 3))
		var c: Color = STONE[_rng.randi() % 3]
		if ((p - POOL) / Vector2(15.0, 10.0)).length() < 1.25:
			return Color("#8f8468")
		if _track.terrain.out(p) > 48.0 and h > 12.0:
			return [Color("#7f8a4f"), Color("#8a945a"), Color("#747f48")][_rng.randi() % 3]
		return c.lerp(Color("#b98f5e"), smoothstep(-0.05, 0.22, _track.terrain.roll(p * 1.7)) * 0.75))
	water(-0.9, func(_p: Vector2) -> Color: return Color("#8fe0cc"), "water", Rect2(POOL - Vector2(18, 13), Vector2(36, 26)))
	var b := PaperKit.Builder.new(3)
	_belt(b, Vector3(66, 1.6, 34), Vector3(66, 10.0, -30))
	_belt(b, Vector3(58, 9.0, 30), Vector3(10, 1.8, 34))
	_belt(b, Vector3(74, 2.0, 40), Vector3(116, 9.5, 58))
	_belt(b, Vector3(20, 17.0, 184), Vector3(20, 19.5, 146))
	_plant(b)
	add(b)
	for k in 3:
		var node := node_of(dump_truck(k))
		add_child(node)
		_trucks.append(node)
	_dust = _world.puffs(26, 4.2, 3.2)
	_dust.color = Color("#cdbfa6")
	_dust.one_shot = true
	_dust.explosiveness = 0.85
	_dust.emitting = false
	_dust.local_coords = false
	_dust.direction = Vector3.UP
	_dust.spread = 60.0
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 11.0
	_dust.gravity = Vector3(0, -1.6, 0)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 5.0
	for k in 16:
		var r := PaperKit.Builder.new(k)
		var s := 0.6 + 0.12 * (k % 6)
		Folds.lathe(r, Folds.I, [[0.0, -s], [s, -s * 0.3], [s * 0.9, s * 0.4], [0.0, s]], [STONE[k % 4], STONE[(k + 1) % 4]], 6, 0.16)
		var node := add(r)
		node.visible = false
		_rubble.append([node, Vector3.ZERO, Vector3.ZERO, 99.0])


## A conveyor: a lattice boom on legs, rollers, a dark belt and rocks riding up it.
func _belt(b: PaperKit.Builder, a: Vector3, c: Vector3) -> void:
	var way := (c - a).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	var long := a.distance_to(c)
	var n := int(long / 2.0)
	for s: float in [-0.95, 0.95]:
		for y: float in [0.1, -1.0]:
			Folds.strut(b, a + side * s + up * y, c + side * s + up * y, 0.18, YELLOW)
		for k in n:
			var p := a + way * (long * k / n) + side * s
			var q := a + way * (long * (k + 1) / n) + side * s
			Folds.strut(b, p + up * (0.1 if k % 2 == 0 else -1.0), q + up * (-1.0 if k % 2 == 0 else 0.1), 0.11, YELLOW.darkened(0.1))
	b.quad(a - side * 0.75 + up * 0.22, a + side * 0.75 + up * 0.22, c + side * 0.75 + up * 0.22, c - side * 0.75 + up * 0.22, up, PaperKit.lin(DARK))
	for k in n + 1:
		var p := a + way * (long * k / n)
		Folds.strut(b, p - side * 0.95 + up * 0.16, p + side * 0.95 + up * 0.16, 0.14, STEEL.lightened(0.2))
	for e: Vector3 in [a, c]:
		Folds.bar(b, e - side * 1.0, e + side * 1.0, 0.5, 0.5, [STEEL, STEEL.lightened(0.12)], 9)
	for k: int in [1, 2, 3]:      # legs, where there is no road
		var p := a + way * long * k / 3.3
		var g := _track.ground(Vector2(p.x, p.z))
		if p.y - g < 2.0 or _track.clearance(Vector2(p.x, p.z), true) < 8.6:
			continue
		for s: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(p.x, g - 0.3, p.z) + side * s * 1.9, p + side * s * 0.9 - up, 0.28, STEEL)
		Folds.strut(b, Vector3(p.x, g + 1.6, p.z) - side * 1.6, Vector3(p.x, g + 1.6, p.z) + side * 1.6, 0.16, STEEL)
	var end := Vector2(c.x, c.z) if c.y > a.y else Vector2(a.x, a.z)      # what falls off the top makes a heap
	var foot := end + Vector2(way.x, way.z) * (1.6 if c.y > a.y else -1.6)
	if _track.clearance(foot) > 12.0:
		var y := _track.ground(foot)
		Folds.lathe(b, Folds.at(foot.x, y, foot.y), [[5.4, -0.4], [4.2, 1.1], [2.0, 3.2], [0.0, 4.6]], [STONE[1], STONE[2], STONE[0]], 11, 0.1)
		_keeps.append([foot, 6.0])
	var m := PaperKit.Builder.new(5)
	Folds.lathe(m, Folds.I, [[0.0, -0.1], [0.48, 0.05], [0.4, 0.4], [0.0, 0.62]], [STONE[2], STONE[0], STONE[2]], 6, 0.16)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m.mesh()
	mm.instance_count = int(long / 1.7)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = _mat
	inst.custom_aabb = AABB(a.min(c) - Vector3.ONE * 2.0, (a.max(c) - a.min(c)) + Vector3.ONE * 4.0)
	add_child(inst)
	_belts.append([a, c, mm, up])


## The crusher: a tall works of hoppers, stairs and rusty sheet, lit up in the murk.
func _plant(b: PaperKit.Builder) -> void:
	var was := b.skin
	b.skin = PaperKit.TIN
	var xf := Folds.at(66, _track.ground(Vector2(66, 34)), 34)
	var rust := Color("#a85a38")
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-4.0, 4.0]:
			b.box(Vector3(x, 3.6, z), Vector3(0.6, 7.8, 0.6), xf, STEEL)
	b.box(Vector3(0, 7.4, 0), Vector3(13.6, 0.4, 9.4), xf, STEEL, STEEL.lightened(0.15))
	b.box(Vector3(-2.6, 10.2, 0), Vector3(6.8, 5.4, 7.4), xf, rust)
	for k in 13:
		b.box(Vector3(-5.7 + k * 0.52, 10.2, 3.74), Vector3(0.16, 5.3, 0.08), xf, rust.darkened(0.2))
	Folds.gable(b, xf * Folds.at(-2.6, 12.9, 0), 6.8, 7.4, 1.8, [Color("#8f9499"), Color("#7f858b")], 0.4, 4, rust)
	Folds.lathe(b, xf * Folds.at(4.2, 7.4, 0), [[0.9, -3.6], [2.7, 0.0], [2.8, 3.2], [2.5, 3.2], [2.2, 1.4], [0.0, 1.3]], [YELLOW.darkened(0.1), YELLOW, YELLOW.lightened(0.1), DARK, STONE[0]], 10)
	for k in 3:
		b.box(Vector3(-4.6 + k * 2.0, 10.6, 3.8), Vector3(1.1, 1.0, 0.08), xf, LAMP, Color(-1, 0, 0), true)
	for k in 14:      # stairs up the front
		b.box(Vector3(-6.6 + k * 0.62, 0.4 + k * 0.52, 5.4), Vector3(0.7, 0.12, 1.4), xf, STEEL.lightened(0.1))
	Folds.strut(b, xf * Vector3(-6.8, 1.2, 6.1), xf * Vector3(1.8, 8.6, 6.1), 0.1, YELLOW)
	for x: float in [-6.7, 6.7]:
		Folds.strut(b, xf * Vector3(x, 8.4, -4.6), xf * Vector3(x, 8.4, 4.6), 0.1, YELLOW)
		b.box(Vector3(x, 8.7, 4.6), Vector3(0.6, 0.4, 0.3), xf, LAMP, Color(-1, 0, 0), true)
	Folds.bar(b, xf * Vector3(-4.6, 12.6, -2.0), xf * Vector3(-4.6, 17.4, -2.0), 0.55, 0.5, [STEEL, STEEL.lightened(0.1)], 9)
	glow(Vector3(66, 9, 38), 9.0, LAMP, 1.8)
	b.skin = was


## A mine truck as big as a house: yellow, a canopy over the cab, a load of stone, wheels taller than a car.
static func dump_truck(seed_v: int, loaded := true) -> Mesh:
	var b := PaperKit.Builder.new(60 + seed_v)
	var paint := YELLOW if seed_v % 3 != 1 else Color("#d8702c")
	for s: float in [-1.0, 1.0]:
		ArenaKit.wheel(b, Vector3(s * 2.1, 1.35, 2.6), 1.35, 0.9, paint)
		for z: float in [-2.4]:
			ArenaKit.wheel(b, Vector3(s * 1.55, 1.35, z), 1.35, 0.9, paint)
			ArenaKit.wheel(b, Vector3(s * 2.45, 1.35, z), 1.35, 0.8, paint)
	b.box(Vector3(0, 1.75, 0), Vector3(2.2, 0.8, 8.2), Folds.I, DARK)
	b.box(Vector3(0, 2.5, 3.6), Vector3(4.6, 1.5, 1.7), Folds.I, paint)
	b.box(Vector3(0, 2.3, 4.5), Vector3(2.6, 1.5, 0.12), Folds.I, DARK)
	for k in 5:
		b.box(Vector3(0, 1.75 + k * 0.28, 4.58), Vector3(2.4, 0.08, 0.06), Folds.I, STEEL.lightened(0.15))
	b.box(Vector3(-1.4, 3.85, 3.2), Vector3(1.7, 1.4, 1.6), Folds.I, paint.lightened(0.06))
	b.box(Vector3(-1.4, 4.0, 4.02), Vector3(1.5, 0.8, 0.06), Folds.I, Color("#33465a"))
	b.box(Vector3(-2.27, 4.0, 3.2), Vector3(0.06, 0.8, 1.2), Folds.I, Color("#33465a"))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.8, 2.5, 4.5), Vector3(0.5, 0.4, 0.1), Folds.I, LAMP, Color(-1, 0, 0), true)
		Folds.strut(b, Vector3(s * 2.2, 3.3, 4.4), Vector3(s * 2.2, 4.2, 4.4), 0.09, Color("#d8402c"))
	Folds.strut(b, Vector3(-2.2, 4.2, 4.4), Vector3(2.2, 4.2, 4.4), 0.09, Color("#d8402c"))
	for k in 5:      # the ladder
		b.box(Vector3(1.6 - k * 0.12, 0.8 + k * 0.45, 4.7 - k * 0.04), Vector3(0.9, 0.08, 0.14), Folds.I, STEEL.lightened(0.2))
	# The tub, open and flared, with its lip over the cab.
	var ring := [[-2.7, -4.3, 2.5], [2.7, -4.3, 2.5], [2.9, 1.9, 2.5], [-2.9, 1.9, 2.5]]
	for s: float in [-1.0, 1.0]:
		b.quad(Vector3(s * 2.1, 2.5, -4.2), Vector3(s * 2.3, 2.3, 1.7), Vector3(s * 2.9, 4.9, 2.0), Vector3(s * 2.8, 4.3, -4.8), Vector3(s, 0.2, 0).normalized(), PaperKit.lin(paint))
		b.quad(Vector3(s * 1.9, 2.6, -4.2), Vector3(s * 2.1, 2.4, 1.7), Vector3(s * 2.7, 4.9, 2.0), Vector3(s * 2.6, 4.3, -4.8), Vector3(-s, 0.3, 0).normalized(), PaperKit.lin(paint.darkened(0.3)))
		for k in 4:
			var z := -3.4 + k * 1.5
			Folds.strut(b, Vector3(s * 2.25, 2.5, z), Vector3(s * 2.95, 4.6 + k * 0.08, z), 0.22, paint.darkened(0.12))
	b.quad(Vector3(-2.3, 2.3, 1.7), Vector3(2.3, 2.3, 1.7), Vector3(2.9, 4.9, 2.0), Vector3(-2.9, 4.9, 2.0), Vector3(0, 0.1, 1), PaperKit.lin(paint.darkened(0.06)))
	b.box(Vector3(0, 4.95, 3.3), Vector3(5.8, 0.18, 2.8), Folds.I, paint, paint.lightened(0.1))
	b.box(Vector3(0, 2.4, -1.2), Vector3(4.0, 0.2, 6.0), Folds.I, paint.darkened(0.3))
	if loaded:
		for k in 15:
			var x := -1.7 + (k % 4) * 1.15
			var z := -3.8 + (k / 4) * 1.6
			Folds.lathe(b, Folds.at(x, 3.4 + 0.35 * sin(k * 2.0), z, k), [[1.0, 0.0], [0.9, 0.7], [0.4, 1.15], [0.0, 1.25]], [STONE[k % 4], STONE[(k + 1) % 4]], 6, 0.14)
	return b.mesh()


func biomes() -> Array:
	return [
		{"tall": ["boulder2"], "low": ["scree0", "scree1", "boulder0", "tuft1", "scree2", "cone"], "open": 0.40},
		{"tall": ["boulder2", "gorse"], "low": ["scree1", "boulder1", "gorse", "scree0", "pallet"], "open": 0.38},
		{"tall": ["boulder1"], "low": ["scree2", "scree0", "drum", "cone", "boulder0"], "open": 0.40},
	]


func biome_at(p: Vector2) -> Variant:
	return {} if ((p - POOL) / Vector2(15.0, 10.0)).length() < 1.15 else {"tall": ["birch0", "gorse", "spruce0"], "low": ["gorse", "tuft0", "scree0", "fern0"], "open": 0.0} if _track.terrain.out(p) > 50.0 else null


func library(lib: Dictionary) -> void:
	for k in 3:
		lib["scree%d" % k] = Folds.heap(700 + k, 0.7 + 0.35 * k, 0.4 + 0.18 * k, STONE)
		lib["boulder%d" % k] = scenery._lump(710 + k, [0.8, 1.2, 1.9][k], [0.8, 1.1, 1.9][k], true, [STONE[2], STONE[0], Color("#c9bca6")], [STONE[1], STONE[3], STONE[0]])
	lib["gorse"] = Folds.clump(720, 1.1, 1.0, [Color("#5f7a34"), Color("#d8ac2a"), Color("#4f6a2e"), Color("#7a8a3e")])
	var c := PaperKit.Builder.new(9)
	c.box(Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.6), Folds.I, Color("#33302f"))
	Folds.lathe(c, Folds.I, [[0.24, 0.1], [0.17, 0.35], [0.12, 0.6], [0.05, 0.85], [0.0, 0.86]], [Color("#ee6a28"), Color("#ece4d2"), Color("#ee6a28")], 8)
	lib["cone"] = c.mesh()
	var d := PaperKit.Builder.new(11)
	for k in 3:
		Folds.lathe(d, Folds.at([0.0, 0.85, 0.4][k], 0, [0.0, 0.1, 0.75][k]), [[0.36, 0.0], [0.36, 0.45], [0.39, 0.48], [0.36, 0.52], [0.36, 0.95], [0.0, 0.94]], [[Color("#a8402c"), Color("#2f6f8f"), YELLOW][k]], 10)
	lib["drum"] = d.mesh()
	var p := PaperKit.Builder.new(12)
	for y: float in [0.1, 0.5]:
		for k in 5:
			p.box(Vector3(-0.8 + k * 0.4, y + 0.1, 0), Vector3(0.3, 0.06, 1.6), Folds.I, Color("#a87a4c"))
		for z: float in [-0.65, 0.0, 0.65]:
			p.box(Vector3(0, y, z), Vector3(1.9, 0.14, 0.14), Folds.I, Color("#8a5f3a"))
	for k in 6:
		p.box(Vector3(-0.55 + (k % 3) * 0.55, 0.85 + 0.35 * (k / 3), 0.1 * (k % 2)), Vector3(0.52, 0.34, 1.0), Folds.I, [Color("#c9bfae"), Color("#b5aa98")][k % 2])
	lib["pallet"] = p.mesh()


func dress() -> void:
	for k: Array in _keeps:
		keep(k[0], k[1])
	# The truck in the pit under the second jump, and a few resting ones.
	var j: Dictionary = _track.jumps[1]
	var mid := _track.pos_at(j.lip + j.gap * 0.5)
	var way := _track.nrm[_track.index_at(j.lip + j.gap * 0.5)]
	stand(node_of(dump_truck(0)), mid, atan2(way.x, way.y), 6.0, 0.6, float(j.floor))
	for t: Array in [[Vector2(112, 40), 1.9, 1], [Vector2(-24, 62), 0.4, 2], [Vector2(96, 112), PI * 0.5, 3], [Vector2(154, 122), 0.3, 1], [Vector2(-70, 110), 2.4, 0]]:
		put(dump_truck(t[2]), t[0], t[1], 5.6, 0.7)
	var MudBowl = load("res://scripts/world/places/mud_bowl.gd")
	for t: Array in [[Vector2(30, 22), -0.8, 1.7], [Vector2(128, 26), 2.4, 1.7], [Vector2(-8, 52), 1.2, 1.5], [Vector2(56, 148), 2.8, 1.5], [Vector2(152, 150), -2.2, 1.5]]:
		put(MudBowl.excavator(YELLOW if t[2] > 1.6 else Color("#d8702c"), t[2]), t[0], t[1], 5.0, 0.8)
	for q: Array in [[Vector2(-12, 74), 4.6], [Vector2(94, 26), 5.0], [Vector2(128, 74), 4.4], [Vector2(-14, 26), 4.6], [Vector2(46, 76), 5.0], [Vector2(20, 112), 3.6], [Vector2(116, 150), 4.0], [Vector2(-74, 20), 6.0]]:
		put(Folds.heap(730 + int(q[1] * 3.0), q[1], q[1] * 0.75, STONE), q[0], 0.0, q[1], 0.6)
	for p: Vector2 in [Vector2(6, 18), Vector2(48, 18), Vector2(94, 16), Vector2(146, 22), Vector2(-28, 40), Vector2(150, 76), Vector2(24, 80), Vector2(104, 80), Vector2(188, 152), Vector2(4, 150), Vector2(90, 146), Vector2(206, 108)]:
		put(_tower_light(), p, p.x * 0.4, 1.6, 0.7)
		glow(Vector3(p.x, _track.ground(p) + 7.6, p.y), 5.5, LAMP, 2.2)
	put(_office(), Vector2(20, -13.5), 0.0, 5.0, 0.7)
	put(_office(), Vector2(-70, 88), 1.2, 5.0, 0.7)
	put(_drill(), Vector2(110, 186), 0.0, 3.0, 0.8)
	put(_drill(), Vector2(264, 50), -1.0, 3.0, 0.8)
	for s: Array in [[Vector2(120, -11), 0.0], [Vector2(192, 80), -PI * 0.5], [Vector2(112, 156), 0.0], [Vector2(96, 104), PI], [Vector2(-4, 140), 1.0]]:
		put(_sign(), s[0], s[1], 1.4, 0.5)
	over_road(_portal(), 233, 122)
	over_road(_portal(), 28, 92)
	trackside([[44, -11, 0.0], [158, -32, -0.4]], [[-22, -9.6, 0.0, 3, 4.0, 0.0], [60, 104, PI, 0, 4.0, 0.0], [46, 9.6, PI, 3, 4.0, 0.0]])


func _tower_light() -> Mesh:
	var b := PaperKit.Builder.new(70)
	b.box(Vector3(0, 0.6, 0), Vector3(1.6, 0.9, 2.2), Folds.I, YELLOW)
	for s: float in [-1.0, 1.0]:
		ArenaKit.wheel(b, Vector3(s * 0.85, 0.35, 0), 0.35, 0.22)
	b.box(Vector3(0, 4.2, 0), Vector3(0.24, 6.6, 0.24), Folds.I, STEEL)
	for k in 5:
		b.box(Vector3(0, 1.6 + k * 1.2, 0), Vector3(0.34, 0.1, 0.34), Folds.I, STEEL.lightened(0.2))
	for s: float in [-1.0, 1.0]:
		for y: float in [7.3, 8.0]:
			var xf := Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(s * 0.55, y, 0.15))
			b.box(Vector3.ZERO, Vector3(0.95, 0.55, 0.24), xf, DARK)
			b.box(Vector3(0, 0, 0.14), Vector3(0.8, 0.42, 0.06), xf, LAMP, Color(-1, 0, 0), true)
	return b.mesh()


func _office() -> Mesh:
	var b := PaperKit.Builder.new(71)
	b.skin = PaperKit.TIN
	for k in 2:
		var y := 1.4 + k * 2.7
		var paint: Color = [Color("#c9bfae"), Color("#5f86a0")][k]
		b.box(Vector3(k * 0.8, y, 0), Vector3(7.4, 2.6, 3.0), Folds.I, paint, paint.lightened(0.08))
		for q in 15:
			b.box(Vector3(k * 0.8 - 3.5 + q * 0.5, y, 1.52), Vector3(0.12, 2.5, 0.06), Folds.I, paint.darkened(0.12))
		for x: float in [-2.2, 0.4]:
			Folds.window(b, Folds.at(k * 0.8 + x, y + 0.2, 1.54), 1.4, 0.9, Color("#ece4d2"))
		Folds.door(b, Folds.at(k * 0.8 + 2.6, y - 1.3, 1.54), 0.9, 2.0, Color("#a8402c"), Color("#ece4d2"))
	for k in 9:
		b.box(Vector3(5.0 - k * 0.24, 0.2 + k * 0.32, 2.1), Vector3(0.3, 0.1, 1.0), Folds.I, STEEL)
	b.box(Vector3(2.0, 2.75, 2.1), Vector3(5.0, 0.12, 1.1), Folds.I, STEEL)
	Folds.strut(b, Vector3(-0.4, 3.7, 2.6), Vector3(4.4, 3.7, 2.6), 0.08, YELLOW)
	for k in 2:
		Folds.person(b, Folds.at(-1.6 + k * 1.2, 0, 2.6), Color("#ee6a28"), Color("#38425a"), Color("#e8bf98"), YELLOW)
	return b.mesh()


func _drill() -> Mesh:
	var b := PaperKit.Builder.new(72)
	for s: float in [-1.0, 1.0]:
		b.prism(PackedVector2Array([Vector2(1.8, 0.45), Vector2(1.5, 0.9), Vector2(-1.5, 0.9), Vector2(-1.8, 0.45), Vector2(-1.5, 0.0), Vector2(1.5, 0.0)]), s * 1.0 - 0.3, s * 1.0 + 0.3, Folds.I, DARK)
	b.box(Vector3(0, 1.7, -0.6), Vector3(2.0, 1.5, 2.6), Folds.I, Color("#a8402c"), Color("#c0503a"))
	b.box(Vector3(-0.5, 2.0, 0.9), Vector3(1.0, 1.7, 0.9), Folds.I, Color("#c0503a"))
	b.box(Vector3(-0.5, 2.3, 1.37), Vector3(0.8, 0.8, 0.05), Folds.I, Color("#33465a"))
	for x: float in [0.3, 0.8]:
		b.box(Vector3(x, 4.8, 1.5), Vector3(0.14, 9.2, 0.14), Folds.I, STEEL)
	for k in 9:
		b.box(Vector3(0.55, 0.6 + k * 1.0, 1.5), Vector3(0.6, 0.1, 0.12), Folds.I, STEEL.lightened(0.2))
	b.box(Vector3(0.55, 6.6, 1.65), Vector3(0.7, 1.0, 0.5), Folds.I, YELLOW)
	b.box(Vector3(0.55, 3.0, 1.7), Vector3(0.14, 6.8, 0.14), Folds.I, Color("#c9ced2"))
	return b.mesh()


func _sign() -> Mesh:
	var b := PaperKit.Builder.new(73)
	for x: float in [-0.9, 0.9]:
		b.box(Vector3(x, 1.0, 0), Vector3(0.12, 2.2, 0.12), Folds.I, STEEL)
	b.box(Vector3(0, 1.7, 0.08), Vector3(2.4, 1.3, 0.08), Folds.I, YELLOW)
	b.box(Vector3(0, 1.7, 0.13), Vector3(2.2, 1.1, 0.03), Folds.I, DARK)
	for k in 10:      # a burst
		var a := TAU * k / 10.0
		var c := PaperKit.lin(Color("#ee6a28") if k % 2 else YELLOW)
		var r := 0.5 if k % 2 == 0 else 0.34
		b.tri3(Vector3(cos(a - 0.3) * 0.18, 1.7 + sin(a - 0.3) * 0.18, 0.16), Vector3(cos(a + 0.3) * 0.18, 1.7 + sin(a + 0.3) * 0.18, 0.16), Vector3(cos(a) * r * 1.3, 1.7 + sin(a) * r, 0.16), Vector3.BACK, c, c, c)
	return b.mesh()


## A steel frame over the haul road hung with warning boards and lamps.
func _portal() -> Mesh:
	var b := PaperKit.Builder.new(74)
	b.skin = PaperKit.TIN
	for x: float in [-9.0, 9.0]:
		for z: float in [-0.6, 0.6]:
			b.box(Vector3(x, 3.8, z), Vector3(0.24, 8.2, 0.24), Folds.I, STEEL)
		for k in 6:
			Folds.strut(b, Vector3(x, 0.4 + k * 1.2, -0.6 if k % 2 else 0.6), Vector3(x, 1.6 + k * 1.2, 0.6 if k % 2 else -0.6), 0.1, YELLOW)
		b.box(Vector3(x, 0.3, 0), Vector3(1.2, 1.0, 2.2), Folds.I, Color("#c9bfae"))
	for y: float in [6.9, 8.0]:
		for z: float in [-0.6, 0.6]:
			b.box(Vector3(0, y, z), Vector3(18.4, 0.2, 0.2), Folds.I, STEEL)
	for k in 14:
		Folds.strut(b, Vector3(-9.0 + k * 1.286, 6.9 if k % 2 else 8.0, 0.6), Vector3(-7.7 + k * 1.286, 8.0 if k % 2 else 6.9, 0.6), 0.1, YELLOW)
	for k in 12:
		b.box(Vector3(-5.5 + k * 1.0, 6.35, 0.66), Vector3(1.0, 0.7, 0.06), Folds.I, YELLOW if k % 2 else DARK)
	for x: float in [-6.6, 6.6]:
		b.box(Vector3(x, 6.4, 0.7), Vector3(0.7, 0.5, 0.2), Folds.I, Color("#ff5a3c"), Color(-1, 0, 0), true)
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["works", Sfx.loop("works")]]


func new_race() -> void:
	_blast = 9.0


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for belt: Array in _belts:
		var a: Vector3 = belt[0]
		var c: Vector3 = belt[1]
		var from := a if c.y > a.y else c
		var to := c if c.y > a.y else a
		var mm: MultiMesh = belt[2]
		if Vector2(car.pos.x - (a.x + c.x) * 0.5, car.pos.y - (a.z + c.z) * 0.5).length() > 120.0:
			continue
		for k in mm.instance_count:
			var t := fposmod(_clock * 0.055 + float(k) / mm.instance_count, 1.0)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.9).scaled(Vector3.ONE * (0.75 + 0.4 * absf(sin(k * 2.7)))), from.lerp(to, t) + belt[3] * 0.25))
	for k in _trucks.size():      # round and round the quarry floor
		var a := -_clock * 0.22 + k * TAU / 3.0
		var at := func(u: float) -> Vector2: return Vector2(84 + cos(u) * 24.0, 64 + sin(u) * 11.0)
		var p: Vector2 = at.call(a)
		var q: Vector2 = at.call(a - 0.08)
		var g := _track.ground(p)
		var h := _track.ground(q)
		var truck: Node3D = _trucks[k]
		truck.position = Vector3(p.x, lerpf(truck.position.y, g, 1.0 - exp(-6.0 * delta)) if truck.position != Vector3.ZERO else g, p.y)
		truck.rotation = Vector3(-atan2(h - g, p.distance_to(q)) * 0.6, atan2(q.x - p.x, q.y - p.y), 0)
	_blast -= delta
	if _blast <= 0.0:
		_blast = _rng.randf_range(18.0, 30.0)
		var best := 1e9
		for f: Vector2 in FACES:      # the nearest one ahead of the player, but not on top of them
			var d := absf(f.distance_to(car.pos + car.vel * 1.5) - 45.0)
			if d < best:
				best = d
				_face = FACES.find(f)
		var at: Vector2 = FACES[_face]
		var y := _track.ground(at)
		_dust.position = Vector3(at.x, y + 1.0, at.y)
		_dust.restart()
		for r: Array in _rubble:
			r[1] = Vector3(at.x + _rng.randf_range(-6, 6), y + 1.0, at.y + _rng.randf_range(-4, 4))
			r[2] = Vector3(_rng.randf_range(-6, 6), _rng.randf_range(9, 18), _rng.randf_range(-6, 6))
			r[3] = 0.0
		if _sfx and not quiet:
			_sfx.play("boom", lerpf(-4.0, -22.0, clampf(at.distance_to(car.pos) / 130.0, 0.0, 1.0)), 0.7)
	for r: Array in _rubble:
		var node: Node3D = r[0]
		r[3] += delta
		var t: float = r[3]
		var p: Vector3 = r[1] + r[2] * t + Vector3(0, -8.0 * t * t, 0)
		node.visible = t < 4.0 and p.y > _track.ground(Vector2(p.x, p.z)) - 0.5
		node.position = p
		node.rotation = Vector3(t * 4.0, t * 3.0, t * 2.0)
	near_sound("works", car, Vector2(66, 38), 110.0, -17.0, quiet, delta)
