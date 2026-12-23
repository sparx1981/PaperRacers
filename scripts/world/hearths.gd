class_name Hearths
extends MultiMeshInstance3D
## Smoke from the chimneys. Some houses have a fire going, some light one later in the lap, some never do.
## One draw for the whole level, and nothing to do for a chimney but to say when its house stands up.

const PUFFS := 13
const COLD := ["mountain", "aurora", "forest", "hill", "polar"]      # most of the fires are lit
const HOT := ["beach", "greek", "canyon", "jungle", "west", "safari", "pyramid", "venice"]         # only the stove, now and then

var _spots: Array = []      # [where, own number, how much of the time it is lit, size]
var _mat: ShaderMaterial
var _now := 100.0


## A chimney whose top is at p. Returns its number, for light().
func add(p: Vector3, big := 1.0) -> int:
	_spots.append([p, fposmod(p.x * 0.137 + p.z * 0.311, 1.0), 0.0, big])
	return _spots.size() - 1


func build(theme: String, materials: Array) -> void:
	if _spots.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in PUFFS:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(c)
			st.set_uv2(Vector2(0, float(k) / PUFFS))
			st.add_vertex(Vector3(c.x, c.y, 0))
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/hearth.gdshader")
	_mat.set_shader_parameter("sheet", Weather.PUFFS)
	if theme in ["mountain", "aurora"]:      # or it would be lost against the snow
		_mat.set_shader_parameter("smoke", Color("#c9c4c2"))
	materials.append(_mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = _spots.size()
	var share := 0.85 if theme in COLD else 0.3 if theme in HOT else 0.6
	var box := AABB(_spots[0][0], Vector3.ZERO)
	for k in _spots.size():
		var q: Array = _spots[k]
		var luck := fposmod(float(q[1]) * 7.77, 1.0)
		q[2] = 0.0 if luck > share + 0.1 else lerpf(0.45, 0.9, share) * (0.8 + 0.3 * luck)
		mm.set_instance_color(k, Color.WHITE)
		box = box.expand(q[0])
	multimesh = mm
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = box.grow(16.0)
	dark()


## Every house flat again.
func dark() -> void:
	_now = 100.0
	for k in _spots.size():
		light(k, false)


func light(k: int, on: bool) -> void:
	if multimesh == null:
		return
	var q: Array = _spots[k]
	multimesh.set_instance_transform(k, Transform3D(Basis() if on else Basis().scaled(Vector3.ZERO), q[0]))
	multimesh.set_instance_custom_data(k, Color(q[1], _now + 0.35 if on else 65000.0, q[2], q[3]))


func step(delta: float) -> void:
	if _mat:
		_now += delta
		_mat.set_shader_parameter("now", _now)
