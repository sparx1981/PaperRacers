class_name Parked
extends RefCounted
## Cars standing about in the scenery. They are the real cars of the garage in everyday colours, with the smallest folds
## left out and plain wheels: tidy at the kerb, worn, or bent for the banger pit.

const PANE := Color(0.102, 0.159, 0.216)      # what card.gdshader takes for a window
const LEAST := 0.0032                         # folds smaller than this, in square metres, are left out
const STREET := [      # [car, colour, second colour]
	["alder", "#e8b030", "#2b2b2b"], ["rook", "#2f7d8c", "#e4dccb"], ["otter", "#d8cfbd", "#7a3b3b"],
	["scarab", "#c8553d", "#efe3c8"], ["pip", "#4f8a55", "#efe3c8"], ["cormorant", "#39507f", "#cfc6b4"]]
const BANGERS := [["gazelle", "#c4433a", "#efe6d4"], ["comet", "#dc9a30", "#2c2a30"], ["otter", "#33798a", "#e0b545"], ["alder", "#4f8a55", "#efe6d4"], ["cormorant", "#80549a", "#efe6d4"], ["pip", "#cfc4ae", "#c4433a"]]

static var _made := {}


## A car at the kerb. The first of the six is a taxi, with its sign lit.
static func street(k: int) -> Mesh:
	var pick: Array = STREET[k % STREET.size()]
	return _car("street%d" % (k % STREET.size()), pick, {"taxi": k % STREET.size() == 0, "wear": 0.12})


## A banger that has been in a race or two: dented, faded, rusty, a number on the roof and doors.
static func banger(k: int) -> Mesh:
	return _car("banger%d" % (k % BANGERS.size()), BANGERS[k % BANGERS.size()], {"wear": 0.9, "dent": 0.08, "race": 11 + k * 17 % 80, "hood": k % 2 == 1})


## What is left when a monster truck has been over it.
static func flattened(k: int) -> Mesh:
	return _car("flat%d" % (k % BANGERS.size()), BANGERS[k % BANGERS.size()], {"wear": 1.0, "dent": 0.12, "squash": 0.46, "race": 23 + k * 13 % 70})


## Three of those side by side, for the trucks to climb over.
static func row(k: int) -> Mesh:
	var st := SurfaceTool.new()
	for q in 3:
		st.append_from(flattened(k + q * 2), 0, Transform3D(Basis(Vector3.UP, 0.2 * sin(q * 3.0) + (PI if (k + q) % 2 else 0.0)), Vector3(-2.5 + q * 2.5, 0, 0.3 * sin(q * 2.0 + k))))
	var out := st.commit()
	out.set_meta("worn", true)
	return out


## Left for good, up to its sills in mud: a wheel gone and the bonnet up.
static func hulk(k: int) -> Mesh:
	return _car("hulk%d" % (k % BANGERS.size()), BANGERS[k % BANGERS.size()], {"wear": 1.0, "dent": 0.09, "race": 31 + k * 7 % 60, "hood": true, "lost": 1, "sunk": 0.16})


static func _car(key: String, pick: Array, how: Dictionary) -> Mesh:
	if not _made.has(key):
		_made[key] = _build(pick, how)
	return _made[key]


static func _build(pick: Array, how: Dictionary) -> Mesh:
	var car: Dictionary = Roster.by_id(pick[0]).duplicate()
	var old: float = how.get("wear", 0.0)
	var mud := Color("#96694c")
	car["body"] = Color(pick[1]).lerp(mud, 0.2 * old)
	car["accent"] = Color(pick[2]).lerp(mud, 0.2 * old)
	car["stripe"] = car["accent"]
	var number: int = how.get("race", 0)
	var stock := StandardMaterial3D.new()
	var model := CarModel.build(car, number, stock, true)
	var b := PaperKit.Builder.new(number + 3)
	b.wear = old
	var print := CarModel.livery_mesh(car, number)      # the race stripes and numbers are laid on last, so they can be told apart
	var print_size := print.surface_get_array_len(0) if print.get_surface_count() > 0 else 0
	var shell := (model.body as Node3D).get_child(0) as MeshInstance3D
	var lie := Transform3D(Basis.from_euler(Vector3(0.05, 0.0, -0.08)), Vector3(0, -float(how["sunk"]), 0)) if how.has("sunk") else Transform3D()
	var bend := func(p: Vector3) -> Vector3:
		return lie * _bent(p, how.get("dent", 0.0), how.get("squash", 1.0), number)
	var points := (shell.mesh as ArrayMesh).surface_get_array_len(0)
	_take(b, shell.mesh, LEAST, 0, points - print_size, bend)
	if number > 0:
		_take(b, shell.mesh, 0.0005, points - print_size, points, bend)
	if model.glazing:
		_take(b, (model.glazing as MeshInstance3D).mesh, 0.0, 0, -1, bend, PANE)
	for part: String in model.detach:
		if part != "sp" if number == 0 else part == "bf" or part == "sp" and number % 2 == 0:      # no wings in the street; mirrors go first
			_take(b, (model.detach[part] as MeshInstance3D).mesh, 0.002, 0, -1, bend)
	for k in 4:
		var at: Vector3 = (model.wheels[k] as Node3D).position
		if k == int(how.get("lost", -1)):
			continue
		var out := signf(at.x)
		var r: float = model.wheel_r
		var flat := at + Vector3(0, -0.06 if how.has("squash") else 0.0, 0)
		ArenaKit.wheel(b, lie * flat, r, 0.24, Color("#8f8b86") if old > 0.5 and k % 2 == 0 else Color("#c9ced2"))
		b.box(lie * (flat + Vector3(out * 0.125, 0, 0)), Vector3(0.03, r * 0.42, r * 0.42), Transform3D(), Color("#3a383c"))
	var top: float = (shell.mesh as Mesh).get_aabb().end.y
	if how.get("taxi", false):
		b.box(Vector3(0, top + 0.02, -0.2), Vector3(0.74, 0.05, 0.3), Transform3D(), Color("#2b2b2b"))
		b.box(Vector3(0, top + 0.13, -0.2), Vector3(0.6, 0.18, 0.2), Transform3D(), Color("#fff0c0"), Color(-1, 0, 0), true)
	if how.get("hood", false):      # the bonnet stands open on the engine
		var shape := CarModel.shape(car.style)
		var deck: float = float(shape.ride) + float(shape.low)
		var from: float = float(shape.cab_f) + 0.06
		var long: float = float(shape.L) * 0.5 - from - 0.16
		var wide: float = float(shape.W) * 0.72
		b.box(Vector3(0, deck - 0.02, from + long * 0.5), Vector3(wide, 0.06, long), lie, Color("#26242a"))
		b.box(Vector3(0.05, deck + 0.05, from + long * 0.5), Vector3(wide * 0.5, 0.14, long * 0.55), lie, Color("#7d7f84"), Color("#96989c"))
		b.box(Vector3(0.05, deck + 0.14, from + long * 0.45), Vector3(0.26, 0.08, 0.26), lie, Color("#b0362a"))
		var lid := lie * Transform3D(Basis(Vector3.RIGHT, -0.95) * Basis(Vector3.BACK, 0.06), Vector3(0, deck + 0.03, from))
		b.box(Vector3(0, 0.02, long * 0.5), Vector3(wide, 0.035, long), lid, car["body"], (car["body"] as Color).lightened(0.08))
	(model.root as Node3D).free()
	return b.mesh()


## Copies the larger folds of a mesh, from one of its points to another (-1: the last).
static func _take(b: PaperKit.Builder, mesh: Mesh, least: float, from: int, to: int, bend: Callable, tint := Color(0, 0, 0, 0)) -> void:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var far := Vector4.ONE * PaperKit.Builder.FAR
	b._rims = [far, far, far]      # these are only bits of panels: their edges are not where paint wears off
	for i in range(from, v.size() if to < 0 else to, 3):
		if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length_squared() < 4.0 * least * least:
			continue
		var p: Vector3 = bend.call(v[i])
		var q: Vector3 = bend.call(v[i + 1])
		var r: Vector3 = bend.call(v[i + 2])
		var out := (r - p).cross(q - p)
		out = out.normalized() if out.length_squared() > 1e-10 and out.dot(n[i]) > 0.0 else n[i]
		var ink: Array = [tint, tint, tint] if tint.a > 0.0 else [0, 1, 2].map(func(k: int) -> Color: return Color(c[i + k].r, c[i + k].g, c[i + k].b))      # nobody left the lights on
		b.tri3(p, q, r, out, ink[0], ink[1], ink[2])
	b._rims = []


## Dents in the bodywork (the same point always moves the same way, so nothing comes apart), and the roof pressed down.
static func _bent(p: Vector3, dent: float, squash: float, seed_v: int) -> Vector3:
	if squash < 1.0:
		var low := 0.42
		if p.y > low:
			var here := squash + 0.18 * sin(p.z * 1.7 + seed_v) + 0.10 * sin(p.x * 2.9 + seed_v * 2.0)
			p.y = low + (p.y - low) * clampf(here, 0.12, 0.8)
			p.x *= 1.05
	if dent > 0.0:
		var u := p * 1.6 + Vector3(seed_v, seed_v * 0.7, seed_v * 1.3)
		var hit := Vector3(sin(u.y * 1.3 + u.z * 2.3), sin(u.x * 2.1 + u.z * 1.9) - 0.4, sin(u.x * 1.7 + u.y * 2.6))
		p += hit * dent * smoothstep(0.25, 0.6, p.y) * Vector3(0.8, 0.8, 0.7)
	return p
