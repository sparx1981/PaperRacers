class_name Chalk
extends RefCounted
## White drawings from the graffiti sheet, laid on roads and walls. One batch a level.

var _ink := SurfaceTool.new()


func _init() -> void:
	_ink.begin(Mesh.PRIMITIVE_TRIANGLES)


## The drawings listed for the track, on the road itself: in strips, to follow it over humps and up ramps.
func on_road(track: Track) -> void:
	for c: Array in track.def.chalk:
		var i := track.nearest(Vector2(c[0], c[1]))
		var half := float(c[3]) * 0.5
		var right := -track.nrm[i] * half
		for row in 6:
			var corner := func(x: float, k: int) -> Vector3:
				var at := posmod(i + int((k / 6.0 - 0.5) * half * 2.0 / Track.STEP), track.pts.size())
				var p: Vector2 = track.pts[at] + right * x
				return Vector3(p.x, track.height(at * track.length / track.pts.size()) + track.lean(at, -x * half) + 0.05, p.y)
			quad([corner.call(-1.0, row), corner.call(1.0, row), corner.call(1.0, row + 1), corner.call(-1.0, row + 1)], c[2], row / 6.0, (row + 1) / 6.0, Vector3.UP)


## One picture off the sheet, or the slice of it between two heights: bottom left, bottom right, top right, top left.
func quad(at: Array, picture: int, low: float, high: float, normal: Vector3) -> void:
	var cell := Vector2(picture % 4, picture / 4)
	for k: int in [0, 2, 1, 0, 3, 2]:
		var uv := Vector2(0.01 if k in [0, 3] else 0.99, 1.0 - lerpf(0.01, 0.99, low if k < 2 else high))
		_ink.set_uv((cell + uv) / Vector2(4, 3))
		_ink.set_normal(normal)
		_ink.add_vertex(at[k])


func finish(parent: Node3D) -> void:
	var chalk := StandardMaterial3D.new()
	chalk.albedo_texture = preload("res://assets/tracks/graffiti.png")
	chalk.albedo_color = Color(0.93, 0.90, 0.84, 0.85)
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk.roughness = 1.0
	chalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink.set_material(chalk)
	var marks := MeshInstance3D.new()
	marks.mesh = _ink.commit()
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(marks)
