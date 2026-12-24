class_name Armco
extends Node3D
## The steel barriers (World.bends says which), in lengths of a dozen metres so one can be bent without rebuilding the rest. A hit
## buckles the rail outward and it stays bent until the next race.

const LENGTH := 12.0
const MOST := 0.75       # metres a rail may be pushed out in all

var _builders := {}      # [side, number] -> PaperKit.Builder
var _parts: Array = []   # {node, plain (its mesh as built), box, first (its points as built), arrays (once bent)}


## The builder that the stretch of rail at lap distance s belongs to.
func at(side: int, s: float) -> PaperKit.Builder:
	var key := [side, int(s / LENGTH)]
	if not _builders.has(key):
		_builders[key] = PaperKit.Builder.new(41)
	return _builders[key]


func finish(mat: Material) -> void:
	for b: PaperKit.Builder in _builders.values():
		var node := MeshInstance3D.new()
		node.mesh = b.mesh()
		node.material_override = mat
		add_child(node)
		_parts.append({"node": node, "plain": node.mesh, "box": node.mesh.get_aabb(), "first": node.mesh.surface_get_arrays(0), "arrays": []})
	_builders.clear()


func reset() -> void:
	for p: Dictionary in _parts:
		if not p.arrays.is_empty():
			p.arrays = []
			(p.node as MeshInstance3D).mesh = p.plain


## A car struck at `where` (road height `y`), driving the rail toward `outward`.
func bend(where: Vector2, y: float, outward: Vector2, strength: float) -> void:
	var depth := clampf(strength * 0.05, 0.12, 0.6)
	var reach := 1.1 + strength * 0.13
	var hit := Vector3(where.x, y + 0.5, where.y)
	for p: Dictionary in _parts:
		if (p.box as AABB).grow(reach).has_point(hit):
			_buckle(p, hit, Vector3(outward.x, 0, outward.y), depth, reach)


func _buckle(p: Dictionary, hit: Vector3, out: Vector3, depth: float, reach: float) -> void:
	var plain: PackedVector3Array = p.first[Mesh.ARRAY_VERTEX]
	if p.arrays.is_empty():
		p.arrays = p.first.duplicate()
	var vs: PackedVector3Array = p.arrays[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = p.arrays[Mesh.ARRAY_NORMAL]
	var cs: PackedColorArray = p.arrays[Mesh.ARRAY_COLOR]
	for i in range(0, vs.size(), 3):
		var moved := false
		for k in range(i, i + 3):
			var from := plain[k]
			var gap := from - hit
			gap.y = 0.0
			var near := 1.0 - gap.length() / reach
			if near <= 0.0:
				continue
			moved = true
			near = near * near * (3.0 - 2.0 * near) * smoothstep(-0.05, 0.28, from.y - hit.y + 0.5)      # a post keeps its foot in the ground
			# Card does not bend smoothly: every seam goes its own way a little. Corners that met still meet.
			var grain := sin(from.x * 9.7 + from.z * 7.3) * 0.5 + sin(from.x * 4.1 - from.z * 6.9 + from.y * 5.0) * 0.5
			var high := clampf(from.y - hit.y + 0.5, 0.0, 1.0)
			var push := out * depth * near * (0.65 + 0.45 * high + 0.35 * grain) + Vector3.DOWN * depth * near * high * (0.32 + 0.2 * grain)
			vs[k] = from + (vs[k] - from + push).limit_length(MOST)
			# Scraped: paint and dirt where the car went along it.
			if near > 0.35 and ns[k].dot(out) < -0.2:
				cs[k] = cs[k].lerp(Color(0.10, 0.09, 0.09, 1.0), 0.32 * near * (0.6 + 0.4 * grain))
		if moved:
			var n := (vs[i + 2] - vs[i]).cross(vs[i + 1] - vs[i]).normalized()
			if n.length_squared() > 0.5:
				for k in range(i, i + 3):
					ns[k] = n
	p.arrays[Mesh.ARRAY_VERTEX] = vs
	p.arrays[Mesh.ARRAY_NORMAL] = ns
	p.arrays[Mesh.ARRAY_COLOR] = cs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p.arrays)
	(p.node as MeshInstance3D).mesh = m
