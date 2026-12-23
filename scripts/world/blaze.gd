class_name Blaze
extends RefCounted
## Every fire that burns all the time: barrels, braziers, campfires, burning trees. The same stuff as the stadium's jets.


## All in one mesh: [[foot, width, height], ...]. Four flames to a fire.
static func of(spots: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seed_v := 0.137
	for f: Array in spots:
		for k in 4:
			var size: float = [1.0, 0.74, 0.62, 0.5][k]
			var a := k * 2.2 + float(f[1]) + seed_v * 6.0
			var foot: Vector3 = f[0] + (Vector3(cos(a), 0, sin(a)) * float(f[1]) * 0.26 if k else Vector3.ZERO)
			seed_v = fposmod(seed_v + 0.618, 1.0)
			st.set_color(Color(seed_v, 0, 0))
			st.set_uv2(Vector2(float(f[1]), float(f[2])) * size)
			st.set_normal(Vector3.UP)
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(c)
				st.add_vertex(foot)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blaze.gdshader")
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 5.0
	return node
