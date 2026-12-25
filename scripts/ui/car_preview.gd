class_name CarPreview
extends TextureRect
## The chosen paper car on its own, see-through behind, swaying gently so its sides can be seen. Whatever is
## under this control is what the car stands on.

const POSE := 0.72

var mat: Material
var still := false   # for photographs
var _vp: SubViewport
var _holder: Node3D
var _fans: Array = []
var _finish := CarFinish.new()
var _coat := Shine.coat()
var _t := 0.0
var _landed := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	self_modulate = Color(1.2, 1.2, 1.2)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	texture = _vp.get_texture()
	resized.connect(_fit)
	_fit()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f4eee4")
	env.ambient_light_energy = 0.22
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	for light in [[Color("#fbeedd"), 0.5, -50.0, 35.0], [Color("#f2dcc2"), 0.3, -30.0, 0.0]]:
		var l := DirectionalLight3D.new()
		l.light_color = light[0]
		l.light_energy = light[1]
		l.rotation = Vector3(deg_to_rad(light[2]), deg_to_rad(light[3]), 0)
		_vp.add_child(l)
		if light[1] == 0.5:
			_coat.set_shader_parameter("sun_way", l.basis.z)
			_coat.set_shader_parameter("sun_k", 0.45)
			_coat.set_shader_parameter("sky", Color(0.27, 0.32, 0.36))      # a grey hall: the paint must look like the pot
	var cam := Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(0, 6.2, 9.8)
	_vp.add_child(cam)
	cam.look_at(Vector3(0, 0.6, 0))
	_holder = Node3D.new()
	_holder.rotation.y = POSE
	_vp.add_child(_holder)


## Drawn finer than the menu's own units, as phones show about two pixels to each.
func _fit() -> void:
	_vp.size = Vector2i((size * 1.6).max(Vector2(8, 8)))


## A picture of it standing still, for the row of cars.
func portrait() -> Image:
	still = true
	_holder.rotation.y = POSE
	_holder.position.y = 0.0
	for n in 2:
		await RenderingServer.frame_post_draw
	return shot()


func shot() -> Image:
	return _vp.get_texture().get_image()


## `drop`: it is set down on the ramp, as a car just picked is.
func show_car(c: Dictionary, drop := true) -> void:
	for ch in _holder.get_children():
		ch.queue_free()
	var made := CarModel.build(c, PaintJob.number(c), mat, true)
	_finish.dress(made, c, mat)
	made.seen.material_overlay = _coat
	_holder.add_child(made["root"])
	_fans = made["fans"].map(func(f: Node3D) -> Node: return f.get_child(0))
	if drop:
		_t = 0.0
		_landed = 0.0


func _process(delta: float) -> void:
	if still:
		return
	_t += delta
	_landed = minf(_landed + delta * 3.2, 1.0)
	_holder.rotation.y = POSE + sin(_t * 0.7) * 0.3
	for k in _fans.size():
		_fans[k].rotation.z = _t * (5.0 if k % 2 else -5.0)
	_holder.position.y = 0.7 * (1.0 - _landed) * (1.0 - _landed)   # set down on the ramp
