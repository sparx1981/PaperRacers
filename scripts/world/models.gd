class_name Models
extends RefCounted
## The generated landmark models, resized so each has the footprint asked for and sits on the ground.

const FILES := {"cabin": preload("res://assets/models/cabin.glb"), "rocks": preload("res://assets/models/rocks.glb"), "jetty": preload("res://assets/models/jetty.glb")}


## `length` is the longest side on the ground, in metres. `sink` lowers it into the ground or water.
static func make(kind: String, length: float, sink := 0.0) -> Node3D:
	var holder := Node3D.new()
	var model: Node3D = FILES[kind].instantiate()
	holder.add_child(model)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var n: Node3D = mi
		while n != model:
			xf = n.transform * xf
			n = n.get_parent()
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m:   # flat card: no shine
				m.roughness = 1.0
				m.metallic = 0.0
				m.metallic_specular = 0.0
				if kind == "rocks":   # the generated stone reads near-black from above
					m.albedo_color = Color(2.1, 2.0, 1.85)
	var k := length / maxf(box.size.x, box.size.z)
	var mid := box.get_center()
	model.scale = Vector3.ONE * k
	model.position = Vector3(-mid.x * k, -box.position.y * k - sink, -mid.z * k)
	return holder
