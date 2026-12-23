class_name ArenaKit
extends RefCounted
## Folded-card vehicles and furniture for the stadium: buses, wrecks, monster trucks, a television lorry, camera
## towers, a podium, burger vans, blow-up arches and the start gantry. Lengths run along z. Each gives {mesh, poster}.

const DARK := Color("#2b2d35")
const STEEL := Color("#5d6873")
const GLASS := Color("#33465a")
const SHINE := Color("#6f93ab")
const CREAM := Color("#efe6d4")
const GOLD := Color("#e8b030")
const LAMP := Color("#ffe9b8")
const PAINT := [Color("#c4433a"), Color("#dc9a30"), Color("#33798a"), Color("#4f8a55"), Color("#80549a"), Color("#cfc4ae")]
const RED_HOT := Color("#ff3b2a")
const I := Transform3D()


static func wheel(b: PaperKit.Builder, at: Vector3, r: float, wide: float, hub := Color("#c9ced2")) -> void:
	var n := 14
	for side: float in [-1.0, 1.0]:
		var x := Vector3(side * wide * 0.5, 0, 0)
		for k in n:
			var p := Vector3(0, cos(TAU * k / n), sin(TAU * k / n))
			var q := Vector3(0, cos(TAU * (k + 1) / n), sin(TAU * (k + 1) / n))
			var out := x.normalized()
			var rim := PaperKit.lin(hub if k % 2 == 0 else hub.darkened(0.14))
			var wall := PaperKit.lin(Color("#26262c"))
			b.tri3(at + x * 0.8, at + x * 0.95 + p * r * 0.55, at + x * 0.95 + q * r * 0.55, out, rim, rim, rim)
			b.quad(at + x + p * r * 0.55, at + x + q * r * 0.55, at + x * 0.94 + q * r, at + x * 0.94 + p * r, out, wall)
			if side > 0.0:
				b.quad(at - x + p * r, at + x + p * r, at + x + q * r, at - x + q * r, (p + q).normalized(), PaperKit.lin(Color("#222228") if k % 2 == 0 else Color("#3a3a42")))


static func _lamps(b: PaperKit.Builder, z: float, x: float, y: float, size: float, col: Color) -> void:
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * x, y, z), Vector3(size * 1.3, size * 1.3, 0.05), I, DARK)
		b.box(Vector3(side * x, y, z + 0.03 * signf(z)), Vector3(size, size, 0.05), I, col, Color(-1, 0, 0), true)


## A pair of a monster truck's wheels, with their treads, on their axle.
static func axle(b: PaperKit.Builder, xf := I) -> void:
	for side: float in [-1.0, 1.0]:
		wheel(b, xf * Vector3(side * 1.5, 0, 0), 1.15, 0.95, GOLD)
		for k in 12:      # chunky treads
			b.box(Vector3(0, 1.17, 0), Vector3(0.98, 0.16, 0.26), xf * Transform3D(Basis(Vector3.RIGHT, TAU * k / 12.0), Vector3(side * 1.5, 0, 0)), Color("#1d1d23"), Color("#3a3a42"))
		for k in 6:       # the nuts
			var a := TAU * k / 6.0
			b.box(Vector3(side * 1.95, cos(a) * 0.36, sin(a) * 0.36), Vector3(0.1, 0.13, 0.13), xf, DARK)


## The dish of the television lorry, leaning back; it turns about its post.
static func dish(b: PaperKit.Builder, xf := I) -> void:
	var tilt := xf * Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0, 0.45, 0))
	for k in 12:
		var p := Vector3(cos(TAU * k / 12.0) * 1.15, sin(TAU * k / 12.0) * 1.15, 0.3)
		var q := Vector3(cos(TAU * (k + 1) / 12.0) * 1.15, sin(TAU * (k + 1) / 12.0) * 1.15, 0.3)
		var tone := PaperKit.lin(CREAM.darkened(0.05 + 0.09 * (k % 2)))
		b.tri3(tilt * Vector3.ZERO, tilt * p, tilt * q, tilt.basis.z, tone, tone, tone)
		b.tri3(tilt * Vector3(0, 0, -0.03), tilt * p, tilt * q, -tilt.basis.z, tone, tone, tone)
	Harbour._strut(b, xf * Vector3(0, -0.1, 0), tilt * Vector3.ZERO, 0.16, STEEL)
	Harbour._strut(b, tilt * Vector3.ZERO, tilt * Vector3(0, 0, 0.9), 0.09, DARK)
	for k in 3:
		var a := TAU * k / 3.0
		Harbour._strut(b, tilt * Vector3(cos(a) * 1.0, sin(a) * 1.0, 0.26), tilt * Vector3(0, 0, 0.9), 0.05, STEEL)
	b.box(Vector3(0, 0, 0.95), Vector3(0.22, 0.22, 0.22), tilt, RED_HOT, Color(-1, 0, 0), true)


## Whoever is filming, with their camera, looking along +z.
static func filming(b: PaperKit.Builder, xf := I) -> void:
	b.box(Vector3(0.1, 0.47, -0.45), Vector3(0.5, 0.95, 0.36), xf, Color("#24508f"))
	b.box(Vector3(0.1, 1.12, -0.42), Vector3(0.3, 0.32, 0.3), xf, Color("#dba47c"))
	b.box(Vector3(0.1, 1.30, -0.38), Vector3(0.36, 0.12, 0.44), xf, RED_HOT)
	for side: float in [-1.0, 1.0]:
		Harbour._strut(b, xf * Vector3(0.1 + side * 0.28, 0.85, -0.4), xf * Vector3(side * 0.18, 1.0, 0.1), 0.13, Color("#1d4178"))
	for k in 3:      # its three legs
		var a := TAU * k / 3.0
		Harbour._strut(b, xf * Vector3(cos(a) * 0.4, -0.02, 0.35 + sin(a) * 0.4), xf * Vector3(0, 0.95, 0.35), 0.07, DARK)
	b.box(Vector3(0, 1.10, 0.35), Vector3(0.34, 0.4, 0.95), xf, DARK)
	b.box(Vector3(0, 1.10, 0.92), Vector3(0.26, 0.26, 0.24), xf, STEEL)
	b.box(Vector3(0, 1.10, 1.05), Vector3(0.18, 0.18, 0.04), xf, SHINE)
	b.box(Vector3(0.2, 1.12, 0.1), Vector3(0.05, 0.24, 0.34), xf, STEEL)
	b.box(Vector3(0, 1.37, 0.2), Vector3(0.12, 0.12, 0.12), xf, RED_HOT, Color(-1, 0, 0), true)


## The burger on the roof of the van.
static func burger(b: PaperKit.Builder, xf := I) -> void:
	Folds.lathe(b, xf, [[0.60, -0.08], [0.84, 0.06], [0.86, 0.22], [0.80, 0.26]], [Color("#c97f34"), Color("#d98e3e"), Color("#e8b070")], 14, 0.04)
	for k in 14:      # lettuce, all frills
		var a := TAU * k / 14.0
		b.box(Vector3(0.86, 0.31 + 0.03 * (k % 2), 0), Vector3(0.24, 0.05, 0.42), xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Color("#6fc052") if k % 2 else Color("#4f9a42"))
	Folds.lathe(b, xf, [[0.80, 0.34], [0.88, 0.40], [0.88, 0.54], [0.78, 0.58]], [Color("#6a3520"), Color("#8a4a2c"), Color("#7a4028")], 14, 0.05)
	for k in 4:       # cheese, its corners hanging
		var x := xf * Transform3D(Basis(Vector3.UP, k * PI * 0.5 + 0.3), Vector3.ZERO)
		var c := PaperKit.lin(Color("#f6c02e"))
		b.tri3(x * Vector3(0, 0.61, 0), x * Vector3(0.94, 0.60, -0.5), x * Vector3(1.06, 0.40, 0), Vector3.UP, c, c, c)
		b.tri3(x * Vector3(0, 0.61, 0), x * Vector3(1.06, 0.40, 0), x * Vector3(0.94, 0.60, 0.5), Vector3.UP, c, c, c)
	Folds.lathe(b, xf, [[0.88, 0.64], [0.90, 0.80], [0.74, 1.06], [0.40, 1.22], [0.0, 1.26]], [Color("#d98e3e"), Color("#e2a04e"), Color("#e8ac5c"), Color("#efb868")], 14, 0.03)
	for k in 13:      # seeds
		var a := k * 2.4
		var r := 0.14 + 0.05 * k
		b.box(Vector3(cos(a) * r, 1.27 - 0.42 * r * r, sin(a) * r), Vector3(0.10, 0.04, 0.05), xf, CREAM)


## `bare`: without the bits that move, which works.gd hangs on hinges of their own.
static func make(kind: String, seed_v: int, bare := false) -> Dictionary:
	var b := PaperKit.Builder.new(seed_v)
	b.wear = {"bus": 0.3, "wreck": 1.0, "monster": 0.35, "lorry": 0.3, "van": 0.35, "camera": 0.4}.get(kind, 0.0)
	var st := Neon.sheet()
	var paint: Color = PAINT[seed_v % 6]
	var advert := seed_v % 7
	var printed := false
	var flank := func(side: float, x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * x, y, z))
	match kind:
		"bus":
			var low := PackedVector2Array([Vector2(4.85, 0.55), Vector2(4.95, 1.25), Vector2(4.75, 2.55), Vector2(4.45, 2.85), Vector2(-4.65, 2.85), Vector2(-4.85, 2.6), Vector2(-4.85, 0.55)])
			b.prism(low, -1.2, 1.2, I, paint)
			b.box(Vector3(0, 2.90, -0.1), Vector3(2.0, 0.1, 8.7), I, CREAM)
			for k in 5:
				b.box(Vector3(0, 2.97, -3.6 + k * 1.8), Vector3(1.86, 0.05, 0.1), I, CREAM.darkened(0.2))      # ribs
			for z: float in [-2.7, 1.9]:
				b.box(Vector3(0, 3.02, z), Vector3(0.9, 0.16, 1.1), I, paint.darkened(0.25), paint.lightened(0.05))
			for side: float in [-1.0, 1.0]:
				for k in 6:      # each window on its own, with a bright top light
					b.box(Vector3(side * 1.21, 2.08, -3.85 + k * 1.42), Vector3(0.05, 0.82, 1.2), I, GLASS)
					b.box(Vector3(side * 1.235, 2.36, -3.85 + k * 1.42), Vector3(0.03, 0.18, 1.1), I, SHINE)
				b.box(Vector3(side * 1.21, 1.56, 0), Vector3(0.05, 0.10, 9.5), I, CREAM)
				b.box(Vector3(side * 1.21, 0.62, 0), Vector3(0.05, 0.16, 9.5), I, paint.darkened(0.35))
				b.box(Vector3(side * 1.21, 1.5, 4.22), Vector3(0.05, 1.7, 0.85), I, GLASS.lightened(0.06))
				b.box(Vector3(side * 1.45, 2.3, 4.75), Vector3(0.24, 0.42, 0.14), I, DARK)
				Neon.poster(st, advert, flank.call(side, 1.225, 1.1, -0.35), 4.4, 0.78, 0.12)
				for z: float in [-3.1, 2.95]:
					b.box(Vector3(side * 1.12, 0.72, z), Vector3(0.2, 1.0, 1.4), I, DARK)
					wheel(b, Vector3(side * 1.1, 0.52, z), 0.52, 0.32)
			b.box(Vector3.ZERO, Vector3(2.1, 1.0, 0.06), Transform3D(Basis(Vector3.RIGHT, -0.153), Vector3(0, 1.96, 4.86)), GLASS)
			b.box(Vector3(0, 2.62, 4.72), Vector3(1.5, 0.28, 0.12), I, DARK)
			b.box(Vector3(0, 2.62, 4.79), Vector3(1.3, 0.16, 0.05), I, GOLD, Color(-1, 0, 0), true)
			b.box(Vector3(0, 0.55, 4.95), Vector3(2.44, 0.3, 0.16), I, CREAM.darkened(0.3))
			b.box(Vector3(0, 0.55, -4.9), Vector3(2.44, 0.3, 0.16), I, CREAM.darkened(0.3))
			_lamps(b, 4.96, 0.85, 0.98, 0.26, LAMP)
			_lamps(b, -4.87, 0.95, 1.1, 0.22, Color("#ff4a30"))
			b.box(Vector3(0, 1.95, -4.87), Vector3(1.7, 0.7, 0.05), I, GLASS)
			printed = true
		"wreck":        # a banger: dented, faded, a number on the roof and doors
			var worn := paint.lerp(Color("#96694c"), 0.25)
			b.prism(PackedVector2Array([Vector2(2.08, 0.45), Vector2(2.1, 0.78), Vector2(1.9, 0.94), Vector2(0.95, 1.04), Vector2(-1.55, 1.02), Vector2(-2.02, 0.92), Vector2(-2.05, 0.42)]), -0.86, 0.86, I, worn)
			b.prism(PackedVector2Array([Vector2(0.92, 1.0), Vector2(0.38, 1.46), Vector2(-0.95, 1.46), Vector2(-1.5, 1.0)]), -0.72, 0.72, I, GLASS)
			b.box(Vector3(0, 1.49, -0.28), Vector3(1.42, 0.08, 1.36), I, worn.lightened(0.10))
			for side: float in [-1.0, 1.0]:
				for e: Array in [[Vector3(0.92, 1.0, 0), Vector3(0.38, 1.46, 0)], [Vector3(-1.5, 1.0, 0), Vector3(-0.95, 1.46, 0)], [Vector3(-0.28, 1.0, 0), Vector3(-0.28, 1.46, 0)]]:
					Harbour._strut(b, Vector3(side * 0.73, e[0].y, e[0].x), Vector3(side * 0.73, e[1].y, e[1].x), 0.09, worn.lightened(0.05))
				b.box(Vector3(side * 0.87, 0.80, -0.25), Vector3(0.03, 0.42, 0.62), I, CREAM)
				b.box(Vector3(side * 0.89, 0.80, -0.32), Vector3(0.03, 0.30, 0.09), I, DARK)
				b.box(Vector3(side * 0.89, 0.80, -0.12), Vector3(0.03, 0.30, 0.09), I, DARK)
				b.box(Vector3(side * 0.86, 0.58, 0.0), Vector3(0.04, 0.08, 3.9), I, worn.darkened(0.35))
				for z: float in [-1.22, 1.27]:
					b.box(Vector3(side * 0.80, 0.50, z), Vector3(0.14, 0.58, 0.82), I, DARK)
					wheel(b, Vector3(side * 0.80, 0.33, z), 0.33, 0.2, Color("#8f8b86") if side > 0.0 else Color("#c9ced2"))
			b.box(Vector3(0, 1.54, -0.28), Vector3(0.86, 0.03, 0.9), I, CREAM)
			b.box(Vector3(-0.15, 1.565, -0.28), Vector3(0.13, 0.02, 0.62), I, DARK)
			b.box(Vector3(0.17, 1.565, -0.28), Vector3(0.13, 0.02, 0.62), I, DARK)
			b.box(Vector3(0.12, 1.07, 1.42), Vector3(1.25, 0.05, 0.85), Transform3D(Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.24, 0)), worn.darkened(0.12), worn.lightened(0.12))     # a bonnet that will not shut
			b.box(Vector3(-0.3, 1.03, 1.45), Vector3(0.7, 0.2, 0.7), I, DARK)
			b.box(Vector3(0.06, 0.50, 2.1), Vector3(1.75, 0.18, 0.14), Transform3D(Basis(Vector3.UP, 0.05), Vector3.ZERO), Color("#a8a39b"))
			_lamps(b, 2.09, 0.62, 0.74, 0.18, LAMP.darkened(0.25))
			_lamps(b, -2.05, 0.66, 0.74, 0.16, Color("#d8402c"))
		"monster":
			for side: float in [-1.0, 1.0]:
				for z: float in [-1.85, 1.85]:
					if not bare and side > 0.0:
						axle(b, Transform3D(Basis(), Vector3(0, 1.15, z)))
					b.box(Vector3(side * 0.75, 1.15, z), Vector3(0.7, 0.24, 0.24), I, STEEL)
					for s: float in [-0.28, 0.28]:        # springs, two to a wheel
						Harbour._strut(b, Vector3(side * 0.95, 1.2, z + s), Vector3(side * 0.62, 2.25, z + s * 1.6), 0.15, Color("#e2493f"))
				Harbour._strut(b, Vector3(side * 0.72, 1.5, -2.5), Vector3(side * 0.72, 1.5, 2.5), 0.2, STEEL)
				b.box(Vector3(side * 1.06, 2.55, 0.0), Vector3(0.12, 0.1, 5.0), I, CREAM)
				for z: float in [-1.75, 1.75]:
					b.box(Vector3(side * 1.12, 2.52, z), Vector3(0.36, 0.14, 1.7), I, paint.darkened(0.2))
			b.box(Vector3(0, 2.05, 0), Vector3(1.8, 0.35, 5.0), I, DARK)
			b.prism(PackedVector2Array([Vector2(2.75, 2.15), Vector2(2.8, 2.75), Vector2(2.6, 2.95), Vector2(1.05, 3.12), Vector2(-0.8, 3.12), Vector2(-0.82, 2.15)]), -1.04, 1.04, I, paint)
			for side: float in [-1.0, 1.0]:                 # the open back
				b.box(Vector3(side * 0.98, 2.68, -1.8), Vector3(0.12, 0.95, 2.0), I, paint)
			b.box(Vector3(0, 2.68, -2.78), Vector3(2.08, 0.95, 0.12), I, paint.darkened(0.1))
			b.box(Vector3(0, 2.3, -1.8), Vector3(1.9, 0.1, 2.0), I, DARK)
			b.prism(PackedVector2Array([Vector2(1.0, 3.08), Vector2(0.45, 3.95), Vector2(-0.65, 3.95), Vector2(-0.8, 3.08)]), -0.88, 0.88, I, GLASS)
			b.box(Vector3(0, 4.0, -0.12), Vector3(1.78, 0.12, 1.25), I, paint.lightened(0.12))
			for side: float in [-1.0, 1.0]:
				Harbour._strut(b, Vector3(side * 0.88, 3.1, 1.02), Vector3(side * 0.88, 3.95, 0.45), 0.1, paint)
				Harbour._strut(b, Vector3(side * 0.88, 3.1, -0.9), Vector3(side * 0.88, 4.45, -0.9), 0.13, CREAM)
				Harbour._strut(b, Vector3(side * 0.88, 4.45, -0.9), Vector3(side * 0.88, 3.0, -2.5), 0.11, CREAM)
				b.box(Vector3(side * 0.45, 3.35, 1.7), Vector3(0.16, 0.5, 0.16), I, Color("#b9bec4"))
			Harbour._strut(b, Vector3(-0.88, 4.45, -0.9), Vector3(0.88, 4.45, -0.9), 0.13, CREAM)
			for k in 4:
				b.box(Vector3(-0.6 + k * 0.4, 4.62, -0.86), Vector3(0.28, 0.28, 0.18), I, DARK)
				b.box(Vector3(-0.6 + k * 0.4, 4.62, -0.75), Vector3(0.2, 0.2, 0.06), I, LAMP, Color(-1, 0, 0), true)
			b.box(Vector3(0, 3.18, 1.75), Vector3(0.75, 0.32, 0.85), I, Color("#b9bec4"), DARK)       # the engine, through the bonnet
			for k in 5:       # flames licking back from the nose
				var x := -0.8 + k * 0.4
				var long := 1.5 - 0.3 * absf(k - 2.0)
				var hot := PaperKit.lin(Color("#ffb52e") if k % 2 == 0 else Color("#ff7a2a"))
				b.tri3(Vector3(x - 0.2, 3.0, 2.58), Vector3(x + 0.2, 3.0, 2.58), Vector3(x, 3.0 + 0.11 * long + 0.03, 2.58 - long), Vector3.UP, hot, hot, hot)
			_lamps(b, 2.82, 0.7, 2.55, 0.28, LAMP)
			b.box(Vector3(0, 2.42, 2.8), Vector3(0.9, 0.3, 0.06), I, DARK)
			for side: float in [-1.0, 1.0]:
				Neon.poster(st, advert, flank.call(side, 1.05, 2.78, -1.8), 1.8, 0.45, 0.15)
			printed = true
		"lorry":        # the television lorry, its dish up and its side to the crowd
			b.box(Vector3(0, 2.4, -1.4), Vector3(2.5, 2.9, 8.2), I, CREAM, Color("#fbf5e6"))
			for e: float in [-5.45, 2.65]:
				b.box(Vector3(0, 2.4, e), Vector3(2.58, 2.98, 0.12), I, STEEL)
			b.box(Vector3(0, 0.85, -1.4), Vector3(2.2, 0.3, 8.0), I, DARK)
			b.prism(PackedVector2Array([Vector2(5.35, 0.6), Vector2(5.4, 1.6), Vector2(5.05, 2.85), Vector2(4.7, 3.1), Vector2(3.1, 3.1), Vector2(3.1, 0.6)]), -1.18, 1.18, I, paint)
			b.box(Vector3.ZERO, Vector3(2.1, 1.0, 0.06), Transform3D(Basis(Vector3.RIGHT, -0.273), Vector3(0, 2.26, 5.23)), GLASS)
			b.box(Vector3(0.55, 0.02, 0.035), Vector3(0.3, 0.86, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.273), Vector3(0, 2.26, 5.23)), SHINE)
			for k in 4:
				b.box(Vector3(0, 1.0 + k * 0.16, 5.42), Vector3(1.2, 0.07, 0.05), I, DARK)
			b.box(Vector3.ZERO, Vector3(2.1, 0.5, 1.3), Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 3.28, 3.72)), paint.lightened(0.1))
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(side * 1.2, 2.3, 4.2), Vector3(0.05, 0.75, 1.0), I, GLASS)
				b.box(Vector3(side * 1.2, 2.55, 4.2), Vector3(0.07, 0.16, 0.9), I, SHINE)
				b.box(Vector3(side * 1.4, 2.4, 5.0), Vector3(0.2, 0.55, 0.16), I, DARK)
				Neon.poster(st, advert, flank.call(side, 1.27, 2.55, -1.4), 7.4, 1.85, 0.2)
				for z: float in [-4.5, -3.35, 1.7, 4.3]:
					wheel(b, Vector3(side * 1.02, 0.5, z), 0.5, 0.36)
				Harbour._strut(b, Vector3(side * 1.1, 0.9, -0.9), Vector3(side * 1.8, 0.05, -0.9), 0.14, GOLD)
			_lamps(b, 5.4, 0.85, 1.0, 0.26, LAMP)
			b.box(Vector3(0, 0.62, 5.42), Vector3(2.4, 0.3, 0.16), I, STEEL)
			b.box(Vector3(0, 4.1, -3.6), Vector3(0.24, 0.7, 0.24), I, STEEL)
			if not bare:
				dish(b, Transform3D(Basis(), Vector3(0, 4.45, -3.6)))
			printed = true
		"camera":       # a scaffold with somebody filming from the top
			for x: float in [-0.9, 0.9]:
				for z: float in [-0.9, 0.9]:
					b.box(Vector3(x, 2.0, z), Vector3(0.12, 4.0, 0.12), I, STEEL)
				for k in 3:
					Harbour._strut(b, Vector3(x, 0.1 + k * 1.25, -0.9 if k % 2 == 0 else 0.9), Vector3(x, 1.3 + k * 1.25, 0.9 if k % 2 == 0 else -0.9), 0.08, GOLD)
					Harbour._strut(b, Vector3(-0.9 if k % 2 == 0 else 0.9, 0.1 + k * 1.25, x), Vector3(0.9 if k % 2 == 0 else -0.9, 1.3 + k * 1.25, x), 0.08, GOLD)
			b.box(Vector3(0, 4.0, 0), Vector3(2.2, 0.16, 2.2), I, Color("#a9764a"))
			for e: Array in [[Vector3(0, 4.9, -1.0), Vector3(2.1, 0.09, 0.09)], [Vector3(-1.0, 4.9, 0), Vector3(0.09, 0.09, 2.1)], [Vector3(1.0, 4.9, 0), Vector3(0.09, 0.09, 2.1)], [Vector3(0, 4.45, 1.04), Vector3(2.2, 0.8, 0.06)]]:
				b.box(e[0], e[1], I, CREAM if e[1].y < 0.5 else PAINT[seed_v % 6])
			if not bare:
				filming(b, Transform3D(Basis(), Vector3(0, 4.08, 0)))
			Neon.poster(st, advert, Transform3D(Basis(), Vector3(0, 4.45, 1.08)), 2.2, 0.7, 0.2)
			printed = true
		"podium":
			for s: Array in [[0.0, 1.5, GOLD], [-2.3, 1.05, Color("#c9ced2")], [2.3, 0.7, Color("#b9784a")]]:
				b.box(Vector3(s[0], s[1] * 0.5, 0), Vector3(2.2, s[1], 2.0), I, CREAM.darkened(0.05), s[2])
				b.box(Vector3(s[0], s[1] - 0.12, 1.02), Vector3(2.2, 0.24, 0.06), I, s[2])
			b.box(Vector3(0, 0.75, 1.03), Vector3(0.2, 0.8, 0.05), I, DARK)
			b.box(Vector3(0, 2.6, -1.4), Vector3(8.6, 4.2, 0.2), I, Color("#5b2f86"), GOLD)
			for side: float in [-4.35, 4.35]:
				b.box(Vector3(side, 2.7, -1.4), Vector3(0.3, 5.0, 0.4), I, STEEL)
				for k in 4:
					b.box(Vector3(side, 1.2 + k * 1.1, -1.16), Vector3(0.34, 0.34, 0.1), I, LAMP, Color(-1, 0, 0), true)
			Neon.poster(st, 8, Transform3D(Basis(), Vector3(0, 3.75, -1.28)), 8.0, 1.7, 0.45)
			for k in 2:
				Neon.poster(st, 7, Transform3D(Basis(), Vector3(-2.0 + k * 4.0, 2.2, -1.28)), 3.8, 0.95, 0.35)
			for x: float in [-3.6, 3.6]:      # the cup, on a stand each side
				b.box(Vector3(x, 0.6, 0.6), Vector3(0.6, 1.2, 0.6), I, DARK)
				Harbour._drum(b, Vector3(x, 1.35, 0.6), 0.34, 0.55, GOLD, GOLD.darkened(0.3), 8)
				b.box(Vector3(x, 1.28, 0.6), Vector3(0.2, 0.2, 0.2), I, GOLD)
			printed = true
		"van":          # burgers
			b.box(Vector3(0, 1.45, -0.4), Vector3(2.2, 2.1, 4.4), I, paint, CREAM)
			b.prism(PackedVector2Array([Vector2(3.1, 0.45), Vector2(3.1, 1.2), Vector2(2.6, 2.1), Vector2(1.7, 2.3), Vector2(1.7, 0.45)]), -1.05, 1.05, I, paint.lightened(0.06))
			b.box(Vector3.ZERO, Vector3(1.8, 0.8, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.507), Vector3(0, 1.67, 2.87)), GLASS)
			b.box(Vector3(0.5, 0.0, 0.03), Vector3(0.26, 0.7, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.507), Vector3(0, 1.67, 2.87)), SHINE)
			b.box(Vector3(1.12, 1.75, -0.5), Vector3(0.05, 0.95, 2.9), I, Color("#ffdf9a"), Color(-1, 0, 0), true)
			b.box(Vector3(1.35, 1.2, -0.5), Vector3(0.5, 0.1, 3.0), I, CREAM)
			Seaside.cloth(b, Vector3(1.1, 2.45, -2.1), Vector3(1.1, 2.45, 1.1), Vector3(2.3, 2.1, 1.1), Vector3(2.3, 2.1, -2.1), 8, Color("#c4433a"))
			b.box(Vector3(1.16, 1.65, -0.9), Vector3(0.2, 0.75, 0.4), I, CREAM)
			b.box(Vector3(1.16, 2.1, -0.9), Vector3(0.24, 0.24, 0.24), I, Color("#dba47c"))
			if not bare:
				burger(b, Transform3D(Basis(), Vector3(0, 2.62, -0.9)))
			for side: float in [-1.0, 1.0]:
				for z: float in [-1.8, 2.2]:
					wheel(b, Vector3(side * 0.95, 0.42, z), 0.42, 0.26)
			_lamps(b, 3.12, 0.75, 0.85, 0.24, LAMP)
			Neon.poster(st, 15, flank.call(1.0, 1.13, 0.78, -0.5), 2.9, 0.62, 0.2)
			Neon.poster(st, 15, flank.call(-1.0, 1.13, 1.5, -0.4), 4.0, 1.0, 0.2)
			for k in 2:       # a table outside
				b.box(Vector3(3.6, 0.75, -1.6 + k * 2.4), Vector3(0.9, 0.08, 0.9), I, CREAM)
				b.box(Vector3(3.6, 0.38, -1.6 + k * 2.4), Vector3(0.12, 0.75, 0.12), I, DARK)
			printed = true
		"arch":         # a blow-up arch over the road, its feet either side of it
			var n := 14
			for k in n:
				var a := PI * k / n
				var c := PI * (k + 1) / n
				var p := Vector3(-cos(a) * 9.2, 0.4 + pow(sin(a), 0.55) * 7.4, 0)
				var q := Vector3(-cos(c) * 9.2, 0.4 + pow(sin(c), 0.55) * 7.4, 0)
				var way := (q - p).normalized()
				var out := Vector3(-way.y, way.x, 0)
				var col: Color = GOLD if k % 2 == 0 else Color("#c4302b")
				for j in 6:
					var u := TAU * j / 6.0
					var v := TAU * (j + 1) / 6.0
					var o0 := out * cos(u) * 0.75 + Vector3(0, 0, sin(u) * 0.95)
					var o1 := out * cos(v) * 0.75 + Vector3(0, 0, sin(v) * 0.95)
					b.quad(p + o0, p + o1, q + o1, q + o0, (o0 + o1).normalized(), PaperKit.lin(col.darkened(0.07 * (j % 2))))
			Neon.poster(st, 7, Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 7.9, 1.0)), 7.2, 1.7, 0.4)
			printed = true
		"gantry":
			for side: float in [-1.0, 1.0]:
				for z: float in [-0.6, 0.6]:
					for x: float in [-0.35, 0.35]:
						b.box(Vector3(side * 8.7 + x, 3.7, z), Vector3(0.16, 7.4, 0.16), I, STEEL)
				for k in 5:
					Harbour._strut(b, Vector3(side * 8.7 - 0.35, 0.3 + k * 1.4, 0.6), Vector3(side * 8.7 + 0.35, 1.7 + k * 1.4, 0.6), 0.09, GOLD)
				b.box(Vector3(side * 8.7, 0.35, 0), Vector3(1.5, 0.7, 2.0), I, Color("#c4302b"), CREAM)
			for y: float in [7.2, 9.4]:
				for z: float in [-0.6, 0.6]:
					b.box(Vector3(0, y, z), Vector3(18.4, 0.18, 0.18), I, STEEL)
			for k in 12:
				Harbour._strut(b, Vector3(-9.0 + k * 1.5, 7.2 if k % 2 == 0 else 9.4, -0.6), Vector3(-7.5 + k * 1.5, 9.4 if k % 2 == 0 else 7.2, -0.6), 0.09, STEEL.lightened(0.15))
			for r in 2:
				for c in 24:
					b.box(Vector3(-8.63 + c * 0.75, 7.0 + r * 0.36, 0.72), Vector3(0.75, 0.36, 0.08), I, CREAM if (r + c) % 2 == 0 else DARK)
			for c in 9:
				b.box(Vector3(-7.6 + c * 1.9, 9.7, 0.4), Vector3(0.6, 0.4, 0.5), I, DARK)
				b.box(Vector3(-7.6 + c * 1.9, 9.72, 0.68), Vector3(0.46, 0.28, 0.08), I, LAMP, Color(-1, 0, 0), true)
			Neon.poster(st, 8, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 8.55, 0.85)), 9.0, 1.9, 0.5)
			for side: float in [-1.0, 1.0]:
				Neon.poster(st, 5 if side < 0.0 else 0, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(side * 6.6, 8.55, 0.85)), 4.0, 1.9, 0.4)
			printed = true
	var out := {"kind": kind, "mesh": b.mesh()}
	if printed:
		out["poster"] = st.commit()
	return out
