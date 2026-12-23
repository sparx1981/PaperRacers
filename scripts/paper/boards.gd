class_name Boards
extends RefCounted
## Trees built the way a model maker would: sheets of thick corrugated board, cut to leaf shapes, printed and stacked on
## branches. Their cut edges show the flute. Drawn with shaders/leafcard.gdshader, which reads what each face is from COLOR.a.

const LEAF := 1.0        # one big leaf, with a rib and veins
const PRINT := 0.75      # a sheet printed and embossed with many small leaves
const EDGE := 0.5        # a cut edge
const BARK := 0.25
const KRAFT := Color("#d9b98a")

static var grit: Material           # heaps of stones and earth: what the gravel beside the road is drawn with
static var worn: ShaderMaterial     # machines that have done some work: any mesh from a Builder with `wear`
static var mat: ShaderMaterial      # made in main.gd, which also hands it the weather


## What a mesh should be drawn with: this material if it was built here, or else the one offered.
static func skin(mesh: Mesh, other: Material) -> Material:
	if worn and mesh and mesh.has_meta("worn"):
		return worn
	if grit and mesh and mesh.has_meta("grit"):
		return grit
	return mat if mesh and mesh.has_meta("board") else other


var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var rng := RandomNumberGenerator.new()


func _init(seed_v := 1) -> void:
	rng.seed = seed_v


func tri(p: Array, nn: Vector3, col: Array, uv: Array) -> void:
	var order := [0, 2, 1] if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(nn) > 0.0 else [0, 1, 2]
	for k: int in order:
		v.append(p[k])
		n.append(nn)
		c.append(col[k])
		u.append(uv[k])


## A tapering limb from a to e.
func limb(a: Vector3, e: Vector3, ra: float, re: float, cols: Array, sides := 5) -> void:
	var up := (e - a).normalized()
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var z := up.cross(x)
	for k in sides:
		var p := x * cos(TAU * k / sides) + z * sin(TAU * k / sides)
		var q := x * cos(TAU * (k + 1) / sides) + z * sin(TAU * (k + 1) / sides)
		var t := PaperKit.lin(cols[k % cols.size()], BARK)
		var nn := (p + q).normalized()
		tri([a + p * ra, a + q * ra, e + q * re], nn, [t, t, t], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		tri([a + p * ra, e + q * re, e + p * re], nn, [t, t, t], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


## One unbroken trunk or bough along a smooth curve: `line` is [place, radius] for each point it goes through.
func trunk(line: Array, cols: Array, sides := 7, cuts := 4) -> void:
	var rings: Array = []
	var last := line.size() - 1
	for k in last:
		for j in cuts + (1 if k == last - 1 else 0):
			var t := j / float(cuts)
			var before: Vector3 = line[k - 1][0] if k > 0 else line[0][0] * 2.0 - line[1][0]
			var after: Vector3 = line[k + 2][0] if k + 2 <= last else line[last][0] * 2.0 - line[last - 1][0]
			rings.append([(line[k][0] as Vector3).cubic_interpolate(line[k + 1][0], before, after, t), lerpf(line[k][1], line[k + 1][1], t)])
	var x := Vector3.RIGHT
	var prev: Array = []
	for k in rings.size():
		var way: Vector3 = (rings[mini(k + 1, rings.size() - 1)][0] - rings[maxi(k - 1, 0)][0]).normalized()
		x = (x - way * x.dot(way)).normalized()       # carried along, so that it never twists
		var z := way.cross(x)
		var ring: Array = []
		for q in sides + 1:
			var out := x * cos(TAU * q / sides) + z * sin(TAU * q / sides)
			ring.append([rings[k][0] + out * rings[k][1], out])
		for q in (sides if k > 0 else 0):
			var t := PaperKit.lin(cols[q % cols.size()], BARK)
			var nn: Vector3 = (prev[q][1] + prev[q + 1][1]).normalized()
			tri([prev[q][0], prev[q + 1][0], ring[q + 1][0]], nn, [t, t, t], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			tri([prev[q][0], ring[q + 1][0], ring[q][0]], nn, [t, t, t], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		prev = ring


## One sheet of board lying across the y axis of xf, cut into `points` leaves of length r.
##   notch  how deep the cuts between them go (1 not at all)
##   belly  how wide each leaf is where it is widest, next to the space it has
##   thick, droop (how far the tips hang), shade (light at the middle, where the sheet above keeps the sun off)
func sheet(xf: Transform3D, r: float, points: int, tone: Color, how := {}) -> void:
	var notch: float = how.get("notch", 0.5)
	var belly: float = how.get("belly", 0.7)
	var thick: float = how.get("thick", 0.3)
	var droop: float = how.get("droop", 0.25)
	var shade: float = how.get("shade", 0.6)
	var face: float = how.get("face", LEAF)
	var ragged: float = how.get("ragged", 0.12)
	var fold: float = how.get("fold", 0.34) if face > 0.9 else 0.10
	var rim: Array = []      # [point, uv, colour] round the edge: notch, belly, tip, belly, notch...
	var step := TAU / points
	var spread := []
	for k in points:
		spread.append((k + rng.randf_range(-ragged, ragged)) * step)
	var at := func(a: float, far: float) -> Vector3:
		return Vector3(cos(a) * far * r, -droop * far * far, sin(a) * far * r)
	for k in points:
		var here: float = spread[k]
		var last: float = spread[k - 1] - (TAU if k == 0 else 0.0)
		var next: float = spread[(k + 1) % points] + (TAU if k == points - 1 else 0.0)
		var long := 1.0 + rng.randf_range(-ragged, ragged)
		var wide := lerpf(notch, 1.0, 0.52)
		rim.append([at.call((here + last) * 0.5, notch), Vector2(1, notch * 0.8)])
		rim.append([at.call(here - (here - last) * 0.5 * belly, wide * long), Vector2(1, 0.7)])
		rim.append([at.call(here, long), Vector2(0, 1)])
		rim.append([at.call(here + (next - here) * 0.5 * belly, wide * long), Vector2(1, 0.7)])
	var b := xf.basis
	var top := xf * Vector3(0, 0.0, 0)
	var middle := PaperKit.lin(tone.darkened(1.0 - shade), face)
	var light := PaperKit.lin(tone.lightened(0.07), face)
	var dark := PaperKit.lin(tone.darkened(0.13), face)
	var count := rim.size()
	var run := rng.randf()
	var under := (b * Vector3.DOWN).normalized() * thick
	var cut := PaperKit.lin(KRAFT.lerp(tone, 0.10), EDGE)
	for k in count:
		var p: Vector3 = xf * (rim[k][0] as Vector3)
		var q: Vector3 = xf * (rim[(k + 1) % count][0] as Vector3)
		var side := k % 4      # 0 and 1 before the tip, 2 and 3 after it
		var tilt := (q - p).normalized() * fold * (1.0 if side < 2 else -1.0)
		var nn := (b * Vector3.UP).normalized()
		nn = (nn - (nn.cross(p - top).normalized()) * fold * (1.0 if side < 2 else -1.0) + ((p + q) * 0.5 - top).normalized() * 0.12).normalized() if face > 0.9 else (nn + ((p + q) * 0.5 - top).normalized() * 0.12 + tilt * 0.3).normalized()
		var col := light if side < 2 else dark
		tri([top, p, q], nn, [middle, col, col], [Vector2(0, 0), rim[k][1], rim[(k + 1) % count][1]])
		var out := (q - p).cross(under).normalized()
		if out.dot((p + q) * 0.5 - top) < 0.0:
			out = -out
		var long := p.distance_to(q) / (thick * 1.15)
		var a := Vector2(run, 0)
		var e := Vector2(run + long, 0)
		tri([p, q, q + under], out, [cut, cut, cut], [a, e, Vector2(e.x, 1)])
		tri([p, q + under, p + under], out, [cut, cut, cut], [a, Vector2(e.x, 1), Vector2(run, 1)])
		run += long


## A creeper hanging from p: leaves threaded on a string.
func creeper(p: Vector3, long: float, cols: Array) -> void:
	var y := 0.0
	var k := 0
	while y < long:
		var a := k * 2.2 + p.x
		var out := Vector3(cos(a), 0, sin(a)) * 0.26
		var side := Vector3(-sin(a), 0, cos(a)) * 0.13
		var t := PaperKit.lin(cols[k % cols.size()], LEAF)
		var from := p - Vector3(0, y, 0)
		for s: float in [-1.0, 1.0]:
			for f: float in [-1.0, 1.0]:
				tri([from, from + out * 0.55 + side * s - Vector3(0, 0.12, 0), from + out - Vector3(0, 0.34, 0)], (Vector3.UP + out + side * s * 2.0).normalized() * f, [t, t, t], [Vector2(0, 0), Vector2(1, 0.6), Vector2(0, 1)])
		y += 0.36
		k += 1


func mesh() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.set_meta("board", true)
	return m


static func _lying(at: Vector3, yaw: float, lean := Vector3.ZERO) -> Transform3D:
	var up := (Vector3.UP + lean).normalized()
	var x := Vector3(cos(yaw), 0, sin(yaw))
	var z := x.cross(up).normalized()
	return Transform3D(Basis(up.cross(z).normalized(), up, z), at)


## A broad tree: boughs, each holding two sheets of printed leaves, and one on top of all.
static func broad(seed_v: int, h: float, wide: float, leaves: Array, bark: Color, boughs := 5, how := {}) -> Mesh:
	var b := Boards.new(seed_v)
	var knee := Vector3(b.rng.randf_range(-0.3, 0.3), h * 0.45, b.rng.randf_range(-0.3, 0.3))
	var wood := [bark, bark.darkened(0.18), bark.lightened(0.08)]
	var thick: float = how.get("thick", 0.26)
	var hang: float = how.get("flat", 0.5) * 0.55
	var face: float = how.get("face", PRINT)
	var notch: float = how.get("notch", 0.70)
	b.limb(Vector3(0, -0.3, 0), knee, 0.28, 0.2, wood, 6)
	for k in boughs:
		var a := TAU * k / boughs + b.rng.randf_range(-0.35, 0.35)
		var out := Vector3(cos(a), 0, sin(a))
		var p := out * wide * 0.56 + Vector3(0, h * b.rng.randf_range(0.66, 0.82), 0)
		b.limb(knee, p, 0.13, 0.07, wood, 4)
		var r := wide * b.rng.randf_range(0.54, 0.66)
		var tone: Color = leaves[k % leaves.size()]
		b.sheet(_lying(p, a, out * 0.16), r, 7, tone.darkened(0.16), {"face": face, "notch": notch, "belly": 0.8, "thick": thick, "droop": r * hang, "shade": 0.42})
		b.sheet(_lying(p + Vector3(0, thick * 1.25, 0) - out * r * 0.12, a + 0.5, out * 0.1), r * 0.62, 6, tone, {"face": face, "notch": notch, "belly": 0.8, "thick": thick, "droop": r * 0.12, "shade": 0.8})
	var last: Color = leaves[b.rng.randi() % leaves.size()]
	b.limb(knee, Vector3(0, h * 0.94, 0), 0.14, 0.07, wood, 4)
	b.sheet(_lying(Vector3(0, h * 0.92, 0), 0.3), wide * 0.6, 8, last.darkened(0.06), {"face": face, "notch": notch, "belly": 0.8, "thick": thick, "droop": wide * hang * 0.5, "shade": 0.5})
	b.sheet(_lying(Vector3(0, h * 0.92 + thick * 1.35, 0), 0.9), wide * 0.36, 6, last.lightened(0.08), {"face": face, "notch": notch, "belly": 0.8, "thick": thick, "droop": wide * 0.06, "shade": 1.0})
	return b.mesh()


## A giant of the jungle: fins at its foot, a tall pale trunk, flat storeys of great cut leaves, and creepers.
static func giant(seed_v: int, h: float, wide: float, leaves: Array, bark: Color) -> Mesh:
	var b := Boards.new(seed_v)
	var wood := [bark, bark.darkened(0.16), bark.lightened(0.07), bark.darkened(0.08)]
	var top := Vector3(b.rng.randf_range(-0.4, 0.4), h, b.rng.randf_range(-0.4, 0.4))
	b.limb(Vector3(0, -0.3, 0), top, 0.5, 0.26, wood, 8)
	for q in 5:
		var a := TAU * q / 5.0 + seed_v
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP) * 0.13
		for s: float in [-1.0, 1.0]:
			var t := PaperKit.lin(wood[0] if s > 0.0 else wood[1], BARK)
			b.tri([way * 0.3 + side * s + Vector3(0, 2.4, 0), way * 1.9 + side * s - Vector3(0, 0.3, 0), way * 0.2 + side * s - Vector3(0, 0.3, 0)], side.normalized() * s, [t, t, t], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	# Storeys: [how many, how far out, how high, size, points]
	var k := 0
	for ring: Array in [[5, 0.72, -1.0, 0.62, 7], [4, 0.40, -0.1, 0.56, 7], [1, 0.0, 0.75, 0.62, 8]]:
		for q in int(ring[0]):
			var a: float = TAU * (q + b.rng.randf_range(-0.2, 0.2)) / ring[0] + ring[1] * 3.0
			var out := Vector3(cos(a), 0, sin(a))
			var p: Vector3 = top + out * wide * ring[1] + Vector3(0, ring[2] + b.rng.randf_range(-0.3, 0.3), 0)
			if ring[1] > 0.0:
				b.limb(top - Vector3(0, 1.6, 0), p, 0.15, 0.07, wood, 4)
			var r: float = wide * ring[3] * b.rng.randf_range(0.9, 1.12)
			var tone: Color = leaves[k % leaves.size()]
			b.sheet(_lying(p, a, out * 0.2), r, ring[4], tone.darkened(0.1 if ring[1] > 0.0 else 0.0), {"notch": 0.46, "belly": 0.74, "thick": 0.3, "droop": r * 0.3, "shade": 0.45})
			b.sheet(_lying(p + Vector3(0, 0.36, 0), a + 0.45, out * 0.14), r * 0.56, 5, tone.lightened(0.1), {"notch": 0.42, "belly": 0.74, "thick": 0.24, "droop": r * 0.12, "shade": 0.95})
			if ring[1] > 0.5 and q % 2 == 0:
				b.creeper(p + out * r * 0.5, b.rng.randf_range(1.6, 3.0), leaves)
			k += 1
	return b.mesh()


## A conifer: stars of board threaded on a pole, each smaller than the one below.
static func fir(seed_v: int, h: float, wide: float, greens: Array, bark: Color, tiers := 6, snow := false) -> Mesh:
	var b := Boards.new(seed_v)
	b.limb(Vector3(0, -0.3, 0), Vector3(0, h * 0.95, 0), h * 0.035, h * 0.012, [bark, bark.darkened(0.2)], 6)
	for k in tiers:
		var t := float(k) / (tiers - 1)
		var r := lerpf(wide, wide * 0.2, pow(t, 0.9))
		var y := lerpf(h * 0.24, h * 0.95, t)
		var tone: Color = greens[k % greens.size()]
		var lean := Vector3(b.rng.randf_range(-0.06, 0.06), 0, b.rng.randf_range(-0.06, 0.06))
		b.sheet(_lying(Vector3(0, y, 0), k * 0.62 + seed_v, lean), r, 9 if k < 3 else 7 if k < tiers - 1 else 5, tone, {"notch": 0.62, "belly": 0.45, "thick": 0.24, "droop": r * 0.42, "shade": 0.35 if k < tiers - 1 else 1.0, "ragged": 0.07, "fold": 0.4})
		if snow and k > 0:
			b.sheet(_lying(Vector3(0, y + 0.1, 0), k * 0.62 + seed_v + 0.3, lean), r * 0.6, 6, Color("#eef2fa"), {"notch": 0.6, "belly": 0.7, "thick": 0.1, "droop": r * 0.2, "shade": 0.7, "face": BARK})
	return b.mesh()


## A slim tree: a cypress, a poplar or a clipped yew. Its sheets are threaded close together.
static func column(seed_v: int, h: float, r: float, greens: Array, bark: Color, foot := 0.7) -> Mesh:
	var b := Boards.new(seed_v)
	b.limb(Vector3(0, -0.3, 0), Vector3(0, h * 0.9, 0), 0.17, 0.06, [bark, bark.darkened(0.2)], 5)
	var tiers := 7
	for k in tiers:
		var t := float(k) / (tiers - 1)
		var wide := r * (sin(PI * clampf(t * 0.78 + 0.18, 0.0, 1.0)) * 0.95 + 0.16)
		b.sheet(_lying(Vector3(0, lerpf(foot, h, t), 0), k * 0.9 + seed_v), wide, 7 if k < tiers - 1 else 5, greens[k % greens.size()], {"face": PRINT, "notch": 0.66, "belly": 0.6, "thick": 0.22, "droop": wide * 0.75, "shade": 0.4 if k < tiers - 1 else 1.0, "ragged": 0.08})
	return b.mesh()


## A low bush of small sheets, one on another.
static func shrub(seed_v: int, r: float, h: float, cols: Array, n := 7) -> Mesh:
	var b := Boards.new(seed_v)
	var many := clampi(n - 2, 3, 6)
	for k in many:
		var a := k * 2.4 + seed_v
		var far := r * (0.0 if k == many - 1 else 0.46)
		var out := Vector3(cos(a), 0, sin(a))
		var y := h * (0.95 if k == many - 1 else b.rng.randf_range(0.35, 0.62))
		var wide := r * b.rng.randf_range(0.5, 0.68)
		b.sheet(_lying(out * far + Vector3(0, y, 0), a, out * 0.25), wide, 6 if k % 2 == 0 else 5, cols[k % cols.size()], {"face": PRINT, "notch": 0.62, "belly": 0.7, "thick": minf(0.2, h * 0.3), "droop": wide * 0.5, "shade": 0.62 if k < many - 1 else 0.95})
	return b.mesh()


## A tree on the verge whose boughs reach out over the road (+z) and hide a car for a moment. `how` may give the look of
## its sheets (face, notch, belly), `hang` for longer creepers (how many times as long) and their colours (`strings`).
static func overhang(seed_v: int, leaves: Array, bark: Array, how := {}) -> Mesh:
	var b := Boards.new(seed_v)
	var face: float = how.get("face", PRINT)
	var notch: float = how.get("notch", 0.68)
	var belly: float = how.get("belly", 0.7)
	var hang: float = how.get("hang", 1.0)
	var strings: Array = how.get("strings", [leaves[1], leaves[2]])
	var line := [Vector3(0, -0.5, 0), Vector3(b.rng.randf_range(-0.3, 0.3), 3.2, 0.1), Vector3(b.rng.randf_range(-0.5, 0.5), 5.6, 2.0), Vector3(0, 6.9, 4.6)]
	b.trunk([[line[0], 0.66], [line[1], 0.46], [line[2], 0.32], [line[3], 0.16]], bark)
	b.limb(Vector3(0, -6.0, 0), Vector3(0, -0.4, 0), 0.70, 0.66, bark, 7)      # in case the bank falls away
	for q in 4:      # roots gripping the bank
		var a := q * 1.7 + 0.4
		b.limb(Vector3(0, 0.7, 0), Vector3(cos(a) * 1.5, -0.4, sin(a) * 1.1 - 0.3), 0.3, 0.1, bark, 5)
	for side: float in [-1.0, 1.0]:
		b.limb(line[2], line[2] + Vector3(side * 2.3, 1.2, b.rng.randf_range(0.0, 1.2)), 0.24, 0.1, bark, 5)
		b.limb(line[3], line[3] + Vector3(side * 1.7, 0.3, 1.6), 0.16, 0.07, bark, 4)
	# Sheets in tiers: broad and dark below, small and pale on top, drooping away from the bough.
	for tier: Array in [[6, 2.7, 5.9, 1.75, 0], [5, 1.75, 6.65, 1.55, 1], [3, 0.8, 7.3, 1.3, 2], [1, 0.0, 7.95, 1.15, 3]]:
		for k in int(tier[0]):
			var a: float = TAU * (k + b.rng.randf_range(-0.25, 0.25)) / tier[0] + tier[4]
			var out := Vector3(cos(a), 0, sin(a) * 1.2)
			var at := Vector3(out.x * tier[1], tier[2] + b.rng.randf_range(-0.2, 0.2), 4.7 + out.z * tier[1])
			var r: float = tier[3] * b.rng.randf_range(0.9, 1.15)
			b.sheet(_lying(at, a, out * 0.22), r, 7, (leaves[tier[4]] as Color).lerp(leaves[mini(tier[4] + 1, leaves.size() - 1)], b.rng.randf_range(0.0, 0.7)), {"face": face, "notch": notch, "belly": belly, "thick": 0.3, "droop": r * 0.34, "shade": 0.45 if tier[4] < 3 else 1.0})
			if tier[4] == 0 and (k % 2 == 0 or hang > 1.0):
				b.creeper(at + out * r * 0.55, b.rng.randf_range(0.6, 1.3) * hang, strings)
	return b.mesh()


## An old pine on the verge. It stands bolt upright, as pines do; what hangs over the road (+z) are its long lower limbs, sagging
## at the ends, each with a few flat sprays of needles, and a load of snow on them if there is any.
static func reaching(seed_v: int, greens: Array, bark: Array, snow := false) -> Mesh:
	var b := Boards.new(seed_v)
	var tall := b.rng.randf_range(10.6, 12.0)
	b.limb(Vector3(0, -6.0, 0), Vector3(0, -0.3, 0), 0.62, 0.56, bark, 7)      # in case the bank falls away
	b.limb(Vector3(0, -0.4, 0), Vector3(0, tall * 0.5, 0), 0.54, 0.34, bark, 8)
	b.limb(Vector3(0, tall * 0.5, 0), Vector3(0, tall * 0.97, 0), 0.34, 0.07, bark, 6)
	for q in 5:
		var a := TAU * q / 5.0 + 0.4
		b.limb(Vector3(0, 0.7, 0), Vector3(cos(a) * 1.3, -0.4, sin(a) * 1.1), 0.3, 0.09, bark, 5)
	# [height, how far it reaches, which way: 0 is over the road, sprays on it]
	var limbs := [[4.7, 6.5, 0.32, 3], [5.5, 6.9, -0.22, 3], [6.5, 5.6, 0.12, 3], [7.4, 4.5, -0.42, 2], [8.1, 3.6, 0.5, 2],
		[4.1, 2.7, 1.7, 1], [4.9, 3.0, -1.6, 1], [5.7, 2.8, 2.7, 1], [6.7, 2.6, -2.6, 1], [7.5, 2.3, 1.9, 1], [8.3, 2.0, -1.5, 1]]
	var k := 0
	for one: Array in limbs:
		var a: float = one[2] + b.rng.randf_range(-0.12, 0.12)
		var out := Vector3(sin(a), 0, cos(a))
		var from := Vector3(0, one[0], 0)
		var far: float = one[1]
		var bow := func(t: float) -> Vector3:      # up a little from the trunk, then sagging under its own weight
			return from + out * far * t + Vector3(0, far * (0.20 * t - 0.27 * t * t), 0)
		for j in 3:
			b.limb(bow.call(j / 3.0), bow.call((j + 1) / 3.0), 0.19 - 0.05 * j, 0.14 - 0.05 * j, bark, 5)
		for j in int(one[3]):
			var t := 0.98 - j * (0.29 if one[3] > 1 else 0.4)
			var r := (1.62 if one[3] > 1 else far * 0.6) * b.rng.randf_range(0.92, 1.1) * (1.0 - 0.10 * j)
			var at: Vector3 = bow.call(t) + Vector3(0, 0.1 + 0.05 * j, 0)
			var lean := out * (0.34 * t)
			var tone: Color = greens[k % greens.size()]
			b.sheet(_lying(at, b.rng.randf() * TAU, lean), r, 7, tone, {"notch": 0.52, "belly": 0.5, "thick": 0.24, "droop": r * 0.40, "shade": 0.55, "ragged": 0.12, "fold": 0.42})
			if one[3] > 1:
				b.sheet(_lying(at + Vector3(0, 0.30, 0), b.rng.randf() * TAU, lean), r * 0.62, 5, tone.lightened(0.09), {"notch": 0.5, "belly": 0.5, "thick": 0.18, "droop": r * 0.2, "shade": 0.85, "ragged": 0.12, "fold": 0.42})
			if snow:
				b.sheet(_lying(at + Vector3(0, 0.44 if one[3] > 1 else 0.14, 0), b.rng.randf() * TAU, lean), r * 0.60, 5, Color("#eef2fa"), {"notch": 0.74, "belly": 0.85, "thick": 0.16, "droop": r * 0.2, "shade": 0.85, "face": BARK})
			k += 1
	for j in 4:      # and the crown
		var t := j / 3.0
		var r := lerpf(1.9, 0.6, t)
		var at := Vector3(0, lerpf(tall * 0.79, tall * 0.98, t), 0)
		b.sheet(_lying(at, j * 0.7 + seed_v), r, 8 if j < 3 else 6, greens[j % greens.size()], {"notch": 0.58, "belly": 0.46, "thick": 0.24, "droop": r * 0.44, "shade": 0.42 if j < 3 else 1.0, "ragged": 0.08, "fold": 0.4})
		if snow:
			b.sheet(_lying(at + Vector3(0, 0.12, 0), j * 0.7 + seed_v + 0.35), r * 0.64, 6, Color("#eef2fa"), {"notch": 0.62, "belly": 0.75, "thick": 0.12, "droop": r * 0.24, "shade": 0.8, "face": BARK})
	return b.mesh()


## A palm bent over the road by the wind.
static func palm(seed_v: int, greens: Array, bark: Color) -> Mesh:
	var b := Boards.new(seed_v)
	var line: Array = []
	for k in 8:
		var t := k / 7.0
		line.append(Vector3(sin(seed_v * 1.3) * 0.7 * t * t, -0.4 + 7.4 * (1.0 - pow(1.0 - t, 1.7)), 5.4 * pow(t, 1.6)))
	for k in 7:      # each length of trunk a little cup in the one below
		b.limb(line[k], line[k + 1], 0.36 - 0.022 * k, 0.27 - 0.018 * k, [bark, bark.darkened(0.22), bark.lightened(0.1)], 7)
	b.limb(Vector3(0, -6.0, 0), line[0], 0.4, 0.36, [bark, bark.darkened(0.22)], 7)
	var top: Vector3 = line[7]
	for ring: Array in [[9, 3.5, 0.0, 0.0], [7, 2.6, 0.34, 0.5], [5, 1.5, 0.66, 0.9]]:
		b.sheet(_lying(top + Vector3(0, ring[2], 0), ring[3] + seed_v, Vector3(0, 0, 0.12)), ring[1], ring[0], greens[int(ring[2] * 3.0) % greens.size()], {"notch": 0.13, "belly": 0.44, "thick": 0.16, "droop": float(ring[1]) * 0.42, "shade": 0.62 if ring[1] > 2.0 else 1.0, "ragged": 0.16, "fold": 0.55})
	for k in 4:
		var at := top + Vector3(cos(k * 1.7) * 0.36, -0.34, sin(k * 1.7) * 0.36)
		b.limb(at, at - Vector3(0, 0.36, 0), 0.2, 0.13, [Color("#8a5a34"), Color("#74492a")], 6)
	return b.mesh()


## The tree that hangs over the road in each kind of country.
static func leaning(kind: String, seed_v: int) -> Mesh:
	var k := seed_v % 3
	match kind:
		"lake":
			return overhang(seed_v, [[Color("#b8561f"), Color("#d9772a"), Color("#ec9a35"), Color("#f7c052")], [Color("#94301f"), Color("#bd4326"), Color("#d8602f"), Color("#ef8a45")], [Color("#a8801f"), Color("#d0a42c"), Color("#e8c145"), Color("#f6dc72")]][k], [Color("#5a4030"), Color("#6b4d3a"), Color("#4c3527")])
		"blossom":
			return overhang(seed_v, [[Color("#d98aa6"), Color("#eda9bf"), Color("#f7c6d5"), Color("#fde3ea")], [Color("#c9708f"), Color("#e292ad"), Color("#f2b4c8"), Color("#fbd8e2")], [Color("#e0b0bf"), Color("#f0ccd6"), Color("#f9e2e8"), Color("#fff4f6")]][k], [Color("#4a3634"), Color("#5a4240"), Color("#3f2d2c")], {"hang": 1.5, "strings": [Color("#f2b4c8"), Color("#fbd8e2"), Color("#e292ad")]})
		"jungle":
			return overhang(seed_v, [Color("#2c6b2e"), Color("#3f8a36"), Color("#5aa63e"), Color("#86c24e")], [Color("#9a8a70"), Color("#84755e"), Color("#a89a80")], {"face": LEAF, "notch": 0.42, "belly": 0.74, "hang": 2.2, "strings": [Color("#4f9a3a"), Color("#3a7d34"), Color("#7cb848"), Color("#c85a8a")]})
		"lakes":
			return overhang(seed_v, [Color("#5f8a35"), Color("#7ba53f"), Color("#98bd50"), Color("#bcd672")], [Color("#c9bfa6"), Color("#a89c82"), Color("#d8d0ba")], {"notch": 0.55, "hang": 2.0, "strings": [Color("#a48ad8"), Color("#8a6cc6"), Color("#c4b0ea")]})
		"greek":
			return overhang(seed_v, [Color("#4f7a3c"), [Color("#c02e78"), Color("#d8562f"), Color("#8a3ab0")][k], [Color("#d94a90"), Color("#e87a45"), Color("#a45cc8")][k], [Color("#f07cb2"), Color("#f5a066"), Color("#c488e0")][k]], [Color("#8a705a"), Color("#765e4a"), Color("#9a806a")], {"hang": 1.7, "strings": [[Color("#d94a90"), Color("#c02e78")], [Color("#e87a45"), Color("#d8562f")], [Color("#a45cc8"), Color("#8a3ab0")]][k]})
		"mountain", "aurora":
			if k == 2:      # a birch still wearing its last leaves, bowed over by the snow as birches are
				return overhang(seed_v, [Color("#b98a2e"), Color("#d6a83c"), Color("#e9eef8"), Color("#f4f7fd")], [Color("#e4e0d6"), Color("#c9c4b8"), Color("#4a4540"), Color("#efece4")], {"notch": 0.56, "hang": 0.4, "strings": [Color("#d6a83c"), Color("#e9eef8")]})
			return reaching(seed_v, [Color("#2b5a46"), Color("#3a6f56"), Color("#336650")], [Color("#5b4334"), Color("#4a362a"), Color("#6a5040")], true)
		"hill":
			if k == 2:
				return overhang(seed_v, [Color("#4c7a33"), Color("#66953c"), Color("#86b04a"), Color("#a9c862")], [Color("#6e5a44"), Color("#5c4a38"), Color("#7e6a52")])
			return reaching(seed_v, [Color("#2f5a34"), Color("#477a3d"), Color("#3a6a36")], [Color("#9a5f3c"), Color("#7c4a30"), Color("#ad7148")])
		"beach":
			return palm(seed_v, [Color("#4c9a3c"), Color("#66b548"), Color("#8acb58")], Color("#a07a50"))
	return overhang(seed_v, Forest.LEAF, Forest.BARK)
