class_name CarFinish
extends RefCounted
## The detailed car: the player's own, in races, in photo mode, on the car page and in the paint shop. Takes a finished car
## from CarModel (the same shape as everybody else's) and gives every face a material of its own (lacquer, black trim, bare
## metal, lamp glass, rubber), lets the paint wear along the folds, and bolts the fittings on.
##
## How far each point is from a fold is worked out here from the mesh itself, so the wear is as sharp as the car is large on
## the screen, needs no picture for every car, and goes through patterns and stickers as well.
##
## In a dressed mesh UV and UV2.x are the distances to the three edges of the triangle in metres: positive to a fold that
## stands out, negative to a crease, FAR if that edge is neither. UV2.y is the material, in tenths.

const FAR := 9.0
const CARD := 0
const PAINT := 1
const TRIM := 2
const METAL := 3
const LAMP := 4
const RUBBER := 5
const KEPT := 32
static var _PLAIN_SLOTS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]      # not a const: see CLAUDE.md on threads
static var _known := {}       # car and part -> its folds, for the last few cars seen

var skin := ShaderMaterial.new()
var _bolted := {}             # kit -> the material of its fittings


func _init() -> void:
	skin.shader = preload("res://shaders/bodywork.gdshader")
	skin.set_shader_parameter("worn", preload("res://assets/textures/worn.png"))
	skin.set_shader_parameter("leak", Color("#a0602c"))


func materials() -> Array:
	for kit: String in ["fleet", "sandhopper"]:
		_metalwork(kit)
	return [skin] + _bolted.values()


func _metalwork(kit: String) -> ShaderMaterial:
	if not _bolted.has(kit):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fittings.gdshader")
		m.set_shader_parameter("ink", load("res://assets/fittings/%s_ink.png" % kit))
		m.set_shader_parameter("press", load("res://assets/fittings/%s_press.png" % kit))
		m.set_shader_parameter("leak", skin.get_shader_parameter("leak"))
		_bolted[kit] = m
	return _bolted[kit]


## The sky to mirror.
func tone(sky: Color, ground: Color) -> void:
	for m: ShaderMaterial in materials():
		m.set_shader_parameter("sky", sky)
		m.set_shader_parameter("ground", ground)


## `mat` is what the car was built with.
func dress(model: Dictionary, car: Dictionary, mat: Material) -> void:
	var shell := (model.body as Node3D).get_child(0) as MeshInstance3D
	var done := {}
	for node in (model.root as Node3D).find_children("*", "GeometryInstance3D", true, false):
		if node.material_override != mat:
			continue
		node.material_override = skin
		var mesh: Mesh = node.multimesh.mesh if node is MultiMeshInstance3D else node.mesh if node is MeshInstance3D else null
		if mesh == null:
			continue
		if not done.has(mesh):
			var wheel: bool = model.wheels.any(func(w: Node) -> bool: return w.is_ancestor_of(node))
			done[mesh] = _dressed_shell(mesh, model, car) if node == shell else _dressed(mesh, car, wheel, "%s%s/%d" % [car.id, car.get("pattern", ""), done.size()])
		if node is MultiMeshInstance3D:
			node.multimesh.mesh = done[mesh]
		else:
			node.mesh = done[mesh]
	Fittings.new().bolt_on(model, car, _metalwork(Fittings.kit(car)))


func _dressed(mesh: Mesh, car: Dictionary, wheel: bool, key: String) -> ArrayMesh:
	var a := _plain(mesh)
	var folds := _folds(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], key)
	return _put_together(a, folds, _kinds(a[Mesh.ARRAY_COLOR], _inks(car), wheel, PackedByteArray()))


## The bodywork: first the shell itself, then the stripes and numbers printed on it, then patterns and stickers, each of whose
## pieces remembers which triangle of the shell it lies on and wears together with it.
func _dressed_shell(mesh: Mesh, model: Dictionary, car: Dictionary) -> ArrayMesh:
	var a := _plain(mesh)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var paint := Paintwork._bodywork(car)
	var whole_v: PackedVector3Array = model.laid.whole[0]
	var whole_n: PackedVector3Array = model.laid.whole[1]
	var bare: int = mini(paint.size() * 3, whole_v.size())
	var known := _folds(whole_v.slice(0, bare), whole_n.slice(0, bare), "%s/shell" % car.id)
	var on: PackedInt32Array = model.laid.on
	var cuts := PackedInt32Array(model.laid.pieces_of) if model.laid.pieces_of != null else PackedInt32Array()
	var folds := PackedVector3Array()
	var plain: int = model.laid.plain
	var fine := whole_v.size() / 3      # from `plain` to here is the fine finish (CarModel._fine_finish)
	if cuts.is_empty():
		folds = known.duplicate()
		folds.resize(v.size())
		for i in range(bare, v.size()):
			folds[i] = Vector3(FAR, FAR, FAR)
		paint = paint.duplicate()
		var known_to := paint.size()
		paint.resize(fine)
		for t in range(known_to, fine):
			paint[t] = _fine_kind(a[Mesh.ARRAY_COLOR][t * 3]) if t >= plain else PAINT
	else:      # a concept car's own design is cut into its paint: each piece wears where the whole panel would
		folds.resize(v.size())
		folds.fill(Vector3(FAR, FAR, FAR))
		var is_paint := PackedByteArray()
		is_paint.resize(cuts.size())
		for t in cuts.size():
			if cuts[t] * 3 >= bare:
				is_paint[t] = _fine_kind(a[Mesh.ARRAY_COLOR][t * 3]) if cuts[t] >= plain else PAINT      # a number, printed on
				continue
			is_paint[t] = paint[cuts[t]]
			for k in 3:
				folds[t * 3 + k] = _across(known, whole_v, cuts[t] * 3, v[t * 3 + k])
		paint = is_paint
	var from := v.size() - on.size() * 3
	for t in on.size():
		if on[t] + 2 >= bare:
			continue
		for k in 3:
			var at := from + t * 3 + k
			folds[at] = _across(known, whole_v, on[t], v[at])
	return _put_together(a, folds, _kinds(a[Mesh.ARRAY_COLOR], _inks(car), false, paint))


## The distances at p, which lies on (or just above) the triangle that starts at i.
static func _across(folds: PackedVector3Array, v: PackedVector3Array, i: int, p: Vector3) -> Vector3:
	var out := Vector3(FAR, FAR, FAR)
	for e in 3:
		var here := maxf(absf(folds[i][e]), maxf(absf(folds[i + 1][e]), absf(folds[i + 2][e])))
		if here >= FAR:
			continue
		var from := v[i + e]
		var way := (v[i + (e + 1) % 3] - from).normalized()
		var d := (p - from).cross(way).length()
		out[e] = d if folds[i][e] + folds[i + 1][e] + folds[i + 2][e] > 0.0 else -d
	return out


## The same for a few cards made while racing. Nothing is remembered, so any thread may ask.
static func finished(a: Array, car: Dictionary) -> void:
	var folds := _folds(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], "")
	_mark_up(a, folds, _kinds(a[Mesh.ARRAY_COLOR], _inks(car), false, PackedByteArray()))


func _put_together(a: Array, folds: PackedVector3Array, kinds: PackedByteArray) -> ArrayMesh:
	_mark_up(a, folds, kinds)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _mark_up(a: Array, folds: PackedVector3Array, kinds: PackedByteArray) -> void:
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	uv.resize(folds.size())
	uv2.resize(folds.size())
	for i in folds.size():
		uv[i] = Vector2(folds[i].x, folds[i].y)
		uv2[i] = Vector2(folds[i].z, kinds[i / 3] * 0.1)
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2


## One surface of loose triangles, as PaperKit builds them.
static func _plain(mesh: Mesh) -> Array:
	var a := mesh.surface_get_arrays(0)
	a[Mesh.ARRAY_TANGENT] = null
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in _PLAIN_SLOTS:
			var from: Variant = a[k]
			var to: Variant = from.duplicate()
			to.resize(index.size())
			for i in index.size():
				to[i] = from[index[i]]
			a[k] = to
		a[Mesh.ARRAY_INDEX] = null
	return a


## The fine finish: steel surrounds and rivets, black plates and slots, and the paint's own edges.
static func _fine_kind(q: Color) -> int:
	return LAMP if q.a < 0.5 else TRIM if q.v < 0.05 else METAL if q.s < 0.14 and q.v < 0.80 else PAINT


static func _inks(car: Dictionary) -> Array:
	return ["body", "roof", "accent", "stripe", "wheels"].filter(func(k): return car.has(k)).map(func(k): return PaperKit.lin(car[k]))


## What each triangle is made of, told from its colour as Paper Rally's tools/blender/optimize_cars.py does it. A car may be
## painted grey or black, so whatever has one of the car's own colours, or is known to be bodywork, is paint first.
static func _kinds(c: PackedColorArray, inks: Array, wheel: bool, bodywork: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(c.size() / 3)
	var seen := {}
	for t in out.size():
		if t < bodywork.size() and bodywork[t] > PAINT:
			out[t] = bodywork[t]
			continue
		if bodywork.size() > 0 and (t >= bodywork.size() or bodywork[t] == PAINT):
			out[t] = PAINT if c[t * 3].a > 0.5 else LAMP
			continue
		var q := c[t * 3]
		if not seen.has(q):
			seen[q] = _kind(q, inks, wheel)
		out[t] = seen[q]
	return out


static func _kind(q: Color, inks: Array, wheel: bool) -> int:
	if q.a < 0.5:
		return LAMP
	if absf(q.r - 0.102) < 0.02 and absf(q.g - 0.159) < 0.02 and absf(q.b - 0.216) < 0.02:      # printed glass
		return LAMP
	for ink: Color in inks:
		if ink.s < 0.2:
			continue
		var k := q.v / maxf(ink.v, 0.001)
		if k > 0.5 and k < 1.4 and absf(q.r - ink.r * k) + absf(q.g - ink.g * k) + absf(q.b - ink.b * k) < 0.06 * q.v:
			return PAINT
	if q.v < 0.30 and q.s < 0.5:
		return RUBBER if wheel and q.v < 0.10 else METAL if wheel else TRIM
	if q.s < (0.14 if wheel else 0.08) and q.v < 0.80:
		return METAL
	return PAINT


## For every corner, how far it is from each of its triangle's three edges, if there is a fold or a crease there.
static func _folds(v: PackedVector3Array, n: PackedVector3Array, key: String) -> PackedVector3Array:
	if key != "" and _known.has(key) and _known[key].size() == v.size():
		return _known[key]
	var out := PackedVector3Array()
	out.resize(v.size())
	out.fill(Vector3(FAR, FAR, FAR))
	var names := {}
	var id := PackedInt32Array()
	id.resize(v.size())
	for i in v.size():
		var p := Vector3i((v[i] * 1500.0).round())
		var at: int = names.get(p, -1)
		if at < 0:
			at = names.size()
			names[p] = at
		id[i] = at
	var edges := {}
	for i in range(0, v.size(), 3):
		for e in 3:
			var a := id[i + e]
			var b := id[i + (e + 1) % 3]
			if a == b:
				continue
			var edge := (mini(a, b) << 24) | maxi(a, b)
			var other: int = edges.get(edge, -1)
			if other < 0:
				edges[edge] = i * 3 + e
				continue
			var j := other / 9 * 3
			var turn := n[i].dot(n[j])
			if turn > 0.87 or turn < -0.95:
				continue
			var middle := (v[j] + v[j + 1] + v[j + 2]) / 3.0
			var way := 1.0 if n[i].dot(middle - v[i + e]) < 0.0 else -1.0
			_mark(out, v, i, e, way)
			_mark(out, v, j, other % 3, way)
	if key == "":
		return out
	if _known.size() >= KEPT:
		_known.erase(_known.keys()[0])
	_known[key] = out
	return out


static func _mark(out: PackedVector3Array, v: PackedVector3Array, i: int, e: int, way: float) -> void:
	var far := v[i + (e + 2) % 3]
	var from := v[i + e]
	var to := v[i + (e + 1) % 3]
	var d := (far - from).cross((to - from).normalized()).length()
	var p := out[i + e]
	p[e] = 0.0
	out[i + e] = p
	p = out[i + (e + 1) % 3]
	p[e] = 0.0
	out[i + (e + 1) % 3] = p
	p = out[i + (e + 2) % 3]
	p[e] = d * way
	out[i + (e + 2) % 3] = p
