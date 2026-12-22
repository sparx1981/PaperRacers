class_name AIDriver
extends RefCounted
## Drives a car: aims at a racing line a little way ahead, brakes for the sharpest bend coming up and
## moves aside to pass. Also drives the player's car in automated tests.

## corner: sideways acceleration it dares in bends. brake: deceleration it plans for.
## top / accel: scales on its car. wander: how far it strays from its line, metres.
const LEVELS := {
	"easy": {"name": "Easy", "corner": 5.2, "brake": 8.0, "top": 0.80, "accel": 0.74, "wander": 1.2},
	"medium": {"name": "Medium", "corner": 7.2, "brake": 10.0, "top": 0.88, "accel": 0.86, "wander": 0.7},
	"hard": {"name": "Hard", "corner": 10.0, "brake": 12.0, "top": 0.97, "accel": 0.97, "wander": 0.3},
}

var car: Car
var level: Dictionary
var skill := 1.0      # small spread between rivals so the field strings out
var _phase := 0.0
var _stuck := 0.0


func _init(c: Car, level_id: String, skill_v := 1.0, phase := 0.0) -> void:
	car = c
	level = LEVELS[level_id]
	skill = skill_v
	_phase = phase


## Returns true when the car has been stuck long enough that it should be put back on the road.
func update(dt: float, others: Array, t: float) -> bool:
	var track := car.track
	var sp := car.speed()
	var look := 5.0 + sp * 0.3
	# Racing line: hold the inside of the bend that is coming.
	var bend := 0.0
	for k in 4:
		bend += track.curvature(track.index_at(car.s + look + k * 4.0))
	var want := clampf(bend * 0.25 * 40.0, -1.0, 1.0) * 3.0
	want += sin(t * 0.7 + _phase) * float(level.wander)
	# Go round a slower car just ahead.
	for o: Car in others:
		if o == car:
			continue
		var ds := wrapf(o.s - car.s, -track.length * 0.5, track.length * 0.5)
		if ds > 0.5 and ds < 9.0 and absf(o.lat - want) < 2.4 and o.speed() < sp + 2.0:
			want = o.lat + (2.8 if o.lat < 0.0 else -2.8)
	want = clampf(want, -4.2, 4.2)
	var aim := track.pos_at(car.s + look, want) - car.pos
	var err := wrapf(atan2(aim.x, aim.y) - car.h, -PI, PI)
	car.steer = clampf(-err * 2.6, -1.0, 1.0)
	var target := car.top_speed()
	for d in range(2, 45, 3):
		var k := absf(track.curvature(track.index_at(car.s + d)))
		if k > 0.01:
			target = minf(target, sqrt(float(level.corner) * skill / k + 2.0 * float(level.brake) * maxf(d - 6.0, 0.0)))
	# Keep enough speed for the jumps.
	for jump: Dictionary in track.jumps:
		var to_lip: float = -track.past_lip(car.s, jump)
		if to_lip > -4.0 and to_lip < 45.0:
			target = maxf(target, 28.0)
			# A computer car too slow to clear the gap (after a shunt, or on Easy) gets a push on the run-up.
			if to_lip > 0.0 and to_lip < 32.0 and sp < 26.0 and not car.frozen:
				car.vel += car.fwd() * 22.0 * dt
	car.throttle = 1.0 if sp < target else 0.0
	car.brake = clampf((sp - target - 1.0) / 4.0, 0.0, 1.0)
	car.handbrake = 0.0
	_stuck = _stuck + dt if sp < 2.0 and not car.frozen else 0.0
	if _stuck > 2.0:
		_stuck = 0.0
		return true
	return false
