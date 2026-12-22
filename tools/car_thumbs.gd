extends SceneTree
## Photographs every car for the row of small pictures on the car choice page. Run after changing a car, on a
## machine with a display:
##     godot --path . --rendering-driver opengl3 --script tools/car_thumbs.gd

var _preview: CarPreview
var _cars := []
var _n := -1


func _process(_delta: float) -> bool:
	if _preview == null:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/paper.gdshader")
		_preview = CarPreview.new()
		_preview.mat = mat
		_preview.still = true
		root.add_child(_preview)
		_preview.size = Vector2(500, 400)
		_cars = Roster.cars()
		DirAccess.make_dir_recursive_absolute("res://assets/cars")
		return false
	_n += 1
	var i := _n / 6
	if i >= _cars.size():
		return true
	if _n % 6 == 1:
		_preview.show_car(_cars[i])
	elif _n % 6 == 5:
		var img := _preview.shot()
		img = img.get_region(img.get_used_rect())
		img.resize(220, 220 * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/cars/%s.png" % _cars[i].id)
	return false
