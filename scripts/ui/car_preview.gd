class_name CarPreview
extends SubViewportContainer
## Paper Rally's turntable: the paper car in its own little world.

var mat: Material
var _vp: SubViewport
var _holder: Node3D
var _t := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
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
	var cam := Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(0, 6.2, 9.8)
	_vp.add_child(cam)
	cam.look_at(Vector3(0, 0.6, 0))
	var b := PaperKit.Builder.new(9)
	b.card(PaperKit.blob(3.3, 0, 0, 7, 0.05, 3, 30, 0.85), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.04, 0)), Color("#d9d2b4"), {"thick": 0.06, "edge": 0.06})
	var disc := MeshInstance3D.new()
	disc.mesh = b.mesh()
	disc.material_override = mat
	_vp.add_child(disc)
	_holder = Node3D.new()
	_vp.add_child(_holder)


func show_car(c: Dictionary) -> void:
	for ch in _holder.get_children():
		ch.queue_free()
	_holder.add_child(CarModel.build(c, hash(c.id) % 90 + 1, mat)["root"])


func _process(delta: float) -> void:
	_t += delta
	_holder.rotation.y = _t * 0.6
