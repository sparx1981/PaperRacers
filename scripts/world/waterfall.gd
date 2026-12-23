class_name Waterfall
extends RefCounted
## A fall from the line a-c, thrown clear by `throw`, down to the height `foot`: the curtain itself, white water spreading
## where it lands, and mist hanging over it.

const RELIEF := preload("res://assets/textures/relief_water.png")
const ROWS := 12


## Gives back the curtain's material, for turning its `veil` down.
static func add(parent: Node3D, world: World, a: Vector3, c: Vector3, throw: Vector3, foot: float, tint := Color("#8fd6e6"), solid := 0.95, pool := true) -> ShaderMaterial:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := a.distance_to(c)
	var n := maxi(int(wide / 1.5), 1)
	var at := func(u: float, v: float) -> Vector3:
		var p := a.lerp(c, u)
		return p + throw * sqrt(v) + Vector3(0, -(p.y - foot) * v, 0)
	for r in ROWS:
		for k in n:
			var u0 := float(k) / n
			var u1 := float(k + 1) / n
			var v0 := float(r) / ROWS
			var v1 := float(r + 1) / ROWS
			for q: Array in [[u0, v0], [u1, v0], [u1, v1], [u0, v0], [u1, v1], [u0, v1]]:
				st.set_color(Color(tint, solid * (1.0 - 0.7 * pow(absf(q[0] * 2.0 - 1.0), 8.0))))
				st.set_uv(Vector2(q[0] * wide + a.x * 0.37, q[1] * (a.y - foot + throw.length())))
				st.set_uv2(Vector2(q[1], 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(at.call(q[0], q[1]))
	var m := _node(parent, world, st, preload("res://shaders/curtain.gdshader"), 1)
	if pool:
		_plunge(parent, world, at.call(0.0, 1.0), at.call(1.0, 1.0), clampf((a.y - foot) * 0.55, 2.2, 6.5))
		_mist(parent, world, at.call(0.0, 1.0), at.call(1.0, 1.0), clampf((a.y - foot) * 0.16, 0.7, 2.0))
	return m


static func _node(parent: Node3D, world: World, st: SurfaceTool, shader: Shader, order: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = order
	m.set_shader_parameter("relief", RELIEF)
	world.materials.append(m)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return m


## A flat ring of foam round the line p-q, `reach` metres wide.
static func _plunge(parent: Node3D, world: World, p: Vector3, q: Vector3, reach: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way := Vector3(q.x - p.x, 0, q.z - p.z)
	var long := way.length()
	way = way.normalized()
	var side := Vector3(-way.z, 0, way.x)
	var rim: Array = []      # [foot, outward]
	var ends := 8
	var steps := maxi(int(long / 2.0), 1)
	for k in steps + 1:
		rim.append([p + way * long * k / steps, side])
	for k in range(1, ends):
		rim.append([q, side.rotated(Vector3.UP, -PI * k / ends) if side.rotated(Vector3.UP, -PI * 0.5).dot(way) > 0.0 else side.rotated(Vector3.UP, PI * k / ends)])
	for k in steps + 1:
		rim.append([q - way * long * k / steps, -side])
	for k in range(1, ends):
		rim.append([p, (-side).rotated(Vector3.UP, -PI * k / ends) if side.rotated(Vector3.UP, -PI * 0.5).dot(way) > 0.0 else (-side).rotated(Vector3.UP, PI * k / ends)])
	var round := 0.0
	for k in rim.size():
		var e: Array = rim[k]
		var f: Array = rim[(k + 1) % rim.size()]
		var e1: Vector3 = e[0] + e[1] * reach
		var f1: Vector3 = f[0] + f[1] * reach
		var step := maxf((e[0] as Vector3).distance_to(f[0]), e1.distance_to(f1) * 0.5)
		for v: Array in [[e[0], round, 0.0], [f[0], round + step, 0.0], [f1, round + step, reach], [e[0], round, 0.0], [f1, round + step, reach], [e1, round, reach]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.set_uv2(Vector2(reach, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0] + Vector3(0, 0.05, 0))
		round += step
	_node(parent, world, st, preload("res://shaders/plunge.gdshader"), 0)


static func _mist(parent: Node3D, world: World, p: Vector3, q: Vector3, size: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := clampi(int(p.distance_to(q) / 1.6), 4, 14)
	for k in n:
		var u := (k + 0.5) / n
		st.set_color(Color(Color.WHITE, 0.42))
		st.set_uv2(Vector2(size * (0.8 + 0.5 * absf(sin(k * 2.3))), fposmod(k * 0.618, 1.0)))
		st.set_normal(Vector3.UP)
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(c)
			st.add_vertex(p.lerp(q, u) + Vector3(0, 0.3, 0))
	var m := _node(parent, world, st, preload("res://shaders/plume.gdshader"), 2)
	m.set_shader_parameter("sheet", Weather.PUFFS)
	for v: Array in [["life", 2.6], ["way", Vector3(0.5, 3.0, 0.7)], ["scatter", 1.0], ["grow", 1.8], ["shade", Vector3(0.80, 0.90, 0.93)]]:
		m.set_shader_parameter(v[0], v[1])
	(parent.get_child(parent.get_child_count() - 1) as MeshInstance3D).extra_cull_margin = 12.0
