class_name TitleDust
extends Control
## Dust billowing up behind the wheels in the title picture. The puffs are lit from the side like the ones painted there, churn as
## they drift, and pass behind the cars. Laid out in the picture's own pixels; TitleArt stretches it with the picture.

const CARS := preload("res://assets/title/cars.webp")
const CARS_AT := Vector2(1150, 230)
const LIGHT := Color("#fcecd0")
## [where the wheel is, which way the dust goes, how fast, how big, how many, how thick, whether it passes in front of the cars]
const WHEELS := [
	[Vector2(1408, 458), Vector2(1.0, -0.36), 34.0, 0.46, 8, 0.50, false],
	[Vector2(1690, 462), Vector2(1.0, -0.38), 52.0, 0.62, 11, 0.55, false],
	[Vector2(1624, 566), Vector2(1.0, -0.20), 38.0, 0.52, 9, 0.55, false],
	[Vector2(1896, 552), Vector2(1.0, -0.14), 58.0, 0.62, 12, 0.55, false],
	[Vector2(2046, 480), Vector2(1.0, -0.18), 40.0, 0.50, 7, 0.45, false],
	[Vector2(2194, 428), Vector2(0.8, -0.7), 30.0, 0.46, 7, 0.30, false],
	[Vector2(1288, 322), Vector2(-1.0, 0.22), 24.0, 0.30, 8, 0.50, false],
	[Vector2(1900, 566), Vector2(1.0, -0.10), 34.0, 0.28, 6, 0.45, true],
	[Vector2(1618, 580), Vector2(1.0, -0.08), 26.0, 0.24, 6, 0.45, true],
	[Vector2(1684, 470), Vector2(1.0, -0.20), 30.0, 0.24, 5, 0.40, true],
]

static var few := false      # Low graphics: half as many


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/puff2d.gdshader")
	mat.set_shader_parameter("sheet", preload("res://assets/textures/puffs.png"))
	for w: Array in WHEELS:
		if not w[6]:
			_puffs(w, mat)
	var front := Sprite2D.new()
	front.texture = CARS
	front.centered = false
	front.position = CARS_AT
	add_child(front)
	for w: Array in WHEELS:
		if w[6]:
			_puffs(w, mat)


func _puffs(w: Array, mat: Material) -> void:
	var p := CPUParticles2D.new()
	p.material = mat
	p.texture = preload("res://assets/textures/puffs.png")
	p.position = w[0]
	p.amount = maxi(int(w[4]) / (2 if few else 1), 3)
	p.lifetime = 2.4
	p.preprocess = 2.4        # already in full swing when the picture appears
	p.randomness = 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 9.0 * w[3]
	p.direction = w[1]
	p.spread = 16.0
	p.gravity = Vector2(0, -3)
	p.initial_velocity_min = w[2] * 0.5
	p.initial_velocity_max = w[2] * 1.3
	p.damping_min = w[2] * 0.12
	p.damping_max = w[2] * 0.24
	p.scale_amount_min = 0.7 * w[3]
	p.scale_amount_max = 1.15 * w[3]
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.18))
	grow.add_point(Vector2(0.3, 0.62))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	p.anim_offset_max = 1.0      # each starts at a different moment of the churning
	p.anim_speed_min = 0.45
	p.anim_speed_max = 0.8
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(LIGHT, 0.0), Color(LIGHT, w[5]), Color(LIGHT, w[5] * 0.5), Color(LIGHT, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	p.color_ramp = ramp
	add_child(p)
