class_name Paintwork
extends RefCounted
## Patterns and stickers from the paint shop. They are cut to the car's own panels: every triangle of the bodywork is
## clipped against the shapes seen from above or from the side, and what is left lies a hair above it. So they fit all
## the cars, follow every fold, and bend with the metal, for they are part of the same mesh.

const NAMES := {"sweep": "Works stripe", "twins": "Twin stripes", "safari": "Broad band", "plain": "Plain", "checks": "Checks", "dots": "Dots", "split": "Two halves",
	"zigzag": "Zigzag", "tiger": "Tiger", "camo": "Camouflage", "rays": "Sun rays", "flames": "Flames", "splats": "Paint splats", "stars": "Stars", "harlequin": "Diamonds", "waves": "Waves",
	"own1": "Second design", "own2": "Third design"}
const PRINTED := ["sweep", "twins", "safari"]      # drawn by CarModel.livery_mesh, as from the works
const Liveries := preload("res://scripts/car/concept_liveries.gd")
const OWN := {"sweep": 0, "own1": 1, "own2": 2}      # a concept car's own three designs, cut into its paint (concept_liveries.gd)
const PLACES := {"roof": "Roof", "bonnet": "Bonnet", "door": "Doors", "back": "Back"}
## Cars without a panel for a sticker in some of these places.
const NO_ROOM := {"buggy": ["door", "back"], "sandrail": ["back"]}
const PROBE := Color(1, 0, 1)
static var _painted := {}      # style -> which triangles of its shell are bodywork


## The patterns a car can have: the concept cars have designs of their own where the others have the works' stripes.
static func choices(car: Dictionary) -> Array:
	if Liveries.has(car.style):
		return OWN.keys() + NAMES.keys().filter(func(id: String) -> bool: return not id in PRINTED and not OWN.has(id))
	return NAMES.keys().filter(func(id: String) -> bool: return id in PRINTED or not OWN.has(id))


static func title(id: String, car: Dictionary) -> String:
	return Liveries.title(car.style, OWN[id]) if OWN.has(id) and Liveries.has(car.style) else str(NAMES[id])


## Which of its own designs a concept car wears; -1 for none, under one of the other patterns.
static func look(car: Dictionary) -> int:
	return OWN.get(car.get("pattern", "sweep"), -1)


## A concept car's shell, or the bumper `part`, with its design cut into the paint. `least` leaves out smaller triangles first, as the
## distant copy does: afterwards the slivers along every edge would go missing. An array given as `pieces_of` is told which triangle of `b`
## each new one was cut from.
static func designed(car: Dictionary, b: PaperKit.Builder, part := "", least := 0.0, pieces_of: Variant = null) -> ArrayMesh:
	var paint := _bodywork(car, part)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var shade := PackedFloat32Array()
	var whole := PackedFloat32Array()
	var full := PaperKit.lin(car.body)
	for i in range(0, b.v.size(), 3):
		if least > 0.0 and b.c[i].a >= 0.5 and (b.v[i + 1] - b.v[i]).cross(b.v[i + 2] - b.v[i]).length() < 2.0 * least:
			continue
		for k in 3:
			v.append(b.v[i + k])
			n.append(b.n[i + k])
			c.append(b.c[i + k])
			if pieces_of != null:
				whole.append(i / 3)
			# The cut edges of a sheet are the same paint, only darker.
			var q := b.c[i + k]
			var deep := (q.r * full.r + q.g * full.g + q.b * full.b) / maxf(full.r * full.r + full.g * full.g + full.b * full.b, 0.0001)
			shade.append(clampf(deep, 0.0, 1.0) if i / 3 < paint.size() and paint[i / 3] else -1.0)
	var out := PaperKit.Builder.new()
	var cut := Liveries.paint(Liveries.shapes(car), car.body, v, n, c, shade, PackedVector2Array(), whole, 2.0 * least)
	if pieces_of != null:
		for i in range(0, cut[4].size(), 3):
			pieces_of.append(int(cut[4][i]))
	out.v = cut[0]
	out.n = cut[1]
	out.c = cut[2]
	return out.mesh(true)


## The pattern for the shell `b`, before its stripes and numbers are printed on.
static func pattern_on(car: Dictionary, b: PaperKit.Builder) -> PaperKit.Builder:
	var out := PaperKit.Builder.new(5)
	var P := CarModel.shape(car.style)
	var pattern: String = car.get("pattern", "sweep")
	if not pattern in PRINTED and not OWN.has(pattern) and pattern != "plain":
		var paint := _bodywork(car)
		var half := Vector2(float(P.W) * 0.5, float(P.L) * 0.5)
		_lay(out, b, paint, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO), pattern_top(pattern, half, car.accent, car.stripe), 0.0025, float(P.ride) + float(P.low) * 0.35, 0.5)
		if not CarModel.Concepts.handles(car.style):
			out = _outside(out, P)
		for side: float in [-1.0, 1.0]:
			var shapes := pattern_side(pattern, half.y, float(P.ride), float(P.ride) + float(P.low) + float(P.cab_h), car.accent, car.stripe)
			_lay(out, b, paint, Transform3D(Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0)), Vector3.ZERO), shapes if side < 0.0 else _flip(shapes), 0.0025, float(P.W) * 0.34, 0.5)
	return out


## The stickers for the shell `b` with everything else already on it.
static func stickers_on(car: Dictionary, b: PaperKit.Builder) -> PaperKit.Builder:
	var out := PaperKit.Builder.new(6)
	if not PLACES.keys().any(func(k): return car.get("on_" + k, "") != ""):
		return out
	var P := CarModel.shape(car.style)
	var paint := _bodywork(car)
	for where: String in PLACES:
		var id: String = car.get("on_" + where, "")
		if id == "":
			continue
		for spot: Array in places(P, where):
			var xf: Transform3D = spot[0]
			# Clockwise as it is looked at. The far door gets it mirrored, so a rocket points to the nose on both.
			var turn := deg_to_rad(float(car.get("turn_" + where, 0)))
			xf.basis *= Basis(Vector3.BACK, turn if where == "door" and xf.basis.z.x > 0.0 else -turn)
			var shapes := Stickers.layers(id).map(func(l): return [_sized(l[0], spot[1]), l[1]])
			var skin := _depth(b, xf, spot[1])
			_lay(out, b, paint, xf, shapes, 0.012, skin - 0.2, 0.35, true, skin + 0.05)
	return out


## Without what would lie on the deck beneath the cabin floor.
static func _outside(from: PaperKit.Builder, P: Dictionary) -> PaperKit.Builder:
	var out := PaperKit.Builder.new(5)
	var up := float(P.ride) + float(P.low) + float(P.cab_h) * 0.5
	for i in range(0, from.v.size(), 3):
		var m := (from.v[i] + from.v[i + 1] + from.v[i + 2]) / 3.0
		if m.y < up and absf(m.x) < float(P.W) * 0.41 and m.z > float(P.cab_r) + 0.02 and m.z < float(P.cab_f) - 0.02:
			continue
		out.laid_on.append(from.laid_on[i / 3])
		for k in 3:
			out.v.append(from.v[i + k])
			out.n.append(from.n[i + k])
			out.c.append(from.c[i + k])
	return out


static func _sized(p: PackedVector2Array, k: float) -> PackedVector2Array:
	var q := PackedVector2Array()
	for v in p:
		q.append(v * k)
	return q


static func _flip(shapes: Array) -> Array:
	return shapes.map(func(s): return [Stickers._mirror(s[0]), s[1]] + s.slice(2))


## Where stickers go: [the sheet they lie on (its z pointing out of the car), how large].
static func places(P: Dictionary, where: String) -> Array:
	var L: float = P.L
	var W: float = P.W
	var top: float = float(P.ride) + float(P.low)
	var up := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5)
	match where:
		"roof":
			var front: float = float(P.cab_f) - float(P.get("rake", 0.3))
			var rear: float = float(P.cab_r) + float(P.get("back", 0.2))
			return [[Transform3D(up, Vector3(0, 0, (front + rear) * 0.5)), clampf((front - rear) * 0.92, 0.55, W * 0.62)]]
		"bonnet":
			var rear := maxf(L * 0.5 - float(P.get("bon", 1.0)), float(P.cab_f)) + 0.04
			var tip := L * 0.5 - 0.12
			return [[Transform3D(up, Vector3(0, 0, (rear + tip) * 0.5)), clampf(tip - rear, 0.45, W * 0.55)]]
		"door":
			var span := L * 0.5 - 0.8 - float(P.wr) - 0.075
			var size := clampf(float(P.low) * 0.92, 0.4, 0.78)
			var z := clampf((float(P.cab_r) + float(P.cab_f)) * 0.5, -maxf(span - size * 0.5, 0.0), maxf(span - size * 0.5, 0.0))
			return [1.0, -1.0].map(func(side): return [Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0, float(P.ride) + float(P.low) * 0.55, z)), size])
		_:
			var deck := float(P.get("deck", 0.0))
			if deck >= 0.55:
				return [[Transform3D(up, Vector3(0, 0, -L * 0.5 + deck * 0.5 + 0.06)), clampf(deck * 0.9, 0.45, W * 0.5)]]
			return [[Transform3D(Basis(Vector3.UP, PI), Vector3(0, float(P.ride) + float(P.get("tail", 0.5)) * 0.58, 0)), clampf(float(P.get("tail", 0.5)) * 0.8, 0.34, 0.6)]]


## Which triangles of the shell, or of a bumper, are painted in the body's colour: found by building the same car once in a colour nothing
## else has.
static func _bodywork(car: Dictionary, part := "") -> PackedByteArray:
	var key: String = car.style + part
	if not _painted.has(key):
		var test := car.duplicate()
		test["body"] = PROBE
		test["roof"] = PROBE
		var c := CarModel.shell_of(test, part).c
		var is_paint := PackedByteArray()
		is_paint.resize(c.size() / 3)
		for i in is_paint.size():
			var q := c[i * 3]
			is_paint[i] = 1 if q.a > 0.1 and q.r > 0.1 and q.g < q.r * 0.35 and absf(q.r - q.b) < q.r * 0.2 else 0
		_painted[key] = is_paint
	return _painted[key]


## How far out the bodywork comes in the middle of a sticker, so that nothing inside the car gets any of it.
static func _depth(b: PaperKit.Builder, xf: Transform3D, size: float) -> float:
	var back := xf.affine_inverse()
	var found: Array = []
	for at: Vector2 in [Vector2.ZERO, Vector2(0.25, 0.2), Vector2(-0.25, 0.2), Vector2(0.25, -0.2), Vector2(-0.25, -0.2)]:
		var p := at * size
		var most := -INF
		for i in range(0, b.v.size(), 3):
			var u := back * b.v[i]
			if u.distance_squared_to(Vector3(p.x, p.y, u.z)) > 9.0:
				continue
			var v := back * b.v[i + 1]
			var w := back * b.v[i + 2]
			if maxf(u.z, maxf(v.z, w.z)) > most and Geometry2D.point_is_inside_triangle(p, Vector2(u.x, u.y), Vector2(v.x, v.y), Vector2(w.x, w.y)):
				most = maxf(most, (u.z + v.z + w.z) / 3.0)
		if most > -INF:
			found.append(most)
	found.sort()
	return found[found.size() / 2] if not found.is_empty() else -INF


## Clips shapes [outline, colour, layer] to the triangles that face the sheet `xf`. `all`: each shape lies on the one before.
## Only the bodywork (`only`) is covered, or with `most` also anything else no further out than that: lamps and racks stay bare.
static func _lay(out: PaperKit.Builder, b: PaperKit.Builder, only: PackedByteArray, xf: Transform3D, shapes: Array, lift: float, least: float, facing: float, all := false, most := INF) -> void:
	var back := xf.affine_inverse()
	var outward := xf.basis.z
	var boxes: Array = shapes.map(func(s): return PaperKit.bounds(s[0]))
	var whole := Rect2()
	for r: Rect2 in boxes:
		whole = whole.merge(r) if whole.has_area() else r
	var cols: Array = shapes.map(func(s): return PaperKit.lin(s[1], 1.0))
	for i in range(0, b.v.size(), 3):
		var bare := i / 3 >= only.size() or only[i / 3] == 0
		if (bare and most == INF) or b.c[i].a < 0.1:
			continue
		var n := b.n[i]
		if n.dot(outward) < facing:
			continue
		var p := back * b.v[i]
		var q := back * b.v[i + 1]
		var r := back * b.v[i + 2]
		var out_to := (p.z + q.z + r.z) / 3.0
		if out_to < least or (bare and out_to > most):
			continue
		var tri := PackedVector2Array([Vector2(p.x, p.y), Vector2(q.x, q.y), Vector2(r.x, r.y)])
		var box := Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2])
		if not whole.intersects(box):
			continue
		var flat := (tri[1] - tri[0]).cross(tri[2] - tri[0])
		if absf(flat) < 0.00002:
			continue
		if flat < 0.0:
			tri = PackedVector2Array([tri[0], tri[2], tri[1]])
		var up := (back.basis * n).normalized()
		for k in shapes.size():
			if not (boxes[k] as Rect2).intersects(box):
				continue
			var high: float = lift + 0.0022 * (k if all else int(shapes[k][2]) if shapes[k].size() > 2 else 0)
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(tri, shapes[k][0]):
				var tris := Geometry2D.triangulate_polygon(piece)
				for t in range(0, tris.size(), 3):
					var c3: Array = []
					for j in 3:
						var at := piece[tris[t + j]]
						c3.append(xf * Vector3(at.x, at.y, p.z - (up.x * (at.x - p.x) + up.y * (at.y - p.y)) / up.z) + n * high)
					out.tri3(c3[0], c3[1], c3[2], n, cols[k], cols[k], cols[k])
					out.laid_on.append(i)


## One mesh out of the car's and what lies on it.
static func joined(mesh: ArrayMesh, on: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var b := on.surface_get_arrays(0)
	var more: int = b[Mesh.ARRAY_VERTEX].size()
	var had: int = a[Mesh.ARRAY_VERTEX].size()
	a[Mesh.ARRAY_TANGENT] = null      # the engine works these out itself
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in more:
			index.append(had + i)
		a[Mesh.ARRAY_INDEX] = index
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[k] == null or a[k].is_empty():
			continue
		var x: Variant = a[k]
		if b[k] != null and not b[k].is_empty():
			x.append_array(b[k])
		else:
			x.resize(had + more)
		a[k] = x
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# --- patterns ----------------------------------------------------------------------------------------------
# Seen from above: x across the car, y towards its tail. From the side: x towards the nose, y up. [outline, colour, layer]

static func _box(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _moved(p: PackedVector2Array, to: Vector2) -> PackedVector2Array:
	return PaperKit.shift(p, to)


static func pattern_top(id: String, half: Vector2, one: Color, two: Color) -> Array:
	var w := half.x + 0.12
	var l := half.y + 0.12
	var out: Array = []
	match id:
		"rays":
			for i in 16:
				var a := TAU * i / 16.0
				out.append([PaperKit.ccw(PackedVector2Array([Vector2(0, 0.15), Vector2(0, 0.15) + Vector2.from_angle(a) * 5.0, Vector2(0, 0.15) + Vector2.from_angle(a + TAU / 32.0) * 5.0])), one if i % 2 else two])
		"split":
			out.append([_box(0, -l, w, l), one])
			out.append([_box(-0.035, -l, 0.035, l), two, 1])
		"flames":
			out = _tongues(-w, w, -l, l * 0.62, 5, one, two, false)
		_:
			out = _field(id, Rect2(-w, -l, w * 2.0, l * 2.0), one, two, false)
	return out


static func pattern_side(id: String, half: float, low: float, high: float, one: Color, two: Color) -> Array:
	var l := half + 0.12
	var out: Array = []
	match id:
		"rays":
			for i in 16:
				var a := TAU * i / 16.0
				var at := Vector2(-0.1, low - 0.1)
				out.append([PaperKit.ccw(PackedVector2Array([at, at + Vector2.from_angle(a) * 5.0, at + Vector2.from_angle(a + TAU / 32.0) * 5.0])), one if i % 2 else two])
		"split":
			out.append([PaperKit.ccw(PackedVector2Array([Vector2(-l, low - 0.2), Vector2(0.35, low - 0.2), Vector2(-0.25, high + 0.1), Vector2(-l, high + 0.1)])), one])
			out.append([PaperKit.ccw(PackedVector2Array([Vector2(0.35, low - 0.2), Vector2(0.45, low - 0.2), Vector2(-0.15, high + 0.1), Vector2(-0.25, high + 0.1)])), two, 1])
		"flames":
			out = _tongues(low - 0.05, high, l, -l * 0.55, 3, one, two, true)
		_:
			out = _field(id, Rect2(-l, low - 0.1, l * 2.0, high - low + 0.2), one, two, true)
	return out


## Tongues of fire from the nose backwards.
static func _tongues(from: float, to: float, nose: float, tail: float, count: int, one: Color, two: Color, side: bool) -> Array:
	var out: Array = []
	for coat in 2:
		var p := PackedVector2Array()
		var end := tail if coat == 0 else lerpf(nose, tail, 0.6)
		p.append(Vector2(from, nose))
		var each := (to - from) / count
		for k in count:
			var x := from + each * k
			var far := lerpf(nose, end, [1.0, 0.72, 0.94, 0.66, 0.9][k % 5])
			var root := lerpf(nose, end, 0.36)
			p.append(Vector2(x + each * 0.02, root))
			p.append(Vector2(x + each * 0.2, lerpf(root, far, 0.4)))
			p.append(Vector2(x + each * 0.42, lerpf(root, far, 0.7)))
			p.append(Vector2(x + each * 0.62, far))
			p.append(Vector2(x + each * 0.7, lerpf(root, far, 0.62)))
			p.append(Vector2(x + each * 0.9, lerpf(root, far, 0.3)))
			p.append(Vector2(x + each * 0.98, root))
		p.append(Vector2(to, nose))
		if side:
			for i in p.size():
				p[i] = Vector2(p[i].y, p[i].x)
		out.append([PaperKit.ccw(p), one if coat == 0 else two, coat])
	return out


static func _field(id: String, r: Rect2, one: Color, two: Color, side: bool) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if side else 4
	var mid := r.get_center()
	match id:
		"checks", "harlequin":
			var step := 0.34 if id == "checks" else 0.42
			var tall := step if id == "checks" else step * 1.5
			for i in range(-10, 11):
				for j in range(-8, 9):
					var at := Vector2(mid.x + i * step, mid.y + j * tall)
					if not r.grow(step).has_point(at):
						continue
					if id == "checks":
						if posmod(i + j, 2) == 0:
							out.append([_box(at.x - step * 0.5, at.y - step * 0.5, at.x + step * 0.5, at.y + step * 0.5), one])
					else:
						out.append([PackedVector2Array([at + Vector2(0, -tall * 0.5), at + Vector2(step * 0.5, 0), at + Vector2(0, tall * 0.5), at + Vector2(-step * 0.5, 0)]), one if posmod(i + j, 2) == 0 else two])
		"dots":
			for i in range(-10, 11):
				for j in range(-6, 7):
					var at := Vector2(mid.x + (i + 0.5 * posmod(j, 2)) * 0.46, mid.y + j * 0.38)
					if r.grow(0.1).has_point(at):
						out.append([PaperKit.circle(0.125, at.x, at.y, 14), one if posmod(j, 2) else two])
		"zigzag":
			for coat in 2:
				var p := PackedVector2Array()
				var long := r.size.x if side else r.size.y
				var count := int(long / 0.36)
				for edge in 2:
					for i in count + 1:
						var k := i if edge == 0 else count - i
						var a := -long * 0.5 + long * k / count
						var b := (0.17 if k % 2 else -0.17) + (0.15 - coat * 0.24 if edge == 0 else -0.02 - coat * 0.24)
						p.append(mid + (Vector2(a, b - 0.02) if side else Vector2(b * 1.5, a)))
				out.append([PaperKit.ccw(p), one if coat == 0 else two])
		"tiger":
			var long := r.size.x if side else r.size.y
			var wide := r.size.y if side else r.size.x
			var count := int(long / 0.3)
			for i in count:
				var a := -long * 0.5 + (i + 0.5) * long / count
				for s: float in ([1.0] if side else [-1.0, 1.0]):
					var reach := wide * (rng.randf_range(0.4, 0.75) if side else rng.randf_range(0.24, 0.42))
					var lean := rng.randf_range(0.04, 0.14)
					var fat := rng.randf_range(0.06, 0.1)
					var p: Array = [Vector2(a - fat, 0), Vector2(a + fat, 0), Vector2(a + fat * 0.9 + lean, reach * 0.5), Vector2(a + lean * 0.7, reach), Vector2(a - fat * 0.3 + lean, reach * 0.5)]
					var q := PackedVector2Array()
					for v: Vector2 in p:
						q.append(mid + (Vector2(v.x, wide * 0.5 - v.y) if side else Vector2(s * (wide * 0.5 - v.y), v.x)))
					out.append([PaperKit.ccw(q), one])
		"camo", "splats":
			var many := int(r.size.x * r.size.y * (2.6 if id == "camo" else 2.2))
			var had: Array = []
			for i in many * 6:
				if had.size() >= many:
					break
				var at := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
				var size := rng.randf_range(0.2, 0.34) if id == "camo" else rng.randf_range(0.11, 0.24)
				if had.any(func(h): return (h[0] as Vector2).distance_to(at) < (float(h[1]) + size) * 0.72):
					continue
				had.append([at, size])
				var col := one if had.size() % 2 else two
				out.append([PaperKit.ccw(PaperKit.blob(size, at.x, at.y, 5, 0.26, i + 3, 20)) if id == "camo" else _splat(at, size, rng), col, had.size() % 2])
				if id == "splats":
					for k in 3:
						var d := Vector2.from_angle(rng.randf() * TAU) * size * rng.randf_range(1.35, 1.8)
						out.append([PaperKit.circle(size * rng.randf_range(0.1, 0.2), at.x + d.x, at.y + d.y, 8), col, had.size() % 2])
		"stars":
			for i in range(-6, 7):
				for j in range(-6, 7):
					var at := Vector2(mid.x + (i + 0.5 * posmod(j, 2)) * 0.56, mid.y + j * 0.46)
					if r.grow(0.1).has_point(at):
						var big := posmod(i + j, 2) == 0
						out.append([_moved(Stickers._star(5, 0.2 if big else 0.13, 0.085 if big else 0.055, (0.5 if side else -0.5) * PI), at), one if big else two])
		"waves":
			for coat in 3:
				var p := PackedVector2Array()
				var long := r.size.x if side else r.size.y
				for edge in 2:
					for i in 41:
						var k := i if edge == 0 else 40 - i
						var a := -long * 0.5 + long * k / 40.0
						var b := sin(a * 5.2 + coat * 0.5) * 0.09 + (coat - 1) * 0.3 + (0.075 if edge == 0 else -0.075)
						p.append(mid + (Vector2(a, b * 0.8 - 0.05) if side else Vector2(b * 1.7, a)))
				out.append([PaperKit.ccw(p), two if coat == 1 else one])
	return out


static func _splat(at: Vector2, size: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var p := PackedVector2Array()
	var arms := rng.randi_range(7, 9)
	for i in arms:
		var a := TAU * i / arms
		var far := size * rng.randf_range(1.0, 1.4)
		p.append(at + Vector2.from_angle(a - 0.3) * size * 0.62)
		p.append(at + Vector2.from_angle(a - 0.1) * far)
		p.append(at + Vector2.from_angle(a + 0.1) * far)
	return PaperKit.ccw(p)
