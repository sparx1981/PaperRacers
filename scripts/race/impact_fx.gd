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
