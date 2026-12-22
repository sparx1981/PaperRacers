class_name ImpactFx
extends Node3D
## Scraps of paper and straw thrown out where something is struck.

var _pools := {}
var _next := {}


func _ready() -> void:
	for kind in [["paper", PaperKit.CREAM, Vector2(0.22, 0.16)], ["straw", Color("#e3bd55"), Vector2(0.34, 0.07)], ["water", Color("#e9f7f4"), Vector2(0.42, 0.42)]]:
		var list: Array[CPUParticles3D] = []
		for k in 4:
			var cp := CPUParticles3D.new()
			cp.one_shot = true
			cp.emitting = false
			cp.amount = 14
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
			if kind[0] == "water":
				m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
				m.particles_anim_h_frames = 1
				qm.size = Vector2(0.55, 0.55)
			qm.material = m
			cp.mesh = qm
			cp.local_coords = false
			add_child(cp)
			list.append(cp)
		_pools[kind[0]] = list
		_next[kind[0]] = 0


func burst(at: Vector3, strength: float, kind := "paper") -> void:
	var e: CPUParticles3D = _pools[kind][_next[kind]]
	_next[kind] = (_next[kind] + 1) % 4
	e.global_position = at
	e.amount = clampi(int(strength * 1.5), 6, 24)
	if kind == "water":
		e.amount = 60
		e.lifetime = 1.1
		e.spread = 40.0
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		e.emission_sphere_radius = 1.6
		e.initial_velocity_min = 5.0
		e.initial_velocity_max = 13.0
	e.restart()
