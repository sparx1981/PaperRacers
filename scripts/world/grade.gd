class_name Grade
extends CanvasLayer
## Lays the weather's colour mood (Mood) over the race and under the numbers and menus. See grade.gdshader for
## why the engine's Environment.adjustment_enabled must stay off.

var _sheet: ColorRect
var _mat: ShaderMaterial


func _init() -> void:
	layer = -5
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/grade.gdshader")
	_sheet = ColorRect.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.material = _mat
	add_child(_sheet)
	visible = false


## null for none.
func use(table: ImageTexture3D) -> void:
	visible = table != null
	if table:
		_mat.set_shader_parameter("table", table)
