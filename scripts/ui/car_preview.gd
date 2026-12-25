class_name CarPreview
extends TextureRect
## The chosen paper car on its own, see-through behind, swaying gently so its sides can be seen until a finger turns it.
## Whatever is under this control is what the car stands on.

const POSE := 0.72
const REACH := 3.5      # radians for a finger drawn right across, so the side nearest the player stays under it
const FASTEST := 14.0   # radians a second after a hard flick

var mat: Material
var still := false   # for photographs
var _vp: SubViewport
var _holder: Node3D
var _fans: Array = []
var _finish := CarFinish.new()
var _coat := Shine.coat()
var _t := 0.0
var _landed := 1.0
var _yaw := POSE
var _held := false       # a finger is on it
var _turned := false     # it has been turned by hand, so it no longer sways
var _drawn := 0.0        # how far the finger went since the last frame, radians
var _spin := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE if still else Control.MOUSE_FILTER_STOP
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	material = strong()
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
			var even := Image.create(1, 1, false, Image.FORMAT_RGBA8)      # and no clouds, which break into squares on fine folds
			even.fill(Color(1, 1, 1, 0.52))
			_coat.set_shader_parameter("clouds", ImageTexture.create_from_image(even))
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


static var _strong: ShaderMaterial


## The colour of pictures of cars in the menus.
static func strong() -> ShaderMaterial:
	if _strong == null:
		_strong = ShaderMaterial.new()
		_strong.shader = preload("res://shaders/showroom.gdshader")
	return _strong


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
	Showcase.dress(made, String(c.id), 0.0)
	_holder.add_child(made["root"])
	_fans = made["fans"].map(func(f: Node3D) -> Node: return f.get_child(0))
	if drop:
		_t = 0.0
		_landed = 0.0
		_turned = false
		_held = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		_held = true
		_turned = true
		_drawn = 0.0
		_spin = 0.0
	elif _held and event is InputEventMouseMotion:
		_drawn += (event as InputEventMouseMotion).relative.x / size.x * REACH


## By hand, then running on for a moment after a flick. It stays as it was left.
func _turn(delta: float) -> void:
	if _held:
		_yaw += _drawn
		_spin = clampf(lerpf(_spin, _drawn / maxf(delta, 0.001), 1.0 - exp(-delta * 25.0)), -FASTEST, FASTEST)
		_drawn = 0.0
		# Asked for rather than waited for: leaving the app with a finger down never says it was lifted.
		_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		return
	_yaw += _spin * delta
	_spin *= exp(-delta * 3.0)


func _process(delta: float) -> void:
	if still:
		return
	_t += delta
	_landed = minf(_landed + delta * 3.2, 1.0)
	if _turned:
		_turn(delta)
	else:
		_yaw = POSE + sin(_t * 0.7) * 0.3
	_holder.rotation.y = _yaw
	for k in _fans.size():
		_fans[k].rotation.z = _t * (5.0 if k % 2 else -5.0)
	_holder.position.y = 0.7 * (1.0 - _landed) * (1.0 - _landed)   # set down on the ramp
