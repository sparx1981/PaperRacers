class_name RoadLife
extends Node3D
## Small signs of life the cars stir up: fallen leaves swirling behind them, plants shouldered aside, and
## rings spreading on the lake.

const RINGS := 26
const LEAVES := [Color("#c8502f"), Color("#e0902f"), Color("#e7c23c"), Color("#a9302a"), Color("#d96b25")]

var _swirls := {}            # car -> CPUParticles3D
var _leaf: Mesh
var _colours: Gradient
var _rings: MultiMesh
var _ring_data: Array = []   # {at, size, life, age, strength} or null
var _next := 0
var _drip := 0.0


func _ready() -> void:
	var b := PaperKit.Builder.new(31)     # a folded leaf: two halves meeting at the stem
	b.quad(Vector3(0, 0, -0.17), Vector3(0.10, 0.03, 0), Vector3(0, 0, 0.17), Vector3(0, 0, 0.17), Vector3.UP, Color.WHITE)
	b.quad(Vector3(0, 0, -0.17), Vector3(-0.10, 0.03, 0), Vector3(0, 0, 0.17), Vector3(0, 0, 0.17), Vector3.UP, Color.WHITE)
	_leaf = b.mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	(_leaf as ArrayMesh).surface_set_material(0, m)
	_colours = Gradient.new()
	_colours.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_colours.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	_colours.colors = PackedColorArray(LEAVES)
	_rings = MultiMesh.new()
	_rings.transform_format = MultiMesh.TRANSFORM_3D
	_rings.use_colors = true
	_rings.mesh = PlaneMesh.new()
	_rings.instance_count = RINGS
	_ring_data.resize(RINGS)
	for i in RINGS:
		_rings.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _rings
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/ripple.gdshader")
	node.material_override = rm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(900, 60, 900))
	add_child(node)


func new_race() -> void:
	for p: CPUParticles3D in _swirls.values():
		p.queue_free()
	_swirls.clear()
	for i in RINGS:
		_ring_data[i] = null
		_rings.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


var _mood := 0.0
var _thrown := 99.0
var _flown := 0.0
var _was_done := false


## How excited the crowds are, and when they throw paper: at a long jump right by them, and at the finish.
func _crowd(delta: float, entries: Array, player: Car) -> void:
	var done := false
	for e: Dictionary in entries:
		if e.car == player:
			done = e.get("finish", INF) != INF
	_flown = _flown + delta if player.airborne else 0.0
	_mood = lerpf(_mood, 1.0 if done else 0.85 if player.airborne else 0.22, 1.0 - exp(-(5.0 if player.airborne or done else 0.9) * delta))
	_thrown += delta
	if (done and not _was_done) or (_thrown > 5.0 and (_flown > 0.35 or done)):
		_thrown = 0.0
	_was_done = done
	RenderingServer.global_shader_parameter_set("crowd_mood", Vector4(_mood, _thrown, 0, 0))


## Rings from something falling into the water.
func splash(at: Vector3, strength: float) -> void:
	for k in 3:
		_ring(Vector2(at.x, at.z), 3.0 + k * 2.2 + strength * 0.15, 1.3 + k * 0.5, 0.95)


func update(delta: float, entries: Array, player: Car, cam: RaceCamera, lake: Lake, kind: String, night: bool, quality: String) -> void:
	# Plants lean away from the player's car.
	RenderingServer.global_shader_parameter_set("car_push", Vector4(player.pos.x, player.pos.y, 0.0 if player.airborne else clampf(player.speed() / 14.0, 0.0, 1.0), 3.4))
	_crowd(delta, entries, player)
	Rig.star = player.pos
	var leafy := (kind == "clear" or kind == "fog") and quality != "low"
	var reach: float = cam.spread() * 0.7
	for e: Dictionary in entries:
		var c: Car = e.car
		var go := leafy and not c.airborne and not e.has("rescue") and c.speed() > 9.0 and not c.track.awash(c.s) and c.pos.distance_to(cam.focus) < reach
		if not _swirls.has(c):
			if not go:
				continue
			_swirls[c] = _swirl(c, night)
		var p: CPUParticles3D = _swirls[c]
		p.emitting = go
		if go:
			var f := c.fwd()
			p.position = c.position + Vector3(-f.x, 0.15, -f.y) * Vector3(c.half_len, 1, c.half_len)
			# They are dragged along in the car's wake, then left hanging.
			p.direction = Vector3(c.vel.x * 0.09, 1.0, c.vel.y * 0.09)
	_water(delta, cam, lake, kind, night, quality)


## A car that is no longer in the race.
func leave(c: Car) -> void:
	if _swirls.has(c):
		(_swirls[c] as CPUParticles3D).emitting = false


func _swirl(c: Car, night: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 13
	p.lifetime = 1.25
	p.randomness = 0.6
	p.local_coords = false
	p.mesh = _leaf
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(c.half_wid * 1.3, 0.05, c.half_wid * 1.3)
	p.spread = 48.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -6.5, 0)
	p.damping_min = 0.8
	p.damping_max = 2.5
	p.particle_flag_rotate_y = true
	p.angle_max = 360.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.7
	var curve := Curve.new()          # they land and are gone rather than vanish in the air
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.75, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.color_initial_ramp = _colours
	p.color = Color(0.42, 0.42, 0.55) if night else Color.WHITE
	add_child(p)
	return p


func _water(delta: float, cam: RaceCamera, lake: Lake, kind: String, night: bool, quality: String) -> void:
	# Now and then a fish or a falling leaf; in the rain, drops all over the lake.
	_drip -= delta
	if _drip <= 0.0 and quality != "low":
		_drip = 0.05 if kind == "rain" else 0.28
		var span: float = cam.spread() * 0.5
		var at := cam.focus + Vector2(randf_range(-span, span), randf_range(-span, span))
		if lake.field(at) > 0.5 and kind != "snow":
			if kind == "rain":
				_ring(at, randf_range(0.5, 1.0), 0.6, 0.6)
			else:
				_ring(at, randf_range(1.4, 3.0), randf_range(1.4, 2.4), 0.6)
	for i in RINGS:
		var r = _ring_data[i]
		if r == null:
			continue
		r.age += delta / float(r.life)
		if r.age >= 1.0:
			_ring_data[i] = null
			_rings.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		_rings.set_instance_color(i, Color(r.age, 0.5 if night else 1.0, 0, r.strength))


func _ring(at: Vector2, size: float, life: float, strength: float) -> void:
	_ring_data[_next] = {"life": life, "age": 0.0, "strength": strength}
	_rings.set_instance_transform(_next, Transform3D(Basis.from_scale(Vector3(size, 1, size)), Vector3(at.x, 0.03, at.y)))
	_rings.set_instance_color(_next, Color(0, 1, 0, 0))
	_next = (_next + 1) % RINGS
