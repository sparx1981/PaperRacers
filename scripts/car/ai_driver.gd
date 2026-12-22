class_name AIDriver
extends RefCounted
## Drives a car: follows a racing line (wide in, tight at the apex, wide out), brakes as late as its level
## dares for each bend, moves aside to pass, and pushes harder when the player gets away. Also drives the
## player's car in automated tests.

## corner / brake: sideways and slowing acceleration it dares, as a share of what the car's tyres give.
## top / accel: scales on its car. line: how much of the racing line it takes. wander: metres it strays.
## catch: the most it speeds up to reel in a player who is ahead. spread: how much rivals differ.
const LEVELS := {
	"easy": {"name": "Easy", "corner": 0.50, "brake": 0.55, "top": 0.89, "accel": 0.87, "line": 0.6, "wander": 0.9, "catch": 0.05, "spread": 0.06},
	"medium": {"name": "Medium", "corner": 0.70, "brake": 0.72, "top": 0.96, "accel": 0.95, "line": 0.85, "wander": 0.45, "catch": 0.07, "spread": 0.05},
	"hard": {"name": "Hard", "corner": 0.92, "brake": 0.94, "top": 1.00, "accel": 1.00, "line": 1.0, "wander": 0.12, "catch": 0.09, "spread": 0.06},
}

const JUMP_SPEED := 25.0

var car: Car
var level: Dictionary
var skill := 1.0      # small spread between rivals so the field strings out
var _phase := 0.0
var _stuck := 0.0
var _plan := PackedFloat32Array()   # fastest speed at each point of the lap that still makes the bends ahead


func _init(c: Car, level_id: String, skill_v := 1.0, phase := 0.0) -> void:
	car = c
	level = LEVELS[level_id]
	skill = 1.0 + (skill_v - 1.0) / 0.075 * float(level.spread)
	_phase = phase


## Works backwards round the lap: each bend's speed, then how late the car can brake for it.
func _make_plan() -> void:
	var track := car.track
	var n := track.pts.size()
	var step := track.length / n
	var grip := Car.MU * float(car.stats["grip"]) * float(car.era.grip_peak) / float(CarEraProfile.CLASSIC.grip_peak) * car.surface_grip
	var side := grip * float(level.corner) * skill
	var slow := minf(Car.BRAKE, grip) * float(level.brake) * skill
	_plan.resize(n)
	for i in n:
		var k := lerpf(absf(track.curvature(i)), absf(track.line_curve[i]), float(level.line))
		_plan[i] = sqrt(side / maxf(k, 0.0001))
	for pass_no in 2:   # twice round, so bends just after the start line are braked for before it
		for j in n:
			var i := n - 1 - j
			_plan[i] = minf(_plan[i], sqrt(pow(_plan[(i + 1) % n], 2.0) + 2.0 * slow * step))


## `lead` is how many metres further on the player is (negative when behind). Returns true when the car
## has been stuck long enough that it should be put back on the road.
func update(dt: float, others: Array, t: float, lead := 0.0) -> bool:
	var track := car.track
	if _plan.is_empty():
		track.build_line()
		_make_plan()
	# Catch-up: only ever a helping hand to a rival who is behind, never a brake on one in front.
	car.boost = move_toward(car.boost, 1.0 + float(level["catch"]) * clampf((lead - 12.0) / 70.0, 0.0, 1.0), dt * 0.05)
	var sp := car.speed()
	var look := 4.0 + sp * 0.28
	var want: float = track.line[track.index_at(car.s + look)] * float(level.line)
	want += sin(t * 0.7 + _phase) * float(level.wander)
	# Go round a slower car just ahead, and do not turn in on one alongside.
	for o: Car in others:
		if o == car:
			continue
		var ds := wrapf(o.s - car.s, -track.length * 0.5, track.length * 0.5)
		if ds > 2.0 and ds < 5.0 + sp * 0.3 and absf(o.lat - want) < 2.4 and o.speed() < sp + 1.0:
			want = o.lat + (2.7 if o.lat < 0.5 else -2.7)
		elif absf(ds) <= 3.8 and absf(want - o.lat) < 2.3 and absf(car.lat - o.lat) < 3.2:
			want = o.lat + (2.3 if car.lat >= o.lat else -2.3)
	want = clampf(want, -4.6, 4.6)
	var aim := track.pos_at(car.s + look, want) - car.pos
	var err := wrapf(atan2(aim.x, aim.y) - car.h, -PI, PI)
	car.steer = clampf(-err * 3.0, -1.0, 1.0)
	var target := minf(_plan[track.index_at(car.s + 2.0 + sp * 0.08)] * sqrt(car.boost), car.top_speed())
	# Keep enough speed for the jumps.
	for jump: Dictionary in track.jumps:
		var to_lip: float = -track.past_lip(car.s, jump)
		if to_lip > -4.0 and to_lip < 45.0:
			target = maxf(target, JUMP_SPEED + 2.0)
			# Only a car that would not make it (after a shunt, say) gets a push just before the lip.
			if to_lip > 0.0 and to_lip < 20.0 and sp < JUMP_SPEED and not car.frozen:
				car.vel += car.fwd() * 30.0 * dt
	car.throttle = 1.0 if sp < target else 0.0
	car.brake = clampf((sp - target - 0.5) / 2.5, 0.0, 1.0)
	car.handbrake = 0.0
	_stuck = _stuck + dt if sp < 2.0 and not car.frozen else 0.0
	if _stuck > 2.0:
		_stuck = 0.0
		return true
	return false
