class_name Fittings
extends RefCounted
## What is bolted on to the detailed car: vents, latches, coolers, tow hook, exhausts, fan guards and the faces of the wheels,
## as in Paper Rally (its fleet_exterior.gd and hopper_exterior.gd). Everything fixed is one mesh, and a wheel's face another
## that turns with it.

## Bolt-on parts for each concept car: part, place (mirrored unless it is on the centre line), size and turn round the vertical.
const CONCEPTS := {
	"concept_apex": [["Outlet", Vector3(0, 0.62, -2.40), Vector3.ONE, 0.0], ["Fin", Vector3(1.052, 0.275, 2.14), Vector3(1.3, 1.1, 1.5), 0.0],
		["Brace", Vector3(0.918, 0.30, -0.45), Vector3(1.0, 0.60, 0.60), PI * 0.5], ["Latch", Vector3(0.18, 1.19, -2.07), Vector3(0.9, 0.9, 0.9), 0.0]],
	"concept_halo": [["Outlet", Vector3(0.30, 0.42, -2.40), Vector3.ONE, 0.0], ["Cooler", Vector3(0, 0.535, -2.372), Vector3(1.30, 0.60, 1.2), 0.0],
		["Brace", Vector3(1.236, 0.27, 0.28), Vector3(0.9, 0.60, 0.60), PI * 0.5], ["Tow", Vector3(0.62, 0.30, -2.34), Vector3(0.8, 0.8, 0.8), 0.0]],
	"concept_aurelia": [["Outlet", Vector3(0, 0.44, -2.39), Vector3(1.4, 1.4, 1.0), 0.0], ["Latch", Vector3(0.36, 0.985, -2.10), Vector3(0.9, 0.9, 0.9), 0.0],
		["Cooler", Vector3(0.80, 0.545, 0.606), Vector3(0.38, 0.62, 0.5), PI], ["Tow", Vector3(0.62, 0.30, -2.30), Vector3(0.8, 0.8, 0.8), 0.0]],
	"concept_relay": [["Outlet", Vector3(0.86, 0.33, -1.02), Vector3(0.7, 0.7, 1.0), 0.0], ["Vent", Vector3(0, 0.872, -1.60), Vector3(0.62, 0.7, 0.9), 0.0]],
	"concept_wedge": [["Outlet", Vector3(0.20, 0.72, -2.31), Vector3(0.8, 0.8, 1.0), 0.0], ["Cooler", Vector3(0, 0.50, -2.225), Vector3(0.62, 0.80, 1.2), 0.0],
		["Brace", Vector3(0.44, 0.335, -2.24), Vector3(0.7, 0.7, 0.7), 0.0], ["Latch", Vector3(0.46, 1.085, -2.13), Vector3(0.9, 0.9, 0.9), 0.0]],
}

static var _parts := {}       # kit -> {part: Mesh}

var _mounts: Array = []       # [part, where]
var _hub := "Rally"
var _hub_pose := Transform3D.IDENTITY


static func kit(car: Dictionary) -> String:
	return "sandhopper" if car.style == "buggy" else "fleet"


static func _part(of: String, part: String) -> Mesh:
	if not _parts.has(of):
		var found := {}
		var scene := (load("res://assets/fittings/%s.glb" % of) as PackedScene).instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			found[String(node.name)] = node.mesh
		scene.free()
		_parts[of] = found
	return _parts[of][part]


func bolt_on(model: Dictionary, car: Dictionary, mat: Material) -> void:
	var paint := PaperKit.lin(car.body)
	var fixed: ArrayMesh
	var face: ArrayMesh
	var ends: Array = []      # [first corner, last corner, where] of each part, so a lost bumper takes its own with it
	if kit(car) == "sandhopper":
		fixed = _painted(_part("sandhopper", "Chassis"), paint)
		face = _painted(_part("sandhopper", "WheelTrim"), paint)
	else:
		_choose(model, CarModel.shape(car.style))
		var st := SurfaceTool.new()
		if not _mounts.is_empty():
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for m: Array in _mounts:
				var part := _part("fleet", m[0])
				st.append_from(part, 0, m[1])
				var from: int = ends[-1][1] if ends else 0
				ends.append([from, from + part.surface_get_array_len(0), m[1].origin])
			fixed = _painted(st.commit(), paint)
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(_part("fleet", _hub), 0, _hub_pose)
		face = _painted(st.commit(), paint)
	if fixed:
		model["fittings"] = _node(fixed, mat)
		model["fitted"] = ends
		(model.body as Node3D).add_child(model.fittings)
	for wheel: Node3D in model.wheels:
		var trim := _node(face, mat)
		trim.rotation.y = PI if wheel.position.x < 0.0 else 0.0
		wheel.get_child(0).add_child(trim)


func _node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	return n


## The parts that are painted take the car's own colour.
static func _painted(from: Mesh, paint: Color) -> ArrayMesh:
	var a := from.surface_get_arrays(0)
	var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var kinds: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in kinds.size():
		if roundi(kinds[i].y * 10.0) == 1:
			colours[i] = paint
	a[Mesh.ARRAY_COLOR] = colours
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _put(part: String, at: Vector3, size := Vector3.ONE, turned := Basis.IDENTITY) -> void:
	_mounts.append([part, Transform3D(turned * Basis.from_scale(size), at)])


func _choose(model: Dictionary, P: Dictionary) -> void:
	var style: String = model.style
	var half: float = model.length * 0.5
	var width: float = model.width
	var radius: float = model.wheel_r
	var buggy := style in ["scorpion", "sandrail"]
	var concept := style.begins_with("concept_")
	var utility := style in ["suv", "patrol", "truck"]
	var heritage := style in ["classic", "beetle", "mini", "escort", "berlinette", "capri", "gtv6"]
	_hub = "Cross" if buggy or utility else "Centre" if concept else "Classic" if heritage else "Rally"
	var wheel: Mesh = (model.wheels[0].get_child(0).get_child(0) as MeshInstance3D).mesh
	var bound := wheel.get_aabb()
	var out := 0.0
	for v: Vector3 in wheel.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if Vector2(v.y, v.z).length() < radius * 0.225:
			out = maxf(out, v.x)
	_hub_pose = Transform3D(Basis.from_scale(Vector3.ONE * radius / 0.4), Vector3(clampf(out, bound.end.x - 0.035, bound.end.x), 0, 0))
	if buggy:
		for side: float in [-1.0, 1.0]:
			_put("FanGuard", Vector3(0.27 * side, 1.03, -1.95))
			_put("Outlet", Vector3(0.36 * side, 0.68, -1.90))
			_put("Brace", Vector3(0.63 * side, 0.62, 0), Vector3.ONE * 1.45, Basis(Vector3.UP, PI * 0.5))
			_put("Latch", Vector3(0.54 * side, 1.68, -0.68), Vector3(1.15, 1.0, 1.4), Basis(Vector3.RIGHT, PI * 0.5))
		_put("Cooler", Vector3(0, 0.744, 2.214), Vector3(0.49, 0.46, 0.7), Basis(Vector3.UP, PI))
		_put("Vent", Vector3(0, 0.899, 1.39), Vector3(1.36, 0.86, 1.36), Basis(Vector3.RIGHT, 0.109))
		_put("Cooler", Vector3(0, 0.733, -1.806), Vector3(0.97, 0.94, 1))
		_put("Brace", Vector3(0, 0.584, -1.79), Vector3(1.19, 1.4, 1.4))
		_put("Tow", Vector3(0, 0.56, -1.82))
		return
	if concept:
		for item: Array in CONCEPTS[style]:
			var at: Vector3 = item[1]
			for side: float in ([-1.0, 1.0] if at.x > 0.0 else [1.0]):
				_put(item[0], Vector3(at.x * side, at.y, at.z), item[2], Basis(Vector3.UP, (-side if at.x > 0.0 else 1.0) * float(item[3])))
		return
	var taper := CarModel._body_taper(style).y
	var ride: float = P.ride
	var rear := -half
	_put("Outlet", Vector3((model.exhaust as Vector3).x * (1.0 - taper), ride + 0.015, rear - 0.177), Vector3(1.0 - taper, 1, 1))
	var run: float = P.bon - 0.25
	var tilt := Basis(Vector3.RIGHT, atan2(0.04, run))
	for side: float in [-1.0, 1.0]:
		var flap_z := rear + 0.8 - radius - 0.12
		var fold := 1.0 - taper * smoothstep(0.0, 0.42, absf(flap_z) - half + 0.42)
		var flap_h := (ride + 0.08) * 0.55
		_put("Flap", Vector3(side * (width * 0.5 - 0.2) * fold, 0.13 + flap_h * 0.5, flap_z - 0.019), Vector3(0.93 * fold, flap_h / 0.28, 1))
		var span := maxf(0.32, 2.0 * (half - 0.8 - radius - 0.105))
		_put("Brace", Vector3(side * (width * 0.5 + 0.047), ride + 0.061, 0), Vector3(span, 0.62, 0.56), Basis(Vector3.UP, -side * PI * 0.5))
		if not heritage and not P.get("louvres", false):
			_put("Vent", Vector3(side * width * 0.175, ride + float(P.low) - 0.019, half - 0.25 - run * 0.53), Vector3(0.83, 0.84, minf(1.15, run * 1.8)), tilt)
		if heritage or utility:
			_put("Latch", Vector3(side * width * 0.168 * (1.0 - taper), ride + float(P.tail) * 0.77, rear - 0.009), Vector3.ONE * 0.86)
	if not heritage:
		_put("Tow", Vector3(width * 0.19, ride + 0.042, rear - 0.087), Vector3.ONE * 0.85)
