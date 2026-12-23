class_name Works
extends RefCounted
## Machines that do a day's work: diggers that dig, haulers that tip, drills that drill, cranes that lift, tractors that
## go round the field. All folded card with cut edges, stencilled stripes and bright rams. Each gives a Rig.

const DARK := Color("#2f2f36")
const STEEL := Color("#5d6873")
const PALE := Color("#c9ced2")
const GLASS := Color("#33465a")
const LAMP := Color("#ffe9b8")
const CREAM := Color("#efe6d4")
const YELLOW := Color("#f0b32e")
const AMBER := Color("#ffae3a")
const I := Transform3D()

static var _made := {}


static func _mesh(key: String, make: Callable, wear := 0.65) -> Mesh:
	if not _made.has(key):
		var b := PaperKit.Builder.new(hash(key) % 97)
		b.wear = wear
		make.call(b)
		_made[key] = b.mesh()
	return _made[key]


## Slanting warning stripes on a plate facing +z.
static func stripes(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, one := YELLOW, two := DARK) -> void:
	b.box(Vector3.ZERO, Vector3(w, h, 0.05), xf, one)
	var n := int(w / (h * 1.1)) + 1
	for k in n:
		var x := -w * 0.5 + (k + 0.1) * w / n
		var q := [Vector3(x, -h * 0.5, 0.032), Vector3(x + w * 0.45 / n, -h * 0.5, 0.032), Vector3(x + w * 0.9 / n, h * 0.5, 0.032), Vector3(x + w * 0.45 / n, h * 0.5, 0.032)].map(func(v: Vector3) -> Vector3: return xf * v)
		b.quad(q[0], q[1], q[2], q[3], xf.basis.z, PaperKit.lin(two))


## An amber lamp that flashes.
static func beacon(rig: Rig, at: Vector3, on: Node3D, col := AMBER, shift := 0.0) -> void:
	var foot := _mesh("foot", func(b: PaperKit.Builder) -> void: b.box(Vector3(0, 0.05, 0), Vector3(0.24, 0.10, 0.24), I, DARK))
	rig.part(foot, at, on, false)
	var lamp := _mesh("beacon" + col.to_html(), func(b: PaperKit.Builder) -> void: b.box(Vector3(0, 0.19, 0), Vector3(0.22, 0.20, 0.22), I, col, Color(-1, 0, 0), true))
	var n := rig.part(lamp, at, on, false)
	rig.anim(n, "show", [[0.0, 1.0], [0.36, 1.0], [0.361, 0.0]], 0.8, shift)


static func axle(rig: Rig, key: String, at: Vector3, r: float, xs: Array, wide: float, hub: Color, on: Node3D = null, lugs := 0) -> Node3D:
	var mesh := _mesh("axle_%s" % key, func(b: PaperKit.Builder) -> void:
		for x: float in xs:
			for s: float in [-1.0, 1.0]:
				ArenaKit.wheel(b, Vector3(s * x, 0, 0), r, wide, hub)
				for k in lugs:
					var a := TAU * k / lugs
					b.box(Vector3(0, r + 0.02, 0), Vector3(wide * 1.02, r * 0.13, r * 0.22), Transform3D(Basis(Vector3.RIGHT, a), Vector3(s * x, 0, 0)), Color("#1d1d23"))
				for k in 5:      # wheel nuts, which show it turning
					var a := TAU * k / 5.0
					b.box(Vector3(s * (x + wide * 0.44), cos(a) * r * 0.32, sin(a) * r * 0.32), Vector3(wide * 0.12, r * 0.12, r * 0.12), I, hub.darkened(0.45)))
	return rig.part(mesh, at, on)


# --- the digger -----------------------------------------------------------------------------------------------

## A tracked excavator that digs from the heap before it and tips onto one beside it.
static func digger(card: Material, paint: Color, size: float, heaps: Array = [], start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	rig.scale = Vector3.ONE * size
	var key := paint.to_html()
	rig.part(_mesh("dig_base" + key + str(heaps), func(b: PaperKit.Builder) -> void:
		for s: float in [-1.0, 1.0]:
			b.prism(PackedVector2Array([Vector2(2.05, 0.55), Vector2(1.75, 1.0), Vector2(-1.75, 1.0), Vector2(-2.05, 0.55), Vector2(-1.7, 0.06), Vector2(1.7, 0.06)]), s * 1.15 - 0.33, s * 1.15 + 0.33, I, DARK)
			for q in 13:
				b.box(Vector3(s * 1.15, 1.03, -1.74 + q * 0.29), Vector3(0.78, 0.09, 0.19), I, Color("#4d4d57"), Color("#6a6a74"))
			for q in 5:
				for e: float in [-1.0, 1.0]:
					b.box(Vector3(s * 1.15, 0.30 + q * 0.17, e * (1.90 + 0.10 * (1.0 - absf(q - 2.0) * 0.5))), Vector3(0.78, 0.12, 0.09), I, Color("#4d4d57"))
			for q in 5:
				Folds.lathe(b, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 1.47, 0.52, -1.4 + q * 0.7)), [[0.27, 0.0], [0.27, 0.07], [0.12, 0.10], [0.0, 0.10]], [paint.darkened(0.25), PALE, PALE], 8)
			b.box(Vector3(s * 1.15, 0.62, 0), Vector3(0.5, 0.2, 3.0), I, paint.darkened(0.3))
		b.box(Vector3(0, 0.95, 0), Vector3(1.7, 0.4, 1.5), I, DARK)
		Folds.lathe(b, Transform3D(Basis(), Vector3(0, 1.1, 0)), [[0.85, 0.0], [0.85, 0.22], [0.0, 0.24]], [STEEL, STEEL.lightened(0.1)], 12)
		if not heaps.is_empty():
			for h: Array in [[Vector3(0.5, 0, 4.9), 2.1, 1.0], [Vector3(5.0, 0, 0.9), 2.0, 1.7]]:
				var was := b.skin
				b.skin = PaperKit.ROCK
				Folds.lathe(b, Transform3D(Basis(), h[0]), [[h[1], -0.3], [h[1] * 0.78, h[2] * 0.35], [h[1] * 0.4, h[2] * 0.8], [0.0, h[2]]], [heaps[0], heaps[1], heaps[2]], 10, 0.12)
				b.skin = was))
	var house := rig.part(_mesh("dig_house" + key, func(b: PaperKit.Builder) -> void:
		b.prism(PackedVector2Array([Vector2(0.6, 0.0), Vector2(0.6, 1.02), Vector2(-1.7, 1.12), Vector2(-2.05, 0.85), Vector2(-2.12, 0.12), Vector2(-1.8, 0.0)]), -1.25, 1.3, I, paint)
		stripes(b, Transform3D(Basis(Vector3.UP, PI), Vector3(0.02, 0.34, -2.13)), 2.3, 0.34)
		b.box(Vector3(0.02, 0.72, -2.06), Vector3(1.5, 0.22, 0.06), I, DARK)
		for q in 5:
			b.box(Vector3(0.45, 1.15 - 0.0, -1.55 + q * 0.24), Vector3(1.25, 0.05, 0.13), Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, 0, 0)), DARK)
		for q in 4:
			b.box(Vector3(1.32, 0.42 + q * 0.14, -0.9), Vector3(0.04, 0.07, 1.1), I, DARK)
		Folds.bar(b, Vector3(1.0, 1.05, -0.35), Vector3(1.0, 1.75, -0.35), 0.08, 0.08, [STEEL, DARK], 7)
		b.box(Vector3(1.0, 1.80, -0.40), Vector3(0.20, 0.06, 0.26), I, STEEL)
		for e: Array in [[Vector3(-1.2, 1.1, -1.7), Vector3(-1.2, 1.6, -1.7)], [Vector3(-1.2, 1.6, -1.7), Vector3(-1.2, 1.6, -0.2)], [Vector3(-1.2, 1.6, -1.0), Vector3(-1.2, 1.1, -1.0)]]:
			Folds.strut(b, e[0], e[1], 0.06, Color("#d8402c"))
		# The cab: a frame of card with dark panes let into it, and a roof of its own.
		b.prism(PackedVector2Array([Vector2(1.55, 0.05), Vector2(1.62, 0.72), Vector2(1.18, 1.92), Vector2(0.02, 1.92), Vector2(0.02, 0.05)]), -1.3, -0.15, I, paint.lightened(0.05))
		for s: float in [-1.0, 1.0]:
			var x := -0.725 + s * 0.59
			b.quad(Vector3(x, 0.78, 0.12), Vector3(x, 0.78, 0.72), Vector3(x, 1.80, 0.72), Vector3(x, 1.80, 0.12), Vector3(s, 0, 0), PaperKit.lin(GLASS))
			b.quad(Vector3(x, 0.78, 0.80), Vector3(x, 0.78, 1.50), Vector3(x, 1.02, 1.42), Vector3(x, 1.80, 1.14), Vector3(s, 0, 0), PaperKit.lin(GLASS))
			b.quad(Vector3(x, 0.78, 0.80), Vector3(x, 1.80, 1.14), Vector3(x, 1.80, 0.80), Vector3(x, 0.78, 0.80), Vector3(s, 0, 0), PaperKit.lin(GLASS))
		var wind := Transform3D(Basis(Vector3.RIGHT, -0.36), Vector3(-0.725, 1.32, 1.42))
		b.box(Vector3.ZERO, Vector3(0.95, 1.08, 0.05), wind, GLASS)
		b.box(Vector3(-0.22, 0.05, 0.03), Vector3(0.14, 0.9, 0.02), wind, Color("#6f93ab"))
		b.box(Vector3(-0.725, 1.97, 0.60), Vector3(1.28, 0.10, 1.35), I, CREAM)
		for x: float in [-1.1, -0.35]:
			b.box(Vector3(x, 2.08, 1.22), Vector3(0.24, 0.16, 0.14), I, DARK)
			b.box(Vector3(x, 2.08, 1.30), Vector3(0.18, 0.11, 0.04), I, LAMP, Color(-1, 0, 0), true)), Vector3(0, 1.32, 0))
	beacon(rig, Vector3(-0.725, 2.02, 0.15), house, AMBER, start)
	var boom := rig.part(_mesh("dig_boom" + key, func(b: PaperKit.Builder) -> void:
		var x := 0.24
		b.prism(PackedVector2Array([Vector2(-0.24, 0.10), Vector2(0.26, -0.22), Vector2(1.72, 1.78), Vector2(2.98, 2.36), Vector2(2.92, 2.76), Vector2(1.36, 2.42)]), -x, x, I, paint)
		b.box(Vector3(0, 2.08, 1.55), Vector3(0.52, 0.18, 0.18), I, DARK)
		b.box(Vector3(0, 0, 0), Vector3(0.66, 0.24, 0.24), I, DARK)
		b.box(Vector3(0, 2.55, 2.85), Vector3(0.62, 0.2, 0.2), I, DARK)
		for s: float in [-1.0, 1.0]:      # the pipes along it
			Folds.strut(b, Vector3(s * 0.27, 0.35, 0.10), Vector3(s * 0.27, 2.2, 1.42), 0.06, DARK)
			Folds.strut(b, Vector3(s * 0.27, 2.2, 1.42), Vector3(s * 0.27, 2.62, 2.7), 0.06, DARK)), Vector3(0.45, 0.62, 0.55), house)
	var stick := rig.part(_mesh("dig_stick" + key, func(b: PaperKit.Builder) -> void:
		b.prism(PackedVector2Array([Vector2(-0.40, 0.50), Vector2(0.10, 0.36), Vector2(0.26, -0.25), Vector2(0.20, -2.75), Vector2(-0.04, -2.75), Vector2(-0.30, -0.35)]), -0.18, 0.18, I, paint.darkened(0.05))
		stripes(b, Transform3D(Basis(), Vector3(0, -1.9, 0.235)), 0.36, 0.9, YELLOW if paint != YELLOW else CREAM)
		b.box(Vector3(0, -2.66, 0.08), Vector3(0.52, 0.18, 0.18), I, DARK)), Vector3(0, 2.55, 2.85), boom)
	var bucket := rig.part(_mesh("dig_bucket", func(b: PaperKit.Builder) -> void:
		var side := [Vector2(-0.10, 0.18), Vector2(0.34, 0.06), Vector2(0.50, -0.70), Vector2(0.10, -1.28), Vector2(-0.86, -1.12)]
		var tone := Color("#4a4d57")
		for s: float in [-1.0, 1.0]:
			for k in range(1, 4):
				var n := Vector3(s, 0, 0)
				var c := PaperKit.lin(tone)
				b.tri3(Vector3(s * 0.55, side[0].y, side[0].x), Vector3(s * 0.55, side[k].y, side[k].x), Vector3(s * 0.55, side[k + 1].y, side[k + 1].x), n, c, c, c)
		for k in 4:      # the shell, seen from outside and in
			var p: Vector2 = side[k]
			var q: Vector2 = side[k + 1]
			var n := Vector3(0, -(q.x - p.x), q.y - p.y).normalized()
			n = n if n.dot(Vector3(0, (p.y + q.y) * 0.5 + 0.6, (p.x + q.x) * 0.5 + 0.1)) > 0.0 else -n
			b.quad(Vector3(-0.55, p.y, p.x), Vector3(0.55, p.y, p.x), Vector3(0.55, q.y, q.x), Vector3(-0.55, q.y, q.x), n, PaperKit.lin(tone.lightened(0.06 * k)))
			b.quad(Vector3(-0.52, p.y, p.x) - n * 0.05, Vector3(0.52, p.y, p.x) - n * 0.05, Vector3(0.52, q.y, q.x) - n * 0.05, Vector3(-0.52, q.y, q.x) - n * 0.05, -n, PaperKit.lin(tone.darkened(0.3)))
		for k in 4:
			b.box(Vector3(-0.42 + k * 0.28, -1.10, -0.98), Vector3(0.14, 0.12, 0.36), I, PALE)), Vector3(0, -2.66, 0.08), stick)
	if not heaps.is_empty():
		var load := rig.part(_mesh("dig_load" + str(heaps), func(b: PaperKit.Builder) -> void:
			b.skin = PaperKit.ROCK
			Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(0, -0.50, -0.30)), [[0.62, -0.5], [0.60, 0.0], [0.34, 0.34], [0.0, 0.44]], [heaps[0], heaps[1], heaps[2]], 7, 0.12), 0.0), Vector3.ZERO, bucket, false)
		rig.anim(load, "show", [[0.0, 0.0], [2.9, 0.0], [2.901, 1.0], [7.1, 1.0], [7.101, 0.0]], 11.0)
	rig.ram(house, Vector3(0.24, 0.30, 0.95), boom, Vector3(-0.30, 1.50, 1.40), 0.10, DARK)
	rig.ram(house, Vector3(0.66, 0.30, 0.95), boom, Vector3(0.30, 1.50, 1.40), 0.10, DARK)
	rig.ram(boom, Vector3(0, 2.55, 1.30), stick, Vector3(0, 0.42, -0.34), 0.10, DARK, 0.6)
	rig.ram(stick, Vector3(0, -0.55, 0.32), bucket, Vector3(0, 0.02, 0.36), 0.07, DARK, 0.6)
	rig.anim(house, "ry", [[0.0, 0.0], [4.0, 0.0], [6.0, 1.42], [8.0, 1.42], [10.2, 0.0]], 11.0)
	rig.anim(boom, "rx", [[0.0, 0.30], [2.0, 0.60], [3.0, 0.42], [4.4, -0.22], [6.4, -0.10], [8.2, -0.16], [10.0, 0.0], [11.0, 0.30]], 11.0)
	rig.anim(stick, "rx", [[0.0, -0.78], [2.0, 0.20], [3.0, 0.42], [4.6, 0.30], [6.4, -0.45], [8.2, -0.45], [11.0, -0.78]], 11.0)
	rig.anim(bucket, "rx", [[0.0, -0.55], [1.6, 0.05], [3.0, 1.15], [6.4, 1.05], [7.3, -0.75], [8.4, -0.75], [11.0, -0.55]], 11.0)
	return rig


# --- the hauler ------------------------------------------------------------------------------------------------

const STONE := [Color("#9d9384"), Color("#b3a896"), Color("#8a8073"), Color("#c4b9a5")]

## A mine truck as big as a house. mode: "tip" empties its tub now and then; "" just stands there.
static func hauler(card: Material, seed_v: int, mode := "", start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	var paint := YELLOW if seed_v % 3 != 1 else Color("#d8702c")
	var key := paint.to_html()
	var body := rig.part(_mesh("haul" + key, func(b: PaperKit.Builder) -> void:
		b.box(Vector3(0, 1.75, 0), Vector3(2.2, 0.8, 8.2), I, DARK)
		b.box(Vector3(0, 1.35, -2.4), Vector3(3.0, 0.5, 0.5), I, STEEL)
		b.box(Vector3(0, 1.35, 2.6), Vector3(3.4, 0.4, 0.4), I, STEEL)
		b.box(Vector3(0, 2.5, 3.6), Vector3(4.6, 1.5, 1.7), I, paint)
		b.box(Vector3(0, 3.28, 3.6), Vector3(5.2, 0.12, 2.0), I, paint.darkened(0.25), Color("#4d4d57"))
		b.box(Vector3(0, 2.3, 4.5), Vector3(2.6, 1.5, 0.12), I, DARK)
		for k in 6:
			b.box(Vector3(0, 1.72 + k * 0.24, 4.58), Vector3(2.4, 0.08, 0.06), I, PALE)
		stripes(b, Transform3D(Basis(), Vector3(0, 1.32, 4.62)), 4.6, 0.36)
		b.box(Vector3(-1.4, 3.95, 3.2), Vector3(1.7, 1.3, 1.6), I, paint.lightened(0.06), CREAM)
		b.box(Vector3(-1.4, 4.08, 4.02), Vector3(1.5, 0.78, 0.06), I, GLASS)
		b.box(Vector3(-1.75, 4.08, 4.06), Vector3(0.16, 0.7, 0.02), I, Color("#6f93ab"))
		for x: float in [-2.27, -0.53]:
			b.box(Vector3(x, 4.08, 3.2), Vector3(0.06, 0.78, 1.2), I, GLASS)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 1.8, 2.5, 4.48), Vector3(0.66, 0.52, 0.1), I, DARK)
			b.box(Vector3(s * 1.8, 2.5, 4.53), Vector3(0.5, 0.36, 0.1), I, LAMP, Color(-1, 0, 0), true)
			for z: float in [2.7, 4.5]:
				Folds.strut(b, Vector3(s * 2.5, 3.3, z), Vector3(s * 2.5, 4.2, z), 0.08, Color("#d8402c"))
			Folds.strut(b, Vector3(s * 2.5, 4.2, 2.7), Vector3(s * 2.5, 4.2, 4.5), 0.08, Color("#d8402c"))
			b.box(Vector3(s * 2.1, 2.86, 2.6), Vector3(1.1, 0.12, 2.9), I, paint)
			b.box(Vector3(s * 2.0, 1.2, -4.2), Vector3(1.6, 1.2, 0.06), I, DARK)
			b.box(Vector3(s * 1.0, 2.1, -4.14), Vector3(0.34, 0.24, 0.06), I, Color("#ff4a30"), Color(-1, 0, 0), true)
		Folds.strut(b, Vector3(-2.5, 4.2, 4.5), Vector3(2.5, 4.2, 4.5), 0.08, Color("#d8402c"))
		for k in 6:      # the ladder
			b.box(Vector3(1.6 - k * 0.10, 0.6 + k * 0.45, 4.78 - k * 0.04), Vector3(0.9, 0.08, 0.14), I, PALE)
		for x: float in [0.4, 1.6]:
			Folds.bar(b, Vector3(x, 3.3, 3.3), Vector3(x, 4.1, 3.3), 0.13, 0.13, [STEEL, PALE], 7)))
	beacon(rig, Vector3(-1.4, 4.6, 3.2), body, AMBER, start + 0.3)
	var axles := [axle(rig, "haul_f" + key, Vector3(0, 1.35, 2.6), 1.35, [2.1], 0.9, paint), axle(rig, "haul_r" + key, Vector3(0, 1.35, -2.4), 1.35, [1.55, 2.45], 0.84, paint)]
	rig.set_meta("axles", axles)
	var tub := rig.part(_mesh("tub" + key, func(b: PaperKit.Builder) -> void:
		for s: float in [-1.0, 1.0]:
			b.quad(Vector3(s * 2.1, 0.1, -0.6), Vector3(s * 2.3, -0.1, 5.3), Vector3(s * 2.9, 2.5, 5.6), Vector3(s * 2.8, 1.9, -1.2), Vector3(s, 0.2, 0).normalized(), PaperKit.lin(paint))
			b.quad(Vector3(s * 1.9, 0.2, -0.6), Vector3(s * 2.1, 0.0, 5.3), Vector3(s * 2.7, 2.5, 5.6), Vector3(s * 2.6, 1.9, -1.2), Vector3(-s, 0.3, 0).normalized(), PaperKit.lin(paint.darkened(0.3)))
			b.quad(Vector3(s * 2.7, 2.5, 5.6), Vector3(s * 2.9, 2.5, 5.6), Vector3(s * 2.8, 1.9, -1.2), Vector3(s * 2.6, 1.9, -1.2), Vector3.UP, PaperKit.lin(CREAM))
			for k in 5:
				var z := 0.1 + k * 1.2
				Folds.strut(b, Vector3(s * (2.15 + k * 0.03), 0.05, z), Vector3(s * 2.92, 2.1 + k * 0.1, z), 0.24, paint.darkened(0.12))
		b.quad(Vector3(-2.3, -0.1, 5.3), Vector3(2.3, -0.1, 5.3), Vector3(2.9, 2.5, 5.6), Vector3(-2.9, 2.5, 5.6), Vector3(0, 0.1, 1), PaperKit.lin(paint.darkened(0.06)))
		b.box(Vector3(0, 2.55, 6.9), Vector3(5.8, 0.2, 2.8), I, paint, paint.lightened(0.1))
		for k in 5:
			b.box(Vector3(-2.3 + k * 1.15, 2.68, 6.9), Vector3(0.16, 0.08, 2.7), I, paint.darkened(0.12))
		stripes(b, Transform3D(Basis(), Vector3(0, 2.55, 8.32)), 5.6, 0.22)
		b.box(Vector3(0, -0.05, 2.4), Vector3(4.2, 0.2, 6.2), I, paint.darkened(0.3))), Vector3(0, 2.45, -3.6))
	var load := rig.part(_mesh("tub_load", func(b: PaperKit.Builder) -> void:
		b.skin = PaperKit.ROCK
		for k in 16:
			Folds.lathe(b, Folds.at(-1.7 + (k % 4) * 1.14, 0.95 + 0.35 * sin(k * 2.0), -0.1 + (k / 4) * 1.5, k), [[1.0, 0.0], [0.94, 0.7], [0.4, 1.15], [0.0, 1.25]], [STONE[k % 4], STONE[(k + 1) % 4]], 6, 0.14), 0.0), Vector3.ZERO, tub, false)
	if mode == "tip":
		rig.ram(body, Vector3(-0.7, 1.9, 0.4), tub, Vector3(-0.7, 0.0, 4.4), 0.17, DARK)
		rig.ram(body, Vector3(0.7, 1.9, 0.4), tub, Vector3(0.7, 0.0, 4.4), 0.17, DARK)
		rig.anim(tub, "rx", [[0.0, 0.0], [2.0, 0.0], [6.0, -0.95], [9.0, -0.95], [12.0, 0.0]], 17.0)
		rig.anim(load, "z", [[0.0, 0.0], [4.4, 0.0], [6.6, -5.6], [16.0, -5.6], [16.01, 0.0]], 17.0)
		rig.anim(load, "show", [[0.0, 1.0], [6.4, 1.0], [6.401, 0.0], [15.0, 0.0], [15.001, 1.0]], 17.0)
	return rig


# --- the drill --------------------------------------------------------------------------------------------------

static func drill(card: Material, start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	var red := Color("#b5452f")
	rig.part(_mesh("drill", func(b: PaperKit.Builder) -> void:
		for s: float in [-1.0, 1.0]:
			b.prism(PackedVector2Array([Vector2(1.8, 0.45), Vector2(1.5, 0.9), Vector2(-1.5, 0.9), Vector2(-1.8, 0.45), Vector2(-1.5, 0.0), Vector2(1.5, 0.0)]), s * 1.0 - 0.3, s * 1.0 + 0.3, I, DARK)
			for q in 9:
				b.box(Vector3(s, 0.93, -1.3 + q * 0.32), Vector3(0.7, 0.08, 0.2), I, Color("#4d4d57"), Color("#6a6a74"))
		b.prism(PackedVector2Array([Vector2(0.7, 0.95), Vector2(0.7, 2.3), Vector2(-1.6, 2.5), Vector2(-1.95, 2.2), Vector2(-1.95, 0.95)]), -1.0, 1.0, I, red)
		stripes(b, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.3, -1.98)), 1.9, 0.34)
		for q in 5:
			b.box(Vector3(0.3, 2.44, -1.2 + q * 0.26), Vector3(1.0, 0.05, 0.14), I, DARK)
		b.box(Vector3(-0.5, 2.1, 1.0), Vector3(1.0, 1.9, 0.9), I, red.lightened(0.08), CREAM)
		b.box(Vector3(-0.5, 2.4, 1.47), Vector3(0.8, 0.8, 0.05), I, GLASS)
		b.box(Vector3(-1.02, 2.4, 1.0), Vector3(0.05, 0.8, 0.7), I, GLASS)
		for x: float in [0.25, 0.95]:      # the mast, latticed
			b.box(Vector3(x, 5.2, 1.5), Vector3(0.14, 10.2, 0.14), I, STEEL)
			for q in 9:
				Folds.strut(b, Vector3(x, 0.8 + q * 1.05, 1.5), Vector3(1.2 - x, 1.85 + q * 1.05, 1.42), 0.08, PALE)
		b.box(Vector3(0.6, 10.3, 1.5), Vector3(1.1, 0.3, 0.5), I, YELLOW)
		Folds.strut(b, Vector3(0.6, 2.4, -0.6), Vector3(0.6, 6.4, 1.3), 0.14, STEEL)
		Folds.lathe(b, Folds.at(0.6, 0.0, 1.9), [[1.3, -0.1], [0.8, 0.35], [0.3, 0.6], [0.0, 0.62]], [STONE[1], STONE[3], STONE[0]], 9, 0.1)))
	var head := rig.part(_mesh("drill_head", func(b: PaperKit.Builder) -> void:
		b.box(Vector3.ZERO, Vector3(0.86, 0.9, 0.5), I, YELLOW)
		b.box(Vector3(0, 0, 0.27), Vector3(0.5, 0.5, 0.05), I, DARK)), Vector3(0.6, 8.8, 1.78))
	var rod := rig.part(_mesh("drill_rod", func(b: PaperKit.Builder) -> void:
		Folds.bar(b, Vector3(0, -0.4, 0), Vector3(0, -8.4, 0), 0.10, 0.10, [PALE, STEEL], 6)
		for q in 16:      # its thread
			b.box(Vector3(0, -0.8 - q * 0.48, 0), Vector3(0.34, 0.07, 0.10), Transform3D(Basis(Vector3.UP, q * 0.8), Vector3.ZERO), Color("#d8402c") if q % 2 == 0 else CREAM)), Vector3.ZERO, head, false)
	rig.spin(rod, Vector3.UP, 7.0)
	rig.anim(head, "y", [[0.0, 8.9], [7.0, 3.6], [7.6, 3.6], [10.0, 8.9]], 10.6)
	beacon(rig, Vector3(-0.5, 3.05, 1.0), null, AMBER, start)
	return rig


# --- on the farm ---------------------------------------------------------------------------------------------------

## A tractor and what it pulls ("bales", "sprayer", "cart"), going round a loop of the field.
static func tractor(card: Material, paint: Color, pull: String, loop: PackedVector2Array, speed: float, ground: Callable, start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	var key := paint.to_html()
	var body := rig.part(_mesh("tractor" + key, func(b: PaperKit.Builder) -> void:
		b.box(Vector3(0, 0.95, 0.2), Vector3(0.7, 0.5, 3.4), I, DARK)
		b.prism(PackedVector2Array([Vector2(2.05, 0.95), Vector2(2.12, 1.45), Vector2(1.9, 1.72), Vector2(0.35, 1.86), Vector2(0.35, 0.95)]), -0.46, 0.46, I, paint)
		b.box(Vector3(0, 1.3, 2.10), Vector3(0.74, 0.62, 0.08), I, DARK)
		for k in 4:
			b.box(Vector3(0, 1.1 + k * 0.14, 2.15), Vector3(0.66, 0.05, 0.04), I, PALE)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 0.28, 1.62, 2.08), Vector3(0.2, 0.16, 0.08), I, LAMP, Color(-1, 0, 0), true)
			b.box(Vector3(s * 0.475, 1.42, 1.15), Vector3(0.03, 0.34, 1.3), I, CREAM)
			b.box(Vector3(s * 0.48, 1.42, 1.15), Vector3(0.03, 0.12, 1.1), I, paint.darkened(0.3))
			b.prism(PackedVector2Array([Vector2(0.35, 1.2), Vector2(0.2, 1.86), Vector2(-0.4, 2.14), Vector2(-1.2, 2.05), Vector2(-1.75, 1.55), Vector2(-1.6, 1.5), Vector2(-1.1, 1.9), Vector2(-0.4, 1.98), Vector2(0.1, 1.72), Vector2(0.2, 1.2)]), s * 0.95 - 0.28, s * 0.95 + 0.28, I, paint)
			for z: float in [0.22, -1.12]:
				Folds.strut(b, Vector3(s * 0.58, 1.8, z), Vector3(s * 0.54, 3.0, z * 0.86), 0.09, paint.darkened(0.15))
			b.box(Vector3(s * 0.57, 2.42, -0.45), Vector3(0.04, 0.95, 1.1), I, GLASS)
		b.box(Vector3(0, 2.42, 0.18), Vector3(1.04, 0.95, 0.05), I, GLASS)
		b.box(Vector3(0, 2.42, -1.06), Vector3(1.04, 0.95, 0.05), I, GLASS)
		b.box(Vector3(0, 3.02, -0.45), Vector3(1.36, 0.12, 1.55), I, CREAM)
		b.box(Vector3(0, 3.10, -0.45), Vector3(1.0, 0.06, 1.2), I, paint)
		Folds.bar(b, Vector3(0.34, 1.75, 0.95), Vector3(0.34, 2.75, 0.95), 0.07, 0.07, [STEEL, DARK], 7)
		b.box(Vector3(0.34, 2.8, 0.9), Vector3(0.16, 0.05, 0.22), I, DARK)
		b.box(Vector3(0, 0.75, -1.75), Vector3(0.24, 0.16, 0.6), I, DARK)), Vector3.ZERO)
	var rear := axle(rig, "tr_r" + key, Vector3(0, 0.92, -0.65), 0.92, [0.95], 0.5, YELLOW, body, 14)
	var front := axle(rig, "tr_f" + key, Vector3(0, 0.52, 1.5), 0.52, [0.78], 0.32, YELLOW, body, 10)
	front.set_meta("gear", 0.92 / 0.52)
	beacon(rig, Vector3(0.4, 3.08, -0.9), body, AMBER, start)
	var cart := rig.part(_mesh("cart_" + pull + key, func(b: PaperKit.Builder) -> void:
		Folds.strut(b, Vector3(-0.5, 0.75, 1.7), Vector3(0, 0.75, 3.0), 0.12, DARK)
		Folds.strut(b, Vector3(0.5, 0.75, 1.7), Vector3(0, 0.75, 3.0), 0.12, DARK)
		if pull == "sprayer":
			Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.45, 0.0)), [[0.0, -1.35], [0.7, -1.2], [0.78, -0.4], [0.78, 0.4], [0.7, 1.2], [0.0, 1.35]], [CREAM, CREAM.darkened(0.06), Color("#4f9a6a"), CREAM.darkened(0.06), CREAM], 12, 0.03)
			b.box(Vector3(0, 0.75, 0), Vector3(1.1, 0.16, 2.8), I, paint)
			for s: float in [-1.0, 1.0]:
				Folds.strut(b, Vector3(0, 1.0, -1.5), Vector3(s * 4.2, 0.95, -1.6), 0.10, paint)
				Folds.strut(b, Vector3(0, 1.7, -1.5), Vector3(s * 4.2, 1.0, -1.6), 0.06, STEEL)
				for q in 7:
					b.box(Vector3(s * (0.6 + q * 0.58), 0.78, -1.6), Vector3(0.05, 0.3, 0.05), I, PALE)
		else:
			b.skin = PaperKit.PLANKS
			b.box(Vector3(0, 0.95, 0), Vector3(2.1, 0.14, 3.7), I, Color("#a87a4c"), Color("#c9996a"))
			for e: float in [-1.82, 1.82]:
				b.box(Vector3(0, 1.45, e), Vector3(2.1, 0.9, 0.08), I, Color("#a87a4c"))
			b.skin = PaperKit.CARD
			b.wear = 0.0      # the load is this year's
			if pull == "bales":
				for q in 6:
					Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.95, 1.62 + 1.05 * (q / 4), -1.2 + (q % 4) * 1.2 if q < 4 else -0.6 + (q - 4) * 1.2)), [[0.0, 0.0], [0.58, 0.02], [0.60, 0.95], [0.58, 1.88], [0.0, 1.9]], [Color("#c99a3e"), Color("#e2bc5e"), Color("#d8ae4e"), Color("#c99a3e")], 10, 0.05)
			else:
				for s: float in [-1.0, 1.0]:
					b.box(Vector3(s * 1.04, 1.3, 0), Vector3(0.08, 0.6, 3.7), I, paint)
				for q in 14:      # crates of whatever was picked
					b.box(Vector3(-0.66 + (q % 3) * 0.66, 1.2 + 0.02 * (q % 2), -1.45 + (q / 3) * 0.72), Vector3(0.6, 0.36, 0.64), I, Color("#c9996a"), [Color("#7a3f8a"), Color("#d8402f"), Color("#8ab04a")][q % 3]))
	, Vector3.ZERO)
	var wheels := axle(rig, "cart", Vector3(0, 0.5, -0.35), 0.5, [1.0], 0.3, CREAM, cart, 0)
	rig.drive([[body, 0.0, [rear, front], 0.92], [cart, 4.75, [wheels], 0.5]], loop, speed, ground)
	return rig


# --- on the snow -----------------------------------------------------------------------------------------------------

## A piste basher: wide tracks, a blade before and a comb behind, lamps all round. It goes over and over the same slope.
static func groomer(card: Material, paint: Color, loop: PackedVector2Array, speed: float, ground: Callable, start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	var body := rig.part(_mesh("groomer" + paint.to_html(), func(b: PaperKit.Builder) -> void:
		for s: float in [-1.0, 1.0]:
			b.prism(PackedVector2Array([Vector2(2.4, 0.6), Vector2(2.0, 1.05), Vector2(-2.0, 1.05), Vector2(-2.4, 0.6), Vector2(-1.9, 0.0), Vector2(1.9, 0.0)]), s * 1.35 - 0.6, s * 1.35 + 0.6, I, DARK)
			for q in 13:
				b.box(Vector3(s * 1.35, 1.09, -1.92 + q * 0.32), Vector3(1.3, 0.08, 0.10), I, PALE)
			for q in 4:
				Folds.lathe(b, Transform3D(Basis(Vector3.BACK, -s * PI * 0.5), Vector3(s * 1.94, 0.52, -1.4 + q * 0.93)), [[0.36, 0.0], [0.36, 0.06], [0.0, 0.10]], [paint.darkened(0.2), YELLOW], 9)
		b.box(Vector3(0, 1.1, 0), Vector3(1.6, 0.5, 4.2), I, DARK)
		b.box(Vector3(0, 1.75, -1.3), Vector3(2.3, 1.0, 1.9), I, paint, paint.lightened(0.08))
		stripes(b, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.55, -2.27)), 2.2, 0.3)
		for q in 4:
			b.box(Vector3(0, 2.28, -1.9 + q * 0.32), Vector3(1.5, 0.05, 0.18), I, DARK)
		b.prism(PackedVector2Array([Vector2(1.7, 1.3), Vector2(1.75, 1.75), Vector2(1.15, 2.85), Vector2(-0.35, 2.85), Vector2(-0.35, 1.3)]), -1.15, 1.15, I, paint)
		for s: float in [-1.0, 1.0]:
			b.quad(Vector3(s * 1.16, 1.85, -0.2), Vector3(s * 1.16, 1.85, 1.6), Vector3(s * 1.16, 2.7, 1.1), Vector3(s * 1.16, 2.7, -0.2), Vector3(s, 0, 0), PaperKit.lin(GLASS))
		b.box(Vector3.ZERO, Vector3(2.1, 1.05, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 2.3, 1.48)), GLASS)
		b.box(Vector3(0.6, 0, 0.03), Vector3(0.3, 0.9, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 2.3, 1.48)), Color("#6f93ab"))
		b.box(Vector3(0, 2.92, 0.4), Vector3(2.5, 0.14, 1.75), I, CREAM)
		for k in 4:
			b.box(Vector3(-0.9 + k * 0.6, 3.08, 1.16), Vector3(0.34, 0.24, 0.14), I, DARK)
			b.box(Vector3(-0.9 + k * 0.6, 3.08, 1.24), Vector3(0.26, 0.17, 0.05), I, LAMP, Color(-1, 0, 0), true)
		for s: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 0.8, 0.8, 1.6), Vector3(s * 0.8, 0.7, 3.0), 0.2, STEEL)
		b.prism(PackedVector2Array([Vector2(3.0, 0.05), Vector2(3.25, 0.1), Vector2(3.05, 0.7), Vector2(3.2, 1.3), Vector2(2.95, 1.3), Vector2(2.85, 0.7)]), -2.4, 2.4, I, paint.lightened(0.1))
		stripes(b, Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.12, 3.2)), 4.6, 0.2)
		b.box(Vector3(0, 0.45, -3.0), Vector3(4.6, 0.5, 0.7), I, DARK, Color("#4d4d57"))
		for q in 16:
			b.box(Vector3(-2.2 + q * 0.293, 0.16, -3.45), Vector3(0.09, 0.2, 0.5), I, PALE)
		for s: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 0.7, 1.0, -2.2), Vector3(s * 0.7, 0.7, -2.9), 0.18, STEEL)), Vector3.ZERO)
	beacon(rig, Vector3(-0.8, 2.98, -0.1), body, AMBER, start)
	beacon(rig, Vector3(0.8, 2.98, -0.1), body, AMBER, start + 0.4)
	rig.drive([[body, 0.0, [], 1.0]], loop, speed, ground)
	return rig


# --- in the docks -------------------------------------------------------------------------------------------------------

## The jib crane: four legs, and above them a cab and a boom that swing round with a crate on the hook.
static func jib(card: Material, seed_v: int, start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	var paint: Color = [Color("#3f7f93"), Color("#c25a34"), Color("#d5a02c")][seed_v % 3]
	var key := str(seed_v % 3)
	rig.part(_mesh("jib_legs" + key, func(b: PaperKit.Builder) -> void:
		for x: float in [-1.9, 1.9]:
			for z: float in [-1.9, 1.9]:
				Folds.strut(b, Vector3(x, 0, z), Vector3(x * 0.45, 9.0, z * 0.45), 0.34, paint)
				b.box(Vector3(x, 0.2, z), Vector3(0.9, 0.4, 0.9), I, Color("#8f9499"), PALE)
		for y: float in [1.0, 3.6, 6.2]:
			var r := 1.9 - y * 0.115
			for k in 4:
				var p := Vector3(1, 0, 1).rotated(Vector3.UP, k * PI * 0.5) * r
				var q := Vector3(1, 0, 1).rotated(Vector3.UP, (k + 1) * PI * 0.5) * r
				Folds.strut(b, p + Vector3(0, y, 0), q + Vector3(0, y + 2.0, 0), 0.17, paint.darkened(0.2))
				Folds.strut(b, q + Vector3(0, y, 0), p + Vector3(0, y + 2.0, 0), 0.17, paint.darkened(0.12))
				Folds.strut(b, p + Vector3(0, y, 0), q + Vector3(0, y, 0), 0.15, paint)
		for k in 18:      # the ladder
			b.box(Vector3(0, 0.6 + k * 0.48, 1.94 - k * 0.057), Vector3(0.6, 0.07, 0.07), I, PALE)
		Folds.lathe(b, Transform3D(Basis(), Vector3(0, 8.7, 0)), [[1.5, 0.0], [1.5, 0.35], [0.0, 0.36]], [DARK, STEEL], 12)))
	var top := rig.part(_mesh("jib_top" + key, func(b: PaperKit.Builder) -> void:
		b.box(Vector3(0, 0.9, -0.8), Vector3(2.8, 1.8, 3.2), I, paint.lightened(0.1), paint.lightened(0.2))
		for q in 7:
			b.box(Vector3(1.42, 0.9, -2.2 + q * 0.42), Vector3(0.05, 1.6, 0.10), I, paint.darkened(0.12))
			b.box(Vector3(-1.42, 0.9, -2.2 + q * 0.42), Vector3(0.05, 1.6, 0.10), I, paint.darkened(0.12))
		b.box(Vector3(-0.95, 1.1, 1.3), Vector3(1.2, 1.6, 1.3), I, paint, CREAM)
		b.box(Vector3(-0.95, 1.2, 1.97), Vector3(1.0, 1.0, 0.06), I, Color("#ffd98a"), Color(-1, 0, 0), true)
		b.box(Vector3(-1.56, 1.2, 1.3), Vector3(0.06, 0.9, 1.0), I, Color("#ffd98a"), Color(-1, 0, 0), true)
		b.box(Vector3(0, 0.8, -3.1), Vector3(2.4, 1.6, 1.5), I, DARK)
		stripes(b, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.8, -3.87)), 2.4, 0.5)
		var tip := Vector3(0, 8.0, 13.0)
		var foot := Vector3(0, 1.4, 0.6)
		var up := (tip - foot).normalized().cross(Vector3.RIGHT) * -0.9
		for x: float in [-0.8, 0.8]:
			Folds.strut(b, foot + Vector3(x, 0, 0), tip + Vector3(x * 0.3, 0, 0), 0.22, paint)
		Folds.strut(b, foot + up, tip + up * 0.3, 0.20, paint)
		for k in 9:
			var a0 := k / 9.0
			var a1 := (k + 1) / 9.0
			for x: float in [-0.8, 0.8]:
				var p := foot.lerp(tip, a0) + Vector3(x * (1.0 - 0.7 * a0), 0, 0)
				var q := foot.lerp(tip, a1) + up * (1.0 - 0.7 * a1)
				Folds.strut(b, p, q, 0.10, paint.darkened(0.15))
				Folds.strut(b, q, foot.lerp(tip, a1) + Vector3(x * (1.0 - 0.7 * a1), 0, 0), 0.10, paint.darkened(0.15))
		Folds.strut(b, Vector3(0, 1.8, -2.4), Vector3(0, 5.6, -1.4), 0.24, paint)
		Folds.strut(b, Vector3(0, 1.8, 0.2), Vector3(0, 5.6, -1.4), 0.20, paint)
		Folds.strut(b, Vector3(0, 5.6, -1.4), tip, 0.08, DARK)
		Folds.strut(b, Vector3(0, 5.6, -1.4), foot.lerp(tip, 0.6), 0.08, DARK)
		Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), tip + Vector3(0.12, 0.1, 0.3)), [[0.4, 0.0], [0.4, 0.24], [0.0, 0.24]], [YELLOW, DARK], 10)), Vector3(0, 9.05, 0))
	beacon(rig, Vector3(0, 8.1, 13.0), top, Color("#ff5a40"), start)
	var hang := rig.part(null, Vector3(0, 8.0, 13.35), top)
	var rope := rig.part(_mesh("rope", func(b: PaperKit.Builder) -> void:
		for x: float in [-0.14, 0.14]:
			b.box(Vector3(x, -0.5, 0), Vector3(0.06, 1.0, 0.06), I, DARK)), Vector3.ZERO, hang, false)
	var hook := rig.part(_mesh("hook%d" % (seed_v % 4), func(b: PaperKit.Builder) -> void:
		b.box(Vector3(0, -0.3, 0), Vector3(0.6, 0.8, 0.34), I, YELLOW)
		b.box(Vector3(0, -0.3, 0.18), Vector3(0.62, 0.16, 0.02), I, DARK)
		if seed_v % 2 == 0:      # a container
			for x: float in [-2.6, 2.6]:
				for z: float in [-1.0, 1.0]:
					Folds.strut(b, Vector3(0, -0.7, 0), Vector3(x, -2.4, z), 0.06, DARK)
			Harbour._container(b, seed_v, Vector3(0, -5.0, 0))
		else:                    # a net of crates
			b.skin = PaperKit.PLANKS
			for k in 5:
				b.box(Vector3([-0.6, 0.6, -0.6, 0.6, 0.0][k], [-3.0, -3.0, -3.0, -3.0, -2.0][k], [-0.6, -0.6, 0.6, 0.6, 0.0][k]), Vector3(1.1, 1.0, 1.1), I, Color("#a87a4c"), Color("#c9996a"))
			b.skin = PaperKit.CARD
			b.box(Vector3(0, -3.6, 0), Vector3(2.6, 0.16, 2.6), I, Color("#8a5f3a"))
			for x: float in [-1.25, 1.25]:
				for z: float in [-1.25, 1.25]:
					Folds.strut(b, Vector3(0, -0.7, 0), Vector3(x, -3.6, z), 0.05, DARK)), Vector3(0, -7.0, 0), hang)
	rig.anim(top, "ry", [[0.0, -0.75], [3.0, -0.75], [10.0, 0.75], [14.0, 0.75], [21.0, -0.75]], 22.0)
	rig.anim(hang, "rz", [[0.0, 0.0], [3.6, 0.0], [5.0, -0.10], [6.6, 0.03], [8.6, -0.02], [10.4, 0.10], [12.0, -0.05], [13.6, 0.0], [15.4, 0.10], [17.2, -0.03], [19.6, 0.0], [21.4, -0.10], [22.0, 0.0]], 22.0)
	var drop := [[0.0, 7.0], [1.6, 9.6], [2.4, 9.6], [4.4, 5.6], [10.2, 5.6], [12.0, 9.6], [13.0, 9.6], [15.0, 5.6], [21.0, 5.6], [22.0, 7.0]]
	rig.anim(rope, "sy", drop, 22.0)
	rig.anim(hook, "y", drop.map(func(k: Array) -> Array: return [k[0], -k[1]]), 22.0)
	return rig


## The dock forklift from the model box, carrying its pallet to and fro.
static func forklift(card: Material, loop: PackedVector2Array, speed: float, ground: Callable, start := 0.0) -> Rig:
	var rig := Rig.new(card, start)
	var body := rig.part(null)
	var truck := Models.make("forklift", 3.9)
	body.add_child(truck)
	rig.anim(truck, "rx", [[0.0, 0.0], [2.0, 0.0], [2.2, 0.035], [2.5, -0.02], [2.8, 0.0]], 5.3)
	rig.drive([[body, 0.0, [], 1.0]], loop, speed, ground)
	return rig


# --- in the arena ---------------------------------------------------------------------------------------------------------

## One of the arena's vehicles with its moving bits: a dish that turns, a camera that follows the player, a burger going
## round, and monster trucks that rock on their springs, or ("show") climb a row of old cars and back down again.
static func arena(kind: String, seed_v: int, card: Material, prints: Material, show := false) -> Node3D:
	var made := ArenaKit.make(kind, seed_v, true)
	var rig := Rig.new(card, seed_v * 1.7)
	var body := rig.part(made.mesh)
	if made.get("poster"):
		body.add_child(Neon.node(made.poster, prints))
	match kind:
		"lorry":
			var dish := rig.part(_mesh("dish", func(b: PaperKit.Builder) -> void: ArenaKit.dish(b)), Vector3(0, 4.45, -3.6), body)
			rig.anim(dish, "ry", [[0.0, -0.9], [3.0, -0.9], [6.0, 0.8], [9.0, 0.8], [12.0, -0.9]], 13.0)
		"camera":
			rig.watch(rig.part(_mesh("filming", func(b: PaperKit.Builder) -> void: ArenaKit.filming(b)), Vector3(0, 4.08, 0), body))
		"van":
			rig.spin(rig.part(_mesh("burger", func(b: PaperKit.Builder) -> void: ArenaKit.burger(b), 0.0), Vector3(0, 2.62, -0.9), body), Vector3.UP, 0.9)
		"monster":
			var axles: Array = []
			for z: float in [-1.85, 1.85]:
				axles.append(rig.part(_mesh("monster_axle", func(b: PaperKit.Builder) -> void: ArenaKit.axle(b)), Vector3(0, 1.15, z)))
			if show:
				var bangers := rig.part(null)
				for k in 2:
					var w := ArenaKit.make("wreck", seed_v + k * 2 + 1)
					var car := rig.part(w.mesh, Vector3(-1.1 + k * 2.2, 0, 2.6), bangers)
					car.scale = Vector3(1.0, 0.62, 1.0)
					car.rotation.y = 0.08 - 0.16 * k
				# Up onto the bonnets, a bounce, and back. Body and axles follow the same road, each with its own climb.
				var t := 12.0
				var run := [[0.0, -8.6], [1.2, -8.8], [4.2, 1.4], [7.4, 1.4], [10.4, -8.6]]
				rig.anim(body, "z", run, t)
				rig.anim(body, "y", [[0.0, 0.0], [2.6, 0.0], [3.6, 0.55], [4.3, 0.95], [4.7, 0.68], [5.1, 0.86], [5.5, 0.74], [5.9, 0.80], [7.6, 0.80], [8.8, 0.45], [9.6, -0.06], [10.2, 0.0]], t)
				rig.anim(body, "rx", [[0.0, 0.0], [1.2, 0.04], [1.7, -0.10], [2.6, -0.05], [3.2, -0.24], [4.0, -0.12], [4.5, 0.03], [5.2, -0.02], [7.4, 0.0], [8.0, -0.16], [8.8, -0.12], [9.6, 0.05], [10.4, 0.0]], t)
				for k in 2:
					var z: float = [-1.85, 1.85][k]
					var a: Node3D = axles[k]
					rig.anim(a, "z", run.map(func(q: Array) -> Array: return [q[0], q[1] + z]), t)
					rig.anim(a, "y", ([[0.0, 1.15], [2.45, 1.15], [3.0, 1.95], [8.4, 1.95], [9.2, 1.15]] if k == 1 else [[0.0, 1.15], [3.3, 1.15], [3.9, 1.95], [7.7, 1.95], [8.3, 1.15]]), t)
					rig.anim(a, "rx", run.map(func(q: Array) -> Array: return [q[0], q[1] / 1.15]), t)
			else:      # engine running: it shivers, and rocks when the throttle is blipped
				rig.anim(body, "rz", [[0.0, 0.0], [0.10, 0.012], [0.2, 0.0], [3.0, 0.0], [3.15, 0.07], [3.45, -0.03], [3.7, 0.0], [3.9, 0.06], [4.2, -0.02], [4.5, 0.0]], 5.2)
				rig.anim(body, "y", [[0.0, 0.0], [3.0, 0.0], [3.2, 0.08], [3.6, 0.0], [3.95, 0.08], [4.4, 0.0]], 5.2)
	return rig
