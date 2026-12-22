class_name RaceCamera
extends Camera3D
## One high, tilted view that follows the car and turns slowly with it, as in the reference videos.

const PITCH := 56.0
const DISTANCES := [50.0, 70.0, 92.0, 116.0]   # closest, close, normal, wide
const TURN_RATE := 2.3                   # how quickly the view catches up with the car's heading

var zoom := 0
var yaw := 0.0
var focus := Vector2.ZERO
var ground := 0.0       # height of the road in view, on a circuit with hills
var _shake := 0.0
var _shake_t := 0.0


func _ready() -> void:
	fov = 32.0
	near = 5.0   # nothing comes closer than this; a far-out near plane keeps flat layers from flickering
	far = 600.0


func snap(car: Car) -> void:
	yaw = car.h
	focus = car.pos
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
		var road := car.track.deck(car.s)
		ground = lerpf(ground, road, 1.0 - exp(-5.0 * dt)) if dt > 0.0 else road
	else:
		ground = 0.0
	var target := Vector3(focus.x, ground + (car.y - ground) * 0.85, focus.y) + fw * d * 0.07   # car sits a little below centre
	var pitch := deg_to_rad(PITCH)
	position = target - fw * cos(pitch) * d + Vector3.UP * sin(pitch) * d
	look_at(target, Vector3.UP)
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
