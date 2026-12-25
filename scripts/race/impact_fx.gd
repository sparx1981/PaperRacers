class_name ImpactFx
extends Node3D
## Scraps of paper and straw thrown out where something is struck.

var _pools := {}
var _next := {}
var _colours := []   # [material, its colour by day]


func _ready() -> void:
	for kind in [["paper", PaperKit.CREAM, Vector2(0.22, 0.16)], ["straw", Color("#e3bd55"), Vector2(0.34, 0.07)], ["snow", Color("#f4f8ff"), Vector2(0.3, 0.26)], ["wood", Color("#d9b27c"), Vector2(0.42, 0.07)]]:
		var list: Array[CPUParticles3D] = []
		for k in 4:
			var cp := CPUParticles3D.new()
			cp.one_shot = true
			cp.emitting = false
			cp.amount = 18
			cp.lifetime = 0.8
			cp.explosiveness = 0.95
			cp.direction = Vector3.UP
			cp.spread = 70.0
			cp.initial_velocity_min = 2.5
			cp.initial_velocity_max = 6.0
			cp.gravity = Vector3(0, -14, 0)
			cp.angular_velocity_min = -400.0
			cp.angular_velocity_max = 400.0
			var qm := QuadMesh.new()
			qm.size = kind[2]
			var m := StandardMaterial3D.new()
			m.albedo_color = kind[1]
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			qm.material = m
			_colours.append([m, kind[1]])
			cp.mesh = qm
			cp.local_coords = false
			add_child(cp)
			list.append(cp)
		_pools[kind[0]] = list
		_next[kind[0]] = 0


## Sparks from loose metal dragging along the road: up to three cars at once.
var _sparks: Array[CPUParticles3D] = []


func _spark() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.emitting = false
	p.amount = 26
	p.lifetime = 0.42
	p.spread = 34.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -13, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.26)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.72, 0.30)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = m
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func drag(cars: Array, seen_from: Vector3) -> void:
	if _sparks.is_empty():
		for k in 3:
			_sparks.append(_spark())
	var k := 0
	for c: Car in cars:
		if k < 3 and c.visible and c.damage.spark_at != Vector3.INF and c.damage.spark_at.distance_squared_to(seen_from) < 90.0 * 90.0:
			_sparks[k].global_position = c.damage.spark_at
			_sparks[k].direction = (Vector3(-c.vel.x, 0, -c.vel.y).normalized() + Vector3.UP * 0.55).normalized()
			_sparks[k].emitting = true
			k += 1
	for rest in range(k, 3):
		_sparks[rest].emitting = false


## Scale the scraps' brightness, for night.
func tint(k: float) -> void:
	for c: Array in _colours:
		var col: Color = c[1]
		(c[0] as StandardMaterial3D).albedo_color = Color(col.r * k, col.g * k, col.b * k, col.a)


func burst(at: Vector3, strength: float, kind := "paper") -> void:
	var e: CPUParticles3D = _pools[kind][_next[kind]]
	_next[kind] = (_next[kind] + 1) % 4
	e.global_position = at
	e.scale_amount_max = clampf(strength / 9.0, 0.7, 1.25)   # changing how many there are would rebuild the batch each hit
	e.restart()
