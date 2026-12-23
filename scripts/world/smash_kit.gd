class_name SmashKit
extends RefCounted
## Things that stand about on or beside the road to be driven through: cafe tables, saloon chairs, barrels, pots, crates.
## `parts` gives the loose pieces of each kind for props.gd: [mesh, where it stands, how high its middle lies once it is
## down, colours to choose from]. `load` is what stands along open edges in place of straw bales, one piece each.

const I := Transform3D()
const WOOD := Color("#a87a4c")
const TINTS := {
	"table": [Color("#e8f0ee"), Color("#d8503c"), Color("#f2c94a"), Color("#5f9fc0")],
	"keg": [Color("#b98452"), Color("#a56f42"), Color("#c99762")],
	"pot": [Color("#d08a56"), Color("#c0703e"), Color("#dba36c")],
	"drum": [Color("#d9552f"), Color("#e8b23a"), Color("#5a9a8c")],
	"iceblock": [Color("#bfe2f2"), Color("#d6eef8"), Color("#a9d3ea")],
}


static func load(b: PaperKit.Builder, kind: String) -> void:
	match kind:
		"table": _table(b, Folds.at(0, -0.36, 0), 0.62, 0.78, Color("#ffffff"), Color("#5a5f66"))
		"keg": _barrel(b, Folds.at(0, -0.36, 0), 0.46, 1.1, Color("#ffffff"))
		"pot": _jar(b, Folds.at(0, -0.36, 0), 0.95, Color("#ffffff"), Color("#d8d0c4"))
		"drum": _barrel(b, Folds.at(0, -0.36, 0), 0.42, 1.0, Color("#ffffff"), false)
		"iceblock":
			b.skin = PaperKit.ROCK
			b.box(Vector3(0, 0.0, 0), Vector3(0.9, 0.74, 1.5), Folds.at(0, 0, 0, 0.1), Color("#ffffff"), Color("#ffffff"))
			b.box(Vector3(0.1, 0.55, -0.2), Vector3(0.7, 0.4, 0.8), Folds.at(0, 0, 0, -0.25), Color("#ececec"), Color("#ffffff"))


## The loose pieces of one of these.
static func parts(kind: String) -> Array:
	match kind:
		"cafe":      # a round table with its cloth, a parasol, two chairs and whoever's coffee it was
			var table := PaperKit.Builder.new(1)
			_table(table, Folds.at(0, -0.4, 0), 0.62, 0.78, Color("#ffffff"), Color("#5a5f66"))
			for q: Array in [[0.24, 0.1], [-0.2, -0.22]]:
				Folds.lathe(table, Folds.at(q[0], 0.4, q[1]), [[0.05, 0.0], [0.09, 0.12], [0.0, 0.11]], [Color("#ffffff"), Color("#5a3422")], 7, 0.05)
				Folds.lathe(table, Folds.at(q[0], 0.39, q[1]), [[0.14, 0.0], [0.0, 0.015]], [Color("#f4efe4")], 8, 0.0)
			var out: Array = [[table.mesh(), Folds.at(0, 0.4, 0), 0.5, [Color("#fff6e6"), Color("#f4d9d2"), Color("#d9e8ee")]]]
			for k in 2:
				var chair := PaperKit.Builder.new(2 + k)
				_chair(chair, Folds.at(0, -0.45, 0), Color("#c9b48c"), Color("#8a5a3b"))
				out.append([chair.mesh(), Folds.at(-1.0 + 2.0 * k, 0.45, 0.2 - 0.4 * k, PI * 0.5 - PI * k), 0.3])
			var shade := PaperKit.Builder.new(5)
			Folds.strut(shade, Vector3(0, -2.2, 0), Vector3(0, 0.35, 0), 0.08, Color("#efe6d4"))
			for k in 8:
				var a := TAU * k / 8.0
				var c := TAU * (k + 1) / 8.0
				var p := Vector3(cos(a), 0, sin(a)) * 1.55 + Vector3(0, -0.28, 0)
				var q := Vector3(cos(c), 0, sin(c)) * 1.55 + Vector3(0, -0.28, 0)
				var ink := PaperKit.lin(Color("#ffffff") if k % 2 == 0 else Color("#e9e2d2"))
				shade.tri3(Vector3(0, 0.34, 0), p, q, ((p + q) * 0.3 + Vector3.UP).normalized(), ink, ink, ink)
				shade.quad(p, q, q - Vector3(0, 0.22, 0), p - Vector3(0, 0.22, 0), (p + q).normalized(), ink)
			out.append([shade.mesh(), Folds.at(0, 2.3, 0), 0.75, [Color("#d8402f"), Color("#f4efe0"), Color("#2f7f6a"), Color("#e8b23a")]])
			return out
		"cards":      # a poker game: table, two chairs, bottle and cards
			var table := PaperKit.Builder.new(11)
			_table(table, Folds.at(0, -0.4, 0), 0.72, 0.78, Color("#3f7a52"), WOOD, Color("#8a5a34"))
			for k in 6:
				table.box(Vector3(cos(k * 2.1) * 0.42, 0.41, sin(k * 2.1) * 0.42), Vector3(0.13, 0.012, 0.19), Folds.at(0, 0, 0, k * 1.3), Color("#ffffff") if k % 3 else Color("#c4302b"))
			for k in 3:
				Folds.lathe(table, Folds.at(-0.1 + k * 0.13, 0.4, 0.14 * (k % 2)), [[0.05, 0.0], [0.05, 0.05 + 0.03 * k], [0.0, 0.06 + 0.03 * k]], [[Color("#d8402f"), Color("#2f6fb3"), Color("#f2c94a")][k]], 7, 0.0)
			var out: Array = [[table.mesh(), Folds.at(0, 0.4, 0), 0.5]]
			for k in 3:
				var chair := PaperKit.Builder.new(12 + k)
				_chair(chair, Folds.at(0, -0.45, 0), Color("#a87a4c"), Color("#6b4428"))
				var a := TAU * k / 3.0
				out.append([chair.mesh(), Folds.at(sin(a) * 1.05, 0.45, cos(a) * 1.05, a), 0.3])
			var jug := PaperKit.Builder.new(16)
			Folds.lathe(jug, I, [[0.07, 0.0], [0.08, 0.2], [0.03, 0.28], [0.03, 0.38], [0.0, 0.38]], [Color("#4a6f3a"), Color("#5f8a4a"), Color("#4a6f3a"), Color("#d8b25a")], 7, 0.05)
			out.append([jug.mesh(), Folds.at(0.3, 0.8, -0.2), 0.08])
			return out
		"barrel":
			var b := PaperKit.Builder.new(21)
			_barrel(b, Folds.at(0, -0.55, 0), 0.46, 1.1, Color("#ffffff"))
			return [[b.mesh(), Folds.at(0, 0.55, 0), 0.46, TINTS.keg]]
		"barrels":      # two and one on top
			var b := PaperKit.Builder.new(22)
			_barrel(b, Folds.at(0, -0.55, 0), 0.46, 1.1, Color("#ffffff"))
			var m := b.mesh()
			return [[m, Folds.at(-0.5, 0.55, 0), 0.46, TINTS.keg], [m, Folds.at(0.5, 0.55, 0.1), 0.46, [TINTS.keg[1], TINTS.keg[2]]], [m, Folds.at(0.0, 1.65, 0.05), 0.46, [TINTS.keg[2], TINTS.keg[0]]]]
		"jars":      # tall painted ones from a tomb
			var big := PaperKit.Builder.new(31)
			_jar(big, Folds.at(0, -0.6, 0), 1.35, Color("#ffffff"), Color("#2f6fb3"))
			var small := PaperKit.Builder.new(32)
			_jar(small, Folds.at(0, -0.4, 0), 0.95, Color("#ffffff"), Color("#b5302a"))
			return [[big.mesh(), Folds.at(0, 0.6, 0), 0.4, TINTS.pot], [small.mesh(), Folds.at(0.95, 0.4, 0.3), 0.3, [TINTS.pot[2], TINTS.pot[0]]], [small.mesh(), Folds.at(-0.8, 0.4, 0.45), 0.3, [TINTS.pot[1], TINTS.pot[2]]]]
		"chest":      # treasure: the lid flies, the gold spills
			var box := PaperKit.Builder.new(41)
			box.skin = PaperKit.PLANKS
			box.box(Vector3(0, 0, 0), Vector3(1.3, 0.7, 0.8), I, Color("#8a5a34"), Color("#5a3b28"))
			box.skin = PaperKit.CARD
			for x: float in [-0.5, 0.0, 0.5]:
				box.box(Vector3(x, 0, 0), Vector3(0.1, 0.74, 0.86), I, Color("#e8b23a"))
			for k in 14:
				Folds.lathe(box, Folds.at(cos(k * 2.4) * 0.42 * sqrt(k / 14.0) * 1.2, 0.33 + 0.1 * (1.0 - k / 14.0), sin(k * 2.4) * 0.26 * sqrt(k / 14.0) * 1.2), [[0.11, 0.0], [0.11, 0.05], [0.0, 0.05]], [Color("#ffd23a"), Color("#ffe680")], 7, 0.05)
			var lid := PaperKit.Builder.new(42)
			lid.skin = PaperKit.PLANKS
			lid.prism(PackedVector2Array([Vector2(-0.42, 0.0), Vector2(-0.36, 0.24), Vector2(0.0, 0.36), Vector2(0.36, 0.24), Vector2(0.42, 0.0)]), -0.66, 0.66, I, Color("#9a6a3c"))
			var coin := PaperKit.Builder.new(43)
			for k in 7:
				Folds.lathe(coin, Transform3D(Basis.from_euler(Vector3(k, k * 2.0, 0)), Vector3(sin(k * 2.2) * 0.3, 0.05 * k, cos(k * 2.2) * 0.3)), [[0.12, 0.0], [0.12, 0.05], [0.0, 0.05]], [Color("#ffd23a"), Color("#ffe680")], 7, 0.05)
			return [[box.mesh(), Folds.at(0, 0.35, 0), 0.35], [lid.mesh(), Transform3D(Basis(Vector3.RIGHT, -0.8), Vector3(0, 0.85, -0.42)), 0.2], [coin.mesh(), Folds.at(0.2, 0.8, 0.1), 0.03], [coin.mesh(), Folds.at(-0.3, 0.8, 0.0, 1.0), 0.03]]
		"crates":      # a stack of three
			var b := PaperKit.Builder.new(51)
			_box(b, 0.95, Color("#ffffff"))
			var m := b.mesh()
			var cols := [Color("#c99a62"), Color("#b58350"), Color("#d8ae74")]
			return [[m, Folds.at(-0.55, 0.48, 0, 0.1), 0.48, cols], [m, Folds.at(0.55, 0.48, 0.1, -0.15), 0.48, [cols[1], cols[2]]], [m, Folds.at(0.05, 1.43, 0.05, 0.4), 0.48, [cols[2], cols[0]]]]
		"cone":
			var b := PaperKit.Builder.new(61)
			b.box(Vector3(0, -0.34, 0), Vector3(0.6, 0.08, 0.6), I, Color("#e8622a"))
			Folds.lathe(b, Folds.at(0, -0.32, 0), [[0.24, 0.0], [0.17, 0.26], [0.12, 0.46], [0.05, 0.76], [0.0, 0.77]], [Color("#f0702e"), Color("#fff4e4"), Color("#f0702e"), Color("#fff4e4")], 9, 0.05)
			return [[b.mesh(), Folds.at(0, 0.38, 0), 0.24]]
		"sleds":      # a sledge with its load
			var sled := PaperKit.Builder.new(71)
			sled.skin = PaperKit.PLANKS
			for x: float in [-0.4, 0.4]:
				sled.box(Vector3(x, -0.2, 0), Vector3(0.09, 0.09, 2.2), I, Color("#b9824c"))
				Folds.strut(sled, Vector3(x, -0.2, 1.1), Vector3(x, 0.15, 1.45), 0.08, Color("#b9824c"))
			for z in 5:
				sled.box(Vector3(0, 0.0, -0.9 + z * 0.45), Vector3(0.95, 0.06, 0.26), I, Color("#d2a066"))
			var pack := PaperKit.Builder.new(72)
			pack.box(Vector3.ZERO, Vector3(0.85, 0.55, 0.9), I, Color("#ffffff"))
			for z: float in [-0.25, 0.25]:
				pack.box(Vector3(0, 0.01, z), Vector3(0.88, 0.57, 0.07), I, Color("#6b4a33"))
			return [[sled.mesh(), Folds.at(0, 0.26, 0), 0.2], [pack.mesh(), Folds.at(0, 0.6, -0.4), 0.28, [Color("#d8402f"), Color("#2f7f9f"), Color("#e8a030")]], [pack.mesh(), Folds.at(0, 0.6, 0.5, 0.1), 0.28, [Color("#e8b23a"), Color("#d8402f"), Color("#4f8f6a")]]]
	return []


static func _table(b: PaperKit.Builder, xf: Transform3D, r: float, h: float, top: Color, leg: Color, rim := Color(-1, 0, 0)) -> void:
	Folds.lathe(b, xf, [[r, h - 0.06], [r, h], [0.0, h + 0.005]], [rim if rim.r >= 0.0 else top.darkened(0.12), top], 12, 0.03)
	Folds.lathe(b, xf, [[r, h - 0.06], [0.0, h - 0.07]], [leg.darkened(0.2)], 12, 0.0)
	Folds.strut(b, xf * Vector3(0, 0.05, 0), xf * Vector3(0, h - 0.05, 0), 0.09, leg)
	for k in 3:
		var a := TAU * k / 3.0
		Folds.strut(b, xf * Vector3(0, 0.16, 0), xf * Vector3(cos(a) * r * 0.6, 0.03, sin(a) * r * 0.6), 0.07, leg)


## Facing +z, its feet on the ground of xf.
static func _chair(b: PaperKit.Builder, xf: Transform3D, seat: Color, wood: Color) -> void:
	b.box(Vector3(0, 0.46, 0), Vector3(0.48, 0.07, 0.48), xf, seat)
	for x: float in [-0.2, 0.2]:
		Folds.strut(b, xf * Vector3(x, 0.0, 0.22), xf * Vector3(x, 0.45, 0.2), 0.06, wood)
		Folds.strut(b, xf * Vector3(x, 0.0, -0.24), xf * Vector3(x * 1.05, 1.0, -0.3), 0.06, wood)
	for y: float in [0.68, 0.84, 0.98]:
		b.box(Vector3(0, y, -0.27 - (y - 0.46) * 0.05), Vector3(0.46, 0.09, 0.04), xf, wood.lightened(0.1))


static func _barrel(b: PaperKit.Builder, xf: Transform3D, r: float, h: float, col: Color, staves := true) -> void:
	var was := b.skin
	b.skin = PaperKit.PLANKS if staves else PaperKit.TIN
	var hoop := Color("#55585e") if staves else col.darkened(0.25)
	if staves:
		Folds.lathe(b, xf, [[0.0, 0.0], [r * 0.8, 0.0], [r * 0.9, h * 0.18], [r * 0.93, h * 0.26], [r, h * 0.46], [r, h * 0.54], [r * 0.93, h * 0.74], [r * 0.9, h * 0.82], [r * 0.8, h], [0.0, h - 0.04]], [col.darkened(0.3), col, hoop, col, hoop, col, hoop, col, col.darkened(0.12)], 12, 0.09)
	else:
		Folds.lathe(b, xf, [[0.0, 0.0], [r, 0.0], [r, h * 0.3], [r * 1.05, h * 0.33], [r, h * 0.36], [r, h * 0.63], [r * 1.05, h * 0.66], [r, h * 0.69], [r, h], [0.0, h - 0.03]], [hoop, col, hoop, hoop, col, hoop, hoop, col, col.darkened(0.15)], 12, 0.05)
	b.skin = was


static func _jar(b: PaperKit.Builder, xf: Transform3D, h: float, col: Color, band: Color) -> void:
	var r := h * 0.3
	Folds.lathe(b, xf, [[r * 0.4, 0.0], [r * 0.8, h * 0.2], [r, h * 0.45], [r * 0.98, h * 0.58], [r * 0.6, h * 0.8], [r * 0.42, h * 0.88], [r * 0.6, h], [0.0, h * 0.97]], [col.darkened(0.12), col, band, col, col.darkened(0.05), band, Color("#4a3428")], 11, 0.07)
	for s: float in [-1.0, 1.0]:
		Folds.strut(b, xf * Vector3(s * r * 0.45, h * 0.9, 0), xf * Vector3(s * r * 0.95, h * 0.78, 0), 0.05, col.darkened(0.1))
		Folds.strut(b, xf * Vector3(s * r * 0.95, h * 0.78, 0), xf * Vector3(s * r * 0.85, h * 0.6, 0), 0.05, col.darkened(0.1))


static func _box(b: PaperKit.Builder, w: float, col: Color) -> void:
	var was := b.skin
	b.skin = PaperKit.PLANKS
	b.box(Vector3.ZERO, Vector3.ONE * w * 0.94, I, col.darkened(0.1))
	for f: Array in Folds.faces(w * 0.94, w * 0.94):
		for y: float in [-0.42, 0.42]:
			b.box(Vector3(0, y * w, 0.03), Vector3(w, 0.13 * w, 0.06), Folds.on_wall(I, f, 0, 0), col)
		for x: float in [-0.42, 0.42]:
			b.box(Vector3(x * w, 0, 0.03), Vector3(0.13 * w, w * 0.8, 0.06), Folds.on_wall(I, f, 0, 0), col)
		Folds.strut(b, Folds.on_wall(I, f, -0.36 * w, -0.36 * w) * Vector3(0, 0, 0.03), Folds.on_wall(I, f, 0.36 * w, 0.36 * w) * Vector3(0, 0, 0.03), 0.09 * w, col.darkened(0.05))
	b.skin = was
