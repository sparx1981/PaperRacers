class_name RaceCamera
extends Camera3D
## A tilted view that follows the car and turns slowly with it, as in the reference videos, and two lower chases behind it.

## [name, how far down it looks, how far away it is, how wide the lens is, how far ahead of the car it looks (of its
## distance), how much ground it takes in (as metres from the car to the edge, roughly)]
const VIEWS := [["Closest", 56.0, 50.0, 32.0, 0.07, 50.0], ["Close", 56.0, 70.0, 32.0, 0.07, 70.0],
	["Normal", 56.0, 92.0, 32.0, 0.07, 92.0], ["Wide", 56.0, 116.0, 32.0, 0.07, 116.0],
	["High chase", 40.0, 34.0, 38.0, 0.13, 66.0], ["Chase", 30.0, 26.0, 44.0, 0.2, 96.0]]
const JUMP_CLOSER := 0.75                 # that much larger at the top of a big jump
const TURN_RATE := 2.3                   # how quickly the view catches up with the car's heading

var zoom := 0
var posing := false       # photo mode has it
var yaw := 0.0
var focus := Vector2.ZERO
var jump_zoom := true     # close in on the car while it flies
var closer := 1.0         # how much larger everything is drawn than usual
var seen := Vector2.ZERO  # where the car is, and how high
var seen_y := 0.0
var ground := 0.0       # height of the road in view, on a circuit with hills
var _air := 0.0           # 0 on the road, 1 at the top of a big jump
var _duck := 0.0          # 1 when a chase has dropped down behind the car to go under a bridge with it
var _shake := 0.0
var _shake_t := 0.0


func _ready() -> void:
	fov = VIEWS[zoom][3]
	near = 5.0   # nothing comes closer than this; a far-out near plane keeps flat layers from flickering
	far = 600.0


## On to the next view. Gives back its name.
func turn() -> String:
	set_view((zoom + 1) % VIEWS.size())
	return VIEWS[zoom][0]


func set_view(n: int) -> void:
	zoom = clampi(n, 0, VIEWS.size() - 1)
	near = 1.5 if low() else 5.0


## Is this one of the chases, which things beside the road can get in the way of?
func low() -> bool:
	return posing or VIEWS[zoom][1] < 50.0


## Can it look up as far as the horizon? A chase does when it dips under a bridge, and photo mode may at any time.
func sees_sky() -> bool:
	return posing or low() and _duck > 0.02


## About how far from the car things can be seen.
func spread() -> float:
	return VIEWS[zoom][5]


## How far away the ground at the top of the picture lies, and a little more for land that falls away.
func reach() -> float:
	return spread() * 1.05 + 10.0 if low() else spread() * 1.45 + 16.0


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
	seen = car.pos
	seen_y = car.y
	yaw += wrapf(want - yaw, -PI, PI) * (1.0 - exp(-TURN_RATE * dt))
	var lead := car.pos + car.vel * 0.28
	focus = focus.lerp(lead, 1.0 - exp(-6.0 * dt)) if dt > 0.0 else lead
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var view: Array = VIEWS[zoom]
	var d: float = view[2]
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
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(view[3]) * 0.5) / closer))
	var high := car.level_at(car.pos)
	var target := Vector3(focus.x, ground + (high - ground) * lerpf(0.85, 0.4, _air), focus.y) + fw * d * float(view[4])   # car sits a little below centre
	var pitch := deg_to_rad(view[1])
	if low():
		# One long sweep: it sets off about three seconds before the bridge and takes as long to come up again.
		var run := clampf(car.speed() * Car.PACE * 3.0, 60.0, 130.0)
		var under := car.track.shelter(car.s, run, run)
		_duck = lerpf(_duck, under, 1.0 - exp(-4.0 * dt)) if dt > 0.0 else under
		d = lerpf(d, 17.0, _duck)
		pitch = lerpf(pitch, deg_to_rad(12.0), _duck)
	position = target - fw * cos(pitch) * d + Vector3.UP * sin(pitch) * d
	if low():      # never in the wall of a tunnel, or down in the hill behind
		var at := car.track.keep_in(Vector2(position.x, position.z))
		position = Vector3(at.x, position.y, at.y)
		if not posing:
			near = lerpf(1.5, 0.5, _duck)
		position.y = maxf(position.y, car.track.ground(Vector2(position.x, position.z)) + lerpf(5.0, 2.0, _duck))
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
