class_name Folds
extends RefCounted
## Folded-card shapes and buildings shared by the themed levels. Each adds to a builder at a transform; sizes in metres.

const I := Transform3D()


static func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


## A shape turned on a lathe: rings of [radius, height], a colour for each band between them (repeating), and
## alternate facets a shade darker so the folds show.
static func lathe(b: PaperKit.Builder, xf: Transform3D, rings: Array, cols: Array, sides := 10, fold := 0.07) -> void:
	for r in rings.size() - 1:
		var lo: Array = rings[r]
		var hi: Array = rings[r + 1]
		var rise: float = hi[1] - lo[1]
		var run: float = lo[0] - hi[0]
		for k in sides:
			var a := TAU * k / sides
			var c := TAU * (k + 1) / sides
			var m := (a + c) * 0.5
			var u := Vector3(cos(a), 0, sin(a))
			var v := Vector3(cos(c), 0, sin(c))
			var n := (xf.basis * Vector3(cos(m) * absf(rise), run * signf(rise) if rise != 0.0 else (1.0 if run > 0.0 else -1.0), sin(m) * absf(rise))).normalized()
			var col := PaperKit.lin((cols[r % cols.size()] as Color).darkened(fold * (k % 2)))
			var p0: Vector3 = xf * (u * lo[0] + Vector3.UP * lo[1])
			var p1: Vector3 = xf * (v * lo[0] + Vector3.UP * lo[1])
			var p2: Vector3 = xf * (v * hi[0] + Vector3.UP * hi[1])
			var p3: Vector3 = xf * (u * hi[0] + Vector3.UP * hi[1])
			if hi[0] < 0.01:
				b.tri3(p0, p1, p2, n, col, col, col)
			elif lo[0] < 0.01:
				b.tri3(p0, p2, p3, n, col, col, col)
			else:
				b.quad(p0, p1, p2, p3, n, col)


static func strut(b: PaperKit.Builder, a: Vector3, c: Vector3, thick: float, col: Color) -> void:
	Harbour._strut(b, a, c, thick, col)


## A round bar between two points.
static func bar(b: PaperKit.Builder, a: Vector3, c: Vector3, r0: float, r1: float, cols: Array, sides := 7, caps := true) -> void:
	var way := (c - a).normalized()
	var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.BACK).normalized()
	var z := way.cross(x)
	for k in sides:
		var p := x * cos(TAU * k / sides) + z * sin(TAU * k / sides)
		var q := x * cos(TAU * (k + 1) / sides) + z * sin(TAU * (k + 1) / sides)
		var col := PaperKit.lin(cols[k % cols.size()])
		b.quad(a + p * r0, a + q * r0, c + q * r1, c + p * r1, (p + q).normalized(), col)
		if caps:
			b.tri3(c, c + p * r1, c + q * r1, way, col, col, col)
			b.tri3(a, a + p * r0, a + q * r0, -way, col, col, col)


## A gable roof over a w (x) by d (z) house, ridge along x, with courses of tiles in the given colours.
static func gable(b: PaperKit.Builder, xf: Transform3D, w: float, d: float, h: float, cols: Array, over := 0.4, rows := 5, ends := Color(-1, 0, 0), made := PaperKit.TILES) -> void:
	var was := b.skin
	b.skin = made
	var hw := w * 0.5 + over
	var hd := d * 0.5 + over
	for side: float in [-1.0, 1.0]:
		var n := (xf.basis * Vector3(0, hd, side * h)).normalized()
		for r in rows:
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows
			var col: Color = cols[r % cols.size()]
			var lift := 0.05      # each course laps the one below
			var a := Vector3(0, lerpf(0.0, h, t0) + lift, side * lerpf(hd, 0.0, t0))
			var c := Vector3(0, lerpf(0.0, h, t1), side * lerpf(hd, 0.0, t1))
			b.quad(xf * (a - Vector3(hw, 0, 0)), xf * (a + Vector3(hw, 0, 0)), xf * (c + Vector3(hw, 0, 0)), xf * (c - Vector3(hw, 0, 0)), n, PaperKit.lin(col))
			var under := a - Vector3(0, lift + 0.05, 0)
			b.quad(xf * (under - Vector3(hw, 0, 0)), xf * (under + Vector3(hw, 0, 0)), xf * (a + Vector3(hw, 0, 0)), xf * (a - Vector3(hw, 0, 0)), (xf.basis * Vector3(0, 0, side)).normalized(), PaperKit.lin(col.darkened(0.3)))
	b.box(Vector3(0, h + 0.04, 0), Vector3(hw * 2.0 + 0.06, 0.16, 0.24), xf, (cols[0] as Color).lightened(0.12))
	if ends.r >= 0.0:
		b.skin = was if was != PaperKit.TILES else PaperKit.PLASTER
		for side: float in [-1.0, 1.0]:
			var c := PaperKit.lin(ends)
			b.tri3(xf * Vector3(side * w * 0.5, 0, -d * 0.5), xf * Vector3(side * w * 0.5, 0, d * 0.5), xf * Vector3(side * w * 0.5, h * d / (d + over * 2.0), 0), (xf.basis * Vector3(side, 0, 0)).normalized(), c, c, c)
	b.skin = was


## A hipped roof: four slopes to a short ridge, in courses. `flare` lifts the eaves' corners, as on a temple.
static func hip(b: PaperKit.Builder, xf: Transform3D, w: float, d: float, h: float, cols: Array, ridge := 0.35, rows := 4, flare := 0.0, made := PaperKit.TILES) -> void:
	var was := b.skin
	b.skin = made
	var ring := func(t: float) -> Array:
		var x := lerpf(w * 0.5, w * 0.5 * ridge, t)
		var z := lerpf(d * 0.5, 0.02 if ridge > 0.0 else 0.0, t)
		if ridge <= 0.0:
			x = lerpf(w * 0.5, 0.02, t)
		var y := h * (t if flare <= 0.0 else pow(t, 1.5))
		var up := flare * pow(1.0 - t, 3.0)
		return [Vector3(-x, y + up, -z), Vector3(0, y, -z), Vector3(x, y + up, -z), Vector3(x, y, 0), Vector3(x, y + up, z), Vector3(0, y, z), Vector3(-x, y + up, z), Vector3(-x, y, 0)]
	for r in rows:
		var lo: Array = ring.call(float(r) / rows)
		var hi: Array = ring.call(float(r + 1) / rows)
		var col: Color = cols[r % cols.size()]
		for k in 8:
			var q := (k + 1) % 8
			var n: Vector3 = (lo[q] - lo[k]).cross(hi[k] - lo[k]).normalized()
			if n.y < 0.0:
				n = -n
			b.quad(xf * lo[k], xf * lo[q], xf * hi[q], xf * hi[k], (xf.basis * n).normalized(), PaperKit.lin(col.darkened(0.06 * (k % 2))))
			if r == 0:
				var drop := Vector3(0, 0.16, 0)
				var out: Vector3 = (lo[k] + lo[q]) * Vector3(0.5, 0, 0.5)
				b.quad(xf * (lo[k] - drop), xf * (lo[q] - drop), xf * lo[q], xf * lo[k], (xf.basis * out).normalized(), PaperKit.lin(col.darkened(0.35)))
	b.skin = was


## A window on a wall facing +z of xf: frame, pane, glazing bars and a sill. `lit` panes glow after dark.
static func window(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, frame: Color, lit := true, shutters := Color(-1, 0, 0)) -> void:
	var was := b.skin
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 0, 0.03), Vector3(w + 0.2, h + 0.2, 0.08), xf, frame)
	b.box(Vector3(0, 0, 0.08), Vector3(w, h, 0.04), xf, Color("#ffdf9e") if lit else Color("#4b6f86"), Color(-1, 0, 0), lit)
	b.box(Vector3(0, 0, 0.11), Vector3(0.07, h, 0.03), xf, frame)
	b.box(Vector3(0, 0, 0.11), Vector3(w, 0.07, 0.03), xf, frame)
	b.box(Vector3(0, -h * 0.5 - 0.12, 0.12), Vector3(w + 0.35, 0.09, 0.22), xf, frame.darkened(0.12))
	if shutters.r >= 0.0:
		b.skin = PaperKit.PLANKS
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(side * (w * 0.5 + 0.1 + w * 0.24), 0, 0.07), Vector3(w * 0.46, h + 0.12, 0.08), xf, shutters)
			for k in 3:
				b.box(Vector3(side * (w * 0.5 + 0.1 + w * 0.24), h * (-0.3 + 0.3 * k), 0.12), Vector3(w * 0.38, 0.06, 0.02), xf, shutters.darkened(0.2))
	b.skin = was


static func door(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, col: Color, frame: Color) -> void:
	var was := b.skin
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, h * 0.5, 0.03), Vector3(w + 0.24, h + 0.12, 0.08), xf, frame)
	b.box(Vector3(0, h * 0.5, 0.08), Vector3(w, h, 0.05), xf, col)
	for k in 3:
		b.box(Vector3(0, h * (0.2 + 0.3 * k), 0.12), Vector3(w * 0.7, h * 0.2, 0.02), xf, col.lightened(0.12))
	b.box(Vector3(w * 0.36, h * 0.48, 0.14), Vector3(0.08, 0.08, 0.06), xf, Color("#e8c36a"))
	b.box(Vector3(0, 0.08, 0.35), Vector3(w + 0.6, 0.16, 0.6), xf, frame.darkened(0.1))
	b.skin = was


## The four walls of a building as [turn, half depth, width] so windows can be set round it.
static func faces(w: float, d: float) -> Array:
	return [[0.0, d * 0.5, w], [PI * 0.5, w * 0.5, d], [PI, d * 0.5, w], [-PI * 0.5, w * 0.5, d]]


static func on_wall(xf: Transform3D, face: Array, along: float, y: float) -> Transform3D:
	return xf * Transform3D(Basis(Vector3.UP, face[0]), Vector3.ZERO) * Transform3D(Basis(), Vector3(along, y, face[1]))


## A house: walls, corner stones, windows on every side and floor, a door, a tiled roof and a chimney.
static func house(b: PaperKit.Builder, xf: Transform3D, w: float, d: float, floors: int, wall: Color, tiles: Array, trim: Color, shut := Color(-1, 0, 0), roof_h := 1.8, stone := Color(-1, 0, 0)) -> float:
	var h := floors * 2.3 + 0.4
	var was := b.skin
	b.skin = PaperKit.PLASTER if was == PaperKit.CARD else was
	b.box(Vector3(0, h * 0.5 - 0.6, 0), Vector3(w, h + 1.2, d), xf, wall)
	b.skin = PaperKit.STONE
	var plinth := stone if stone.r >= 0.0 else wall.darkened(0.25)
	b.box(Vector3(0, 0.0, 0), Vector3(w + 0.14, 0.7, d + 0.14), xf, plinth)
	if stone.r >= 0.0:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				for k in int(h / 0.7):
					var big := 0.5 if k % 2 == 0 else 0.34
					b.box(Vector3(x * (w * 0.5 - big * 0.5 + 0.05), 0.6 + k * 0.7, z * (d * 0.5 - big * 0.5 + 0.05)), Vector3(big, 0.42, big), xf, stone)
	b.skin = PaperKit.PLASTER if was == PaperKit.CARD else was
	for f: Array in faces(w, d):
		var n := maxi(int(float(f[2]) / 2.3), 1)
		for fl in floors:
			for k in n:
				var x := (k - (n - 1) * 0.5) * float(f[2]) / n
				if fl == 0 and f[0] == 0.0 and k == n / 2:
					door(b, on_wall(xf, f, x, 0.3), 1.0, 1.75, trim.darkened(0.25), trim)
				else:
					window(b, on_wall(xf, f, x, 1.65 + fl * 2.3), 0.8, 1.1, trim, true, shut)
	gable(b, xf * at(0, h, 0), w, d, roof_h, tiles, 0.45, 5, wall)
	b.skin = PaperKit.STONE if stone.r >= 0.0 else PaperKit.BRICK
	b.box(Vector3(w * 0.28, h + roof_h * 0.75, -d * 0.14), Vector3(0.62, 1.7, 0.62), xf, plinth)
	b.box(Vector3(w * 0.28, h + roof_h * 0.75 + 0.9, -d * 0.14), Vector3(0.78, 0.16, 0.78), xf, plinth.lightened(0.15))
	b.hearths.append([xf * Vector3(w * 0.28, h + roof_h * 0.75 + 1.05, -d * 0.14), 0.8])
	b.skin = was
	return h + roof_h


## A column with a base and a capital, whole or broken off.
static func column(b: PaperKit.Builder, xf: Transform3D, h: float, r: float, col: Color, broken := false) -> void:
	var was := b.skin
	b.skin = PaperKit.GRANITE
	b.box(Vector3(0, 0.12, 0), Vector3(r * 2.7, 0.5, r * 2.7), xf, col.darkened(0.08))
	lathe(b, xf, [[r * 1.2, 0.35], [r, 0.6], [r * 0.86, h]], [col, col.darkened(0.04)], 10, 0.12)
	if broken:
		lathe(b, xf, [[r * 0.86, h], [r * 0.5, h + 0.35], [0.0, h + 0.1]], [col.lightened(0.1)], 10, 0.1)
	else:
		lathe(b, xf, [[r * 0.86, h], [r * 1.25, h + 0.3]], [col], 10)
		b.box(Vector3(0, h + 0.42, 0), Vector3(r * 2.7, 0.26, r * 2.7), xf, col.lightened(0.05))
	b.skin = was


## A string of lights or lanterns hung between two points: a sagging wire and `n` bulbs.
static func festoon(b: PaperKit.Builder, a: Vector3, c: Vector3, sag: float, n: int, cols: Array, size := 0.24, wire := Color("#3a3436")) -> void:
	var was := b.skin
	b.skin = PaperKit.CARD
	var prev := a
	for k in range(1, n * 2 + 1):
		var t := float(k) / (n * 2)
		var p := a.lerp(c, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		strut(b, prev, p, 0.05, wire)
		if k % 2 == 1:
			b.box(p - Vector3(0, size * 0.7, 0), Vector3.ONE * size, I, cols[(k / 2) % cols.size()], Color(-1, 0, 0), true)
		prev = p
	b.skin = was


## Bunting: little triangles on a string.
static func bunting(b: PaperKit.Builder, a: Vector3, c: Vector3, sag: float, n: int, cols: Array) -> void:
	var was := b.skin
	b.skin = PaperKit.CARD
	var way := (c - a).normalized()
	var face := way.cross(Vector3.UP).normalized()
	for k in n:
		var t := (k + 0.5) / n
		var p := a.lerp(c, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var half := a.distance_to(c) / n * 0.42
		var col := PaperKit.lin(cols[k % cols.size()])
		for f: float in [-1.0, 1.0]:
			b.tri3(p - way * half, p + way * half, p + Vector3(0, -half * 2.0, 0) + face * 0.12 * f, face * f, col, col, col)
	b.skin = was


## A slim tree of stacked, ragged cones: a cypress, a poplar or a clipped yew.
static func spire(seed_v: int, h: float, r: float, greens: Array, trunk := Color("#6b4a33"), foot := 0.7) -> Mesh:
	return Boards.column(seed_v, h, r, greens, trunk, foot)


## A broad tree with a twisting trunk and flat clouds of leaves: olive, umbrella pine, acacia, cherry.
static func cloud_tree(seed_v: int, h: float, wide: float, leaves: Array, bark: Color, clouds := 5, flat := 0.42) -> Mesh:
	return Boards.broad(seed_v, h, wide, leaves, bark, clouds, {"flat": flat})


## Heap of stones or gravel.
## A standing crag: a many-sided stump of rock, broken in at the waist, with a cap of moss torn round its rim.
static func crag(b: PaperKit.Builder, xf: Transform3D, size: Vector3, cols: Array, cap: Color, seed_v := 0) -> void:
	var was := b.skin
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7 + 3
	var sides := 9
	var rows: Array = []
	var bulge: Array = []
	for k in sides:
		bulge.append(rng.randf_range(0.86, 1.12))
	for q: Array in [[1.08, 0.0], [0.98, 0.34], [1.02, 0.40], [0.88, 0.74], [0.93, 0.80], [0.84, 0.97], [0.90, 0.965], [0.62, 1.03]]:
		var row: Array = []
		for k in sides:
			var a := TAU * k / sides
			var c := Vector2(cos(a), sin(a))
			c /= pow(pow(absf(c.x), 4.0) + pow(absf(c.y), 4.0), 0.25)      # squarish, to stand close together
			var wide: float = q[0] * bulge[k] * rng.randf_range(0.96, 1.04)
			row.append(xf * Vector3(c.x * size.x * 0.5 * wide, size.y * (q[1] + (rng.randf_range(-0.03, 0.03) if q[1] > 0.0 else 0.0)), c.y * size.z * 0.5 * wide))
		rows.append(row)
	for r in rows.size() - 1:
		b.skin = PaperKit.ROCK if r < 5 else PaperKit.CARD
		for k in sides:
			var e := (k + 1) % sides
			var n: Vector3 = (rows[r + 1][k] - rows[r][k]).cross(rows[r][e] - rows[r][k]).normalized()
			var ink: Color = cols[(k + r) % cols.size()] if r < 5 else cap.lightened(0.16) if r == 5 else cap.darkened(0.05 * (k % 2))
			b.quad(rows[r][k], rows[r][e], rows[r + 1][e], rows[r + 1][k], n, PaperKit.lin(ink))
	var top := Vector3.ZERO
	for v: Vector3 in rows[-1]:
		top += v / sides
	for k in sides:
		var ink := PaperKit.lin(cap.darkened(0.04 * (k % 3)))
		b.tri3(rows[-1][k], rows[-1][(k + 1) % sides], top + xf.basis.y * size.y * 0.01, xf.basis.y.normalized(), ink, ink, ink)
	b.skin = was


static func heap(seed_v: int, r: float, h: float, cols: Array) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var sides := 14
	var turn := rng.randf() * TAU
	var spot := func(k: int, q: Array) -> Vector3:      # gullies run down it, deepest half way
		var a := TAU * k / sides
		var wob: float = 1.0 + (0.10 * sin(a * 3.0 + turn) + 0.07 * sin(a * 7.0 + turn * 2.0)) * (0.5 + float(q[1]) * (1.0 - float(q[1])) * 2.0)
		return Vector3(cos(a) * r * float(q[0]) * wob + 0.12 * r * float(q[1]) * cos(turn), h * float(q[1]), sin(a) * r * float(q[0]) * wob + 0.12 * r * float(q[1]) * sin(turn))
	var profile := [[1.0, -0.12], [0.80, 0.16], [0.55, 0.47], [0.28, 0.82], [0.10, 0.97], [0.0, 1.0]]
	for q in profile.size() - 1:
		for k in sides:
			var p: Array = [spot.call(k, profile[q]), spot.call(k + 1, profile[q]), spot.call(k + 1, profile[q + 1]), spot.call(k, profile[q + 1])]
			var tone := PaperKit.lin((cols[0] as Color).lerp(cols[1 + rng.randi() % (cols.size() - 1)], rng.randf_range(0.1, 0.55)))
			for t: Array in [[p[0], p[1], p[2]], [p[0], p[2], p[3]]]:
				var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
				if n.length() < 0.0001:
					continue
				n = n.normalized() * (1.0 if n.y > 0.0 else -1.0)
				b.tri3(t[0], t[1], t[2], (n + Vector3(t[0].x, h * 0.5, t[0].z).normalized() * 0.6).normalized(), tone, tone, tone)
	for k in 16:      # what has rolled to the foot of it
		var a := rng.randf() * TAU
		var far := rng.randf_range(0.80, 1.22) * r
		var s := rng.randf_range(0.10, 0.26) * clampf(r, 0.6, 1.5)
		b.box(Vector3.ZERO, Vector3(s, s * 0.8, s * 1.3), Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), Vector3(cos(a) * far, maxf(h * (0.9 - far / r) * 0.8, 0.0) + s * 0.25, sin(a) * far)), (cols[rng.randi() % cols.size()] as Color).lightened(0.08))
	var m := b.mesh()
	m.set_meta("grit", true)
	return m


## A block of stone hewn flat on every side: a ball cut by planes, its arrises worn pale. `tops` are the colours of what lies on it
## (sand, snow, turf) and `cols` of the stone itself.
static func rock(seed_v: int, r: float, h: float, tops: Array, cols: Array, skin := PaperKit.ROCK, hot := 0) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	hewn(b, seed_v, Vector3(r, h * 1.15, r * 0.85), [-0.32, 0.12, 0.55, 0.95, 1.30, PI * 0.5], tops, cols, skin, hot, 0.05 * h)
	return b.mesh()


## `rows` are the heights, as angles, of the rings it is drawn with; all the way from pole to pole makes one that can roll.
## `hot` cracks run over it with fire showing in them.
static func hewn(b: PaperKit.Builder, seed_v: int, size: Vector3, rows: Array, tops: Array, cols: Array, skin := PaperKit.ROCK, hot := 0, lift := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var planes: Array = [[Vector3(rng.randf_range(-0.3, 0.3), 1.0, rng.randf_range(-0.3, 0.3)).normalized(), rng.randf_range(0.80, 0.92)]]
	for k in 7:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / 7.0
		planes.append([Vector3(cos(a), rng.randf_range(-0.05, 0.35), sin(a)).normalized(), rng.randf_range(0.70, 0.95)])
	for k in 4:
		var a := TAU * (k + rng.randf()) / 4.0
		planes.append([Vector3(cos(a), rng.randf_range(0.9, 1.4), sin(a)).normalized(), rng.randf_range(0.80, 0.98)])
	if float(rows[0]) < -1.0:
		for k in 5:
			var a := TAU * (k + rng.randf()) / 5.0
			planes.append([Vector3(cos(a), rng.randf_range(-1.6, -0.7), sin(a)).normalized(), rng.randf_range(0.80, 0.95)])
	var cut := func(way: Vector3) -> Array:      # where the stone's skin is that way, and how sharp an edge
		var first := 9.0
		var second := 9.0
		for q: Array in planes:
			var d: float = way.dot(q[0])
			if d > 0.05:
				var far := float(q[1]) / d
				if far < first:
					second = first
					first = far
				elif far < second:
					second = far
		first = minf(first, 1.15)
		return [way * first * size + Vector3(0, lift, 0), 1.0 - smoothstep(0.0, 0.10, second - first)]
	var sides := 11
	var rings: Array = []
	for up: float in rows:
		var row: Array = []
		for k in sides:
			var a := TAU * (k + 0.5 * (rings.size() % 2)) / sides
			row.append(cut.call(Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))))
		rings.append(row)
	var was := b.skin
	var skin_of: Array = []
	for q in rings.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			var lo: Array = rings[q]
			var hi: Array = rings[q + 1]
			var pair := [[lo[k], lo[j], hi[k]], [lo[j], hi[j], hi[k]]] if q % 2 == 0 else [[lo[k], lo[j], hi[j]], [lo[k], hi[j], hi[k]]]
			for t: Array in pair:
				var n: Vector3 = (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0])
				if n.length() < 0.0001:
					continue
				n = n.normalized()
				if n.dot(t[0][0] + t[1][0] + t[2][0]) < 0.0:
					n = -n
				var on_top := n.y > 0.80
				b.skin = PaperKit.CARD if on_top and not tops.is_empty() else skin
				# One tone to each hewn face, picked by the way it looks.
				var pick := int(absf(n.x * 3.7 + n.z * 5.3 + 9.0))
				var tone: Color = tops[pick % tops.size()] if on_top and not tops.is_empty() else cols[pick % cols.size()]
				var foot := 0.18 if lift > 0.0 else 0.0
				var inks: Array = t.map(func(c: Array) -> Color: return PaperKit.lin(tone.lightened(0.16 * float(c[1])).darkened(foot * (1.0 - smoothstep(-0.1, 0.35, (c[0] as Vector3).y / size.y)))))
				b.tri3(t[0][0], t[1][0], t[2][0], n, inks[0], inks[1], inks[2])
				if hot > 0:
					skin_of.append([t[0][0], t[1][0], t[2][0]])
	b.skin = PaperKit.CARD
	var heart := Vector3(0, lift, 0)
	var on_skin := func(way: Vector3) -> Vector3:
		var to := (way * size).normalized()
		for t: Array in skin_of:
			var hit: Variant = Geometry3D.ray_intersects_triangle(heart, to, t[0], t[1], t[2])
			if hit != null:
				return heart + (hit - heart) * 1.012
		return cut.call(way)[0]
	for k in hot:
		var up := asin(clampf(1.0 - 2.0 * (k + 0.5) / hot, -0.95, 0.95)) if float(rows[0]) < -1.0 else rng.randf_range(0.1, 1.2)
		var turn := k * 2.39996 + rng.randf() * 0.6
		var way := Vector3(cos(turn) * cos(up), sin(up), sin(turn) * cos(up))
		var on := way.cross(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5)).normalized()
		var steps := 5
		var line: Array = []
		for q in steps + 1:
			line.append([way, on])
			on = (on - way * on.dot(way)).normalized().rotated(way, rng.randf_range(-0.9, 0.9))
			way = (way + on * 0.17).normalized()
		for coat in 2:      # a red-hot lip, and the fire itself inside it
			for q in steps:
				var ends: Array = []
				for e in 2:
					var it: Array = line[q + e]
					var wide: float = [0.085, 0.040][coat] * sin(PI * clampf((q + e + 0.35) / (steps + 0.7), 0.0, 1.0))
					var across: Vector3 = (it[0] as Vector3).cross(it[1]).normalized() * wide
					for s: float in [-1.0, 1.0]:
						ends.append((on_skin.call(((it[0] as Vector3) + across * s).normalized()) as Vector3) * (1.0 + 0.008 * coat))
				var glow := PaperKit.lin([Color("#a82408"), Color("#ffb43a")][coat], 0.0)
				var end_glow := PaperKit.lin([Color("#a82408"), Color("#ff7a1e")][coat], 0.0)
				var n: Vector3 = (line[q][0] as Vector3)
				b.quad4(ends[0], ends[1], ends[3], ends[2], n, glow if q > 0 else end_glow, glow if q > 0 else end_glow, glow if q < steps - 1 else end_glow, glow if q < steps - 1 else end_glow)
	b.skin = was


## A person about 1.75 m tall. `how`: see Folk.add.
static func person(b: PaperKit.Builder, xf: Transform3D, coat: Color, legs := Color("#3b4252"), skin := Color("#e8bf98"), hat := Color(-1, 0, 0), how := {}) -> void:
	var own := {} if hat.r < 0.0 else {"hat_col": hat}
	own.merge(how, true)
	Folk.add(b, xf, coat, legs, skin, own)


## Low springy tufts that grow together: heather, lavender, flowers, moss.
static func clump(seed_v: int, r: float, h: float, cols: Array, n := 7) -> Mesh:
	return Boards.shrub(seed_v, r, h, cols, n)


## A small open boat, painted, lying along z with its bow at +z. Floats with its waterline at 0.
static func boat(seed_v: int, long: float, hull: Color, trim: Color, cabin := false) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.wear = 0.55
	b.skin = PaperKit.PLANKS
	var wide := long * 0.32
	var ribs: Array = []
	var n := 9
	for k in n:
		var t := float(k) / (n - 1)
		var w := wide * 0.5 * (pow(sin(PI * clampf(t * 0.62 + 0.30, 0.0, 1.0)), 0.7) if t < 1.0 else 0.0)
		var sheer := 0.55 + 0.55 * pow(absf(t - 0.35) * 1.5, 2.0)
		ribs.append([w, sheer, (t - 0.5) * long])
	for k in n - 1:
		var p: Array = ribs[k]
		var q: Array = ribs[k + 1]
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * p[0] * 0.6, -0.5, p[2])
			var c := Vector3(s * q[0] * 0.6, -0.5, q[2])
			var d := Vector3(s * q[0], q[1], q[2])
			var e := Vector3(s * p[0], p[1], p[2])
			var face := Vector3(s, 0.1, 0)
			b.quad(a, c, d.lerp(c, 0.25), e.lerp(a, 0.25), face, PaperKit.lin(hull.darkened(0.06 * (k % 2))))
			b.quad(e.lerp(a, 0.25), d.lerp(c, 0.25), d, e, face, PaperKit.lin(trim))
			b.quad(e, d, Vector3(d.x * 0.86, d.y, d.z), Vector3(e.x * 0.86, e.y, e.z), Vector3.UP, PaperKit.lin(trim.lightened(0.15)))
			b.quad(Vector3(e.x * 0.86, e.y, e.z), Vector3(d.x * 0.86, d.y, d.z), Vector3(d.x * 0.7, 0.1, d.z), Vector3(e.x * 0.7, 0.1, e.z), -face, PaperKit.lin(hull.darkened(0.3)))
		b.quad(Vector3(-p[0] * 0.7, 0.1, p[2]), Vector3(p[0] * 0.7, 0.1, p[2]), Vector3(q[0] * 0.7, 0.1, q[2]), Vector3(-q[0] * 0.7, 0.1, q[2]), Vector3.UP, PaperKit.lin([Color("#a87a4c"), Color("#9a6d42")][k % 2]))
	b.box(Vector3(0, 0.4, -long * 0.44), Vector3(ribs[0][0] * 1.9, 0.9, 0.12), I, hull)
	for z: float in [-0.24, 0.02, 0.24]:
		if not cabin or z < -0.1:
			b.box(Vector3(0, 0.42, z * long), Vector3(wide * 0.8, 0.1, 0.32), I, Color("#c29a6d"))
	if cabin:
		b.box(Vector3(0, 0.95, long * 0.02), Vector3(wide * 0.56, 1.3, long * 0.24), I, Color("#e2dac8"), trim)
		b.box(Vector3(0, 1.2, long * 0.142), Vector3(wide * 0.44, 0.4, 0.04), I, Color("#4b6f86"))
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * wide * 0.285, 1.2, long * 0.02), Vector3(0.04, 0.4, long * 0.14), I, Color("#4b6f86"))
		strut(b, Vector3(0, 1.5, -long * 0.06), Vector3(0, 3.4, -long * 0.08), 0.09, Color("#8a5a3b"))
		strut(b, Vector3(0, 3.3, -long * 0.08), Vector3(0, 1.2, long * 0.46), 0.03, Color("#3a3436"))
	else:
		for s: float in [-1.0, 1.0]:
			strut(b, Vector3(s * wide * 0.2, 0.6, -long * 0.3), Vector3(s * wide * 0.36, 0.62, long * 0.25), 0.07, Color("#d8ae74"))
			b.box(Vector3(s * wide * 0.37, 0.62, long * 0.3), Vector3(0.22, 0.05, 0.5), I, Color("#d8ae74"))
	return b.mesh()


## Long leaves arching out from the middle: ferns, bananas, palms' heads. `up` is how high they climb before they droop.
static func fronds(b: PaperKit.Builder, xf: Transform3D, seed_v: int, n: int, long: float, wide: float, up: float, cols: Array, droop := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.2, 0.2)
		var l := long * rng.randf_range(0.78, 1.1)
		var rise := up * rng.randf_range(0.7, 1.2)
		var way := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var col: Color = cols[k % cols.size()]
		var last: Array = []
		for q in 5:
			var t := q / 4.0
			var w := wide * 0.5 * sin(PI * clampf(0.12 + t * 0.88, 0.0, 1.0))
			var mid := way * l * (t * (1.0 - 0.12 * t)) + Vector3.UP * (rise * sin(PI * 0.62 * t) * 1.1 - droop * t * t * rise * 0.9)
			var fold := Vector3.DOWN * w * 0.45
			var row := [mid - side * w + fold, mid, mid + side * w + fold]
			if q > 0:
				var n0: Vector3 = (Vector3.UP - side * 0.4 - way * 0.2).normalized()
				var n1: Vector3 = (Vector3.UP + side * 0.4 - way * 0.2).normalized()
				b.quad(xf * last[0], xf * last[1], xf * row[1], xf * row[0], (xf.basis * n0).normalized(), PaperKit.lin(col))
				b.quad(xf * last[1], xf * last[2], xf * row[2], xf * row[1], (xf.basis * n1).normalized(), PaperKit.lin(col.lightened(0.12)))
			last = row


## A rough block of cut stone, a little out of true, with a paler top.
static func block(b: PaperKit.Builder, xf: Transform3D, size: Vector3, col: Color, seed_v := 0, made := PaperKit.ROCK) -> void:
	var was := b.skin
	b.skin = made
	var tilt := Transform3D(Basis(Vector3.UP, 0.05 * sin(seed_v * 2.3)) * Basis(Vector3.BACK, 0.02 * cos(seed_v * 1.7)), Vector3.ZERO)
	b.box(Vector3.ZERO, size, xf * tilt, col.darkened(0.06 * (seed_v % 3)), col.lightened(0.08))
	b.skin = was


static var _print: Font

## Words cut out of card and stuck on: their middle at the origin of xf, facing its +z.
static func letters(b: PaperKit.Builder, xf: Transform3D, text: String, high: float, col: Color, deep := 0.08) -> void:
	if _print == null:
		_print = load("res://assets/fonts/Tomorrow-Black.ttf")
	var t := TextMesh.new()
	t.font = _print
	t.text = text
	t.font_size = 32
	t.pixel_size = high / 23.0
	t.curve_step = 6.0
	t.depth = 0.0
	var a := t.get_mesh_arrays()
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
		return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := (xf.basis * Vector3.BACK).normalized()
	for coat in 2:      # a dark sheet behind, a little to one side, so that the letters stand off the board
		var ink := PaperKit.lin(col if coat else col.darkened(0.62))
		var off := Vector3(0, 0, deep) if coat else Vector3(high * 0.06, -high * 0.06, deep * 0.5)
		for k in range(0, i.size() if i.size() > 0 else v.size(), 3):
			var p: Array = [k, k + 1, k + 2] if i.is_empty() else [i[k], i[k + 1], i[k + 2]]
			if v[p[0]].z < -0.0001:
				continue
			b.tri3(xf * (v[p[0]] + off), xf * (v[p[1]] + off), xf * (v[p[2]] + off), n, ink, ink, ink)


## A thick roof of thatch, eaves w by d and h high, laid in courses with ragged lower edges. ridge is how much of the length the
## ridge keeps: 1 for a gable, less for a hipped roof, 0 for a point.
static func thatch(b: PaperKit.Builder, xf: Transform3D, w: float, d: float, h: float, cols: Array, ridge := 0.7, courses := 4, thick := 0.3) -> void:
	var was: float = b.skin
	b.skin = PaperKit.THATCH
	var rng := RandomNumberGenerator.new()
	rng.seed = int(w * 71.0 + d * 13.0) + 5
	for side in 4:
		var ends := side % 2 == 1
		if ends and ridge > 0.98:
			continue
		var turn := xf * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		var half := (d if ends else w) * 0.5
		var out := (w if ends else d) * 0.5
		var up_half := 0.0 if ends else half * ridge
		var up_out := out * ridge if ends else 0.0
		var nn := Vector3(0, out - up_out, h).normalized()
		var many := maxi(3, int(half * 2.0 / 1.15))
		for r in courses:
			var tone: Color = cols[r % cols.size()]
			var low := r / float(courses)
			var top := minf((r + 1.0) / courses + 0.05, 1.0)
			var spot := func(u: float, t: float, lift: float) -> Vector3:
				return Vector3(u * lerpf(half, up_half, t), h * t, lerpf(out, up_out, t)) + nn * lift
			var rag: Array = []
			for k in many + 1:
				rag.append(low - (rng.randf_range(0.0, 0.32) / courses if k > 0 and k < many else 0.1 / courses))
			for k in many:
				var u0 := -1.0 + 2.0 * k / many
				var u1 := -1.0 + 2.0 * (k + 1) / many
				var c := PaperKit.lin(tone.darkened(0.05 * ((k * 3 + r) % 4)))
				var under := PaperKit.lin(tone.darkened(0.42))
				var a: Vector3 = spot.call(u0, rag[k], thick)
				var e: Vector3 = spot.call(u1, rag[k + 1], thick)
				b.quad(turn * a, turn * e, turn * (spot.call(u1, top, 0.05) as Vector3), turn * (spot.call(u0, top, 0.05) as Vector3), turn.basis * nn, c)
				b.quad(turn * (spot.call(u0, rag[k] + 0.02, -0.04) as Vector3), turn * (spot.call(u1, rag[k + 1] + 0.02, -0.04) as Vector3), turn * e, turn * a, turn.basis * Vector3(0, -0.5, 0.86), under)
	if ridge > 0.02:      # a cap along the ridge, pegged down with crossed sticks
		var long := w * ridge * 0.5 + 0.25
		for s: float in [-1.0, 1.0]:
			b.quad(xf * Vector3(-long, h - 0.55, s * 0.85), xf * Vector3(long, h - 0.55, s * 0.85), xf * Vector3(long, h + 0.42, 0), xf * Vector3(-long, h + 0.42, 0), xf.basis * Vector3(0, 0.6, s * 0.8), PaperKit.lin((cols[1] as Color).darkened(0.22)))
		b.skin = PaperKit.CARD
		for k in int(long * 2.0 / 1.3):
			for s: float in [-1.0, 1.0]:
				strut(b, xf * Vector3(-long + 0.7 + k * 1.3, h - 0.1, s * 0.62), xf * Vector3(-long + 1.2 + k * 1.3, h + 0.85, -s * 0.28), 0.09, Color("#6b5240"))
	else:
		b.skin = PaperKit.CARD
		lathe(b, xf * at(0, h + 0.05, 0), [[0.34, 0.0], [0.4, 0.34], [0.0, 0.66]], [Color("#6b5240")], 7)
	b.skin = was


## A piece of wall w wide, h high and deep thick with a round-headed way through it: span wide, straight up to spring. Its foot is
## at the origin and it faces along z. sharp makes the head pointed; back leaves out the far side where nobody sees it.
static func arch(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, deep: float, span: float, spring: float, col: Color, reveal := Color(-1, 0, 0), sharp := 0.0, cuts := 8, back := true) -> void:
	var c := PaperKit.lin(col)
	var inner := PaperKit.lin(reveal if reveal.r >= 0.0 else col.darkened(0.22))
	var half := span * 0.5
	var line: Array = [Vector2(-half, 0.0)]
	for k in cuts + 1:
		var t := PI * k / cuts
		line.append(Vector2(-cos(t) * half, spring + sin(t) * half * (1.0 + sharp * sin(t))))
	line.append(Vector2(half, 0.0))
	for s: float in ([-1.0, 1.0] if back else [1.0]):
		var z := s * deep * 0.5
		var nn := xf.basis * Vector3(0, 0, s)
		for e: float in [-1.0, 1.0]:
			b.quad(xf * Vector3(e * w * 0.5, 0, z), xf * Vector3(e * half, 0, z), xf * Vector3(e * half, h, z), xf * Vector3(e * w * 0.5, h, z), nn, c)
		for k in range(1, line.size() - 2):
			var p: Vector2 = line[k]
			var q: Vector2 = line[k + 1]
			b.quad(xf * Vector3(p.x, p.y, z), xf * Vector3(q.x, q.y, z), xf * Vector3(q.x, h, z), xf * Vector3(p.x, h, z), nn, c)
	for k in line.size() - 1:
		var p: Vector2 = line[k]
		var q: Vector2 = line[k + 1]
		var n2 := Vector2(-(q.y - p.y), q.x - p.x).normalized() * -1.0
		b.quad(xf * Vector3(p.x, p.y, -deep * 0.5), xf * Vector3(q.x, q.y, -deep * 0.5), xf * Vector3(q.x, q.y, deep * 0.5), xf * Vector3(p.x, p.y, deep * 0.5), xf.basis * Vector3(n2.x, n2.y, 0), inner)
	b.quad(xf * Vector3(-w * 0.5, h, -deep * 0.5), xf * Vector3(w * 0.5, h, -deep * 0.5), xf * Vector3(w * 0.5, h, deep * 0.5), xf * Vector3(-w * 0.5, h, deep * 0.5), xf.basis * Vector3.UP, c)
	for e: float in [-1.0, 1.0]:
		b.quad(xf * Vector3(e * w * 0.5, 0, -deep * 0.5), xf * Vector3(e * w * 0.5, 0, deep * 0.5), xf * Vector3(e * w * 0.5, h, deep * 0.5), xf * Vector3(e * w * 0.5, h, -deep * 0.5), xf.basis * Vector3(e, 0, 0), c)


## The stones round the head of such an arch, standing a little proud of the wall. at_z is the face of the wall.
static func voussoirs(b: PaperKit.Builder, xf: Transform3D, span: float, spring: float, at_z: float, col: Color, broad := 0.36, n := 9, sharp := 0.0) -> void:
	var half := span * 0.5 + broad * 0.5
	for k in n:
		var t := PI * (k + 0.5) / n
		var tone := col.darkened(0.07 * (k % 2)) if k != n / 2 else col.lightened(0.08)
		var more := 1.25 if k == n / 2 else 1.0
		b.box(Vector3.ZERO, Vector3(broad * more, PI * half / n * 0.94, 0.16 + 0.06 * more), xf * Transform3D(Basis(Vector3.BACK, PI - t), Vector3(-cos(t) * half, spring + sin(t) * half * (1.0 + sharp * sin(t)), at_z)), tone)


## Where plaster has come off a wall: an uneven patch of the brick behind it, with a pale broken rim. at faces out of the wall.
static func bare_patch(b: PaperKit.Builder, at_: Transform3D, r: float, seed_v: int, brick := Color("#b0705a"), rim := Color("#e4d9c4")) -> void:
	var was: float = b.skin
	var n := (at_.basis * Vector3.BACK).normalized()
	for coat in 2:
		b.skin = PaperKit.PLASTER if coat == 0 else PaperKit.BRICK
		var c := PaperKit.lin(rim if coat == 0 else brick)
		var spot := func(k: int) -> Vector3:
			var a := TAU * (k % 9) / 9.0
			var far := r * (0.78 + 0.26 * sin((k % 9) * 2.4 + seed_v * 1.7) + 0.14 * sin((k % 9) * 4.1 + seed_v)) + (0.09 if coat == 0 else 0.0)
			return at_ * Vector3(cos(a) * far * 1.25, sin(a) * far * 0.8, 0.025 + 0.02 * coat)
		for k in 9:
			b.tri3(at_ * Vector3(0, 0, 0.025 + 0.02 * coat), spot.call(k), spot.call(k + 1), n, c, c, c)
	b.skin = was


## One of the beasts cast in bronze or cut in stone: its shape, in one colour and one material.
static func cast(b: PaperKit.Builder, xf: Transform3D, beast: String, col: Color, made := PaperKit.GRANITE) -> void:
	var arr := (load("res://assets/models/beasts/%s.res" % beast) as Mesh).surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(vs.size()))
	var was: float = b.skin
	b.skin = made
	for k in range(0, idx.size(), 3):
		var c := PaperKit.lin(col.darkened(0.04 * ((k / 3) % 3)))
		b.tri3(xf * vs[idx[k]], xf * vs[idx[k + 1]], xf * vs[idx[k + 2]], (xf.basis * (ns[idx[k]] + ns[idx[k + 1]] + ns[idx[k + 2]])).normalized(), c, c, c)
	b.skin = was
