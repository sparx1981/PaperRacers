extends SceneTree
## Second half of tools/beasts.py: turns what it wrote into meshes the game can load.


func _initialize() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/beasts.json"))
	DirAccess.make_dir_recursive_absolute("res://assets/models/beasts")
	for kind: String in all:
		var q: Dictionary = all[kind]
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		var col := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for k in q.leg.size():
			pos.append(Vector3(q.pos[k * 3], q.pos[k * 3 + 1], q.pos[k * 3 + 2]))
			nrm.append(Vector3(q.nrm[k * 3], q.nrm[k * 3 + 1], q.nrm[k * 3 + 2]).normalized())
			col.append(PaperKit.lin(Color(q.col[k * 3], q.col[k * 3 + 1], q.col[k * 3 + 2])))
			uv.append(Vector2(q.leg[k], q.down[k]))
			uv2.append(Vector2(q.head[k], q.tail[k]))
		# Godot winds its triangles the other way.
		for k in range(0, pos.size(), 3):
			for list: Variant in [pos, col, uv, uv2]:
				var t: Variant = list[k + 1]
				list[k + 1] = list[k + 2]
				list[k + 2] = t
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = pos
		data[Mesh.ARRAY_NORMAL] = nrm
		data[Mesh.ARRAY_COLOR] = col
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_TEX_UV2] = uv2
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		mesh.custom_aabb = mesh.get_aabb().grow(0.4)
		mesh.set_meta("how", Vector4(q.hip, q.ny, q.nz, q.long))
		mesh.set_meta("hips", Vector4(q.hips[0], q.hips[1], q.hips[2], q.hips[3]))
		mesh.set_meta("tall", q.tall)
		ResourceSaver.save(mesh, "res://assets/models/beasts/%s.res" % kind, ResourceSaver.FLAG_COMPRESS)
		print(kind, " ", pos.size() / 3)
	quit()
