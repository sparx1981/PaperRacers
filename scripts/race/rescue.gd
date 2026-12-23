class_name Rescue
extends Node3D
## A car that missed a jump: it tumbles into the water (or on to the road below), goes under in a crown of
## paper spray, and a folded paper crane swoops down, lifts it out swinging on two threads and sets it back
## on the track before flying off. `done` fires as the wheels touch down; the crane leaves afterwards.

signal splashed(at: Vector3, strength: float)
signal thumped(at: Vector3, strength: float)
signal done

enum Phase { FALL, SINK, SWOOP, CARRY, LEAVE }

const DEPTH := 2.1      # how far under the car ends up, enough to close over its roof
const SINK := 0.8
const SWOOP := 0.45
const CARRY := 1.2
const LEAVE := 0.9
const HANG := 5.0       # car below the crane, metres

var car: Car
var water := true
var to_s := 0.0
var to_lat := 0.0      # the lane it is set down in
var late := 0.0        # how long the crane keeps it waiting, when several have gone in together
var push := Vector2.ZERO    # clear of the edge it went over
var floor_y := 0.0     # the water, or the ground it lands on

var _phase := Phase.FALL
var _t := 0.0
var _clock := 0.0      # since impact
var _vel := Vector2.ZERO
var _vy := 0.0
var _hit := Vector3.ZERO
var _from := Vector3.ZERO
var _from_h := 0.0
var _under := Vector3.ZERO   # pitch and roll as it was lifted
var _crane: Node3D
var _wings: Array = []       # [inner, outer] for each side
var _threads: Array = []
var _bits: Array = []        # loose paper: {node, vel, born, life, spin, gravity}
var _spikes: Array = []      # splash crown: {node, born, life, height, out}
var _waves: Array = []       # {node, born}
var _rng := RandomNumberGenerator.new()
var _mat: Material
var _spike_mesh: ArrayMesh
var _drop_mesh: ArrayMesh
var _drip := 0.0
var _leave_vel := Vector3.ZERO


func setup(c: Car, over_water: bool, at_s: float, mat: Material) -> void:
	car = c
	water = over_water
	to_s = at_s
	_mat = mat
	_vel = car.vel * 0.45
	_vy = minf(car.vy, -5.0) if car.track.terrain == null else minf(car.vy, -2.0)
	car.vel = Vector2.ZERO
	car.airborne = true
	car.vy = 0.0
	_rng.seed = 91
	_build_crane()
	if water:
		_build_water()


# --- the paper models ----------------------------------------------------------------------------

func _build_crane() -> void:
	_crane = Node3D.new()
	_crane.visible = false
	add_child(_crane)
	var white := Color("#f7f1e3")
	var mid := Color("#e6dcc6")
	var shade := Color("#cfc2a8")
	var red := Color("#c8553d")
	var b := PaperKit.Builder.new(81)
	# Body: a folded diamond, lighter on one flank than the other so the creases read.
	var front := Vector3(0, 0.05, 0.85)
	var back := Vector3(0, 0.05, -0.85)
	var top := Vector3(0, 0.45, 0)
	var keel := Vector3(0, -0.55, 0.05)
	for side: float in [-1.0, 1.0]:
		var flank := Vector3(side * 0.42, 0, 0)
		var light := white if side < 0.0 else mid
		_tri(b, front, flank, top, light)
		_tri(b, top, flank, back, light.darkened(0.05))
		_tri(b, front, keel, flank, shade)
		_tri(b, flank, keel, back, shade.darkened(0.06))
		# Neck and tail: two folded strips each, meeting along a crease.
		_tri(b, Vector3(side * 0.2, 0.1, 0.55), Vector3(0, 1.35, 2.05), Vector3(0, 0.0, 1.0), light)
		_tri(b, Vector3(side * 0.2, 0.1, -0.55), Vector3(0, 1.5, -2.2), Vector3(0, 0.0, -1.0), light.darkened(0.04))
		# Head: folded down from the tip of the neck, with a red crown and beak.
		_tri(b, Vector3(0, 1.35, 2.05), Vector3(side * 0.14, 1.2, 2.2), Vector3(0, 0.85, 2.75), light)
		_tri(b, Vector3(0, 1.36, 2.05), Vector3(side * 0.1, 1.24, 2.22), Vector3(0, 1.45, 2.3), red)
	_add(_crane, b, _mat)
	for side: float in [-1.0, 1.0]:
		var inner := Node3D.new()
		var outer := Node3D.new()
		var wi := PaperKit.Builder.new(82)
		var a := Vector3(0, 0, 0.7)
		var z := Vector3(0, 0, -0.65)
		var ea := Vector3(side * 1.9, 0, 0.35)
		var ez := Vector3(side * 1.9, 0, -0.75)
		var crease := Vector3(side * 0.95, 0.18, -0.05)
		_tri(wi, a, ea, crease, white)
		_tri(wi, ea, ez, crease, mid)
		_tri(wi, ez, z, crease, white.darkened(0.04))
		_tri(wi, z, a, crease, mid)
		_add(inner, wi, _mat)
		var wo := PaperKit.Builder.new(83)
		var tip := Vector3(side * 2.1, 0.1, -1.0)
		var rib := Vector3(side * 0.7, 0.1, -0.35)
		_tri(wo, Vector3(0, 0, 0.35), tip, rib, white)
		_tri(wo, rib, tip, Vector3(0, 0, -0.75), mid)
		_tri(wo, Vector3(0, 0, 0.35), rib, Vector3(0, 0, -0.75), white.darkened(0.03))
		_tri(wo, Vector3(side * 1.25, 0.12, -0.52), tip + Vector3(0, 0.03, 0), Vector3(side * 1.2, 0.12, -0.86), red)
		_add(outer, wo, _mat)
		outer.position = Vector3(side * 1.9, 0, 0)
		inner.position = Vector3(side * 0.3, 0.2, 0)
		inner.add_child(outer)
		_crane.add_child(inner)
		_wings.append([inner, outer])
	_crane.scale = Vector3.ONE * 1.35
	var t := PaperKit.Builder.new(84)
	t.box(Vector3(0, 0.5, 0), Vector3(0.1, 1.0, 0.1), Transform3D(), Color("#8a5a3b"))
	var thread := t.mesh()
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = thread
		m.material_override = _mat
		m.visible = false
		add_child(m)
		_threads.append(m)


## The colours of a splash: white and blue paper, unless what the level has to fall into is something else.
func _wet(k: int) -> Color:
	return car.track.look.get("splash", [Color("#f4fbf8"), Color("#a9ddda"), Color("#eaf8f6"), Color("#b9e4e0"), Color("#dff2ef"), Color("#5fb0b6")])[k]


func _build_water() -> void:
	var s := PaperKit.Builder.new(85)
	# One blade of the splash: a tall folded leaf of white and pale blue paper.
	_tri(s, Vector3(-0.32, 0, 0), Vector3(0, 0, 0.14), Vector3(0, 1.0, 0.05), _wet(0))
	_tri(s, Vector3(0.32, 0, 0), Vector3(0, 0, 0.14), Vector3(0, 1.0, 0.05), _wet(1))
	_spike_mesh = s.mesh()
	var d := PaperKit.Builder.new(86)
	_tri(d, Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), Vector3(0, 0.3, 0.04), _wet(2))
	_tri(d, Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), Vector3(0, -0.16, -0.04), _wet(3))
	_drop_mesh = d.mesh()


## A ring on the water folded into a ridge, so it has a lit and a shaded face.
func _wave_mesh(seed_value: int) -> ArrayMesh:
	var b := PaperKit.Builder.new(seed_value)
	var n := 24
	var lift := 0.1 + _rng.randf() * 0.04
	for i in n:
		var from := TAU * i / n
		var to := TAU * (i + 1) / n
		var p := Vector3(cos(from), 0, sin(from))
		var q := Vector3(cos(to), 0, sin(to))
		var up := Vector3(0, lift, 0)
		# A narrow unbroken ridge, pale on the outside and water blue inside, torn a little unevenly.
		var ragged := 1.03 + (0.025 if i % 2 == 0 else 0.0)
		b.quad(p * ragged, q * ragged, q * 0.985 + up, p * 0.985 + up, Vector3.UP, PaperKit.lin(_wet(4)))
		b.quad(p * 0.985 + up, q * 0.985 + up, q * 0.95, p * 0.95, Vector3.UP, PaperKit.lin(_wet(5)))
	return b.mesh()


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


func _piece(mesh: ArrayMesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _mat
	add_child(m)
	return m


# --- effects -------------------------------------------------------------------------------------

## A crown of blades that leaps up and falls back, with drops thrown out of it. `size` 1 is the first hit.
func _burst(at: Vector3, size: float) -> void:
	for ring in 2:
		var n := 11 if ring == 0 else 8
		for i in n:
			var a := TAU * (i + 0.5 * ring) / n + _rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a))
			var node := _piece(_spike_mesh)
			var r := (1.7 if ring == 0 else 0.6) * size
			node.position = at + out * r
			node.rotation.y = atan2(out.x, out.z)
			node.scale = Vector3.ZERO
			var tall := (1.9 if ring == 0 else 3.6) * size * _rng.randf_range(0.75, 1.25)
			_spikes.append({"node": node, "born": _clock + ring * 0.07, "life": 0.55 + ring * 0.15, "height": tall, "out": out, "lean": 0.95 if ring == 0 else 0.3})
	for i in int(34 * size):
		var a := _rng.randf() * TAU
		var fly := _rng.randf_range(2.0, 6.5) * size
		_drop(at + Vector3(cos(a), 0.2, sin(a)) * size, Vector3(cos(a) * fly, _rng.randf_range(6.0, 13.0) * size, sin(a) * fly), 1.3)


func _drop(at: Vector3, vel: Vector3, life: float, gravity := 20.0) -> void:
	var node := _piece(_drop_mesh)
	node.position = at
	node.scale = Vector3.ONE * _rng.randf_range(0.6, 1.4)
	_bits.append({"node": node, "vel": vel, "born": _clock, "life": life, "spin": _rng.randf_range(-9.0, 9.0), "gravity": gravity})


func _wave(at: Vector3, delay: float) -> void:
	var node := _piece(_wave_mesh(87 + _waves.size()))
	node.position = Vector3(at.x, 0.1, at.z)
	node.visible = false
	_waves.append({"node": node, "born": _clock + delay})


func _effects(dt: float) -> void:
	for p: Dictionary in _spikes:
		var k: float = (_clock - float(p.born)) / float(p.life)
		var node: MeshInstance3D = p.node
		node.visible = k > 0.0 and k < 1.0
		if node.visible:
			var rise := sin(minf(k * 1.25, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.55, 1.0, k))
			var yaw := atan2(p.out.x, p.out.z)
			node.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, float(p.lean) * (0.4 + k)) * Basis.from_scale(Vector3(1.6 - k * 0.6, maxf(float(p.height) * rise, 0.02), 1.6))
			node.position += p.out * dt * 1.8 * (1.0 - k)
	for p: Dictionary in _bits:
		var age: float = _clock - float(p.born)
		var node: MeshInstance3D = p.node
		node.visible = age < float(p.life) and (node.position.y > 0.0 or not water)
		if node.visible:
			p.vel.y -= float(p.gravity) * dt
			node.position += p.vel * dt
			node.rotate_x(float(p.spin) * dt)
	for p: Dictionary in _waves:
		var age: float = _clock - float(p.born)
		var node: MeshInstance3D = p.node
		node.visible = age > 0.0 and age < 1.3
		if node.visible:
			var grow := 1.0 + 6.5 * (1.0 - exp(-age * 2.2))
			node.scale = Vector3(grow, maxf(1.6 * (1.0 - age / 1.3), 0.05), grow)


# --- the crane -----------------------------------------------------------------------------------

func _flap(rate: float, amount: float) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var beat := sin(_clock * rate)
		var lag := sin(_clock * rate - 0.9)   # the outer fold follows late, so the wing ripples
		_wings[i][0].rotation.z = side * (0.12 + beat * amount)
		_wings[i][1].rotation.z = side * lag * amount * 0.9


func _fly(at: Vector3, towards: Vector3, bank: float) -> void:
	_crane.visible = true
	_crane.position = at + Vector3(0, sin(_clock * 8.0 - 1.4) * -0.18, 0)
	if Vector2(towards.x, towards.z).length() > 0.05:
		var pitch := clampf(-atan2(towards.y, Vector2(towards.x, towards.z).length()) * 0.6, -0.5, 0.5)
		_crane.rotation = Vector3(pitch, atan2(towards.x, towards.z), bank)


func _string(m: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var dir := to - from
	var long := dir.length()
	m.visible = long > 0.05
	if not m.visible:
		return
	var y := dir / long
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y * long, x.cross(y)), from)


static func _bezier(a: Vector3, b: Vector3, c: Vector3, k: float) -> Vector3:
	return a.lerp(b, k).lerp(b.lerp(c, k), k)


# --- the sequence --------------------------------------------------------------------------------

func step(dt: float) -> void:
	_t += dt
	_clock += dt
	match _phase:
		Phase.FALL:
			_vy -= Car.GRAVITY * dt
			car.y += _vy * dt
			car.pos += (_vel + push) * dt
			if push != Vector2.ZERO:
				floor_y = Terrain.SEA
			elif car.track.terrain:
				floor_y = _land_below()
			# Nose over and roll as it drops.
			car.tilt = minf(car.tilt + dt * 1.9, 0.75)
			car.roll += dt * 1.5
			if car.y <= floor_y:
				car.y = floor_y
				_clock = 0.0
				_next(Phase.SINK)
				_hit = Vector3(car.pos.x, floor_y + 0.1, car.pos.y)
				if water:
					_burst(_hit, 1.0)
					for k in 3:
						_wave(_hit, k * 0.2)
					splashed.emit(_hit, absf(_vy) + _vel.length() * 0.5)
				else:
					thumped.emit(Vector3(car.pos.x, floor_y + 0.3, car.pos.y), absf(_vy) + _vel.length())
		Phase.SINK:
			var k := minf(_t / SINK, 1.0)
			if water:
				# Slaps the surface, rocks, then slides under nose first while bubbles come up.
				var rock := exp(-_t * 3.5)
				var under := smoothstep(0.22, 0.9, k)
				car.y = floor_y - 0.55 * sin(minf(_t * 9.0, PI)) + sin(_t * 11.0) * 0.28 * rock - DEPTH * under
				car.tilt = lerpf(0.75, 0.2, minf(_t * 5.0, 1.0)) * (1.0 - under) + 0.55 * under
				car.roll = car.roll * exp(-dt * 5.0) + sin(_t * 8.0) * 0.22 * rock * dt * 6.0
				car.pos += _vel * dt * maxf(0.0, 0.45 - k)
				if k > 0.35 and _rng.randf() < dt * 30.0:
					_drop(Vector3(car.pos.x + _rng.randf_range(-1.2, 1.2), 0.05, car.pos.y + _rng.randf_range(-1.6, 1.6)), Vector3(0, _rng.randf_range(1.0, 2.6), 0), 0.45, 7.0)
				if _t - dt < SINK * 0.62 and _t >= SINK * 0.62:
					_burst(Vector3(car.pos.x, 0.1, car.pos.y), 0.45)   # the water closing over it
					_wave(Vector3(car.pos.x, 0.1, car.pos.y), 0.05)
			else:
				car.y = floor_y + absf(sin(k * PI * 2.0)) * 0.7 * (1.0 - k)
				car.tilt = lerpf(car.tilt, 0.0, dt * 10.0)
				car.roll = lerpf(car.roll, 0.0, dt * 10.0)
			if _t >= SINK + late:
				_from = Vector3(car.pos.x, car.y, car.pos.y)
				_from_h = car.h
				_under = Vector3(car.tilt, 0, car.roll)
				_next(Phase.SWOOP)
		Phase.SWOOP:
			# Glides in from high to one side and dips to the water to catch hold.
			var k := _t / SWOOP
			var grab := Vector3(_from.x, maxf(_from.y, floor_y - 0.4) + HANG, _from.z)
			var side := Vector3(cos(_from_h), 0, -sin(_from_h))
			var start := grab + side * 17.0 + Vector3(0, 9.0, 0)
			var bend := grab + side * 6.0 + Vector3(0, -1.6, 0)
			var e := 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 2.0)
			var at := _bezier(start, bend, grab, e)
			_fly(at, _bezier(start, bend, grab, minf(e + 0.05, 1.0)) - at + Vector3(-side.x, 0, -side.z) * 0.01, -0.35 * (1.0 - e))
			_flap(9.0, 0.3 + 0.35 * smoothstep(0.6, 1.0, k))
			if _t >= SWOOP:
				_next(Phase.CARRY)
				if water:
					_burst(Vector3(car.pos.x, 0.1, car.pos.y), 0.5)
		Phase.CARRY:
			var track := car.track
			var raw := clampf(_t / CARRY, 0.0, 1.0)
			var k := smoothstep(0.0, 1.0, raw)
			var p := track.pos_at(to_s, to_lat)
			var goal := Vector3(p.x, track.height(to_s) + 0.05, p.y)
			var start := Vector3(_from.x, maxf(_from.y, floor_y - 0.4) + HANG, _from.z)
			var end := goal + Vector3(0, HANG, 0)
			var over := start.lerp(end, 0.4) + Vector3(0, 9.0, 0)
			var anchor := _bezier(start, over, end, k)
			var travel := _bezier(start, over, end, minf(k + 0.04, 1.0)) - anchor
			# The load trails behind, swings through and settles as it is set down.
			var flat := Vector3(goal.x - _from.x, 0, goal.z - _from.z).normalized()
			var swing := sin(raw * PI * 2.6) * (1.0 - raw)
			var hang := anchor - Vector3(0, HANG, 0) - flat * swing * 1.9
			var caught := smoothstep(0.0, 0.18, raw)
			var at := _from.lerp(hang, caught)
			car.pos = Vector2(at.x, at.z)
			car.y = at.y
			car.tilt = lerpf(_under.x, swing * 0.5, smoothstep(0.0, 0.4, raw)) * (1.0 - smoothstep(0.85, 1.0, raw))
			car.roll = lerpf(_under.z, sin(raw * PI * 3.4) * 0.28 * (1.0 - raw), smoothstep(0.0, 0.4, raw))
			var i := track.index_at(to_s)
			car.h = lerp_angle(_from_h, atan2(track.tang[i].x, track.tang[i].y), k)
			_fly(anchor, travel if raw < 0.82 else Vector3(track.tang[i].x, 0, track.tang[i].y), swing * 0.2)
			_flap(11.5, 0.62)
			# Threads from the crane's keel to the nose and tail of the car.
			var keel := _crane.position + Vector3(0, -0.8, 0)
			var turn := Basis.from_euler(Vector3(car.tilt, car.h, car.roll))
			var roof := Vector3(at.x, at.y + 1.25, at.z)
			for n in 2:
				_string(_threads[n], keel, roof + turn * Vector3(0, 0, -1.0 if n == 0 else 1.0))
			_drip -= dt
			if water and raw < 0.6 and _drip <= 0.0:
				_drip = 0.035
				_drop(at + Vector3(_rng.randf_range(-0.9, 0.9), 0.3, _rng.randf_range(-1.3, 1.3)), Vector3(0, -1.0, 0), 0.8)
			if _t >= CARRY:
				car.tilt = 0.0
				car.roll = 0.0
				for m: MeshInstance3D in _threads:
					m.visible = false
				_leave_vel = Vector3(track.tang[i].x, 0, track.tang[i].y) * 9.0 + Vector3(0, 7.0, 0)
				_next(Phase.LEAVE)
				done.emit()
		Phase.LEAVE:
			_leave_vel += _leave_vel.normalized() * 14.0 * dt
			_fly(_crane.position + _leave_vel * dt, _leave_vel, 0.3 * minf(_t * 2.0, 1.0))
			_flap(13.0, 0.7)
			_crane.scale = Vector3.ONE * 1.35 * (1.0 - smoothstep(0.55, 1.0, _t / LEAVE))
			if _t >= LEAVE:
				queue_free()
	_effects(dt)


## The hillside, the road further down, or the frozen river: whatever is under the car. In a gorge it is
## kept off the walls.
func _land_below() -> float:
	var track := car.track
	for j: Dictionary in track.jumps:
		var d := track.past_lip(car.s, j)
		if d > -1.0 and d < j.gap + 6.0:
			var along := (track.pos_at(j.lip + j.gap) - track.pos_at(j.lip)).normalized()
			var far := (car.pos - track.pos_at(j.lip)).dot(along)
			car.pos += along * (clampf(far, 2.6, j.gap - 2.6) - far)
			return j.floor
	if water and track.def.theme == "beach":
		return Terrain.SEA
	if water and track.look.has("sea"):
		return track.look.sea
	return track.ground(car.pos) + (0.3 if not water else 0.0)


func _next(phase: Phase) -> void:
	_phase = phase
	_t = 0.0


## The race stops driving this once the car is down; the crane finishes leaving by itself.
func _process(delta: float) -> void:
	if _phase == Phase.LEAVE:
		step(delta)


## Still falling or in the water: it can be jostled.
func loose() -> bool:
	return _phase == Phase.FALL or _phase == Phase.SINK


## On the string, or being set down.
func carried() -> bool:
	return _phase == Phase.CARRY
