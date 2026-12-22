class_name Car
extends Node3D
## Arcade circuit car. The tyre model (drive split, per-axle grip circle, handbrake rear lock) is
## Paper Rally's, reduced to two axles. Car forward is +Z; heading h rotates +Z toward +X.

signal landed(strength: float)
signal scraped(strength: float)
signal fell

const TOP := 30.0
const ACC := 15.0
const MU := 17.0
const BRAKE := 28.0
const HANDBRAKE_DRAG := 3.6
const GRAVITY := 19.0
const DISPLAY_KPH := 4.6
## How fast the car's physics runs against the clock. Raising it makes the car quicker everywhere while
## it keeps the same lines, drift and jump distance.
const PACE := 1.3

var stats: Dictionary
var track: Track
var pos := Vector2.ZERO
var h := 0.0
var vel := Vector2.ZERO
var yaw_rate := 0.0
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var handbrake := 0.0
var frozen := false

var ti := 0
var s := 0.0
var lat := 0.0
var y := 0.0
var vy := 0.0
var airborne := false
var v_long := 0.0
var slip := 0.0
var rear_lock := 0.0
var half_wid := 0.95
var half_len := 2.0
var progress := 0.0     # metres driven forward round the lap since the last line crossing

var _accel := 0.0
var _reverse_hold := 0.0
var _prev_gh := 0.0
var _body: Node3D
var _wheels: Array = []
var _wheel_r := 0.4
var _spin := 0.0
var _pitch := 0.0
var _roll := 0.0


func setup(car_stats: Dictionary, trk: Track, mat: Material) -> void:
	stats = car_stats
	track = trk
	var m := CarModel.build(stats, hash(stats.id) % 90 + 1, mat)
	add_child(m["root"])
	_body = m["body"]
	_wheels = m["wheels"]
	_wheel_r = m["wheel_r"]
	half_len = float(m["length"]) * 0.5
	half_wid = float(m["width"]) * 0.5
	place(Track.START_S)


func place(at_s: float, at_lat := 0.0) -> void:
	ti = track.index_at(at_s)
	pos = track.pos_at(at_s, at_lat)
	s = fposmod(at_s, track.length)
	lat = at_lat
	h = atan2(track.tang[ti].x, track.tang[ti].y)
	vel = Vector2.ZERO
	yaw_rate = 0.0
	v_long = 0.0
	y = track.height(at_s)
	vy = 0.0
	_prev_gh = y
	airborne = false
	slip = 0.0
	sync_visual(0.0)


func fwd() -> Vector2:
	return Vector2(sin(h), cos(h))


func right_axis() -> Vector2:
	return Vector2(-cos(h), sin(h))


func speed() -> float:
	return vel.length()


func top_speed() -> float:
	return TOP * float(stats["top"])


func step(dt: float) -> void:
	dt *= PACE
	var old_s := s
	var hit := track.project(pos, ti)
	ti = hit[0]
	s = hit[1]
	lat = hit[2]
	progress += wrapf(s - old_s, -track.length * 0.5, track.length * 0.5)

	# Vertical: follow the road, and leave it when it falls away faster than gravity.
	var gh := track.height(s)
	var ground_vy := (gh - _prev_gh) / dt
	_prev_gh = gh
	if airborne:
		vel *= 1.0 - 0.12 * dt
		vy -= GRAVITY * dt
		y += vy * dt
		if y <= gh:
			landed.emit(absf(vy))
			y = gh
			vy = 0.0
			airborne = false
	else:
		var predicted := y + vy * dt - 0.5 * GRAVITY * dt * dt
		if gh < predicted - 0.03 and vy > 0.5:
			airborne = true
			vy = minf(vy, 11.0) - GRAVITY * dt
			y += vy * dt
		else:
			vy = clampf(ground_vy, -12.0, 12.0)
			y = gh
	if not airborne and track.in_gap(s):
		fell.emit()
		return

	var grounded := 0.0 if airborne else 1.0
	var f := fwd()
	var r := right_axis()
	var vl := vel.dot(f)
	var vt := vel.dot(r)
	var thr := 0.0 if frozen else throttle
	var brk := 0.0 if frozen else brake
	var hb := 1.0 if frozen else handbrake

	# Tyres: weight moves between axles with acceleration; each axle has one grip budget.
	var front_w := clampf(0.53 - _accel * 0.44 / (9.81 * 2.6), 0.28, 0.76)
	# Off the tarmac onto an open run-off: less grip and a steady drag.
	var off_road := 1.0 if absf(lat) > Track.WIDTH * 0.5 + 0.4 and not airborne else 0.0
	var cap := Vector2(front_w, 1.0 - front_w) * MU * float(stats["grip"]) * grounded * (1.0 - 0.35 * off_road)
	var split: float = {"fwd": 1.0, "rwd": 0.0, "awd": float(stats["front_split"])}[stats["drive"]]
	var drive := ACC * float(stats["accel"]) * thr * clampf(1.0 - pow(maxf(vl, 0.0) / top_speed(), 2.0), 0.0, 1.0)
	if brk > 0.08 and thr < 0.05 and absf(vl) < 0.65:
		_reverse_hold += dt
	elif brk <= 0.08 or thr >= 0.05 or vl >= 0.65:
		_reverse_hold = 0.0
	var reverse := _reverse_hold >= 0.22 and vl <= 0.12
	if reverse:
		drive = -brk * 8.0 * clampf(1.0 + vl / 9.0, 0.0, 1.0)
	var service := 0.0 if reverse else brk
	if service > 0.0:
		drive = 0.0
	rear_lock = move_toward(rear_lock, hb, dt * (12.0 if hb > rear_lock else 3.8))
	var long_f := 0.0
	var lat_cap := Vector2.ZERO
	for axle in 2:
		var limit := cap[axle]
		var engine := clampf((split if axle == 0 else 1.0 - split) * drive, -limit, limit)
		var stop := service * BRAKE * (0.64 if axle == 0 else 0.36) * signf(vl) if absf(vl) > 0.03 else 0.0
		if axle == 1 and absf(vl) > 0.2:
			stop += rear_lock * HANDBRAKE_DRAG * signf(vl)
		var force := clampf(engine - stop, -limit, limit)
		long_f += force
		lat_cap[axle] = sqrt(maxf(0.0, limit * limit - force * force * 0.75))
	lat_cap.y *= 1.0 - 0.85 * rear_lock
	var a := long_f - (vl * 0.045 + signf(vl) * 0.5) * grounded - off_road * clampf(vl * 0.28, -7.0, 7.0)
	a -= 9.0 * clampf((track.height(s + 1.0) - gh), -0.4, 0.4) * grounded * signf(f.dot(track.tang[ti])) * (0.0 if track.in_gap(s + 1.0) else 1.0)
	_accel = lerpf(_accel, a, minf(dt * 10.0, 1.0))
	var nvl := vl + a * dt
	if vl != 0.0 and signf(nvl) != signf(vl):
		nvl = 0.0
	if absf(nvl) < 0.15 and thr == 0.0 and brk == 0.0:
		nvl = 0.0
	vl = nvl
	vel = f * vl + r * vt

	# Steering: the yaw rate target falls off with speed.
	var sp := absf(vl)
	var lim := float(stats["steer"]) * 2.7 / (1.0 + sp / 30.0)
	var target_w := -steer * lim * clampf(sp / 4.0, 0.0, 1.0) * (1.0 if vl >= 0.0 else -1.0)
	if hb > 0.0 and not frozen:
		target_w *= 1.0 + 0.7 * hb * smoothstep(2.0, 9.0, sp)
	yaw_rate = lerpf(yaw_rate, target_w, clampf(dt * 9.0, 0.0, 1.0) * (1.0 if grounded > 0.0 else 0.15))
	h += yaw_rate * dt

	# Sideways grip, limited, so the car slides when it asks for more than the tyres have.
	f = fwd()
	r = right_axis()
	vl = vel.dot(f)
	vt = vel.dot(r)
	var wish := vt / dt
	var front := clampf(wish * front_w, -lat_cap.x, lat_cap.x)
	var rear := clampf(wish - front, -lat_cap.y, lat_cap.y)
	var removed := (front + rear) * dt
	vt -= removed
	vt *= 1.0 - clampf(dt * lerpf(0.6, 0.30, hb), 0.0, 1.0) * grounded
	slip = clampf(absf(vt) / maxf(absf(vl), 4.0), 0.0, 1.0)
	vl *= 1.0 - slip * 0.35 * dt
	vl += absf(removed) * 0.12 * signf(vl)
	vel = f * vl + r * vt
	v_long = vl
	pos += vel * dt
	_walls()


func _walls() -> void:
	var hit := track.project(pos, ti)
	var i: int = hit[0]
	var off: float = hit[2]
	var limit: float = Track.WIDTH * 0.5 + track.extra[0 if off >= 0.0 else 1][i] - half_wid - 0.15
	if absf(off) <= limit or track.in_gap(float(hit[1])):
		return
	var side := signf(off)
	var n := track.nrm[i]
	pos -= n * (off - side * limit)
	var into := vel.dot(n) * side
	if into > 0.0:
		vel -= n * side * into * 1.25
		vel *= 1.0 - clampf(into * 0.012, 0.0, 0.3)
		# Turn the nose toward the wall's direction so the car runs along it instead of sticking.
		var along := track.tang[i] * (1.0 if fwd().dot(track.tang[i]) >= 0.0 else -1.0)
		h += wrapf(atan2(along.x, along.y) - h, -PI, PI) * clampf(into * 0.04, 0.0, 0.5)
		if into > 2.0:
			scraped.emit(into)


func sync_visual(delta: float) -> void:
	position = Vector3(pos.x, y + 0.05, pos.y)
	var want_pitch := 0.0
	if airborne:
		want_pitch = clampf(-vy * 0.03, -0.25, 0.25)
	elif not track.in_gap(s + 1.5):
		want_pitch = -atan((track.height(s + 1.5) - track.height(s - 1.5)) / 3.0) * signf(fwd().dot(track.tang[ti]))
	_pitch = lerpf(_pitch, want_pitch, clampf(delta * 8.0, 0.0, 1.0))
	rotation = Vector3(_pitch, h, 0.0)
	_roll = lerpf(_roll, clampf(yaw_rate * v_long * 0.0025, -0.07, 0.07), clampf(delta * 8.0, 0.0, 1.0))
	if _body:
		_body.rotation.z = _roll
	_spin += v_long * PACE * delta / _wheel_r
	for k in _wheels.size():
		var w: Node3D = _wheels[k]
		w.rotation.y = -steer * 0.45 if k < 2 else 0.0
		(w.get_child(0) as Node3D).rotation.x = _spin
