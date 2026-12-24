class_name WesternTrain
## An American train of the 1880s for the desert levels: engine, tender, passenger coaches, logs, a goods van and a caboose.
## z is forward, the top of the rail about y = 0.1. Railway puts it on its wheels and drives it.

const I := Transform3D.IDENTITY
const AHEAD := Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0))      # lathes along z
const DARK := Color("#26262c")
const IRON := Color("#4a4a52")
const STEEL := Color("#c9ced2")
const BRASS := Color("#e2b04a")
const GOLD := Color("#f0cf7a")
const CREAM := Color("#f0e4cb")
const RED := Color("#a8322b")
const GREEN := Color("#28564a")
const WOOD := Color("#a87a4c")
const GLASS := Color("#5a6f80")
const LAMP := Color("#ffe2a0")
const NONE := Color(-1, 0, 0)


## A roof bent over the car from side to side, with its boards and a trim along the eaves.
static func _roof(b: PaperKit.Builder, z0: float, z1: float, wide: float, y: float, rise: float, thick: float, col: Color, trim: Color) -> void:
	var line := PackedVector2Array()
	var n := 8
	for k in n + 1:
		var t := -1.0 + 2.0 * k / n
		line.append(Vector2(t * wide * 0.5, y + rise * (1.0 - t * t) + thick))
	var mid := (z0 + z1) * 0.5
	for k in n:
		var p := line[k]
		var q := line[k + 1]
		var up := Vector3(p.y - q.y, q.x - p.x, 0).normalized()
		var tone := PaperKit.lin(col.darkened(0.05 * (k % 2)))
		b.quad(Vector3(p.x, p.y, z0), Vector3(q.x, q.y, z0), Vector3(q.x, q.y, z1), Vector3(p.x, p.y, z1), up, tone)
		for e: Array in [[z0, -1.0], [z1, 1.0]]:
			b.quad(Vector3(p.x, y - 0.02, e[0]), Vector3(q.x, y - 0.02, e[0]), Vector3(q.x, q.y, e[0]), Vector3(p.x, p.y, e[0]), Vector3(0, 0, e[1]), PaperKit.lin(trim))
	var z := z0 + 0.9
	while z < z1 - 0.5:      # the seams of the sheets
		for k in n:
			var m := (line[k] + line[k + 1]) * 0.5
			var way := line[k + 1] - line[k]
			b.box(Vector3.ZERO, Vector3(way.length(), 0.035, 0.05), Transform3D(Basis(Vector3.BACK, way.angle()), Vector3(m.x, m.y + 0.01, z)), col.lightened(0.14))
		z += 1.15
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * wide * 0.5, y + thick * 0.5, mid), Vector3(0.07, thick + 0.06, z1 - z0), I, trim)


## A thin line round a panel on the side of a car.
static func _lined(b: PaperKit.Builder, x: float, y: float, z: float, high: float, long: float, col: Color) -> void:
	for e: float in [-0.5, 0.5]:
		b.box(Vector3(x, y + e * high, z), Vector3(0.03, 0.035, long), I, col)
		b.box(Vector3(x, y, z + e * long), Vector3(0.03, high, 0.035), I, col)


## A pair of wheels with real spokes between hub and tyre. `pin`: how far out the crank pins are, 0 for none.
static func wheels(r: float, spokes: int, col: Color, pin := 0.0) -> Mesh:
	var b := PaperKit.Builder.new(41)
	Folds.bar(b, Vector3(-0.66, 0, 0), Vector3(0.66, 0, 0), 0.075, 0.075, [IRON], 6, false)
	for s: float in [-1.0, 1.0]:
		var hub := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.74, 0, 0))
		var inner := r * 0.80
		Folds.lathe(b, hub, [[inner, -0.07], [r * 0.90, -0.07], [r, -0.07], [r, 0.07], [r * 0.90, 0.07], [inner, 0.07]], [col, STEEL, IRON, STEEL, col], 20, 0.03)
		Folds.lathe(b, hub, [[0.0, -0.10], [r * 0.22, -0.10], [r * 0.22, 0.10], [0.0, 0.10]], [BRASS, col, BRASS], 10, 0.05)
		for k in spokes:
			b.box(Vector3(0, r * 0.5, 0), Vector3(0.07, r * 0.66, r * 0.085), Transform3D(Basis(Vector3.RIGHT, TAU * (k + 0.5) / spokes), Vector3(s * 0.74, 0, 0)), col.lightened(0.12))
		if pin > 0.0:
			var way := Vector3.UP if s > 0.0 else Vector3.BACK      # a quarter turn apart, so that it never sticks
			b.box(-way * r * 0.62, Vector3(0.09, r * (0.34 if s > 0.0 else 0.7), r * (0.7 if s > 0.0 else 0.34)), Transform3D(Basis(), Vector3(s * 0.75, 0, 0)), col.darkened(0.12))
			Folds.bar(b, way * pin + Vector3(s * 0.76, 0, 0), way * pin + Vector3(s * 1.0, 0, 0), 0.085, 0.085, [STEEL], 7)
	return b.mesh()


## The rod that joins the driving wheels: its middle at the origin.
static func side_rod(s: float) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(42)
	b.box(Vector3(s * 0.9, 0, 0), Vector3(0.07, 0.13, 1.8), I, STEEL)
	b.box(Vector3(s * 0.945, 0, 0), Vector3(0.02, 0.05, 1.45), I, RED)
	for z: float in [-0.9, 0.9]:
		Folds.bar(b, Vector3(s * 0.85, 0, z), Vector3(s * 0.96, 0, z), 0.15, 0.15, [BRASS, GOLD], 8)
	return b


## The long rod from the crosshead: pinned to the wheel at the origin, reaching forward along z.
static func main_rod(s: float, long: float) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(46)
	b.box(Vector3(s * 1.03, 0, long * 0.5), Vector3(0.07, 0.12, long), I, STEEL)
	Folds.bar(b, Vector3(s * 0.98, 0, 0), Vector3(s * 1.09, 0, 0), 0.16, 0.16, [BRASS, GOLD], 8)
	b.box(Vector3(s * 1.03, 0, long), Vector3(0.18, 0.26, 0.3), I, BRASS)
	return b


static func engine() -> PaperKit.Builder:
	var b := PaperKit.Builder.new(43)
	b.wear = 0.35
	var y := 2.05
	# Frame, with the springs over the wheels.
	for s: float in [-0.5, 0.5]:
		b.box(Vector3(s, 1.08, 0.2), Vector3(0.14, 0.34, 7.0), I, RED.darkened(0.2))
	for z: float in [-3.1, -1.1, 1.0, 2.5, 3.6]:
		b.box(Vector3(0, 1.0, z), Vector3(1.1, 0.2, 0.18), I, DARK)
	b.box(Vector3(0, 1.0, 2.55), Vector3(1.2, 0.5, 1.0), I, IRON)      # the saddle under the smokebox
	# Boiler: jacket, brass bands, smokebox with its rivets and door.
	b.wear = 0.2
	Folds.lathe(b, Transform3D(AHEAD, Vector3(0, y, 0)), [[1.02, -1.3], [1.02, -0.5], [0.90, 0.1], [0.86, 2.2], [0.86, 2.3]], [GREEN, GREEN.lightened(0.03), GREEN, BRASS], 18, 0.04)
	Folds.lathe(b, Transform3D(AHEAD, Vector3(0, y, 0)), [[0.90, 2.3], [0.90, 3.5], [0.94, 3.5], [0.94, 3.62], [0.74, 3.68], [0.70, 3.76], [0.0, 3.82]], [DARK, IRON, IRON, DARK, IRON, DARK.lightened(0.06)], 18, 0.04)
	b.wear = 0.0
	for z: float in [-0.45, 0.35, 1.05, 1.72]:
		var r := 1.0 if z < 0.0 else 0.91
		Folds.lathe(b, Transform3D(AHEAD, Vector3(0, y, z)), [[r, -0.045], [r + 0.03, -0.045], [r + 0.03, 0.045], [r, 0.045]], [BRASS, GOLD, BRASS], 18, 0.06)
	for z: float in [2.38, 3.42]:
		for k in 16:
			var a := TAU * k / 16.0
			b.box(Vector3(cos(a) * 0.91, y + sin(a) * 0.91, z), Vector3(0.055, 0.055, 0.055), I, IRON.lightened(0.2))
	for k in 12:
		var a := TAU * k / 12.0
		b.box(Vector3(cos(a) * 0.81, y + sin(a) * 0.81, 3.69), Vector3(0.07, 0.07, 0.05), I, STEEL.darkened(0.2))
	b.card(PaperKit.circle(0.33, 0, 0, 16), Transform3D(Basis(), Vector3(0, y, 3.86)), RED, {"thick": 0.05, "edge": 0.03, "lip": 0.02})
	Folds.lathe(b, Transform3D(AHEAD, Vector3(0, y, 3.86)), [[0.33, 0.0], [0.33, 0.05], [0.39, 0.05], [0.39, 0.0]], [BRASS, GOLD, BRASS], 16, 0.05)
	Folds.letters(b, Transform3D(Basis(), Vector3(0, y, 3.90)), "7", 0.4, GOLD, 0.03)
	for q: float in [-0.24, 0.24]:      # hinge straps
		b.box(Vector3(-0.52, y + q, 3.83), Vector3(0.4, 0.06, 0.04), I, STEEL.darkened(0.15))
	# The great balloon stack.
	Folds.lathe(b, Folds.at(0, 2.88, 2.95), [[0.46, 0.0], [0.34, 0.12], [0.27, 0.2], [0.27, 0.62], [0.33, 0.66], [0.78, 1.22], [0.80, 1.32], [0.52, 1.66], [0.55, 1.68], [0.55, 1.78], [0.42, 1.78], [0.40, 1.5], [0.0, 1.48]],
		[BRASS, DARK, DARK, BRASS, DARK.lightened(0.05), BRASS, DARK, BRASS, BRASS, IRON, DARK, Color("#120f0f")], 16, 0.06)
	# Lamp on its bracket, a number on each side.
	b.box(Vector3(0, 2.98, 3.78), Vector3(0.66, 0.07, 0.72), I, BRASS)
	for s: float in [-0.26, 0.26]:
		Folds.strut(b, Vector3(s, 2.96, 4.05), Vector3(s, 2.45, 3.68), 0.05, BRASS)
	b.box(Vector3(0, 3.36, 3.80), Vector3(0.6, 0.7, 0.58), I, RED)
	b.box(Vector3(0, 3.74, 3.80), Vector3(0.7, 0.07, 0.68), I, BRASS)
	Folds.lathe(b, Folds.at(0, 3.77, 3.80), [[0.17, 0.0], [0.17, 0.12], [0.24, 0.14], [0.0, 0.26]], [IRON, BRASS, BRASS], 8, 0.05)
	Folds.lathe(b, Transform3D(AHEAD, Vector3(0, 3.36, 4.09)), [[0.29, 0.0], [0.29, 0.07], [0.23, 0.07], [0.22, 0.02]], [BRASS, GOLD, STEEL], 14, 0.04)
	b.card(PaperKit.circle(0.22, 0, 0, 14), Transform3D(Basis(), Vector3(0, 3.36, 4.11)), Color("#fff0c0"), {"thick": 0.02, "edge": 0.0, "lip": 0.0, "glow": true})
	for s: float in [-1.0, 1.0]:
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 0.31, 3.36, 3.80)), "7", 0.36, GOLD, 0.02)
	# Sand box, bell, steam dome, whistle.
	for d: Array in [[1.72, 0.32, GREEN], [-0.15, 0.40, BRASS]]:
		var r: float = d[1]
		Folds.lathe(b, Folds.at(0, 2.88, d[0]), [[r * 1.35, 0.0], [r * 1.3, 0.1], [r, 0.16], [r, 0.52], [r * 1.16, 0.56], [r * 1.16, 0.64], [r * 0.8, 0.82], [r * 0.25, 0.92], [0.0, 1.0]], [BRASS, BRASS, d[2], BRASS, GOLD, d[2], d[2], GOLD], 14, 0.05)
	for s: float in [-0.27, 0.27]:
		b.box(Vector3(s, 3.22, 0.82), Vector3(0.06, 0.7, 0.12), I, IRON)
	b.box(Vector3(0, 3.57, 0.82), Vector3(0.62, 0.06, 0.1), I, IRON)
	Folds.lathe(b, Folds.at(0, 3.08, 0.82), [[0.25, 0.0], [0.19, 0.14], [0.15, 0.34], [0.05, 0.44], [0.0, 0.46]], [GOLD, BRASS, GOLD, BRASS], 12, 0.05)
	for q: Array in [[-0.17, 0.5], [0.17, 0.36]]:
		Folds.bar(b, Vector3(q[0], 3.0, -0.85), Vector3(q[0], 3.0 + q[1], -0.85), 0.055, 0.055, [BRASS, GOLD], 6)
		Folds.bar(b, Vector3(q[0], 3.03 + q[1], -0.85), Vector3(q[0], 3.23 + q[1], -0.85), 0.085, 0.07, [BRASS, GOLD], 6)
	for s: float in [-1.0, 1.0]:
		# Running board of planks over the wheels, with a brass edge, and splashers with a brass rim.
		b.skin = PaperKit.PLANKS
		b.box(Vector3(s * 1.03, 1.86, 0.65), Vector3(0.42, 0.07, 4.1), I, WOOD.darkened(0.2), WOOD)
		b.skin = PaperKit.CARD
		b.box(Vector3(s * 1.25, 1.85, 0.65), Vector3(0.04, 0.12, 4.1), I, BRASS)
		for z: float in [-0.7, 0.9, 2.4]:
			Folds.strut(b, Vector3(s * 1.2, 1.82, z), Vector3(s * 0.6, 1.3, z), 0.05, IRON)
		# Handrail on its posts.
		Folds.bar(b, Vector3(s * 0.98, 2.48, -1.25), Vector3(s * 0.98, 2.48, 3.45), 0.028, 0.028, [GOLD, BRASS], 5, false)
		for z: float in [-0.7, 0.6, 1.9, 3.3]:
			b.box(Vector3(s * 0.93, 2.46, z), Vector3(0.14, 0.06, 0.06), I, BRASS)
		# Cylinder with its polished ends, the steam chest above, the pipe, piston and slide bars.
		Folds.lathe(b, Transform3D(AHEAD, Vector3(s * 1.02, 0.88, 2.55)), [[0.0, -0.55], [0.32, -0.55], [0.35, -0.5], [0.35, -0.42], [0.30, -0.42], [0.30, 0.42], [0.35, 0.42], [0.35, 0.5], [0.30, 0.55], [0.0, 0.58]], [STEEL, BRASS, GOLD, BRASS, GREEN, BRASS, GOLD, BRASS, STEEL], 14, 0.04)
		b.box(Vector3(s * 1.0, 1.32, 2.55), Vector3(0.46, 0.3, 0.86), I, GREEN.darkened(0.12), BRASS)
		Folds.bar(b, Vector3(s * 0.96, 1.45, 2.7), Vector3(s * 0.8, 2.1, 2.9), 0.1, 0.1, [IRON, DARK], 7, false)
		Folds.bar(b, Vector3(s * 1.03, 0.88, 1.0), Vector3(s * 1.03, 0.88, 2.0), 0.045, 0.045, [STEEL], 6, false)
		for q: float in [-0.17, 0.17]:
			b.box(Vector3(s * 1.03, 0.88 + q, 1.5), Vector3(0.1, 0.05, 1.1), I, STEEL.darkened(0.12))
		b.box(Vector3(s * 0.95, 1.0, 0.95), Vector3(0.2, 0.7, 0.07), I, IRON)
		# Steps up to the cab.
		for q in 2:
			b.box(Vector3(s * 1.12, 0.5 + q * 0.42, -3.15), Vector3(0.34, 0.05, 0.4), I, IRON)
		for q: float in [-0.18, 0.18]:
			b.box(Vector3(s * 1.2, 0.85, -3.15 + q), Vector3(0.04, 0.8, 0.04), I, IRON)
		# Flags on the front beam.
		Folds.strut(b, Vector3(s * 1.0, 1.2, 3.75), Vector3(s * 1.08, 2.0, 3.85), 0.035, GOLD)
		b.card(PackedVector2Array([Vector2(0, 0), Vector2(0.44, 0.05), Vector2(0.34, 0.17), Vector2(0.44, 0.3), Vector2(0, 0.3)]), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 1.08, 1.7, 3.85)), CREAM if s > 0.0 else RED, {"thick": 0.02, "edge": 0.0, "lip": 0.0})
	# Front beam and the cow catcher: bars from a top rail down to a pointed foot.
	b.box(Vector3(0, 1.05, 3.75), Vector3(2.3, 0.3, 0.26), I, RED, BRASS)
	for s: float in [-1.0, 1.0]:
		Folds.strut(b, Vector3(s * 1.0, 0.2, 3.95), Vector3(0, 0.2, 5.1), 0.13, RED.darkened(0.15))
	for k in 13:
		var t := -1.0 + k / 6.0
		Folds.strut(b, Vector3(t * 0.78, 0.96, 3.86), Vector3(t * 1.0, 0.2, 5.1 - absf(t) * 1.15), 0.075, RED if k % 2 else GOLD)
	b.box(Vector3(0, 0.72, 4.3), Vector3(0.16, 0.12, 0.9), I, STEEL)
	Folds.bar(b, Vector3(0, 0.64, 4.75), Vector3(0, 0.84, 4.75), 0.13, 0.13, [STEEL, IRON], 8)
	# Cab of varnished boards: arched windows, lining, name, a curved roof.
	var hut := Color("#8a4a2b")
	b.box(Vector3(0, 1.42, -2.35), Vector3(2.3, 0.14, 2.3), I, DARK)
	b.skin = PaperKit.PLANKS
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.13, 1.98, -2.35), Vector3(0.09, 1.0, 2.1), I, hut)
		for z: float in [-1.36, -2.35, -3.34]:
			b.box(Vector3(s * 1.13, 2.95, z), Vector3(0.1, 1.0, 0.2), I, hut)
		b.box(Vector3(s * 1.13, 3.42, -2.35), Vector3(0.1, 0.16, 2.1), I, hut)
		b.box(Vector3(s * 0.68, 2.1, -1.34), Vector3(0.82, 1.3, 0.08), I, hut)
	b.skin = PaperKit.CARD
	for s: float in [-1.0, 1.0]:
		_lined(b, s * 1.19, 1.98, -2.35, 0.72, 1.84, GOLD)
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.18, 1.98, -2.35)), "No. 7", 0.42, GOLD, 0.025)
		b.box(Vector3(s * 1.16, 2.5, -2.35), Vector3(0.18, 0.07, 2.14), I, GOLD)
		for z: float in [-1.86, -2.84]:      # brackets that round the tops of the windows
			for e: float in [-0.32, 0.32]:
				b.box(Vector3(s * 1.13, 3.28, z + e), Vector3(0.09, 0.2, 0.2), I, hut.lightened(0.1))
		b.box(Vector3(s * 0.72, 3.05, -1.32), Vector3(0.62, 0.6, 0.05), I, GLASS)
		b.box(Vector3(s * 0.72, 3.05, -1.29), Vector3(0.05, 0.62, 0.04), I, GOLD)
	b.box(Vector3(0, 2.35, -1.5), Vector3(1.5, 1.5, 0.3), I, DARK)      # the back of the boiler, its fire and gauges
	b.box(Vector3(0, 1.95, -1.67), Vector3(0.5, 0.36, 0.05), I, Color("#ff8a2a"), NONE, true)
	for x: float in [-0.4, 0.0, 0.4]:
		b.card(PaperKit.circle(0.11, 0, 0, 10), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 2.75, -1.67)), CREAM, {"thick": 0.03, "edge": 0.02, "lip": 0.0})
	_roof(b, -3.85, -1.0, 2.75, 3.5, 0.34, 0.1, DARK.lightened(0.05), GOLD)
	b.box(Vector3(0, 4.0, -2.4), Vector3(0.7, 0.12, 0.8), I, RED, RED.lightened(0.1))
	Folds.person(b, Folds.at(0.55, 1.5, -2.5), Color("#38507a"), Color("#38425a"), Color("#e8bf98"), Color("#38507a"), {"hat": "cap", "pose": "hold"})
	Folds.person(b, Folds.at(-0.5, 1.5, -2.9, 0.5), Color("#b5382f"), Color("#3b4252"), Color("#8a5a3b"), Color("#2b2b30"), {"hat": "cap", "pose": "point"})
	return b


static func tender(line: String) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(44)
	b.wear = 0.35
	b.box(Vector3(0, 0.98, 0), Vector3(2.0, 0.24, 3.9), I, RED.darkened(0.2))
	b.box(Vector3(0, 1.68, 0), Vector3(2.16, 1.16, 3.6), I, GREEN)
	b.wear = 0.0
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.12, 2.38, 0), Vector3(0.1, 0.3, 3.74), Transform3D(), GREEN.lightened(0.05), GOLD)
		b.box(Vector3(s * 1.1, 2.24, 0), Vector3(0.06, 0.06, 3.7), I, BRASS)
		_lined(b, s * 1.1, 1.68, 0, 0.86, 3.3, GOLD)
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.09, 1.68, 0)), line, 0.265, GOLD, 0.025)
		_truck(b, s, -1.1)
		_truck(b, s, 1.1)
		for z: float in [-1.7, 1.7]:
			Folds.bar(b, Vector3(s * 1.17, 1.2, z), Vector3(s * 1.17, 2.2, z), 0.025, 0.025, [GOLD], 5, false)
	b.box(Vector3(0, 2.38, -1.85), Vector3(2.2, 0.3, 0.1), I, GREEN.lightened(0.05), GOLD)
	b.box(Vector3(0, 2.26, -1.3), Vector3(2.0, 0.06, 1.0), I, GREEN.darkened(0.2))      # the water tank and its lid
	Folds.lathe(b, Folds.at(0, 2.28, -1.35), [[0.34, 0.0], [0.34, 0.16], [0.38, 0.18], [0.0, 0.26]], [IRON, BRASS, DARK], 12, 0.05)
	for k in 17:      # split logs for the fire
		var row := 0 if k < 7 else 1 if k < 13 else 2
		var col := k if k < 7 else k - 7 if k < 13 else k - 13
		var x := -0.87 + col * 0.29 + row * 0.145
		var at := Transform3D(Basis(Vector3.UP, 0.05 * sin(k * 2.3)) * AHEAD, Vector3(x + (0.145 if row == 2 else 0.0), 2.36 + row * 0.24, 0.55 + 0.08 * sin(k * 1.7)))
		Folds.lathe(b, at, [[0.0, -1.05], [0.145, -1.05], [0.145, 1.05], [0.0, 1.05]], [Color("#e2bc8a"), Color("#8a5a3b").darkened(0.07 * (k % 4)), Color("#e2bc8a")], 6, 0.14)
	return b


## The frame, springs and axle boxes in front of a pair of wheels.
static func _truck(b: PaperKit.Builder, s: float, z: float) -> void:
	b.box(Vector3(s * 0.92, 0.47, z), Vector3(0.12, 0.24, 0.26), I, IRON.lightened(0.1))
	b.box(Vector3(s * 0.99, 0.47, z), Vector3(0.04, 0.12, 0.14), I, BRASS)
	for k in 3:
		b.box(Vector3(s * 0.92, 0.66 + k * 0.055, z), Vector3(0.1, 0.045, 0.72 - k * 0.2), I, STEEL.darkened(0.3 + 0.1 * (k % 2)))


static func _under(b: PaperKit.Builder, half: float, axles: Array) -> void:
	b.box(Vector3(0, 0.98, 0), Vector3(1.9, 0.2, half * 2.0), I, DARK)
	for s: float in [-1.0, 1.0]:
		for z: float in axles:
			_truck(b, s, z)
		for e: float in [-1.0, 1.0]:      # bogie frames and the tie rods under the floor
			var m: float = (absf(axles[0]) + absf(axles[1])) * 0.5 * e
			b.box(Vector3(s * 0.92, 0.82, m), Vector3(0.1, 0.1, 2.0), I, IRON)
			Folds.strut(b, Vector3(s * 0.85, 0.92, e * (half - 2.6)), Vector3(s * 0.85, 0.5, e * 0.9), 0.05, IRON)
		Folds.strut(b, Vector3(s * 0.85, 0.5, -0.9), Vector3(s * 0.85, 0.5, 0.9), 0.05, IRON)
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(0, 0.78, e * (half + 0.08)), Vector3(0.18, 0.18, 0.4), I, STEEL.darkened(0.3))


## An open platform at the end of a coach: posts, a rail, steps down on either side.
static func _porch(b: PaperKit.Builder, z: float, e: float) -> void:
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.12, z), Vector3(2.4, 0.1, 0.9), I, WOOD.darkened(0.15), WOOD)
	b.skin = PaperKit.CARD
	var out := z + e * 0.4
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.1, 2.15, out), Vector3(0.08, 2.1, 0.08), I, GOLD)
		b.box(Vector3(s * 0.72, 1.92, out), Vector3(0.78, 0.06, 0.06), I, GOLD)
		for k in 4:
			b.box(Vector3(s * (0.42 + k * 0.2), 1.54, out), Vector3(0.035, 0.74, 0.035), I, IRON)
		for k in 2:
			b.box(Vector3(s * 1.2, 0.5 + k * 0.3, z), Vector3(0.3, 0.05, 0.6), I, IRON, WOOD)


static func coach(k: int, line: String, axles: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(45 + k)
	b.wear = 0.2
	var paint: Color = [Color("#b8862f"), RED][(k / 2) % 2]
	var deep := paint.darkened(0.28)
	_under(b, 4.6, axles)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.58, 0), Vector3(2.44, 1.02, 7.4), I, paint)
	b.box(Vector3(0, 3.08, 0), Vector3(2.44, 0.34, 7.4), I, paint)
	b.skin = PaperKit.CARD
	b.wear = 0.0
	b.box(Vector3(0, 2.5, 0), Vector3(2.2, 0.9, 7.2), I, Color("#3a2f2c"))      # dark inside the windows
	for e: float in [-1.0, 1.0]:
		_porch(b, e * 4.15, e)
		b.box(Vector3(0, 2.1, e * 3.72), Vector3(0.8, 1.9, 0.05), I, deep)
		b.box(Vector3(0, 2.5, e * 3.75), Vector3(0.5, 0.7, 0.04), I, LAMP, NONE, true)
		for x: float in [-0.44, 0.44]:
			b.box(Vector3(x, 2.1, e * 3.74), Vector3(0.07, 1.9, 0.05), I, GOLD)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 0.83, 2.5, e * 3.66), Vector3(0.78, 0.9, 0.08), I, paint)
	var clothes := [Color("#3f6fa8"), Color("#7a3f8a"), Color("#2f7f6a"), Color("#c4553a"), Color("#e2c79a")]
	for s: float in [-1.0, 1.0]:
		var x := s * 1.23
		b.box(Vector3(x, 2.07, 0), Vector3(0.12, 0.07, 7.44), I, GOLD)
		b.box(Vector3(x, 2.93, 0), Vector3(0.08, 0.05, 7.44), I, GOLD)
		b.box(Vector3(x, 1.12, 0), Vector3(0.08, 0.08, 7.44), I, GOLD)
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.225, 3.08, 0)), line, 0.27, [Color("#4a2418"), GOLD][(k / 2) % 2], 0.02)
		for q in 9:
			var z := -3.6 + q * 0.9
			b.box(Vector3(s * 1.19, 2.5, z), Vector3(0.1, 0.86, 0.2), I, paint)
			if q == 8:
				continue
			var m := z + 0.45
			_lined(b, x + s * 0.005, 1.6, m, 0.66, 0.68, GOLD if q % 2 else GOLD.darkened(0.12))
			var lit := (q * 5 + k) % 3 > 0
			b.box(Vector3(s * 1.115, 2.5, m), Vector3(0.03, 0.8, 0.68), I, LAMP if lit else GLASS, NONE, lit)
			for e: float in [-0.3, 0.3]:      # the round shoulders of the window
				b.box(Vector3.ZERO, Vector3(0.07, 0.13, 0.13), Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(s * 1.17, 2.88, m + e)), paint)
			b.box(Vector3(s * 1.15, 2.8, m), Vector3(0.03, 0.2, 0.66), I, [RED, GREEN][k / 2 % 2])      # blinds
			if (q * 7 + k + int(s)) % 5 < 3:      # who is looking out
				var who: Color = clothes[(q + k) % 5]
				b.box(Vector3(s * 1.15, 2.22, m), Vector3(0.05, 0.26, 0.36), I, who)
				b.box(Vector3(s * 1.15, 2.45, m), Vector3(0.05, 0.2, 0.17), I, Folk.SKINS[(q + k) % 5])
				b.box(Vector3(s * 1.155, 2.56, m), Vector3(0.05, 0.05, 0.34), I, Color("#4a3526") if q % 2 else CREAM)
				b.box(Vector3(s * 1.155, 2.61, m), Vector3(0.05, 0.1, 0.18), I, Color("#4a3526") if q % 2 else CREAM)
	# The roof in two steps, with little windows between them, vents and a stove pipe.
	var top := Color("#8f8478")
	_roof(b, -4.7, 4.7, 2.76, 3.22, 0.2, 0.08, top, GOLD)
	b.box(Vector3(0, 3.62, 0), Vector3(1.3, 0.34, 7.6), I, deep)
	for s: float in [-1.0, 1.0]:
		for q in 10:
			b.box(Vector3(s * 0.66, 3.63, -3.4 + q * 0.755), Vector3(0.03, 0.2, 0.52), I, LAMP if (q + k) % 3 else GLASS, NONE, (q + k) % 3 > 0)
	_roof(b, -4.1, 4.1, 1.56, 3.76, 0.12, 0.06, top.lightened(0.07), GOLD)
	for z: float in [-2.6, 0.0, 2.6]:
		Folds.lathe(b, Folds.at(0, 3.9, z), [[0.14, 0.0], [0.14, 0.16], [0.25, 0.18], [0.0, 0.32]], [IRON, BRASS, IRON], 8, 0.05)
	Folds.bar(b, Vector3(0.45, 3.8, 3.3), Vector3(0.45, 4.35, 3.3), 0.09, 0.09, [DARK, IRON], 7)
	if k == 0:
		Folds.person(b, Folds.at(0.62, 1.17, 4.1, 0.9), Color("#7a3f8a"), Color("#5a2f6a"), Color("#e8bf98"), Color("#e2c79a"), {"pose": "wave"})
	return b


## Tree trunks on a flat wagon, chained down between stakes.
static func logs(axles: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(53)
	_under(b, 3.9, axles)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.17, 0), Vector3(2.4, 0.16, 7.6), I, WOOD.darkened(0.2), WOOD)
	b.skin = PaperKit.CARD
	for q in 9:
		var row := 0 if q < 4 else 1 if q < 7 else 2
		var col := q if q < 4 else q - 4 if q < 7 else q - 7
		var r := 0.29 - 0.02 * (q % 3)
		var at := Transform3D(AHEAD, Vector3(-0.87 + col * 0.58 + row * 0.29, 1.54 + row * 0.5, 0.12 * sin(q * 2.1)))
		b.skin = PaperKit.BARK
		Folds.lathe(b, at, [[r, -3.55], [r * 0.93, 3.55]], [Color("#8a5a3b").darkened(0.07 * (q % 3))], 10, 0.05)
		b.skin = PaperKit.CARD
		for e: float in [-3.55, 3.55]:      # the rings of the cut
			var ends := [[r, e], [r * 0.6, e + signf(e) * 0.01], [r * 0.25, e + signf(e) * 0.02], [0.0, e + signf(e) * 0.03]]
			Folds.lathe(b, at, ends, [Color("#e2bc8a"), Color("#cf9f68"), Color("#e2bc8a")], 10, 0.02)
	for z: float in [-2.7, -0.9, 0.9, 2.7]:
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 1.24, 1.8, z), Vector3(0.12, 1.5, 0.14), I, IRON)
			b.box(Vector3(s * 1.24, 1.16, z), Vector3(0.18, 0.24, 0.24), I, IRON.lightened(0.15))
	for z: float in [-1.8, 1.8]:
		var hang := [Vector3(-1.22, 1.3, z), Vector3(-1.16, 1.7, z), Vector3(-0.72, 2.45, z), Vector3(-0.2, 2.86, z), Vector3(0.45, 2.84, z), Vector3(0.9, 2.3, z), Vector3(1.2, 1.7, z), Vector3(1.22, 1.3, z)]
		for q in hang.size() - 1:
			Folds.strut(b, hang[q], hang[q + 1], 0.06, STEEL.darkened(0.35))
	return b


## A goods van of upright boards: sliding door on its rail, ladders, a walk along the roof and a brake wheel.
static func van(line: String, axles: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(55)
	b.wear = 0.3
	var paint := Color("#7d3b28")
	_under(b, 3.9, axles)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 2.12, 0), Vector3(2.4, 2.1, 7.5), I, paint)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.24, 2.05, 0.15), Vector3(0.08, 1.86, 1.9), I, paint.lightened(0.12))
	b.skin = PaperKit.CARD
	b.wear = 0.0
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.26, 3.03, 0.6), Vector3(0.1, 0.09, 3.2), I, IRON)
		b.box(Vector3(s * 1.24, 1.1, 0.0), Vector3(0.1, 0.09, 7.5), I, IRON)
		for z: float in [-0.75, 1.05]:
			b.box(Vector3(s * 1.29, 2.05, z), Vector3(0.04, 1.86, 0.1), I, IRON)
		b.box(Vector3(0, 0, 0), Vector3(0.04, 2.3, 0.08), Transform3D(Basis(Vector3.RIGHT, 0.79 * s), Vector3(s * 1.29, 2.05, 0.15)), IRON)
		for z: float in [-3.7, 3.7]:
			b.box(Vector3(s * 1.2, 2.12, z), Vector3(0.12, 2.1, 0.14), I, paint.darkened(0.25))
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.21, 2.5, -2.2)), "GOLD", 0.42, CREAM, 0.02)
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.21, 1.95, -2.2)), "1884", 0.3, CREAM, 0.02)
		Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.21, 2.45, 2.08)), line.get_slice(" ", 0), 0.26, CREAM, 0.02)
		for q in 6:
			b.box(Vector3(s * 1.27, 1.3 + q * 0.34, 3.3), Vector3(0.05, 0.04, 0.46), I, STEEL.darkened(0.25))
	_roof(b, -3.95, 3.95, 2.7, 3.15, 0.3, 0.08, Color("#6d655f"), paint.darkened(0.25))
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 3.62, 0), Vector3(0.5, 0.07, 7.8), I, WOOD, WOOD.lightened(0.1))
	b.skin = PaperKit.CARD
	Folds.bar(b, Vector3(0.75, 3.2, -3.98), Vector3(0.75, 4.05, -3.98), 0.03, 0.03, [IRON], 5, false)
	Folds.lathe(b, Folds.at(0.75, 4.03, -3.98), [[0.2, 0.0], [0.27, 0.0], [0.27, 0.05], [0.2, 0.05]], [IRON, STEEL, IRON], 10, 0.05)
	b.box(Vector3(0.75, 4.05, -3.98), Vector3(0.44, 0.03, 0.04), I, IRON)
	return b


## The guard's red caboose at the tail: a lookout on the roof, a stove, red lamps.
static func caboose(line: String, axles: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(57)
	b.wear = 0.2
	var paint := Color("#c23a2b")
	_under(b, 4.6, axles)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 2.15, 0), Vector3(2.4, 2.1, 7.0), I, paint)
	b.box(Vector3(0, 3.85, 0.6), Vector3(1.9, 0.95, 2.1), I, paint)
	b.skin = PaperKit.CARD
	b.wear = 0.0
	for e: float in [-1.0, 1.0]:
		_porch(b, e * 4.05, e)
		b.box(Vector3(0, 2.1, e * 3.52), Vector3(0.8, 1.9, 0.05), I, paint.darkened(0.3))
		b.box(Vector3(0, 2.5, e * 3.55), Vector3(0.5, 0.6, 0.04), I, LAMP, NONE, true)
		for x: float in [-0.5, 0.5]:
			b.box(Vector3(x, 3.9, 0.6 + e * 1.06), Vector3(0.62, 0.46, 0.04), I, GLASS)
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.5, 2.5]:
			b.box(Vector3(s * 1.21, 2.45, z), Vector3(0.05, 0.86, 0.86), I, CREAM)
			b.box(Vector3(s * 1.235, 2.45, z), Vector3(0.04, 0.68, 0.68), I, LAMP, NONE, true)
			b.box(Vector3(s * 1.255, 2.45, z), Vector3(0.03, 0.68, 0.05), I, CREAM)
			b.box(Vector3(s * 1.255, 2.45, z), Vector3(0.03, 0.05, 0.68), I, CREAM)
		b.box(Vector3(s * 0.96, 3.95, 0.6), Vector3(0.04, 0.46, 1.6), I, GLASS)
		b.box(Vector3(s * 1.22, 1.14, 0), Vector3(0.06, 0.08, 7.0), I, CREAM)
		b.box(Vector3(s * 1.22, 3.1, 0), Vector3(0.06, 0.08, 7.0), I, CREAM)
		var words := line.split(" ")
		for q in words.size():
			Folds.letters(b, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 1.21, 2.55 - q * 0.45, 0)), words[q], 0.36, CREAM, 0.02)
		b.box(Vector3(s * 1.12, 2.95, -4.5), Vector3(0.2, 0.26, 0.2), I, IRON)      # tail lamps
		b.box(Vector3(s * 1.12, 2.95, -4.61), Vector3(0.14, 0.16, 0.03), I, Color("#ff4030"), NONE, true)
	_roof(b, -4.65, 4.65, 2.72, 3.18, 0.22, 0.08, Color("#6d655f"), CREAM)
	_roof(b, -0.65, 1.85, 2.2, 4.3, 0.16, 0.07, Color("#7a716a"), CREAM)
	Folds.bar(b, Vector3(0.6, 3.3, -2.2), Vector3(0.6, 4.35, -2.2), 0.1, 0.1, [DARK, IRON], 8)
	Folds.lathe(b, Folds.at(0.6, 4.4, -2.2), [[0.22, 0.0], [0.0, 0.14]], [IRON], 8, 0.05)
	Folds.person(b, Folds.at(-0.5, 1.17, -4.05, PI - 0.4), Color("#38425a"), Color("#2b2f3a"), Color("#c98e62"), Color("#2b2b30"), {"hat": "cap", "pose": "wave"})
	return b
