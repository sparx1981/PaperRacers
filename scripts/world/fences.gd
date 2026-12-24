class_name Fences
extends RefCounted
## Wooden fences and gates in many styles, each panel put together from loose boards so that a car can smash it (see Props).
## A panel is LENGTH long, runs along z with its middle at the origin, and its road side is -x. A style is
##   {"meshes": [Mesh...], "parts": [[which mesh, Transform3D, tint, how high its middle lies when it is down]...]}
## The left and right halves of a board meet in the middle with splintered ends, which only show once they have parted.

const LENGTH := 3.0
const WOOD := [Color("#c29a6d"), Color("#b18656"), Color("#cfa878"), Color("#a67c4e")]
const GREY := [Color("#a59a88"), Color("#94897a"), Color("#b5ab98"), Color("#8a7f70")]
const DARK := [Color("#7a5a40"), Color("#6b4d36"), Color("#8a6748"), Color("#5e4430")]
const WHITE := [Color("#f2ede2"), Color("#e6e0d3"), Color("#f8f4ea"), Color("#dcd5c6")]
const CANE := [Color("#d8c06a"), Color("#c4a850"), Color("#e6d288"), Color("#a9b45a")]

## What stands in each country: the fences, taken in turn from one stretch to the next, and its gates.
const LEVELS := {
	"lake": [["split", "rails"], ["field"]],
	"canyon": [["corral", "ranch_grey", "split_grey"], ["ranch", "field_grey"]],
	"forest": [["split", "wattle", "rails_dark"], ["field_grey", "ranch"]],
	"harbour": [["pallets", "hoarding"], ["hoarding"]],
	"city": [["hoarding"], ["hoarding"]],
	"stadium": [["ranch_white", "hoarding", "pallets"], ["hoarding", "white"]],
	"beach": [["paling", "picket_blue"], ["garden_blue"]],
	"hill": [["wattle", "rails_grey", "split_grey"], ["field_grey"]],
	"greek": [["picket_blue", "paling"], ["garden_blue"]],
	"lakes": [["picket", "ranch_white"], ["white", "garden"]],
	"mud": [["wattle", "pallets", "rails"], ["field", "field_grey"]],
	"jungle": [["cane", "cane_cross"], ["cane"]],
	"volcano": [["split_dark", "rails_dark"], ["ranch"]],
	"blossom": [["cane_cross", "picket_red", "cane"], ["garden_red", "cane"]],
	"fair": [["picket_candy"], ["garden_candy"]],
	"quarry": [["pallets", "rails_grey"], ["field_grey", "hoarding"]],
	"airfield": [["hoarding", "ranch_white"], ["hoarding"]],
	"desk": [["lolly", "pencils"], ["lolly"]],
	"venice": [["paling", "picket_red"], ["garden_red"]],
	"west": [["corral", "split_grey", "ranch_grey"], ["ranch", "field_grey"]],
	"safari": [["wattle", "corral", "cane"], ["ranch", "cane"]],
	"polar": [["rails_grey", "pallets"], ["field_grey"]],
	"pyramid": [["wattle", "cane_cross", "pallets"], ["cane"]],
	"turbine": [["hoarding", "pallets", "rails_grey"], ["hoarding", "field_grey"]],
}
const CANDY := [Color("#e8453c"), Color("#f4ede0"), Color("#3f9fd0"), Color("#f4ede0"), Color("#f2b53a"), Color("#f4ede0")]

static var _made := {}


static func of(level: String) -> Array:
	return LEVELS.get(level, [["rails", "split"], ["field"]])


static func style(id: String) -> Dictionary:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


static func _make(id: String) -> Dictionary:
	match id:
		"rails": return _rails(WOOD, DARK[0], [0.46, 0.92], 0.24, 0.07)
		"rails_grey": return _rails(GREY, GREY[3], [0.34, 0.68, 1.02], 0.17, 0.07)
		"rails_dark": return _rails(DARK, DARK[3], [0.44, 0.92], 0.24, 0.07)
		"ranch_white": return _rails(WHITE, WHITE[1], [0.36, 0.72, 1.08], 0.19, 0.05, true)
		"ranch_grey": return _rails(GREY, DARK[1], [0.42, 0.80, 1.18], 0.20, 0.06)
		"split": return _split(WOOD, DARK[0])
		"split_grey": return _split(GREY, GREY[1])
		"split_dark": return _split([Color("#3b3430"), Color("#4a413b"), Color("#2f2a28"), Color("#574a40")], Color("#3b3430"))
		"corral": return _corral()
		"picket": return _pales([WHITE[0], WHITE[2], WHITE[1]], WHITE[1], "point")
		"picket_blue": return _pales([WHITE[0], Color("#4a8fc0"), WHITE[2]], Color("#3f7fae"), "round")
		"picket_red": return _pales([Color("#b8352c"), Color("#c4463a"), Color("#a82c26")], Color("#7e211d"), "flat")
		"picket_candy": return _pales(CANDY, WHITE[0], "round")
		"paling": return _paling()
		"wattle": return _wattle()
		"cane": return _cane(false)
		"cane_cross": return _cane(true)
		"pallets": return _pallets()
		"hoarding": return _hoarding()
		"lolly": return _pales([Color("#e8cfa4"), Color("#e87a8c"), Color("#7cc4a8"), Color("#e8cfa4"), Color("#8ab4e0")], Color("#d8bc8c"), "round", 0.24)
		"pencils": return _pencils()
		"gate:field": return _bars(WOOD, DARK[0], false)
		"gate:field_grey": return _bars(GREY, DARK[1], false)
		"gate:white": return _bars(WHITE, WHITE[1], false)
		"gate:ranch": return _bars(DARK, DARK[3], true)
		"gate:garden": return _leaves([WHITE[0], WHITE[2]], WHITE[1])
		"gate:garden_blue": return _leaves([Color("#4a8fc0"), Color("#5a9fce")], WHITE[0])
		"gate:garden_red": return _leaves([Color("#b8352c"), Color("#c4463a")], Color("#3a2c28"))
		"gate:garden_candy": return _leaves(CANDY, WHITE[0])
		"gate:lolly": return _leaves([Color("#e87a8c"), Color("#7cc4a8"), Color("#8ab4e0")], Color("#e8cfa4"))
		"gate:cane": return _leaves(CANE, DARK[0])
		"gate:hoarding": return _boom()
	return _rails(WOOD, DARK[0], [0.46, 0.92], 0.24, 0.07)


# --- pieces ----------------------------------------------------------------------------------------

static func _b(seed_v := 5) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(seed_v)
	b.skin = PaperKit.PLANKS
	return b


## Half a board from z = 0 to `long`, face on to the road, with a splintered end at 0.
static func _board(b: PaperKit.Builder, long: float, high: float, thick: float, y := 0.0, col := Color.WHITE, from := 0.0) -> void:
	var saw := 0.13
	var h := high * 0.5
	var t := thick * 0.5
	b.box(Vector3(0, y, from + saw + (long - saw) * 0.5), Vector3(thick, high, long - saw), Transform3D(), col, col.lightened(0.16))
	var raw := PaperKit.lin(Color("#f0dcb4"))
	var face := PaperKit.lin(col)
	for k in 3:      # teeth
		var y0 := y - h + high * k / 3.0
		var y1 := y - h + high * (k + 1) / 3.0
		var tip := Vector3(0, lerpf(y0, y1, [0.3, 0.7, 0.45][k]), from + [0.0, 0.05, -0.03][k])
		var z := from + saw
		for x: float in [-t, t]:
			b.tri3(Vector3(x, y0, z), Vector3(x, y1, z), tip, Vector3(signf(x), 0, 0), face, face, raw)
		b.tri3(Vector3(-t, y1, z), Vector3(t, y1, z), tip, Vector3.UP, raw, raw, raw)
		b.tri3(Vector3(-t, y0, z), Vector3(t, y0, z), tip, Vector3.DOWN, raw, raw, raw)


## A round pole from a to e.
static func _pole(b: PaperKit.Builder, a: Vector3, e: Vector3, ra: float, re: float, cols: Array, sides := 6, ends := Color("#ecd6ac")) -> void:
	var way := (e - a).normalized()
	var x := way.cross(Vector3.UP if absf(way.y) < 0.8 else Vector3.RIGHT).normalized()
	var z := way.cross(x)
	for k in sides:
		var p := x * cos(TAU * k / sides) + z * sin(TAU * k / sides)
		var q := x * cos(TAU * (k + 1) / sides) + z * sin(TAU * (k + 1) / sides)
		b.quad(a + p * ra, a + q * ra, e + q * re, e + p * re, (p + q).normalized(), PaperKit.lin(cols[k % cols.size()]))
		var c := PaperKit.lin(ends)
		b.tri3(a, a + p * ra, a + q * ra, -way, c, c, c)
		b.tri3(e, e + p * re, e + q * re, way, c, c, c)


## Halves of a board either side of the middle: the second is the first turned about.
static func _halves(which: int, y: float, x: float, tints: Array, k: int, lies := 0.05, dip := 0.0) -> Array:
	return [[which, Transform3D(Basis(Vector3.RIGHT, dip), Vector3(x, y, 0)), tints[k % tints.size()], lies],
		[which, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, dip), Vector3(x, y, 0)), tints[(k + 1) % tints.size()], lies]]


static func _post(cols: Color, high: float, wide: float, cap := false) -> Mesh:
	var b := _b(11)
	b.box(Vector3(0, high * 0.5 - 0.15, 0), Vector3(wide, high + 0.3, wide), Transform3D(), cols, cols.lightened(0.2))
	if cap:
		b.box(Vector3(0, high + 0.04, 0), Vector3(wide + 0.08, 0.08, wide + 0.08), Transform3D(), cols.lightened(0.1), cols.lightened(0.25))
	else:      # sawn off at a slant, and a wire staple
		b.box(Vector3(-wide * 0.5 - 0.01, high * 0.7, 0), Vector3(0.03, 0.05, 0.12), Transform3D(), Color("#55504a"))
	return b.mesh()


## Boards on posts: two, three, rough or painted.
static func _rails(cols: Array, post: Color, heights: Array, high: float, thick: float, smart := false) -> Dictionary:
	var b := _b()
	_board(b, LENGTH * 0.5 + 0.06, high, thick)
	for z: float in [0.34, 1.38]:      # nail heads
		b.box(Vector3(-thick * 0.5 - 0.006, 0, z), Vector3(0.012, 0.04, 0.04), Transform3D(), Color("#5a554e"))
	var parts: Array = [[1, Transform3D(Basis(), Vector3(0.12, 0, -LENGTH * 0.5)), Color.WHITE, 0.1]]
	for k in heights.size():
		parts += _halves(0, heights[k], 0.0, cols, k * 2 + 1, 0.05, 0.0 if smart else [0.02, -0.015, 0.012][k])
	return {"meshes": [b.mesh(), _post(post, heights[-1] + high * 0.5 + 0.12, 0.2, smart)], "parts": parts}


## Split logs laid on crossed stakes.
static func _split(cols: Array, stake: Color) -> Dictionary:
	var b := _b()
	_pole(b, Vector3(0, 0, 0.02), Vector3(0.02, 0.03, LENGTH * 0.5 + 0.16), 0.075, 0.105, [Color.WHITE, Color("#e2dccf"), Color("#c9c0b0")], 5)
	_pole(b, Vector3(0.01, 0.03, -0.12), Vector3(0, 0, 0.1), 0.01, 0.06, [Color("#f0dcb4")], 4)
	var s := _b()
	_pole(s, Vector3(0.42, -0.2, 0.06), Vector3(-0.24, 1.32, 0.0), 0.075, 0.055, [stake, stake.darkened(0.15)], 5)
	var parts: Array = [[1, Transform3D(Basis(), Vector3(0, 0, -LENGTH * 0.5)), Color.WHITE, 0.08], [1, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -LENGTH * 0.5 + 0.12)), Color("#ece6da"), 0.08]]
	for k in 3:
		parts += _halves(0, [0.30, 0.66, 1.06][k], [0.14, 0.06, 0.02][k], cols, k, 0.09, [0.03, -0.03, 0.02][k])
	return {"meshes": [b.mesh(), s.mesh()], "parts": parts}


## Two stout logs between posts bound with rope.
static func _corral() -> Dictionary:
	var b := _b()
	_pole(b, Vector3(0, 0, 0.02), Vector3(0, 0, LENGTH * 0.5 + 0.2), 0.085, 0.1, [Color.WHITE, Color("#ddd4c4"), Color("#bfb4a0")], 7)
	_pole(b, Vector3(0.01, 0.02, -0.14), Vector3(0, 0, 0.08), 0.01, 0.07, [Color("#f0dcb4")], 4)
	var p := _b()
	_pole(p, Vector3(0, -0.25, 0), Vector3(0, 1.38, 0), 0.14, 0.12, [Color("#9a7450"), Color("#86633f"), Color("#a88258")], 7)
	p.skin = PaperKit.CARD
	for y: float in [0.52, 1.06]:
		for w in 3:
			p.box(Vector3(-0.03, y - 0.05 + w * 0.045, 0), Vector3(0.33, 0.03, 0.31), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), Color("#d9c08a") if w % 2 == 0 else Color("#bfa46c"))
	var parts: Array = [[1, Transform3D(Basis(), Vector3(0.1, 0, -LENGTH * 0.5)), Color.WHITE, 0.14]]
	for k in 2:
		parts += _halves(0, [0.52, 1.06][k], -0.08, [Color("#b08a60"), Color("#a07a50"), Color("#bc9870")], k, 0.1, [0.02, -0.02][k])
	return {"meshes": [b.mesh(), p.mesh()], "parts": parts}


## Upright pales nailed to two rails, a metre to a piece.
static func _pales(cols: Array, rail: Color, top: String, wide := 0.2) -> Dictionary:
	var meshes: Array = []
	for take in 2:
		var b := _b(20 + take)
		for y: float in [0.3, 0.8]:
			b.box(Vector3(0.05, y - 0.55, 0), Vector3(0.05, 0.1, 1.0), Transform3D(), rail)
		var many := 4
		for k in many:
			var z := -0.5 + (k + 0.5) / many
			var col: Color = cols[(k + take * many) % cols.size()]
			var tall := 1.02 + (0.05 if top == "round" and k % 2 == 0 else 0.0)
			b.box(Vector3(0, tall * 0.5 - 0.5, z), Vector3(0.05, tall, wide * 0.92), Transform3D(), col, col.lightened(0.12))
			var y0 := tall - 0.5
			var h := wide * 0.46
			var c := PaperKit.lin(col)
			if top != "flat":
				var peak: Array = [[-h, 0.0], [0.0, 0.17], [h, 0.0]] if top == "point" else [[-h, 0.0], [-h * 0.75, 0.07], [0.0, 0.11], [h * 0.75, 0.07], [h, 0.0]]
				for j in peak.size() - 1:
					var p := Vector3(0, y0 + peak[j][1], z + peak[j][0])
					var q := Vector3(0, y0 + peak[j + 1][1], z + peak[j + 1][0])
					for x: float in [-0.025, 0.025]:
						b.tri3(Vector3(x, y0, z), p + Vector3(x, 0, 0), q + Vector3(x, 0, 0), Vector3(signf(x), 0, 0), c, c, c)
					b.quad(p + Vector3(-0.025, 0, 0), q + Vector3(-0.025, 0, 0), q + Vector3(0.025, 0, 0), p + Vector3(0.025, 0, 0), Vector3(0, 1, peak[j][0] + peak[j + 1][0]).normalized(), PaperKit.lin(col.lightened(0.15)))
		meshes.append(b.mesh())
	meshes.append(_post(rail, 1.2, 0.17, true))
	var parts: Array = [[2, Transform3D(Basis(), Vector3(0.16, 0, -LENGTH * 0.5)), Color.WHITE, 0.09]]
	for k in 3:
		parts.append([k % 2, Transform3D(Basis(), Vector3(0, 0.55, k - 1.0)), [Color.WHITE, Color("#f4efe6"), Color("#ece6dc")][k], 0.06])
	return {"meshes": meshes, "parts": parts}


## Chestnut paling as on the dunes: thin split pales on twists of wire, no two alike.
static func _paling() -> Dictionary:
	var meshes: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for take in 2:
		var b := _b(30 + take)
		for k in 8:
			var z := -0.5 + (k + 0.5) / 8.0
			var tall := rng.randf_range(0.92, 1.14)
			var lean := rng.randf_range(-0.07, 0.07)
			var col := Color("#c2ab86").lerp(Color("#8f7c60"), rng.randf())
			b.box(Vector3(0, tall * 0.5 - 0.5, 0), Vector3(0.035, tall, 0.062), Transform3D(Basis(Vector3.RIGHT, lean), Vector3(0, 0, z)), col, Color("#e0cca2"))
		b.skin = PaperKit.CARD
		for y: float in [-0.22, 0.26]:
			for x: float in [-0.028, 0.028]:
				b.box(Vector3(x, y, 0), Vector3(0.014, 0.022, 1.02), Transform3D(), Color("#6e6a64"))
		meshes.append(b.mesh())
	var p := _b()
	_pole(p, Vector3(0, -0.25, 0), Vector3(0.03, 1.28, 0), 0.075, 0.06, [Color("#8a7252"), Color("#75603f")], 6)
	meshes.append(p.mesh())
	var parts: Array = [[2, Transform3D(Basis(), Vector3(0.1, 0, -LENGTH * 0.5)), Color.WHITE, 0.07]]
	for k in 3:
		parts.append([k % 2, Transform3D(Basis(Vector3.UP, PI * (k % 2)), Vector3(0, 0.52, k - 1.0)), Color.WHITE, 0.05])
	return {"meshes": meshes, "parts": parts}


## A woven hurdle: rods in and out of stakes.
static func _wattle() -> Dictionary:
	var meshes: Array = []
	for take in 2:
		var b := _b(40 + take)
		var long := LENGTH * 0.5
		for k in 4:
			var z := -long * 0.5 + (k + 0.5) * long / 4.0
			_pole(b, Vector3(0, -0.62, z), Vector3(0, 0.56 + 0.05 * sin(k * 2.0 + take), z), 0.036, 0.028, [Color("#7a5c3c"), Color("#69502f")], 5)
		var rows := 11
		for r in rows:
			var y := -0.42 + r * 0.088
			var col := [Color("#a5815a"), Color("#8f6c46"), Color("#b8956a"), Color("#7e5f3e")][(r * 3 + take) % 4] as Color
			for k in 8:
				var z0 := -long * 0.5 + k * long / 8.0
				var z1 := z0 + long / 8.0
				var sway := func(z: float) -> float: return 0.055 * cos(PI * 4.0 * (z / long + 0.5 - 0.125) + PI * (r % 2))
				var x0: float = sway.call(z0)
				var x1: float = sway.call(z1)
				for side: float in [-1.0, 1.0]:
					b.quad(Vector3(x0 + side * 0.022, y, z0), Vector3(x1 + side * 0.022, y, z1), Vector3(x1 + side * 0.022, y + 0.08, z1), Vector3(x0 + side * 0.022, y + 0.08, z0), Vector3(side, 0.15, 0).normalized(), PaperKit.lin(col.darkened(0.12 if k % 2 == r % 2 else 0.0)))
				if r == rows - 1:
					b.quad(Vector3(x0 - 0.022, y + 0.08, z0), Vector3(x1 - 0.022, y + 0.08, z1), Vector3(x1 + 0.022, y + 0.08, z1), Vector3(x0 + 0.022, y + 0.08, z0), Vector3.UP, PaperKit.lin(col.lightened(0.15)))
		meshes.append(b.mesh())
	return {"meshes": meshes, "parts": [[0, Transform3D(Basis(), Vector3(0, 0.5, -0.75)), Color.WHITE, 0.07], [1, Transform3D(Basis(), Vector3(0, 0.5, 0.75)), Color("#efe8dc"), 0.07]]}


## Canes tied with cord: rows of uprights, or a lattice.
static func _cane(cross: bool) -> Dictionary:
	var meshes: Array = []
	var tie := Color("#4a3a2c")
	var long := LENGTH * 0.5
	for take in 2:
		var b := _b(50 + take)
		b.skin = PaperKit.CARD
		for y: float in [-0.28, 0.3]:
			_pole(b, Vector3(0.05, y, -long * 0.5), Vector3(0.05, y, long * 0.5), 0.034, 0.034, [CANE[1], CANE[0]], 6)
		if cross:
			for k in 5:
				var z := -long * 0.5 + (k + 0.5) * long / 5.0
				_pole(b, Vector3(0.0, -0.52, z - 0.2), Vector3(0.0, 0.5, z + 0.2), 0.03, 0.026, [CANE[k % 4], CANE[(k + 1) % 4]], 5)
				_pole(b, Vector3(-0.055, -0.52, z + 0.2), Vector3(-0.055, 0.5, z - 0.2), 0.03, 0.026, [CANE[(k + 2) % 4], CANE[k % 4]], 5)
				b.box(Vector3(-0.03, 0.0, z), Vector3(0.11, 0.05, 0.08), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3.ZERO), tie)
		else:
			for k in 9:
				var z := -long * 0.5 + (k + 0.5) * long / 9.0
				var tall := 0.52 + 0.09 * sin(k * 2.7 + take)
				_pole(b, Vector3(0, -0.55, z), Vector3(0, tall, z), 0.05, 0.045, [CANE[(k + take) % 4], CANE[(k + take + 1) % 4]], 6, Color("#f0e4b0"))
				b.box(Vector3(0, -0.02 + 0.1 * (k % 2), z), Vector3(0.108, 0.016, 0.108), Transform3D(), Color("#8f8a44"))      # a joint in the cane
			for y: float in [-0.28, 0.3]:
				for k in 3:
					b.box(Vector3(0.02, y, -0.5 + k * 0.5), Vector3(0.15, 0.09, 0.05), Transform3D(), tie)
		meshes.append(b.mesh())
	var p := _b()
	p.skin = PaperKit.CARD
	_pole(p, Vector3(0, -0.25, 0), Vector3(0, 1.26, 0), 0.075, 0.07, [CANE[3], CANE[1], CANE[0]], 7, Color("#f0e4b0"))
	for y: float in [0.3, 0.72, 1.1]:
		p.box(Vector3(0, y, 0), Vector3(0.16, 0.022, 0.16), Transform3D(), Color("#8f8a44"))
	meshes.append(p.mesh())
	return {"meshes": meshes, "parts": [[2, Transform3D(Basis(), Vector3(0.12, 0, -long)), Color.WHITE, 0.08], [0, Transform3D(Basis(), Vector3(0, 0.56, -0.75)), Color.WHITE, 0.07], [1, Transform3D(Basis(), Vector3(0, 0.56, 0.75)), Color.WHITE, 0.07]]}


## Pallets stood on edge and wired together.
static func _pallets() -> Dictionary:
	var b := _b()
	var c := _b(6)
	for k in 6:      # slats
		var col: Color = WOOD[(k * 3) % 4]
		var into := c if k > 2 else b      # it breaks across the middle
		into.box(Vector3(-0.07, -0.5 + k * 0.2, 0), Vector3(0.025, 0.13, 1.36), Transform3D(Basis(Vector3.RIGHT, 0.012 * sin(k * 3.1)), Vector3.ZERO), col.lerp(GREY[k % 4], 0.35))
		if k % 2 == 0:
			into.box(Vector3(0.07, -0.5 + k * 0.2, 0), Vector3(0.025, 0.13, 1.36), Transform3D(), col.darkened(0.2))
	for z: float in [-0.62, 0.0, 0.62]:
		b.box(Vector3(0, -0.3, z), Vector3(0.115, 0.58, 0.09), Transform3D(), Color("#a07c50"))
		c.box(Vector3(0, 0.3, z), Vector3(0.115, 0.58, 0.09), Transform3D(), Color("#a8845a"))
	var parts: Array = []
	for k in 2:
		var at := Vector3(0.03 * (k * 2 - 1), 0.62, -0.75 + 1.5 * k)
		var turn := Basis(Vector3.UP, 0.05 * (1 - 2 * k)) * Basis(Vector3.BACK, 0.06)
		for half in 2:
			parts.append([half, Transform3D(turn, at), [Color.WHITE, Color("#ece2d2")][k], 0.09])
	return {"meshes": [b.mesh(), c.mesh()], "parts": parts}


## Works fencing: planks striped red and white on folding trestles.
static func _hoarding() -> Dictionary:
	var b := _b()
	var red := Color("#d03a2e")
	var white := Color("#f4eee2")
	for k in 5:
		b.box(Vector3(0, 0, -0.6 + k * 0.3), Vector3(0.05, 0.27, 0.3), Transform3D(), red if k % 2 == 0 else white, (red if k % 2 == 0 else white).lightened(0.12))
	var t := _b(3)
	for side: float in [-1.0, 1.0]:
		t.box(Vector3(0, 0.52, 0), Vector3(0.06, 1.18, 0.09), Transform3D(Basis(Vector3.BACK, side * 0.24), Vector3(side * 0.13, 0, 0)), Color("#d9a441"), Color("#f0c468"))
	t.box(Vector3(0, 0.34, 0), Vector3(0.4, 0.06, 0.06), Transform3D(), Color("#b98630"))
	t.skin = PaperKit.CARD
	t.box(Vector3(0, 1.16, 0), Vector3(0.12, 0.13, 0.12), Transform3D(), Color("#f2a02a"), Color("#ffc65a"))      # its lamp
	var parts: Array = [[1, Transform3D(Basis(), Vector3(0, 0, -LENGTH * 0.5)), Color.WHITE, 0.08]]
	for row in 2:
		for k in 2:
			parts.append([0, Transform3D(Basis(Vector3.UP, PI * k), Vector3(-0.19 + 0.05 * row, 0.46 + 0.42 * row, -0.75 + 1.5 * k)), Color.WHITE, 0.05])
	return {"meshes": [b.mesh(), t.mesh()], "parts": parts}


## On the desk: pencils between cotton reels.
static func _pencils() -> Dictionary:
	var b := _b()
	b.skin = PaperKit.CARD
	_pole(b, Vector3(0, 0, 0.02), Vector3(0, 0, 1.18), 0.085, 0.085, [Color.WHITE, Color("#dcd8d0")], 6)
	_pole(b, Vector3(0, 0, 1.18), Vector3(0, 0, 1.42), 0.085, 0.03, [Color("#ecd2a0")], 6)
	_pole(b, Vector3(0, 0, 1.42), Vector3(0, 0, 1.52), 0.03, 0.004, [Color("#3a3a40")], 6)
	var r := _b(4)
	r.skin = PaperKit.CARD
	for ring: Array in [[0.0, 0.1, 0.26, Color("#e2c48e")], [0.1, 0.92, 0.17, Color("#c8455a")], [0.92, 1.02, 0.26, Color("#e2c48e")]]:
		_pole(r, Vector3(0, ring[0], 0), Vector3(0, ring[1], 0), ring[2], ring[2], [ring[3], (ring[3] as Color).darkened(0.1)], 9, ring[3])
	var parts: Array = [[1, Transform3D(Basis(), Vector3(0.2, 0, -LENGTH * 0.5)), Color.WHITE, 0.2]]
	for k in 2:
		parts += _halves(0, [0.42, 0.86][k], -0.02, [Color("#f0b832"), Color("#4a9ad0"), Color("#d8503c")], k, 0.09)
	return {"meshes": [b.mesh(), r.mesh()], "parts": parts}


# --- gates -----------------------------------------------------------------------------------------

## A farm gate: five bars with a brace, or a ranch gate with a cross. It snaps in two.
static func _bars(cols: Array, post: Color, cross: bool) -> Dictionary:
	var meshes: Array = []
	for take in 2:
		var b := _b(60 + take)
		var way := 1.0 if take == 0 else -1.0
		var turn := Transform3D(Basis(Vector3.UP, 0.0 if take == 0 else PI), Vector3.ZERO)
		var half := _b(61)
		for k in 5 if not cross else 3:
			var y: float = -0.46 + k * 0.23 if not cross else -0.44 + k * 0.46
			_board(half, 1.36, 0.13 if not cross else 0.16, 0.05, y, cols[(k + take) % 4])
		half.box(Vector3(0, 0.02, 1.32), Vector3(0.09, 1.22, 0.11), Transform3D(), cols[1], (cols[1] as Color).lightened(0.15))
		var rise := 0.62 if not cross else 0.9
		for dir: float in ([1.0] if not cross else [1.0, -1.0]):
			half.box(Vector3(0.04, 0.0, 0.7), Vector3(0.04, 0.11, 1.3), Transform3D(Basis(Vector3.RIGHT, -dir * way * (0.42 if not cross else rise * 0.62)), Vector3(0, 0.0, 0.7) - Basis(Vector3.RIGHT, -dir * way * (0.42 if not cross else rise * 0.62)) * Vector3(0, 0, 0.7)), cols[2])
		if take == 0:
			half.skin = PaperKit.CARD
			half.box(Vector3(-0.05, 0.12, 1.3), Vector3(0.05, 0.08, 0.2), Transform3D(), Color("#4a4d52"))      # the latch
		b.add_mesh(half.mesh(), turn)
		meshes.append(b.mesh())
	meshes.append(_post(post, 1.5, 0.27, true))
	return {"meshes": meshes, "gate": true, "parts": [[2, Transform3D(Basis(), Vector3(0, 0, -LENGTH * 0.5)), Color.WHITE, 0.14], [2, Transform3D(Basis(), Vector3(0, 0, LENGTH * 0.5)), Color.WHITE, 0.14],
		[0, Transform3D(Basis(), Vector3(0, 0.66, 0)), Color.WHITE, 0.06], [1, Transform3D(Basis(), Vector3(0, 0.66, 0)), Color.WHITE, 0.06]]}


## A pair of garden gates, higher toward the middle, between posts with balls on.
static func _leaves(cols: Array, post: Color) -> Dictionary:
	var b := _b(70)
	for k in 6:
		var z := 0.12 + k * 0.23
		var tall := 1.24 - 0.30 * pow(k / 5.0, 1.6)
		b.box(Vector3(0, tall * 0.5 - 0.55, z), Vector3(0.05, tall, 0.17), Transform3D(), cols[k % cols.size()], (cols[k % cols.size()] as Color).lightened(0.15))
	for y: float in [-0.32, 0.18]:
		b.box(Vector3(0, y, 0.7), Vector3(0.12, 0.11, 1.32), Transform3D(), (cols[0] as Color).darkened(0.1))
	b.box(Vector3(0, -0.07, 0.7), Vector3(0.10, 0.1, 1.24), Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0, 0.7) - Basis(Vector3.RIGHT, 0.36) * Vector3(0, 0, 0.7)), (cols[0] as Color).darkened(0.05))
	b.skin = PaperKit.CARD
	b.box(Vector3(-0.05, 0.12, 0.13), Vector3(0.06, 0.06, 0.12), Transform3D(), Color("#3a3c40"))
	var p := _b(71)
	p.box(Vector3(0, 0.62, 0), Vector3(0.24, 1.54, 0.24), Transform3D(), post, post.lightened(0.15))
	p.box(Vector3(0, 1.42, 0), Vector3(0.34, 0.08, 0.34), Transform3D(), post.darkened(0.08), post.lightened(0.1))
	p.skin = PaperKit.CARD
	for q: Array in [[1.46, 1.56, 0.06, 0.13], [1.56, 1.68, 0.13, 0.11], [1.68, 1.74, 0.11, 0.02]]:
		_pole(p, Vector3(0, q[0], 0), Vector3(0, q[1], 0), q[2], q[3], [post, post.darkened(0.08)], 8, post)
	return {"meshes": [b.mesh(), p.mesh()], "gate": true, "parts": [[1, Transform3D(Basis(), Vector3(0, 0, -LENGTH * 0.5)), Color.WHITE, 0.13], [1, Transform3D(Basis(), Vector3(0, 0, LENGTH * 0.5)), Color.WHITE, 0.13],
		[0, Transform3D(Basis(), Vector3(0, 0.62, 0)), Color.WHITE, 0.06], [0, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.62, 0)), Color.WHITE, 0.06]]}


## A barrier pole on a stand with a counterweight, and a round sign hanging from it.
static func _boom() -> Dictionary:
	var b := _b(80)
	b.skin = PaperKit.CARD
	for k in 5:
		_pole(b, Vector3(0, 0, 0.02 + k * 0.3), Vector3(0, 0, 0.02 + (k + 1) * 0.3), 0.075 - 0.004 * k, 0.071 - 0.004 * k, [Color("#d03a2e"), Color("#b83026")] if k % 2 == 0 else [Color("#f6f0e4"), Color("#dcd6ca")], 7)
	var s := _b(81)
	s.box(Vector3(0, 0.48, 0), Vector3(0.34, 1.2, 0.34), Transform3D(), Color("#e0a93c"), Color("#f4c768"))
	for y: float in [0.2, 0.6]:
		s.box(Vector3(0, y, 0), Vector3(0.36, 0.13, 0.36), Transform3D(), Color("#2f3034"))
	s.box(Vector3(0, 1.0, -0.32), Vector3(0.3, 0.32, 0.34), Transform3D(), Color("#4a4d52"), Color("#6a6e74"))
	var d := _b(82)
	d.skin = PaperKit.CARD
	for x: float in [-1.0, 1.0]:
		_pole(d, Vector3(0.0, 0, 0), Vector3(x * 0.03, 0, 0), 0.3, 0.3, [Color("#d03a2e")], 14, Color("#d03a2e"))
		d.box(Vector3(x * 0.036, 0, 0), Vector3(0.012, 0.12, 0.42), Transform3D(), Color("#f6f0e4"))
	return {"meshes": [b.mesh(), s.mesh(), d.mesh()], "gate": true, "parts": [[1, Transform3D(Basis(), Vector3(0, 0, -LENGTH * 0.5)), Color.WHITE, 0.2],
		[0, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.98, 0.0)), Color.WHITE, 0.08], [0, Transform3D(Basis(), Vector3(0, 0.98, 0.0)), Color.WHITE, 0.08], [2, Transform3D(Basis(), Vector3(-0.1, 0.72, 0.1)), Color.WHITE, 0.05]]}


## Panels for one stretch of fence that follows `line` (points on the ground, half a metre apart): [style, Transform3D] each.
static func along(level: String, which: int, line: PackedVector3Array, inward: Vector3) -> Array:
	var out: Array = []
	var kinds: Array = of(level)
	var long := 0.0
	for k in line.size() - 1:
		long += line[k].distance_to(line[k + 1])
	var many := maxi(roundi(long / LENGTH), 1)
	if long < 1.2:
		return out
	var id: String = kinds[0][which % kinds[0].size()]
	var gate: String = kinds[1][which % kinds[1].size()]
	var step := (line.size() - 1) / float(many)
	for k in many:
		var a := line[roundi(k * step)]
		var e := line[roundi((k + 1) * step)]
		var way := e - a
		var flat := Vector3(way.x, 0, way.z).normalized()
		var side := flat.cross(Vector3.UP)      # posts stay upright on a slope, so the panel is sheared, not turned
		if side.dot(inward) > 0.0:      # the road side of a panel is -x
			side = -side
			a = line[roundi((k + 1) * step)]
			e = line[roundi(k * step)]
			way = e - a
		out.append(["gate:" + gate if many >= 4 and k % 14 == mini(many / 2, 7) else id, Transform3D(Basis(side, Vector3.UP, way / LENGTH), (a + e) * 0.5)])
	return out


## For a look at them: a panel in one piece.
static func whole(id: String) -> Mesh:
	var b := PaperKit.Builder.new(1)
	var st := style(id)
	for p: Array in st.parts:
		var m: ArrayMesh = st.meshes[p[0]]
		b.add_mesh(m, p[1])
	return b.mesh()
