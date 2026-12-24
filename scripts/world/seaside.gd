class_name Seaside
extends RefCounted
## Folded-card pieces for the seaside: palms, parasols, shops with awnings, hotels, boats, huts and deckchairs.

const PASTEL := [Color("#c98f7c"), Color("#cdb06a"), Color("#7fb3a8"), Color("#c9c0ac"), Color("#7f9fc0"), Color("#c27f8c")]
const BRIGHT := [Color("#e2493f"), Color("#2f8fb5"), Color("#f0b32e"), Color("#3fa38a"), Color("#ef7f3a"), Color("#d8557a")]
const CREAM := Color("#e2d9c6")
const GLASS := Color("#5b87a0")
const WOOD := Color("#a9764a")
const SKIN := [Color("#efbf98"), Color("#b87d54"), Color("#7a4f38"), Color("#dba47c")]
const I := Transform3D()


## Stripes of cloth sloping from one edge to another: corners in order round it, stripes across the first edge.
static func cloth(b: PaperKit.Builder, a: Vector3, c: Vector3, d: Vector3, e: Vector3, n: int, col: Color) -> void:
	var was := b.skin
	b.skin = PaperKit.CANVAS
	var up := (c - a).cross(e - a).normalized()
	if up.y < 0.0:
		up = -up
	for k in n:
		var u := float(k) / n
		var v := float(k + 1) / n
		var ink := PaperKit.lin(col if k % 2 == 0 else CREAM)
		b.quad(a.lerp(c, u), a.lerp(c, v), e.lerp(d, v), e.lerp(d, u), up, ink)
		b.quad(a.lerp(c, u), a.lerp(c, v), e.lerp(d, v), e.lerp(d, u), -up, PaperKit.lin((col if k % 2 == 0 else CREAM).darkened(0.25)))
	b.skin = was


static func palm(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var tall := rng.randf_range(5.2, 6.8)
	var bend := Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.5, 0.9))
	var bark := [Color("#a87d50"), Color("#94693f"), Color("#b98d5e")]
	var at := func(k: float) -> Vector3: return bend * k * k + Vector3(0, tall * k, 0)
	for k in 5:
		Canyon._limb(b, at.call(k / 5.0), at.call((k + 1) / 5.0), 0.24 - k * 0.018, 0.17 - k * 0.012, bark, false)
	var head: Vector3 = at.call(1.0)
	var greens := [Color("#4f9a3c"), Color("#6cb347"), Color("#3f8436"), Color("#86c455")]
	for k in 9:      # each frond a long card folded down its spine and drooping
		var a := TAU * k / 9.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var wide := out.cross(Vector3.UP)
		var long := rng.randf_range(2.3, 3.0)
		var lift := 0.55 if k % 2 == 0 else 0.15
		var prev := head
		var was := 0.10
		for j in 3:
			var u := (j + 1) / 3.0
			var p := head + out * long * u + Vector3(0, lift * sin(u * 2.4) * 1.5 - u * u * (1.5 + 0.4 * (k % 2)), 0)
			var w := [0.52, 0.42, 0.04][j] as float
			for side: float in [-1.0, 1.0]:
				var ink := PaperKit.lin((greens[(k + j) % 4] as Color).darkened(0.0 if side > 0.0 else 0.16))
				var drop := Vector3(0, -0.45, 0)
				var n := (Vector3.UP + wide * side * 0.6).normalized()
				b.quad(prev, p, p + wide * side * w + drop * w, prev + wide * side * was + drop * was, n, ink)
				b.quad(prev, p, p + wide * side * w + drop * w, prev + wide * side * was + drop * was, -n, ink)
			prev = p
			was = w
	for k in 3:
		b.box(head + Vector3(cos(k * 2.1) * 0.24, -0.22, sin(k * 2.1) * 0.24), Vector3(0.24, 0.26, 0.24), I, Color("#7a4f2c"))
	return b.mesh()


## A parasol, and under it a towel with somebody on it.
static func parasol(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var col: Color = BRIGHT[seed_v % 6]
	var tilt := Transform3D(Basis(Vector3.BACK, 0.18), Vector3.ZERO)
	b.box(Vector3(0, 1.1, 0), Vector3(0.09, 2.2, 0.09), tilt, CREAM)
	for k in 8:
		var p := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * 1.45
		var q := Vector3(cos(TAU * (k + 1) / 8.0), 0, sin(TAU * (k + 1) / 8.0)) * 1.45
		var ink := PaperKit.lin(col if k % 2 == 0 else CREAM)
		b.skin = PaperKit.CANVAS
		b.tri3(tilt * Vector3(0, 2.5, 0), tilt * (p + Vector3(0, 1.95, 0)), tilt * (q + Vector3(0, 1.95, 0)), (p + q + Vector3(0, 4, 0)).normalized(), ink, ink, ink)
		b.skin = PaperKit.CARD
	var towel := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)), Vector3(1.7, 0, 0.2))
	var tint: Color = BRIGHT[(seed_v + 2) % 6]
	for k in 5:
		b.skin = PaperKit.CANVAS
		b.box(Vector3(0, 0.05, -0.8 + k * 0.4), Vector3(1.0, 0.05, 0.4), towel, tint if k % 2 == 0 else CREAM)
		b.skin = PaperKit.CARD
	if seed_v % 3 != 0:
		var skin: Color = SKIN[rng.randi() % 4]
		Folk.add(b, towel * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, PI if seed_v % 2 else 0.0), Vector3(0, 0.19, 0.86)), BRIGHT[(seed_v + 4) % 6], skin, skin, {"pose": "stand", "hat": "sun" if seed_v % 2 == 0 else "none", "hat_col": CREAM})
	return b.mesh()


static func trinket(kind: String, seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	match kind:
		"castle":
			var sand := Color("#d9b577")
			b.skin = PaperKit.SANDSTONE
			b.box(Vector3(0, 0.2, 0), Vector3(1.5, 0.4, 1.5), I, sand)
			b.skin = PaperKit.CARD
			for k in 4:
				var p := Vector3(0.62 * (1 if k % 2 == 0 else -1), 0, 0.62 * (1 if k < 2 else -1))
				b.skin = PaperKit.SANDSTONE
				Harbour._drum(b, p, 0.3, 0.75, sand.lightened(0.05), Color(-1, 0, 0), 6)
				b.skin = PaperKit.CARD
			b.skin = PaperKit.SANDSTONE
			Harbour._drum(b, Vector3.ZERO, 0.4, 1.0, sand, Color(-1, 0, 0), 6)
			b.skin = PaperKit.CARD
			b.box(Vector3(0, 1.3, 0), Vector3(0.05, 0.6, 0.05), I, WOOD)
			b.box(Vector3(0.2, 1.48, 0), Vector3(0.4, 0.24, 0.04), I, BRIGHT[seed_v % 6])
		"ball":
			for k in 8:
				var ink := PaperKit.lin([BRIGHT[0], CREAM, BRIGHT[1], CREAM, BRIGHT[2], CREAM, BRIGHT[3], CREAM][k])
				var p := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
				var q := Vector3(cos(TAU * (k + 1) / 8.0), 0, sin(TAU * (k + 1) / 8.0))
				var mid := Vector3(0, 0.42, 0)
				b.quad(mid + p * 0.42, mid + q * 0.42, mid + q * 0.25 + Vector3(0, 0.33, 0), mid + p * 0.25 + Vector3(0, 0.33, 0), (p + q + Vector3.UP).normalized(), ink)
				b.tri3(mid + p * 0.25 + Vector3(0, 0.33, 0), mid + q * 0.25 + Vector3(0, 0.33, 0), mid + Vector3(0, 0.42, 0), Vector3.UP, ink, ink, ink)
				b.quad(mid + p * 0.42, mid + q * 0.42, q * 0.2, p * 0.2, (p + q - Vector3.UP).normalized(), ink)
		"boards":        # surfboards stuck in the sand
			for k in 4:
				var lean := Transform3D(Basis(Vector3.BACK, -0.12 + k * 0.08) * Basis(Vector3.UP, 0.15 * k), Vector3(-1.2 + k * 0.8, 0, 0))
				b.prism(PackedVector2Array([Vector2(0.05, 0), Vector2(0.05, 2.0), Vector2(-0.05, 2.0), Vector2(-0.05, 0)]), -0.26, 0.26, lean, BRIGHT[(seed_v + k) % 6])
				b.box(Vector3(0, 2.1, 0), Vector3(0.3, 0.26, 0.09), lean, BRIGHT[(seed_v + k) % 6])
				b.box(Vector3(0, 1.1, 0.06), Vector3(0.1, 1.7, 0.02), lean, CREAM)
		"bench":
			b.skin = PaperKit.PLANKS
			b.box(Vector3(0, 0.5, 0), Vector3(2.2, 0.1, 0.6), I, Color("#3f8f86"))
			b.box(Vector3(0, 0.9, -0.28), Vector3(2.2, 0.5, 0.08), I, Color("#4aa399"))
			b.skin = PaperKit.CARD
			for side: float in [-0.9, 0.9]:
				b.box(Vector3(side, 0.25, 0), Vector3(0.1, 0.5, 0.56), I, Color("#3a4046"))
		"kiosk":
			var col: Color = BRIGHT[seed_v % 6]
			b.box(Vector3(0, 0.6, 0), Vector3(2.6, 1.2, 1.8), I, CREAM, WOOD)
			b.box(Vector3(0, 1.0, 0.91), Vector3(2.62, 0.24, 0.05), I, col)
			b.box(Vector3(0, 1.8, -0.75), Vector3(2.5, 1.2, 0.2), I, Color("#ffe9b8"), Color(-1, 0, 0), true)
			for side: float in [-1.2, 1.2]:
				b.box(Vector3(side, 1.7, 0.8), Vector3(0.1, 1.4, 0.1), I, CREAM)
			cloth(b, Vector3(-1.6, 2.9, -0.4), Vector3(1.6, 2.9, -0.4), Vector3(1.6, 2.3, 1.7), Vector3(-1.6, 2.3, 1.7), 8, col)
			cloth(b, Vector3(-1.6, 2.9, -0.4), Vector3(1.6, 2.9, -0.4), Vector3(1.6, 2.4, -1.2), Vector3(-1.6, 2.4, -1.2), 8, col)
			b.box(Vector3(0, 3.3, 0), Vector3(0.6, 0.55, 0.6), I, Color("#f6c9d2"))      # a giant ice cream
			b.box(Vector3(0, 3.0, 0), Vector3(0.34, 0.4, 0.34), I, Color("#d59a55"))
		"lookout":       # the lifeguard's hut on legs
			for x: float in [-0.9, 0.9]:
				for z: float in [-0.9, 0.9]:
					b.box(Vector3(x, 1.0, z), Vector3(0.18, 2.0, 0.18), I, CREAM)
			b.box(Vector3(0, 2.05, 0), Vector3(2.8, 0.16, 2.8), I, WOOD)
			b.box(Vector3(0, 2.9, -0.2), Vector3(1.9, 1.6, 1.7), I, Color("#e2493f"), CREAM)
			b.box(Vector3(0, 3.1, 0.68), Vector3(1.3, 0.7, 0.05), I, GLASS)
			cloth(b, Vector3(-1.4, 4.0, -0.2), Vector3(1.4, 4.0, -0.2), Vector3(1.4, 3.6, 1.2), Vector3(-1.4, 3.6, 1.2), 6, Color("#e2493f"))
			cloth(b, Vector3(-1.4, 4.0, -0.2), Vector3(1.4, 4.0, -0.2), Vector3(1.4, 3.6, -1.5), Vector3(-1.4, 3.6, -1.5), 6, Color("#e2493f"))
			b.box(Vector3(0, 1.0, 1.5), Vector3(0.9, 0.08, 2.4), Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, 0.55, 0.1)), WOOD)
	return b.mesh()


## A shop or cafe on the promenade: front toward +z, with a striped awning, tables, and a sign shape on the roof.
static func shop(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var wall: Color = PASTEL[seed_v % 6]
	var col: Color = BRIGHT[(seed_v * 5 + 1) % 6]
	var w := 8.0
	b.skin = PaperKit.BRICK if seed_v % 3 == 0 else PaperKit.PLASTER if seed_v % 3 == 1 else PaperKit.PLANKS
	b.box(Vector3(0, 2.0, -3.0), Vector3(w, 4.0, 5.6), I, wall, wall.lightened(0.1))
	b.box(Vector3(0, 4.15, -3.0), Vector3(w + 0.3, 0.35, 5.9), I, CREAM)
	if seed_v % 2 == 0:      # a second floor with a gable
		b.box(Vector3(0, 5.5, -3.6), Vector3(w * 0.72, 2.6, 4.0), I, wall.darkened(0.06))
		for side: float in [-1.5, 1.5]:
			b.skin = PaperKit.CARD
			b.box(Vector3(side, 5.6, -1.57), Vector3(1.1, 1.3, 0.06), I, Color("#ffe2a0"), Color(-1, 0, 0), true)
			b.skin = PaperKit.BRICK if seed_v % 3 == 0 else PaperKit.PLASTER if seed_v % 3 == 1 else PaperKit.PLANKS
			b.box(Vector3(side, 4.9, -1.5), Vector3(1.4, 0.14, 0.24), I, CREAM)
		b.skin = PaperKit.TILES
		var roof := [Vector3(0, 8.4, -3.6), Vector3(w * 0.42, 6.7, -3.6)]
		for side: float in [-1.0, 1.0]:
			var a := Vector3(0, 8.3, -1.3)
			var c := Vector3(side * w * 0.42, 6.65, -1.3)
			var back := Vector3(0, 0, -4.6)
			b.quad(a, c, c + back, a + back, Vector3(side * 0.6, 0.8, 0).normalized(), PaperKit.lin(Color("#c8553d") if seed_v % 4 == 0 else Color("#4f7f94")))
		b.skin = PaperKit.CARD
		var gable := PaperKit.lin(wall)
		b.tri3(Vector3(-w * 0.36, 6.75, -1.58), Vector3(w * 0.36, 6.75, -1.58), Vector3(0, 8.15, -1.58), Vector3.BACK, gable, gable, gable)
	else:                    # or its wares in card on a flat roof
		b.box(Vector3(0, 5.3, -1.0), Vector3(4.6, 1.8, 0.2), I, col)
		b.box(Vector3(0, 5.3, -0.88), Vector3(4.0, 1.2, 0.06), I, CREAM)
		b.box(Vector3(0, 5.3, -0.83), Vector3(3.0, 0.34, 0.05), I, col)
		for k in 7:
			b.box(Vector3(-2.1 + k * 0.7, 6.3, -0.95), Vector3(0.24, 0.24, 0.24), I, Color("#ffd98a"), Color(-1, 0, 0), true)
	b.box(Vector3(-1.7, 1.55, -0.18), Vector3(3.6, 1.9, 0.08), I, Color("#ffe2a0"), Color(-1, 0, 0), true)
	b.box(Vector3(2.4, 1.3, -0.18), Vector3(1.3, 2.6, 0.08), I, col.darkened(0.25))
	b.box(Vector3(-1.7, 0.4, -0.12), Vector3(3.8, 0.5, 0.14), I, col)
	cloth(b, Vector3(-w * 0.5, 3.5, -0.2), Vector3(w * 0.5, 3.5, -0.2), Vector3(w * 0.5, 2.7, 1.9), Vector3(-w * 0.5, 2.7, 1.9), 12, col)
	return b.mesh()


## A tall hotel with balconies.
static func hotel(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var wall: Color = PASTEL[(seed_v * 3 + 1) % 6]
	var col: Color = BRIGHT[(seed_v * 2 + 1) % 6]
	var w := 13.0
	var floors := 4 + seed_v % 2
	var tall := floors * 2.9 + 0.8
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, tall * 0.5, -4.0), Vector3(w, tall, 7.6), I, wall, CREAM)
	b.skin = PaperKit.CARD
	b.box(Vector3(0, tall + 0.2, -4.0), Vector3(w + 0.5, 0.5, 8.1), I, CREAM)
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, tall + 1.4, -4.0), Vector3(4.0, 2.0, 3.6), I, wall.darkened(0.08), col)
	b.skin = PaperKit.CARD
	for f in floors:
		var y := 1.7 + f * 2.9
		for k in 4:
			var x := -4.65 + k * 3.1
			b.box(Vector3(x, y, -0.18), Vector3(1.8, 1.7, 0.08), I, Color("#ffe2a0") if (k * 3 + f * 5 + seed_v) % 4 != 0 else GLASS, Color(-1, 0, 0), (k * 3 + f * 5 + seed_v) % 4 != 0)
			if f > 0:
				b.box(Vector3(x, y - 1.0, 0.45), Vector3(2.6, 0.14, 1.2), I, CREAM)
				b.box(Vector3(x, y - 0.55, 1.02), Vector3(2.6, 0.8, 0.08), I, col if (k + f) % 2 == 0 else CREAM)
				if (k + f + seed_v) % 3 == 0:
					cloth(b, Vector3(x - 1.2, y + 1.15, -0.1), Vector3(x + 1.2, y + 1.15, -0.1), Vector3(x + 1.2, y + 0.75, 1.0), Vector3(x - 1.2, y + 0.75, 1.0), 6, col)
	return b.mesh()


## Sails up, on the swell. Length along z.
static func yacht(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var hull: Color = [CREAM, BRIGHT[1], BRIGHT[0]][seed_v % 3]
	b.prism(PackedVector2Array([Vector2(3.4, 1.0), Vector2(2.2, -0.3), Vector2(-2.8, -0.3), Vector2(-3.0, 0.9)]), -0.55, 0.55, I, hull)
	b.prism(PackedVector2Array([Vector2(2.2, 0.95), Vector2(1.2, -0.2), Vector2(-2.8, -0.2), Vector2(-3.0, 0.88)]), -1.0, 1.0, I, hull.darkened(0.08))
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.98, -0.6), Vector3(1.8, 0.1, 4.4), I, WOOD)
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 1.3, 0.3), Vector3(1.1, 0.6, 1.6), I, CREAM)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 4.4, 0.5), Vector3(0.13, 7.0, 0.13), I, Color("#8a6a48"))
	b.skin = PaperKit.CARD
	var sail: Color = [BRIGHT[0], CREAM, BRIGHT[2]][seed_v % 3]
	for f: Array in [[Vector3(0.0, 7.7, 0.4), Vector3(0.7, 1.7, -2.9), Vector3(0.0, 1.7, 0.4), sail], [Vector3(0.0, 7.0, 0.6), Vector3(0.0, 1.5, 3.3), Vector3(0.5, 1.6, 0.8), CREAM if sail != CREAM else BRIGHT[1]]]:
		var ink := PaperKit.lin(f[3])
		b.skin = PaperKit.CANVAS
		b.tri3(f[0], f[1], f[2], Vector3(0.9, 0.4, 0).normalized(), ink, ink, ink)
		b.skin = PaperKit.CARD
		var dim := PaperKit.lin((f[3] as Color).darkened(0.12))
		b.skin = PaperKit.CANVAS
		b.tri3(f[0], f[1], f[2], Vector3(-0.9, 0.4, 0).normalized(), dim, dim, dim)
		b.skin = PaperKit.CARD
	return b.mesh()


## The three parts of a beach hut, to be painted by its tint: walls, roof, door.
static func hut_parts() -> Array:
	var walls := PaperKit.Builder.new(1)
	walls.skin = PaperKit.PLANKS
	for k in 5:
		walls.box(Vector3(-0.88 + k * 0.44, 0, 0), Vector3(0.44, 1.9, 2.0), I, Color("#ffffff") if k % 2 == 0 else Color("#d9d4cc"))
	var white := PaperKit.lin(Color("#ffffff"))
	for side: float in [-1.0, 1.0]:
		walls.tri3(Vector3(-1.1, 0.95, side), Vector3(1.1, 0.95, side), Vector3(0, 1.7, side), Vector3(0, 0, side), white, white, white)
	var roof := PaperKit.Builder.new(2)
	roof.skin = PaperKit.PLANKS
	for side: float in [-1.0, 1.0]:
		roof.box(Vector3(side * 0.62, 0, 0), Vector3(1.5, 0.12, 2.5), Transform3D(Basis(Vector3.BACK, -side * 0.6), Vector3.ZERO), Color("#ffffff"))
	var door := PaperKit.Builder.new(3)
	door.skin = PaperKit.PLANKS
	door.box(Vector3.ZERO, Vector3(0.95, 1.5, 0.1), I, Color("#ffffff"))
	door.box(Vector3(0, 0.3, 0.06), Vector3(0.6, 0.5, 0.04), I, Color("#cfcac0"))
	door.box(Vector3(0.34, -0.1, 0.08), Vector3(0.1, 0.1, 0.06), I, Color("#7a7468"))
	return [[walls.mesh(), 0.95, 0.95, 0.0], [roof.mesh(), 2.35, 0.2, 0.0], [door.mesh(), 0.8, 0.1, 1.02]]      # mesh, height, height at rest, out in front


static func deckchair(b: PaperKit.Builder) -> void:
	for side: float in [-0.42, 0.42]:
		b.skin = PaperKit.PLANKS
		b.box(Vector3(side, 0.05, 0), Vector3(0.07, 0.07, 1.5), Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3.ZERO), Color("#c9a071"))
		b.box(Vector3(side, -0.05, 0.05), Vector3(0.07, 0.07, 1.2), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3.ZERO), Color("#b98d5e"))
		b.skin = PaperKit.CARD
	for k in 5:
		var x := -0.4 + k * 0.16
		var ink := PaperKit.lin(Color("#ffffff") if k % 2 == 0 else Color("#6a6a6a"))
		var prev := Vector3(x, 0.44, -0.62)
		for p: Vector3 in [Vector3(x, 0.02, -0.12), Vector3(x, -0.06, 0.24), Vector3(x, 0.06, 0.60)]:
			var w := Vector3(0.16, 0, 0)
			b.skin = PaperKit.CANVAS
			b.quad(prev, prev + w, p + w, p, Vector3(0, 0.8, 0.6), ink)
			b.quad(prev, prev + w, p + w, p, Vector3(0, -0.8, -0.6), ink)
			b.skin = PaperKit.CARD
			prev = p
