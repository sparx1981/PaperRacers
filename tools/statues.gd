extends SceneTree
## Second half of tools/statues.py: turns what it wrote into meshes the game can load.


func _initialize() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/statues.json"))
	DirAccess.make_dir_recursive_absolute("res://assets/models/statues")
	for kind: String in all:
		var q: Dictionary = all[kind]
		var pos := PackedVector3Array()
		var nrm := PackedVector3Array()
		var col := PackedColorArray()
		for f in q.skin.size():
			var ink := PaperKit.lin(Color(q.col[f * 3], q.col[f * 3 + 1], q.col[f * 3 + 2]), q.skin[f])
			for k: int in [0, 2, 1]:      # Godot winds its triangles the other way
				var i: int = (f * 3 + k) * 3
				pos.append(Vector3(q.pos[i], q.pos[i + 1], q.pos[i + 2]))
				nrm.append(Vector3(q.nrm[f * 3], q.nrm[f * 3 + 1], q.nrm[f * 3 + 2]).normalized())
				col.append(ink)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = pos
		data[Mesh.ARRAY_NORMAL] = nrm
		data[Mesh.ARRAY_COLOR] = col
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		ResourceSaver.save(mesh, "res://assets/models/statues/%s.res" % kind, ResourceSaver.FLAG_COMPRESS)
		print(kind, " ", pos.size() / 3)
	quit()
