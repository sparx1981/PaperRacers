class_name SmokeTrail
extends MultiMeshInstance3D
## Smoke behind aeroplanes (trail.gdshader). `lay` it as they fly: it hangs there and thins out by itself.

const ROUND := 64.0
const STEP := 1.6      # metres from one puff to the next

var _clock := 0.0
var _at := 0
var _last := {}      # of each trail: where its last puff went
var _until := 0.0
var _life: float
var _rng := RandomNumberGenerator.new()


func _init(amount: int, life := 10.0) -> void:
	_life = life
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = amount
	for i in amount:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -500, 0)))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/trail.gdshader")
	m.set_shader_parameter("sheet", (Weather.puff_mat() as ShaderMaterial).get_shader_parameter("sheet"))
	m.set_shader_parameter("life", life)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-900, -50, -900), Vector3(1800, 300, 1800))
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_clock = fposmod(_clock + delta, ROUND)
	_until -= delta
	visible = _until > 0.0
	(material_override as ShaderMaterial).set_shader_parameter("clock", _clock)


## The aeroplane `who` is at `at` now: fill the air behind it since the last time.
func lay(who: int, at: Vector3, tint: Color) -> void:
	visible = true
	_until = _life
	var from: Vector3 = _last.get(who, at)
	var far := from.distance_to(at)
	var many := int(far / STEP)
	for k in many:
		_set_down(from.lerp(at, (k + 1) * STEP / far), tint)
	if many > 0 or not _last.has(who):
		_last[who] = from.lerp(at, many * STEP / far) if many > 0 else at


## One puff by itself.
func puff(at: Vector3, tint: Color) -> void:
	visible = true
	_until = _life
	_set_down(at, tint)


func _set_down(at: Vector3, tint: Color) -> void:
	multimesh.set_instance_transform(_at, Transform3D(Basis(), at))
	multimesh.set_instance_color(_at, tint.lightened(_rng.randf_range(0.0, 0.14)).srgb_to_linear())
	multimesh.set_instance_custom_data(_at, Color(_clock / ROUND, _rng.randf(), 0, 0))
	_at = (_at + 1) % multimesh.instance_count


## For smoke that is not an aeroplane's: how it blows, how big a puff is at first and how much it grows, and how thick it is.
func drift(wind: Vector3, small: float, grows: float, thick: float) -> void:
	var m := material_override as ShaderMaterial
	m.set_shader_parameter("wind", wind)
	m.set_shader_parameter("small", small)
	m.set_shader_parameter("grows", grows)
	m.set_shader_parameter("thick", thick)


func lift(who: int) -> void:
	_last.erase(who)
