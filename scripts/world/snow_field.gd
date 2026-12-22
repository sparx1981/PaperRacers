class_name SnowField
extends SubViewport
## Where wheels have been through the snow, or through the earth beside the road, painted once into a map
## of the whole circuit that the ground reads. It is never cleared during a race, so the grooves build up.
## Red is the groove, green what is pushed out to its sides.

var _rect := Rect2()
var _scale := 1.0
var _brush: Node2D
var _lines: Array = []   # [from, to, colour, width] waiting to be painted


func setup(area: Rect2, pixels: int) -> void:
	_rect = area
	_scale = pixels / area.size.x
	size = Vector2i(pixels, pixels)
	disable_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_brush = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brush.material = add
	_brush.draw.connect(_paint)
	add_child(_brush)


func clear() -> void:
	_lines.clear()
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_brush.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## A wheel rolled from `a` to `b` (ground coordinates). `piles` also throws snow to each side.
func cut(a: Vector2, b: Vector2, piles: bool) -> void:
	var p := (a - _rect.position) * _scale
	var q := (b - _rect.position) * _scale
	_lines.append([p, q, Color(0.4, 0.0, 0.0), 0.5 * _scale])
	if piles:
		var side := (q - p).orthogonal().normalized() * 0.46 * _scale
		for s: float in [-1.0, 1.0]:
			_lines.append([p + side * s, q + side * s, Color(0.0, 0.2, 0.0), 0.28 * _scale])


## Call once a frame. The map is only redrawn when something new has been cut.
func flush() -> void:
	if _lines.is_empty():
		return
	_brush.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _paint() -> void:
	for l: Array in _lines:
		_brush.draw_line(l[0], l[1], l[2], maxf(l[3], 1.0))
	_lines.clear()
