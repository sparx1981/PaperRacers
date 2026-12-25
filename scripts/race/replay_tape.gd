class_name ReplayTape
extends RefCounted
## A race written down so that it can be shown again: thirty times a second where every car is and what it is doing, and in
## between what happened (knocks, landings, falls, cars put out). Race.play shows it. About one megabyte a minute.

const RATE := 1.0 / 30.0
const WIDE := 18             # numbers for each car
const LONGEST := 900.0       # seconds
var kind := ""
var level := ""
var laps := 3
var cars: Array[Car] = []
var events: Array = []       # [when, what, which car, and whatever goes with it]
var until := INF             # write no further than this
var _rows := PackedFloat32Array()
var _count := 0


func start(race: Race, what: String, how: String, times: int) -> void:
	kind = what
	level = how
	laps = times
	for k in race.entries.size():
		var e: Dictionary = race.entries[k]
		var car: Car = e.car
		cars.append(car)
		car.struck.connect(func(at: Vector2, hard: float): _note(race, "hit", k, [at, hard, cars.find(car.struck_by)]))
		car.landed.connect(func(hard: float): _note(race, "land", k, [hard]))
	race.fallen.connect(func(e: Dictionary):
		var c: Car = e.car
		_note(race, "fell", cars.find(c), [c.pos, c.y, c.h, c.s, c.lat, c.vel, c.vy, c.over_edge]))
	race.put_out.connect(func(e: Dictionary): _note(race, "out", cars.find(e.car), []))


func _note(race: Race, what: String, which: int, more: Array) -> void:
	if race.time <= until:
		events.append([race.time, what, which] + more)


## After every step of the race.
func write(race: Race) -> void:
	if race.time > minf(until, LONGEST):
		return
	while _count * RATE <= race.time + Race.COUNTDOWN:
		for c: Car in cars:
			var flags := float(c.airborne) + 2.0 * float(c.frozen) + 4.0 * c.gear
			_rows.append_array(PackedFloat32Array([c.pos.x, c.pos.y, c.y, c.h, c.tilt, c.roll, c.vel.x, c.vel.y, c.steer, maxf(c.brake, c.handbrake), c.throttle,
				c.s, c.progress, c.slip, c.rear_lock, flags, c.rpm, c.yaw_rate]))
		_count += 1


## Race time at which it ends.
func length() -> float:
	return (_count - 1) * RATE - Race.COUNTDOWN


## Puts car `which` where it was at that moment.
func pose(car: Car, which: int, time: float) -> void:
	var x := clampf((time + Race.COUNTDOWN) / RATE, 0.0, _count - 1.001)
	var i := int(x)
	var k := x - i
	var a := (i * cars.size() + which) * WIDE
	var b := a + cars.size() * WIDE
	var r := _rows
	if Vector2(r[a], r[a + 1]).distance_squared_to(Vector2(r[b], r[b + 1])) > 16.0:      # set down somewhere else
		k = roundf(k)
	car.pos = Vector2(lerpf(r[a], r[b], k), lerpf(r[a + 1], r[b + 1], k))
	car.y = lerpf(r[a + 2], r[b + 2], k)
	car.h = lerp_angle(r[a + 3], r[b + 3], k)
	car.tilt = lerpf(r[a + 4], r[b + 4], k)
	car.roll = lerp_angle(r[a + 5], r[b + 5], k)
	car.vel = Vector2(lerpf(r[a + 6], r[b + 6], k), lerpf(r[a + 7], r[b + 7], k))
	car.steer = lerpf(r[a + 8], r[b + 8], k)
	car.brake = r[a + 9]
	car.throttle = r[a + 10]
	var lap := car.track.length
	car.s = fposmod(r[a + 11] + wrapf(r[b + 11] - r[a + 11], -lap * 0.5, lap * 0.5) * k, lap)
	car.progress = lerpf(r[a + 12], r[b + 12], k)
	car.slip = r[a + 13]
	car.rear_lock = r[a + 14]
	var flags := int(r[a + 15])
	car.airborne = flags & 1 == 1
	car.frozen = flags & 2 == 2
	car.gear = flags >> 2
	car.rpm = lerpf(r[a + 16], r[b + 16], k)
	car.yaw_rate = r[a + 17]
	car.ti = car.track.index_at(car.s)
	car.lat = (car.pos - car.track.pts[car.ti]).dot(car.track.nrm[car.ti])
	car.v_long = car.vel.dot(car.fwd())
	car.vy = (r[b + 2] - r[a + 2]) / RATE
	car.handbrake = 0.0
