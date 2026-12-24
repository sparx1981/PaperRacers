class_name Heavens
extends MeshInstance3D
## The sky, for the few views that look up far enough to see it: a chase dipping under a bridge, and photo mode.
## Its colours come from the level's own light, so it follows dusk, night and weather by itself.

var mat := ShaderMaterial.new()


func _init() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	mesh = ball
	mat.shader = preload("res://shaders/sky.gdshader")
	mat.render_priority = -128
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0
	visible = false


func follow(cam: Camera3D, env: Environment, look: Dictionary, dark: float, thick: bool) -> void:
	visible = (not cam is RaceCamera or (cam as RaceCamera).sees_sky()) and not look.has("indoors")
	if not visible:
		return
	position = cam.global_position
	scale = Vector3.ONE * cam.far * 0.8
	var base := env.background_color
	var warm: Color = look.get("horizon", Color("#ffe9c8"))
	var low := base.lightened(0.38 * (1.0 - dark * 0.8)).lerp(warm, 0.5 * (1.0 - dark * 0.75)) if not env.fog_enabled else env.fog_light_color
	var high := Color.from_hsv(fposmod(base.h + 0.015, 1.0), minf(base.s * lerpf(1.9, 1.5, dark), 0.85), base.v * lerpf(0.95, 0.82, dark))
	var land := (look.get("far_land", Color("#5f8f78")) as Color).lerp(base, 0.25).darkened(dark * 0.75)
	var cloud := Color("#fffaf0").lerp(base, dark * 0.78)
	if look.has("heaven") and not thick:      # a level with a sky of its own
		var own: Array = look.heaven
		high = own[0]
		low = own[1]
		land = own[2]
		cloud = own[3]
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("high", high)
	mat.set_shader_parameter("land", land)
	mat.set_shader_parameter("cloud", cloud)
	mat.set_shader_parameter("hills", 0.0 if look.has("open_sea") else 1.0)
	mat.set_shader_parameter("dark", dark)
	mat.set_shader_parameter("murk", 1.0 if thick else 0.0)
