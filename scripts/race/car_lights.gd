class_name CarLights
extends Node3D
## Everything that glows on the cars, and the soft patch each one stands on: lamps, brake lights and the red
## they throw on the road, streaks in the wet, exhaust flames, contact shadows. Two batches, so two draws.

const CARS := 8
const EACH := 16                       # flares per car
const WARM := Color(1.0, 0.86, 0.55)
const RED := Color(1.0, 0.10, 0.05)

var _flares: MultiMesh
var _patches: MultiMesh
var _brake := {}      # car -> how bright its brake lights are
var _flame := {}      # car -> seconds of flame left
var popped := Callable()      # called with the car whose exhaust spits a flame
var _gear := {}
var _wait := {}       # car -> seconds until it may flame again
var _n := 0
var _facing := Basis()


func _ready() -> void:
	_flares = _batch(preload("res://shaders/flare.gdshader"), CARS * EACH, 2)
	_patches = _batch(preload("res://shaders/contact.gdshader"), CARS, -1)


func _batch(shader: Shader, count: int, priority: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = PlaneMesh.new()          # 2 x 2 metres, lying flat
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = priority
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -10, -400), Vector3(900, 60, 900))
	add_child(node)
	return mm


func new_race() -> void:
	for d: Dictionary in [_brake, _flame, _gear, _wait]:
		d.clear()


## A shot in the exhaust: flames for a moment.
func flame(car: Car) -> void:
	_flame[car] = 0.13


func update(delta: float, entries: Array, cam: RaceCamera, track: Track, kind: String, night: bool) -> void:
	_n = 0
	# Flares face the camera; the flat ones lie along the road.
	_facing = cam.global_basis * Basis(Vector3.RIGHT, PI * 0.5)
	var lamps := night or kind != "clear"
	var reach: float = RaceCamera.DISTANCES[cam.zoom] * 0.75 + 12.0
	var shown := 0
	for e: Dictionary in entries:
		var c: Car = e.car
		var braking := (c.brake > 0.1 or c.handbrake > 0.3) and c.speed() > 1.0 and not c.frozen
		_brake[c] = move_toward(_brake.get(c, 0.0), 1.0 if braking else 0.0, delta * (9.0 if braking else 5.0))
		_backfire(c, delta)
		if c.pos.distance_to(cam.focus) > reach:
			continue
		_patch(c, track, shown, night, kind)
		shown += 1
		if not e.has("rescue"):
			_car(c, track, lamps, night, kind, cam)
	_patches.visible_instance_count = shown
	_flares.visible_instance_count = _n


## Exhausts pop now and then on the way up through the gears.
func _backfire(c: Car, delta: float) -> void:
	_wait[c] = maxf(_wait.get(c, 0.0) - delta, 0.0)
	if c.gear > _gear.get(c, 1) and c.throttle > 0.5 and _wait[c] <= 0.0 and randf() < 0.6:
		flame(c)
		_wait[c] = 1.4
		if popped.is_valid():
			popped.call(c)
	_gear[c] = c.gear
	_flame[c] = maxf(_flame.get(c, 0.0) - delta, 0.0)


func _put(at: Vector3, basis: Basis, size: Vector2, col: Color, strength: float) -> void:
	if _n >= CARS * EACH:
		return
	_flares.set_instance_transform(_n, Transform3D(basis * Basis.from_scale(Vector3(size.x * 0.5, 1.0, size.y * 0.5)), at))
	_flares.set_instance_color(_n, Color(col.r, col.g, col.b, strength))
	_n += 1


func _car(c: Car, track: Track, lamps: bool, night: bool, kind: String, cam: RaceCamera) -> void:
	var body := c.global_transform
	var toward := cam.global_basis.z * 0.35     # lifted clear of the bodywork
	var brake: float = _brake[c]
	var ground := Vector3(c.position.x, track.height(c.s) + track.lean(c.ti, c.lat) + 0.10, c.position.z)
	var grounded := not c.airborne
	var flat := Basis(Vector3.UP, c.h)
	var f := Vector3(sin(c.h), 0, cos(c.h))
	var wet := kind == "rain" and grounded
	var away := Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized()
	var mirror := Basis(Vector3.UP, atan2(away.x, away.z))
	var rise := maxf(_road(c, track, c.half_len + 3.0, 0.0) - ground.y + 0.1, 0.0)
	for side: float in [-1.0, 1.0]:
		var x := side * c.half_wid * 0.62
		if not c.lost.has("tail%d" % int(side)):
			var tail := (0.45 if lamps else 0.0) + brake * (0.95 if lamps else 0.8)
			if tail > 0.02:
				var at := body * Vector3(x, 0.62, -c.half_len - 0.04)
				_put(at + toward, _facing, Vector2.ONE * (0.8 + brake * 1.0), RED, tail)
				if wet:
					_put(ground - f * c.half_len + c_side(c) * x + away * 1.7, mirror, Vector2(0.5, 4.2), RED, tail * 0.55)
		if lamps and not c.lost.has("head%d" % int(side)):
			var at := body * Vector3(x, 0.62, c.half_len + 0.04)
			_put(at + toward, _facing, Vector2.ONE * (1.7 if night or kind == "fog" else 1.3), WARM, 0.75 if night else 0.55)
			if wet:
				_put(ground + f * (c.half_len + 0.3) + c_side(c) * x + away * 1.2 + Vector3.UP * rise * 0.5, mirror, Vector2(0.45, 3.0), WARM, 0.3)
			if not night and grounded:
				for k in 2:
					_beam(c, track, side * c.half_wid * (0.8 + 0.5 * k), 0.2 + 4.0 * k, 5.0, Vector2(1.9 + 1.1 * k, 0.17 - 0.03 * k))
	if brake > 0.02 and grounded:
		_put(ground - f * (c.half_len + 1.1), flat, Vector2(3.0, 3.2), RED, brake * (0.55 if lamps else 0.32))
	var burn: float = _flame[c]
	if burn > 0.0:
		var k := 0.6 + 0.4 * sin(burn * 130.0)
		var pipe := body * Vector3(-c.half_wid * 0.55, 0.36, -c.half_len - 0.35)
		_put(pipe + toward, _facing, Vector2.ONE * (1.5 + k * 0.9), Color(1.0, 0.45, 0.10), 1.0)
		_put(pipe + toward * 1.1, _facing, Vector2.ONE * 0.75, Color(0.75, 0.85, 1.0), k)
		if grounded:
			_put(Vector3(pipe.x, ground.y, pipe.z) - f * 0.4, flat, Vector2(3.0, 3.0), Color(1.0, 0.5, 0.15), 0.45 * k)


## Height of the road `ahead` metres in front of the car and `x` to its side.
func _road(c: Car, track: Track, ahead: float, x: float) -> float:
	var way := track.tang[c.ti]
	var f := Vector2(sin(c.h), cos(c.h))
	var p := f * ahead + Vector2(f.y, -f.x) * x
	var s := c.s + p.dot(way)
	return track.height(s) + track.lean(track.index_at(s), clampf(c.lat + p.dot(track.nrm[c.ti]), -Track.WIDTH, Track.WIDTH))


## A stretch of headlight on the road, from `from` metres before the bumper, laid along the slope there: held level
## it would dive into a hill just in front of the car. `look` is its width and strength.
func _beam(c: Car, track: Track, x: float, from: float, long: float, look: Vector2) -> void:
	var near := _road(c, track, c.half_len + from, x)
	var mid := _road(c, track, c.half_len + from + long * 0.5, x)
	var far := _road(c, track, c.half_len + from + long, x)
	if absf(far - near) > long:
		return          # over the edge of a leap
	var over := maxf(mid - (near + far) * 0.5, 0.0) + 0.12
	var f := Vector3(sin(c.h), 0, cos(c.h))
	var at := Vector3(c.position.x, (near + far) * 0.5 + over, c.position.z) + f * (c.half_len + from + long * 0.5) + c_side(c) * x
	_put(at, Basis(Vector3.UP, c.h) * Basis(Vector3.RIGHT, -atan2(far - near, long)), Vector2(look.x, long), WARM, look.y)


## The car's own +x, on the ground.
static func c_side(c: Car) -> Vector3:
	return Vector3(cos(c.h), 0, -sin(c.h))


## Dark and full-size on the road; in the air it stays on the ground below, smaller and fainter, to land by.
func _patch(c: Car, track: Track, i: int, night: bool, kind: String) -> void:
	var under := (track.height(c.s) if c.airborne else c.y) + track.lean(c.ti, c.lat)
	var up := maxf(c.position.y - 0.05 - under, 0.0)
	var size := lerpf(1.0, 0.62, clampf(up / 6.0, 0.0, 1.0))
	var dark := lerpf(0.72, 0.42, clampf(up / 6.0, 0.0, 1.0)) * (0.8 if night or kind == "fog" else 1.0)
	if c.position.y < under - 0.3:
		dark = 0.0
	var lean := c.rotation.x if up < 0.1 else 0.0
	var basis := Basis(Vector3.UP, c.h) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, c.fwd().dot(track.tang[c.ti]) * atan(track.tilt[c.ti])) * Basis.from_scale(Vector3((c.half_wid + 0.55) * size, 1.0, (c.half_len + 0.55) * size))
	_patches.set_instance_transform(i, Transform3D(basis, Vector3(c.position.x, under + 0.085, c.position.z)))
	_patches.set_instance_color(i, Color(0.07, 0.05, 0.09, dark))
