class_name Sunbeams
extends MultiMeshInstance3D
## Shafts of sunlight coming down between the trees on the wooded levels: one batch, one draw.

const WOODS := {"forest": 130, "lake": 70, "lakes": 70, "jungle": 110, "blossom": 70, "hill": 50}

var _mat: ShaderMaterial


func build(track: Track) -> void:
	visible = false
	var many: int = WOODS.get(track.def.theme, 0)
	if many == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track.def.theme) + 3
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/sunbeam.gdshader")
	_mat.render_priority = 3
	var card := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 12, 0), Vector3(-1, 12, 0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	card.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var spots: Array = []
	while spots.size() < many:
		# In twos and threes, as they come through one gap in the leaves.
		var s := rng.randf() * track.length
		var i := track.index_at(s)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var lat := side * (Track.WIDTH * 0.5 + rng.randf_range(-2.5, 13.0))
		if track.in_gap(s) or track.in_tunnel(s, 12.0) or track.kind[0 if lat > 0.0 else 1][i] == Track.RAIL:
			spots.append(null)
			continue
		for k in rng.randi_range(2, 3):
			var p := track.pts[i] + track.nrm[i] * lat + Vector2(rng.randf_range(-3.4, 3.4), rng.randf_range(-3.4, 3.4))
			spots.append(Vector3(p.x, maxf(track.ground(p), 0.0) if absf(lat) > Track.WIDTH * 0.5 + 1.0 else track.height(s), p.y))
	spots = spots.filter(func(q: Variant) -> bool: return q != null)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = spots.size()
	for k in spots.size():
		mm.set_instance_transform(k, Transform3D(Basis(), spots[k]))
		mm.set_instance_custom_data(k, Color(rng.randf_range(1.0, 3.4), rng.randf_range(13.0, 21.0), rng.randf_range(0.5, 1.0), rng.randf()))
	multimesh = mm
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(track.bounds.position.x - 40.0, -20.0, track.bounds.position.y - 40.0), Vector3(track.bounds.size.x + 80.0, 90.0, track.bounds.size.y + 80.0))


func light(way: Vector3, ink: Color, power: float) -> void:
	visible = _mat != null and power > 0.02
	if visible:
		_mat.set_shader_parameter("way", way.normalized())
		_mat.set_shader_parameter("ink", ink)
		_mat.set_shader_parameter("power", power * 0.64)
