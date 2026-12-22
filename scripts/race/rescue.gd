class_name Rescue
extends Node3D
## A car that missed a jump: it carries on falling, splashes and sinks (or crumples on to the road below),
## then a folded paper crane flies down, picks it up and sets it back on the track.

signal splashed(at: Vector3, strength: float)
signal thumped(at: Vector3, strength: float)
signal done

const WATER_Y := 0.0
const SINK := 0.75    # seconds bobbing under
const LIFT := 1.25    # seconds in the crane's grip

var car: Car
var water := true
var to_s := 0.0

var _t := 0.0
var _phase := 0        # 0 falling, 1 sinking, 2 lifted
var _vel := Vector2.ZERO
var _vy := 0.0
var _from := Vector3.ZERO
var _from_h := 0.0
var _crane: Node3D
var _wings: Array = []
var _rope: MeshInstance3D
var _rings: Array = []


func setup(c: Car, over_water: bool, at_s: float, mat: Material) -> void:
	car = c
	water = over_water
	to_s = at_s
	_vel = car.vel * 0.45
	_vy = -6.0
	car.vel = Vector2.ZERO
	car.airborne = true
	_build_crane(mat)


func _build_crane(mat: Material) -> void:
	_crane = Node3D.new()
	_crane.visible = false
	add_child(_crane)
	var white := Color("#f4ede0")
	var shade := Color("#ddd2bd")
	var b := PaperKit.Builder.new(81)
	_tri(b, Vector3(0, 0.1, 1.3), Vector3(-0.35, 0, 0), Vector3(0.35, 0, 0), white)     # neck
	_tri(b, Vector3(0, 0.55, 1.75), Vector3(-0.12, 0.1, 1.25), Vector3(0.12, 0.1, 1.25), white)
	_tri(b, Vector3(0, 0.55, 1.75), Vector3(0, 0.3, 2.15), Vector3(0, 0.45, 1.65), Color("#c8553d"))  # beak
	_tri(b, Vector3(0, 0.7, -1.7), Vector3(-0.35, 0, 0), Vector3(0.35, 0, 0), shade)    # tail
	_tri(b, Vector3(0, -0.35, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 1.0), shade)      # keel
	_tri(b, Vector3(0, -0.35, 0), Vector3(0.35, 0, 0), Vector3(0, 0, 1.0), shade)
	_add(_crane, b, mat)
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		var w := PaperKit.Builder.new(82)
		_tri(w, Vector3(0, 0, 0.55), Vector3(side * 2.8, 0.15, -0.25), Vector3(0, 0, -0.55), white)
		_tri(w, Vector3(0, 0.01, 0.0), Vector3(side * 2.8, 0.16, -0.25), Vector3(0, 0.01, -0.55), shade)
		_tri(w, Vector3(side * 1.8, 0.14, 0.14), Vector3(side * 2.85, 0.19, -0.26), Vector3(side * 1.8, 0.14, -0.35), Color("#c8553d"))
		_add(wing, w, mat)
		_crane.add_child(wing)
		_wings.append(wing)
	_crane.scale = Vector3.ONE * 1.7
	if water:
		# Rings of torn white paper spreading on the water.
		for k in 3:
			var ring := PaperKit.Builder.new(84 + k)
			for i in 20:
				var a := TAU * i / 20.0
				var d := TAU * (i + 0.65) / 20.0
				var p0 := Vector3(cos(a), 0, sin(a))
				var p1 := Vector3(cos(d), 0, sin(d))
				ring.quad(p0, p1, p1 * 0.86, p0 * 0.86, Vector3.UP, PaperKit.lin(Color("#e9f7f4")))
			var m := _add(self, ring, mat)
			m.visible = false
			_rings.append(m)
	var r := PaperKit.Builder.new(83)
	r.box(Vector3(0, -0.5, 0), Vector3(0.07, 1.0, 0.07), Transform3D(), Color("#8a5a3b"))
	_rope = _add(self, r, mat)
	_rope.visible = false


func _tri(b: PaperKit.Builder, p: Vector3, q: Vector3, r: Vector3, col: Color) -> void:
	var n := (q - p).cross(r - p).normalized()
	if n.y < 0.0:
		n = -n
	var c := PaperKit.lin(col)
	# Both faces, so the paper shows from either side.
	b.quad(p, q, r, r, n, c)
	b.quad(r, q, p, p, -n, c)


func _add(parent: Node, b: PaperKit.Builder, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	parent.add_child(m)
	return m


func step(dt: float) -> void:
	_t += dt
	var age := _t if _phase == 1 else (SINK + _t if _phase == 2 else -1.0)
	for k in _rings.size():
		var a: float = age - k * 0.22
		var ring: MeshInstance3D = _rings[k]
		ring.visible = a > 0.0 and a < 1.1
		if ring.visible:
			ring.scale = Vector3.ONE * (1.4 + a * 6.0)
	match _phase:
		0:
			_vy -= Car.GRAVITY * dt
			car.y += _vy * dt
			car.pos += _vel * dt
			car.tilt = minf(car.tilt + dt * 1.2, 0.45)
			if car.y <= WATER_Y:
				car.y = WATER_Y
				_phase = 1
				_t = 0.0
				if water:
					for ring: MeshInstance3D in _rings:
						ring.position = Vector3(car.pos.x, 0.12, car.pos.y)
					splashed.emit(Vector3(car.pos.x, 0.1, car.pos.y), absf(_vy) + _vel.length() * 0.5)
				else:
					thumped.emit(Vector3(car.pos.x, 0.3, car.pos.y), absf(_vy) + _vel.length())
		1:
			var k := _t / SINK
			if water:
				car.tilt = 0.45 + sin(_t * 7.0) * 0.08
				car.y = WATER_Y - 1.35 * minf(k * 1.4, 1.0) + sin(_t * 9.0) * 0.18 * (1.0 - k)
				car.pos += _vel * dt * maxf(0.0, 0.5 - k)
			else:
				car.y = WATER_Y + absf(sin(k * PI * 2.0)) * 0.5 * (1.0 - k)
			if _t >= SINK:
				_phase = 2
				_t = 0.0
				_from = Vector3(car.pos.x, car.y, car.pos.y)
				_from_h = car.h
		2:
			var track := car.track
			var k := smoothstep(0.0, 1.0, clampf((_t - 0.25) / (LIFT - 0.25), 0.0, 1.0))
			var p := track.pos_at(to_s, 0.0)
			var goal := Vector3(p.x, track.height(to_s) + 0.05, p.y)
			var at := _from.lerp(goal, k)
			at.y += sin(k * PI) * 6.0
			car.pos = Vector2(at.x, at.z)
			car.y = at.y
			car.tilt = 0.45 * (1.0 - k) if water else 0.0
			var i := track.index_at(to_s)
			car.h = lerp_angle(_from_h, atan2(track.tang[i].x, track.tang[i].y), k)
			# The crane swoops in during the first quarter second, carries, then lets go.
			var swoop := 1.0 - clampf(_t / 0.25, 0.0, 1.0)
			_crane.visible = true
			_crane.position = at + Vector3(0, 4.2 + swoop * 7.0, 0)
			_crane.rotation.y = car.h
			var beat := sin(_t * 14.0) * 0.55
			_wings[0].rotation.z = beat
			_wings[1].rotation.z = -beat
			_rope.visible = swoop <= 0.0
			_rope.position = _crane.position + Vector3(0, -0.3, 0)
			_rope.scale = Vector3(1, 2.6, 1)
			if _t >= LIFT:
				done.emit()
