class_name LensFlare
extends Control
## The sun catching the lens: a wash from the edge of the picture nearest to it, soft rays fanning down out of it, a few faint
## streaks, and a line of discs running through the middle to the far side. Pale by day, orange at sunset. Drawn over the race,
## under the numbers.

const DISCS := [[0.42, 0.10, Color(1.0, 0.62, 0.28, 0.10)], [0.78, 0.055, Color(0.55, 0.9, 0.7, 0.09)], [1.22, 0.16, Color(1.0, 0.46, 0.30, 0.07)], [1.45, 0.045, Color(1.0, 0.85, 0.5, 0.13)], [1.8, 0.24, Color(0.72, 0.42, 0.9, 0.05)]]

var _soft: GradientTexture2D
var _ring: GradientTexture2D
var _power := 0.0
var _x := 0.5
var _t := 0.0
var _low := 0.0          # 0 a high sun, 1 a setting one
var _rays: ColorRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_rays = ColorRect.new()
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rays.anchor_bottom = 0.86
	_rays.material = ShaderMaterial.new()
	_rays.material.shader = preload("res://shaders/rays.gdshader")
	add_child(_rays)
	_soft = _round([[0.0, 1.0], [0.12, 0.62], [0.4, 0.2], [1.0, 0.0]])
	_ring = _round([[0.0, 0.55], [0.72, 0.7], [0.86, 1.0], [1.0, 0.0]])


func _round(stops: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(q): return q[0]))
	g.colors = PackedColorArray(stops.map(func(q): return Color(1, 1, 1, q[1])))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## `sun` is the way to the sun on the map, `yaw` the way the camera looks, `strength` 0 to 1, `low` how near it is to setting.
func shine(sun: Vector2, yaw: float, strength: float, delta: float, low := 1.0) -> void:
	_low = low
	var look := Vector2(sin(yaw), cos(yaw))
	var facing := look.dot(sun)
	var want := strength * smoothstep(0.35, 0.95, facing)
	_power = lerpf(_power, want, 1.0 - exp(-3.0 * delta))
	_t += delta
	visible = _power > 0.01
	if visible:
		_x = 0.5 + look.cross(sun) * 0.75
		var m: ShaderMaterial = _rays.material
		m.set_shader_parameter("origin", Vector2(_x, -0.10))
		m.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
		m.set_shader_parameter("ink", Color(1.0, 0.90, 0.70).lerp(Color(1.0, 0.66, 0.34), _low))
		m.set_shader_parameter("power", _power * lerpf(0.60, 0.46, _low))
		queue_redraw()


func _spot(tex: Texture2D, at: Vector2, r: Vector2, col: Color) -> void:
	draw_texture_rect(tex, Rect2(at - r, r * 2.0), false, Color(col, col.a * _power))


func _draw() -> void:
	var h := size.y
	var from := Vector2(size.x * _x, -h * 0.05)
	var mid := size * 0.5
	var beat := 1.0 + 0.03 * sin(_t * 2.1)
	_spot(_soft, from, Vector2(h * 1.15, h * 0.85) * beat, Color(1.0, 0.88, 0.66, 0.30).lerp(Color(1.0, 0.62, 0.28, 0.54), _low))
	_spot(_soft, from, Vector2.ONE * h * 0.32 * beat, Color(1.0, 0.96, 0.85, 0.62).lerp(Color(1.0, 0.86, 0.6, 0.75), _low))
	for k in 7:        # streaks fanning out of it
		var a := PI * (k + 0.5) / 7.0 + 0.05 * sin(_t * 0.4 + k)
		draw_set_transform(from, a, Vector2.ONE)
		_spot(_soft, Vector2(h * 0.36, 0), Vector2(h * (0.42 + 0.12 * sin(k * 2.3)), h * 0.012), Color(1.0, 0.92, 0.75, 0.22).lerp(Color(1.0, 0.8, 0.5, 0.30), _low))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for d: Array in DISCS:
		_spot(_ring, from.lerp(mid, d[0]), Vector2.ONE * h * float(d[1]), Color(d[2], (d[2] as Color).a * lerpf(0.75, 1.0, _low)))
