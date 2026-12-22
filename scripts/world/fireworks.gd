class_name Fireworks
extends Node3D
## Bursts of sparks over the track: each is one square turned to the camera, all in one draw.

signal burst(at: Vector3)

const MOST := 14
const LIFE := 1.7
const INKS := [Color("#ff5a3c"), Color("#ffc23a"), Color("#4fd0ff"), Color("#ff6fc0"), Color("#8ff06a"), Color("#c39bff")]

var _many: MultiMesh
var _shells: Array = []       # {at, size, age, ink, pattern, rays} waiting (age below 0) or alight


func _ready() -> void:
	var square := QuadMesh.new()
	square.size = Vector2(2, 2)
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.use_custom_data = true
	_many.mesh = square
	_many.instance_count = MOST
	_many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/firework.gdshader")
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(900, 90, 900))
	add_child(node)


## Goes off `wait` seconds from now.
func launch(at: Vector3, size: float, wait := 0.0) -> void:
	if _shells.size() < 40:
		_shells.append({"at": at, "size": size, "age": -wait, "ink": INKS[randi() % INKS.size()], "pattern": randf(), "rays": randf()})


func clear() -> void:
	_shells.clear()
	_many.visible_instance_count = 0


func update(delta: float) -> void:
	if _shells.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var shown := 0
	for k in range(_shells.size() - 1, -1, -1):
		var s: Dictionary = _shells[k]
		var was: float = s.age
		s.age += delta
		if s.age >= LIFE:
			_shells.remove_at(k)
			continue
		if s.age < 0.0 or cam == null or shown >= MOST:
			continue
		if was < 0.0:
			burst.emit(s.at)
		_many.set_instance_transform(shown, Transform3D(cam.global_basis * Basis.from_scale(Vector3.ONE * float(s.size)), s.at))
		_many.set_instance_color(shown, s.ink)
		_many.set_instance_custom_data(shown, Color(s.age / LIFE, s.pattern, s.rays, 0.0))
		shown += 1
	_many.visible_instance_count = shown
