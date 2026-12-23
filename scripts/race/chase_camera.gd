class_name RaceCamera
extends Camera3D
## One high, tilted view that follows the car and turns slowly with it, as in the reference videos.

const PITCH := 56.0
const DISTANCES := [50.0, 70.0, 92.0, 116.0]   # closest, close, normal, wide
const FOV := 32.0
const JUMP_CLOSER := 0.75                 # that much larger at the top of a big jump
const TURN_RATE := 2.3                   # how quickly the view catches up with the car's heading

var zoom := 0
var yaw := 0.0
var focus := Vector2.ZERO
var jump_zoom := true     # close in on the car while it flies
var closer := 1.0         # how much larger everything is drawn than usual
var ground := 0.0       # height of the road in view, on a circuit with hills
var _air := 0.0           # 0 on the road, 1 at the top of a big jump
var _shake := 0.0
var _shake_t := 0.0


func _ready() -> void:
	fov = FOV
	near = 5.0   # nothing comes closer than this; a far-out near plane keeps flat layers from flickering
	far = 600.0


## How far away the ground at the top of the picture lies, and a little more for land that falls away.
func reach() -> float:
	return float(DISTANCES[zoom]) * 1.45 + 16.0


func snap(car: Car) -> void:
	yaw = car.h
	focus = car.pos
	_air = 0.0
	follow(car, 0.0)


func follow(car: Car, dt: float) -> void:
	# Turn toward where the car is travelling (so a drift does not swing the view).
	var want := yaw
	if car.speed() > 3.0 and car.v_long > 0.0:
		want = atan2(car.vel.x, car.vel.y)
	elif car.speed() < 0.5:
		want = car.h
	yaw += wrapf(want - yaw, -PI, PI) * (1.0 - exp(-TURN_RATE * dt))
	var lead := car.pos + car.vel * 0.28
	focus = focus.lerp(lead, 1.0 - exp(-6.0 * dt)) if dt > 0.0 else lead
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var d: float = DISTANCES[zoom]
	if car.track.terrain:
		var road := car.track.deck(car.s) + car.track.lean(car.ti, car.lat)
		ground = lerpf(ground, road, 1.0 - exp(-5.0 * dt)) if dt > 0.0 else road
	else:
		ground = 0.0
	# In a jump the camera stays where it was and only its lens closes in, so the car comes up toward you.
	var up := 0.0
	if jump_zoom and car.airborne and dt > 0.0:
		up = clampf((car.y - car.track.deck(car.s)) / 6.0, 0.0, 1.0)
	_air = lerpf(_air, up, 1.0 - exp(-(6.5 if up > _air else 4.0) * dt)) if dt > 0.0 else 0.0
	closer = 1.0 + JUMP_CLOSER * _air
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) / closer))
	var high := car.level_at(car.pos)
	var target := Vector3(focus.x, ground + (high - ground) * lerpf(0.85, 0.4, _air), focus.y) + fw * d * 0.07   # car sits a little below centre
	var pitch := deg_to_rad(PITCH)
	position = target - fw * cos(pitch) * d + Vector3.UP * sin(pitch) * d
	look_at(target.lerp(Vector3(car.pos.x, high, car.pos.y), _air * 0.5), Vector3.UP)
	if _shake > 0.005:
		_shake_t += dt
		_shake *= exp(-7.0 * dt)
		h_offset = sin(_shake_t * 61.0) * _shake
		v_offset = sin(_shake_t * 47.0) * _shake
	else:
		h_offset = 0.0
		v_offset = 0.0


func kick(k: float) -> void:
	_shake = maxf(_shake, k * 0.3)
