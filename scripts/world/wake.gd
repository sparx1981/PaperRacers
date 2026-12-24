class_name Wake
extends Node3D
## What a car throws up when it runs through water lying over the road: drops of folded paper and fine spray out to both sides
## from the wheels, sheets of it from the front ones, a trail of foam behind it, and a crown of drops where it goes in.

const BLUES := [Color("#ffffff"), Color("#d3f1f3"), Color("#9bd9e0"), Color("#f4fcfc")]

var _of := {}                # car -> {drops, mist, trail, foam, was, aim}
var _crowns: Array[CPUParticles3D] = []
var _next := 0
var _drop: Mesh
var _tints: Gradient
var _foam: Mesh
var _fan: Mesh
var _spray: ShaderMaterial    # soft and nearly white
var _many := {"drops": 40, "mist": 12}


func setup(quality: String) -> void:
	_many = {"low": {"drops": 14, "mist": 5}, "medium": {"drops": 26, "mist": 8}}.get(quality, {"drops": 40, "mist": 12})
	if _drop:
		return
	var b := PaperKit.Builder.new(3)      # a drop: a slip of card with a crease down the middle
	b.quad(Vector3(0, 0, -0.24), Vector3(0.15, 0.05, 0), Vector3(0, 0, 0.2), Vector3(0, 0, 0.2), Vector3.UP, Color.WHITE)
	b.quad(Vector3(0, 0, -0.24), Vector3(-0.13, 0.05, 0), Vector3(0, 0, 0.17), Vector3(0, 0, 0.17), Vector3.UP, Color(0.72, 0.84, 0.88))
	_drop = b.mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	(_drop as ArrayMesh).surface_set_material(0, m)
	_tints = Gradient.new()
	_tints.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_tints.offsets = PackedFloat32Array([0.0, 0.35, 0.6, 0.8])
	_tints.colors = PackedColorArray(BLUES)
	for k in 3:
		var p := _drops(int(_many.drops * 1.3))
		p.one_shot = true
		p.explosiveness = 0.94
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 1.0
		p.direction = Vector3.UP
		p.spread = 62.0
		p.initial_velocity_min = 4.0
		p.initial_velocity_max = 11.0
		_crowns.append(p)
	# The foam: a sheet that widens behind the car, x from side to side and y from the nose back.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var v := (i + int(q[1])) / 8.0
			var x := float(q[0]) * 2.0 - 1.0
			st.set_uv(Vector2(x, v))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x * lerpf(1.5, 4.6, v), 0, 1.6 - 14.0 * v))
	_foam = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i in 14:
			for j in 6:
				for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					st.set_uv(Vector2((i + q[0]) / 14.0, (j + q[1]) / 6.0))
					st.set_uv2(Vector2(side, 0))
					st.add_vertex(Vector3.ZERO)
	_fan = st.commit()
	_spray = Weather.puff_mat().duplicate()
	_spray.set_shader_parameter("shade", Vector3(0.74, 0.88, 0.93))


func _drops(amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.8
	p.randomness = 0.35
	p.local_coords = false
	p.mesh = _drop
	p.gravity = Vector3(0, -17, 0)
	p.particle_flag_rotate_y = true
	p.angle_max = 360.0
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.7
	p.color_initial_ramp = _tints
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _made(c: Car) -> Dictionary:
	var drops := _drops(_many.drops)
	var mist := Weather.puff_kit(_many.mist, 1.7, 0.6)
	mist.gravity = Vector3(0, -7, 0)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	mist.color_ramp = fade
	(mist.mesh as QuadMesh).material = _spray
	add_child(mist)
	var w := c.half_wid * 0.95
	for p: CPUParticles3D in [drops, mist]:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
		p.emission_points = PackedVector3Array([Vector3(w, 0.1, c.half_len * 0.62), Vector3(-w, 0.1, c.half_len * 0.62), Vector3(w, 0.1, -c.half_len * 0.62), Vector3(-w, 0.1, -c.half_len * 0.62)])
		p.direction = Vector3(0, 0, 1)
		p.spread = 13.0
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://shaders/wake.gdshader")
	foam.set_shader_parameter("relief", preload("res://assets/textures/relief_water.png"))
	foam.render_priority = 1
	var trail := MeshInstance3D.new()
	trail.mesh = _foam
	trail.material_override = foam
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.visible = false
	add_child(trail)
	var sheet := ShaderMaterial.new()
	sheet.shader = preload("res://shaders/fan.gdshader")
	sheet.render_priority = 2
	sheet.set_shader_parameter("wide", c.half_wid)
	sheet.set_shader_parameter("nose", c.half_len * 0.62)
	sheet.set_shader_parameter("seed", _of.size() * 7.3)
	var fan := MeshInstance3D.new()
	fan.mesh = _fan
	fan.material_override = sheet
	fan.custom_aabb = AABB(Vector3(-5, 0, -6), Vector3(10, 3, 10))
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fan.visible = false
	add_child(fan)
	return {"drops": drops, "mist": mist, "trail": trail, "foam": foam, "fan": fan, "sheet": sheet, "up": 0.0, "was": false, "aim": -1.0, "k": 0.0}


## Once a frame for each car. `wet`: it is in the water. `level`: how high that stands here. Returns true as the car goes in.
func update(c: Car, wet: bool, level: float, dark: float, delta: float) -> bool:
	if not _of.has(c):
		if not wet:
			return false
		_of[c] = _made(c)
	var of: Dictionary = _of[c]
	var pace := c.speed()
	var on := wet and pace > 3.5
	var went_in: bool = on and not of.was and pace > 7.0
	of.was = wet
	var shade := Color(1, 1, 1).lerp(Color(0.42, 0.48, 0.66), dark)
	of.k = move_toward(of.k, clampf((pace - 2.0) / 16.0, 0.0, 1.0) if on else 0.0, delta * (6.0 if on else 1.6))
	var trail: MeshInstance3D = of.trail
	trail.visible = of.k > 0.02
	if trail.visible:
		if wet:
			trail.position = Vector3(c.pos.x, level + 0.035, c.pos.y)
			trail.rotation.y = c.h
		(of.foam as ShaderMaterial).set_shader_parameter("strength", of.k)
		(of.foam as ShaderMaterial).set_shader_parameter("ink", Vector3(shade.r, shade.g, shade.b))
	of.up = move_toward(of.up, clampf((pace - 3.0) / 24.0, 0.0, 1.1) if on else 0.0, delta * 5.0)
	var fan: MeshInstance3D = of.fan
	fan.visible = of.up > 0.03
	if fan.visible:
		fan.position = Vector3(c.pos.x, level if wet else fan.position.y, c.pos.y)
		fan.rotation.y = c.h
		(of.sheet as ShaderMaterial).set_shader_parameter("strength", of.up)
		(of.sheet as ShaderMaterial).set_shader_parameter("ink", Vector3(shade.r, shade.g, shade.b))
	for p: CPUParticles3D in [of.drops, of.mist]:
		p.emitting = on
		if on:
			p.position = Vector3(c.pos.x, level, c.pos.y)
			p.rotation.y = c.h
	if on:
		of.drops.color = shade
		of.mist.color = Color(shade.r, shade.g, shade.b, 0.62)
		if absf(of.aim - pace) > 1.5:      # thrown out and up, and carried along with the car for a little way
			of.aim = pace
			var k := clampf(pace / 32.0, 0.15, 1.15)
			for p: CPUParticles3D in [of.drops, of.mist]:
				var up := 1.0 if p == of.drops else 0.62
				var front := Vector3(6.6 * k, 7.4 * k * up, pace * 0.52)
				var rear := Vector3(3.4 * k, 5.6 * k * up, pace * 0.34)
				p.emission_normals = PackedVector3Array([front.normalized(), (front * Vector3(-1, 1, 1)).normalized(), rear.normalized(), (rear * Vector3(-1, 1, 1)).normalized()])
				p.initial_velocity_min = rear.length() * 0.8
				p.initial_velocity_max = front.length() * 1.05
	if went_in:
		var crown := _crowns[_next]
		_next = (_next + 1) % _crowns.size()
		var ahead := c.fwd() * c.half_len * 0.7
		crown.position = Vector3(c.pos.x + ahead.x, level + 0.1, c.pos.y + ahead.y)
		crown.color = shade
		crown.restart()
	return went_in


## The cars of the last race went with it.
func new_race() -> void:
	for of: Dictionary in _of.values():
		for n: Node in [of.drops, of.mist, of.trail, of.fan]:
			n.queue_free()
	_of.clear()
