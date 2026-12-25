class_name Car
extends Node3D
## Arcade circuit car. The tyre model (drive split, per-axle grip circle, handbrake rear lock) is
## Paper Rally's, reduced to two axles. Car forward is +Z; heading h rotates +Z toward +X.

signal landed(strength: float)
signal struck(at: Vector2, strength: float)
signal scraped(strength: float)
signal fell

## Paper Rally's ratios between cars, scaled so the Comet is exactly as quick as it was in earlier builds.
const TOP := 30.0 * 0.95 / 0.88
const RALLY_SCALE := TOP / 33.0            # our metres a second for each of Paper Rally's gear speeds
const ACC := 14.5 * 1.1 * TOP / (33.0 * 1.1)
const GEAR_TORQUE := [1.0, 1.0, 0.88, 0.77, 0.69, 0.62]
const GEARS := [0.0, 8.0, 14.0, 20.0, 26.0, 31.0]

const CREST_LOOK := 0.12  # seconds ahead a car looks to see whether it is leaving the ground
const ICE := 0.2         # share of the tyres' grip left on an ice patch
const MU := 17.0
const BRAKE := 28.0
const HANDBRAKE_DRAG := 3.6
const GRAVITY := 19.0
## Ramps help slow cars over, but not slow driving. A car that comes up the ramp at a fair share of its own top
## speed is brought up to just enough for the gap; one that braked, slid or was knocked on the run-up drops in.
const RAMP_SHARE := 0.72          # of the car's top speed, for the player
const RAMP_SHARE_RIVAL := 0.55    # rivals get more leeway, so that a bump does not end every fight in the water
## Closing speed, in metres a second, from which a hit breaks things rather than denting them.
const BIG_HIT := 9.0
const DISPLAY_KPH := 4.6
## How fast the car's physics runs against the clock. Raising it makes the car quicker everywhere while
## it keeps the same lines, drift and jump distance.
const PACE := 1.3

var stats: Dictionary
var era: Dictionary
var gear := 1
var rpm := 900.0
var _ratio := 1.0
var ramp_share := RAMP_SHARE
var helped := true
var boost := 1.0         # a rival's catch-up: a little more power and speed
var surface_grip := 1.0  # less than 1 on a wet or snowy road
var tilt := 0.0          # nose-down angle while falling, sinking or hanging
var roll := 0.0          # and sideways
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
var over_edge := false   # gone over an open drop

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
# Where it glows, on the car's left: the headlamps, the tail lamps and the end of the exhaust.
var head_lamp := Vector3.ZERO
var tail_lamp := Vector3.ZERO
var pipe := Vector3.ZERO
var kerb := 0.0         # how far up on a rumble strip its outer wheels are, 0 to 1
var progress := 0.0     # metres driven forward round the lap since the last line crossing
var _was: Array = []     # [pos, y, h, s, lat] one step ago, and while a picture is drawn, what they really are
var _real: Array = []

var _accel := 0.0
var _reverse_hold := 0.0
var _prev_gh := 0.0
var _body: Node3D
var _model: Dictionary
var _shell_arrays: Array = []     # the bodywork as it now is. Kept here, because fetching it back from the graphics
var _glass_arrays: Array = []     # chip in the middle of a race stalls phones and some of their drivers fall over
var _pristine_shell := PackedVector3Array()
var _pristine_glass := PackedVector3Array()
var _pristine_fittings := PackedVector3Array()
var _fitting_arrays: Array = []
var _crack := 0.0
var _lit := PackedInt32Array()      # which corners of the bodywork are lamp glass
var _damage_count := 0
var _wounds := 0.0       # every hard knock added up
var lost := {}           # lamps that no longer work: "head1", "head-1", "tail1", "tail-1" (the number is the side)
var smoking := 0.0       # 0 to 1: how badly the engine smokes
var _parts: Array = []
var _wheels: Array = []
var _wheel_r := 0.4
var _spin := 0.0
var _fan := 0.0
var _fans: Array[Node3D] = []
var _pitch := 0.0
var _roll := 0.0


## With a `finish` it is the detailed car.
func setup(car_stats: Dictionary, trk: Track, mat: Material, finish: CarFinish = null) -> void:
	stats = car_stats
	era = CarEraProfile.for_stats(stats)
	track = trk
	var m := CarModel.build(stats, PaintJob.number(stats), mat, finish != null)
	if finish:
		finish.dress(m, stats, mat)
	add_child(m["root"])
	_body = m["body"]
	_model = m
	_fans.assign(m["fans"].map(func(f: Node3D) -> Node: return f.get_child(0)))
	_wheels = m["wheels"]
	_wheel_r = m["wheel_r"]
	_shell_arrays = (_model.get("seen", _body.get_child(0)) as MeshInstance3D).mesh.surface_get_arrays(0)
	if _model.glazing:
		_glass_arrays = (_model.glazing as MeshInstance3D).mesh.surface_get_arrays(0)
	if _model.has("fittings"):
		_fitting_arrays = (_model.fittings as MeshInstance3D).mesh.surface_get_arrays(0)
		_pristine_fittings = (_fitting_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	half_len = float(m["length"]) * 0.5
	half_wid = float(m["width"]) * 0.5
	head_lamp = Vector3(half_wid * 0.62, 0.62, half_len + 0.04)
	tail_lamp = Vector3(half_wid * 0.62, 0.62, -half_len - 0.04)
	pipe = Vector3(-half_wid * 0.55, 0.36, -half_len - 0.35)
	var own: Dictionary = CarModel.Concepts.Bodies.LAYOUT.get(String(stats["style"]), {})
	if not own.is_empty():      # no two concept cars carry them in the same place
		head_lamp = own.beam
		tail_lamp = Vector3((own.brake as Rect2).position.x, (own.brake as Rect2).position.y, own.brake_z)
		pipe = own.exhaust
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
	over_edge = false
	slip = 0.0
	tilt = 0.0
	roll = 0.0
	_was = []
	_real = []
	sync_visual(0.0)


## The race moves in even steps, pictures come when they come. Between `lend` and `take_back` the car is where it would be at the
## moment of the picture: `f` of the way from the last step but one to the last. Without it cars twitch in the close views.
func remember() -> void:
	_was = [pos, y, h, s, lat]


func lend(f: float) -> void:
	if _was.is_empty() or pos.distance_squared_to(_was[0]) > 9.0:      # set down somewhere else
		return
	_real = [pos, y, h, s, lat]
	pos = (_was[0] as Vector2).lerp(pos, f)
	y = lerpf(_was[1], y, f)
	h = lerp_angle(_was[2], h, f)
	s = fposmod(_was[3] + wrapf(s - _was[3], -track.length * 0.5, track.length * 0.5) * f, track.length)
	lat = lerpf(_was[4], lat, f)


func take_back() -> void:
	if not _real.is_empty():
		pos = _real[0]
		y = _real[1]
		h = _real[2]
		s = _real[3]
		lat = _real[4]
		_real = []


func fwd() -> Vector2:
	return Vector2(sin(h), cos(h))


func right_axis() -> Vector2:
	return Vector2(-cos(h), sin(h))


func speed() -> float:
	return vel.length()


func _ramp_help(dt: float) -> void:
	if airborne or frozen or throttle < 0.5 or not helped:
		return
	var going := vel.dot(fwd())
	for jump: Dictionary in track.jumps:
		var to_lip: float = -track.past_lip(s, jump)
		if to_lip <= 0.0 or to_lip > float(jump.ramp_len):
			continue
		var across: Vector2 = track.nrm[ti]
		vel -= across * vel.dot(across) * minf(2.2 * dt, 1.0)      # a car that slides up the ramp leaves it straighter
		var enough: float = jump.need + 1.4
		if going >= enough or going < TOP * float(stats["top"]) * ramp_share * float(jump.get("ease", 1.0)):
			return
		if fwd().dot(track.tang[ti]) > 0.7:
			vel += fwd() * minf((enough * enough - going * going) / (2.0 * maxf(to_lip, 1.5)), 40.0) * dt
		return


## Does the road fall away over a brow faster than the car would drop? Ramps have their own lip to leave from.
func _crests() -> bool:
	if vy < -3.0 or vel.length_squared() < 100.0:
		return false
	var ahead := vel.dot(track.tang[ti]) * CREST_LOOK
	if ahead < 0.0 or absf(lat) > Track.WIDTH * 0.5 + 0.4:
		return false
	for jump: Dictionary in track.jumps:
		var d := track.past_lip(s, jump)
		if d > -float(jump.ramp_len) - ahead and d < float(jump.gap):
			return false
	return y + vy * CREST_LOOK - 0.5 * GRAVITY * CREST_LOOK * CREST_LOOK > track.deck(s + ahead) + 0.07


func _slope() -> float:
	return track.deck(s + 0.5) - track.deck(s - 0.5) if not track.in_gap(s) else 0.0


func top_speed() -> float:
	return TOP * float(stats["top"]) * boost


func step(dt: float) -> void:
	dt *= PACE
	var old_s := s
	var hit := track.project(pos, ti)
	ti = hit[0]
	s = hit[1]
	lat = hit[2]
	progress += wrapf(s - old_s, -track.length * 0.5, track.length * 0.5)
	if over_edge:
		fell.emit()
		return
	_ramp_help(dt)

	# Vertical: follow the road, and leave it when it falls away faster than gravity.
	var gh := track.height(s)
	var ground_vy := (gh - _prev_gh) / dt
	_prev_gh = gh
	if airborne:
		vel *= 1.0 - 0.12 * dt
		vy -= GRAVITY * dt
		y += vy * dt
		if track.misses(s, y):   # short of the far side
			fell.emit()
			return
		if y <= gh:
			landed.emit(absf(vy - _slope() * vel.dot(track.tang[ti])))     # coming down along a slope is a soft landing
			y = gh
			vy = 0.0
			airborne = false
	else:
		var predicted := y + vy * dt - 0.5 * GRAVITY * dt * dt
		if gh < predicted - 0.03 and vy > 0.5:
			airborne = true
			vy = minf(vy, 11.0) - GRAVITY * dt
			y += vy * dt
		elif _crests():
			airborne = true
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
	# Tyres by era, as in Paper Rally: later cars grip harder and gain downforce with speed.
	var tyres := float(era.grip_peak) / float(CarEraProfile.CLASSIC.grip_peak) * (1.0 + float(era.aero) * clampf(pow(absf(vl) / top_speed(), 2.0), 0.0, 1.2))
	var cap := Vector2(front_w, 1.0 - front_w) * MU * float(stats["grip"]) * tyres * grounded * surface_grip * (1.0 - 0.35 * off_road * (1.0 - 0.7 * float(stats["offroad"])))
	var iced := grounded > 0.0 and not track.ice.is_empty() and track.on_ice(s, lat)
	if grounded > 0.0 and track.on_mud(s):
		cap *= track.mud_grip()
	if grounded > 0.0:
		cap *= track.slick(s) * (1.0 + absf(track.tilt[ti]) * Track.LEAN_GRIP)
	if iced:   # next to nothing to steer, brake or pull away with: the car goes where it was already going
		cap *= lerpf(0.6, ICE, smoothstep(2.0, 9.0, vel.length()))    # a stopped car can still crawl off it
	var split: float = {"fwd": 1.0, "rwd": 0.0, "awd": float(stats["front_split"])}[stats["drive"]]
	_update_gear(vl, thr)
	_ratio = move_toward(_ratio, float(GEAR_TORQUE[gear]), dt * 2.0)
	var torque := 0.87 + 0.21 * sin(PI * clampf((rpm - 900.0) / 6300.0, 0.0, 1.0))
	var drive := ACC * float(stats["accel"]) * boost * _ratio * torque * thr * clampf(1.0 - pow(maxf(vl, 0.0) / top_speed(), 2.0), 0.0, 1.0)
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
	var a := long_f - (vl * 0.045 + signf(vl) * 0.5) * grounded - off_road * (1.0 - 0.7 * float(stats["offroad"])) * clampf(vl * 0.28, -7.0, 7.0)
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
	vt *= 1.0 - clampf(dt * lerpf(0.6, 0.30, hb), 0.0, 1.0) * grounded * (0.2 if iced else 1.0)
	slip = clampf(absf(vt) / maxf(absf(vl), 4.0), 0.0, 1.0)
	vl *= 1.0 - slip * 0.35 * dt
	vl += absf(removed) * 0.12 * signf(vl)
	vel = f * vl + r * vt
	v_long = vl
	pos += vel * dt
	_walls()


func _update_gear(vl: float, thr: float) -> void:
	var v := absf(vl)
	var scale := RALLY_SCALE * float(stats["top"])
	var g := 1
	for i in range(1, GEARS.size()):
		if v >= GEARS[i] * scale * (0.90 if gear > i else 1.0):
			g = i + 1
	gear = clampi(g, 1, 5)
	var lo: float = GEARS[gear - 1] * scale
	var hi: float = (GEARS[gear] if gear < GEARS.size() else GEARS[-1] + 6.0) * scale
	var target := 900.0 + thr * 5500.0 if frozen else 1100.0 + clampf((v - lo) / maxf(hi - lo, 1.0), 0.0, 1.0) * 5800.0
	rpm = lerpf(rpm, target, 0.2)


func _walls() -> void:
	var hit := track.project(pos, ti)
	var i: int = hit[0]
	var off: float = hit[2]
	var k := 0 if off >= 0.0 else 1
	var limit: float = Track.WIDTH * 0.5 + track.extra[k][i] + track.soft[k][i] - half_wid - 0.15
	if absf(off) <= limit or track.in_gap(float(hit[1])):
		return
	if track.kind[k][i] == Track.DROP:   # nothing to hit: over it goes once its middle is past the edge
		over_edge = over_edge or (absf(off) > limit + half_wid + 0.2 and not airborne)
		return
	var side := signf(off)
	var n := track.nrm[i]
	pos -= n * (off - side * limit)
	var into := vel.dot(n) * side
	if into > 0.0 and track.soft[k][i] > 0.5:      # through the bales or the fence and into the rough: it holds the car, but there is nothing to hit
		vel -= n * side * into
		vel *= 1.0 - clampf(into * 0.006, 0.0, 0.12)
		var onward := track.tang[i] * (1.0 if fwd().dot(track.tang[i]) >= 0.0 else -1.0) - n * side * 0.12
		h += wrapf(atan2(onward.x, onward.y) - h, -PI, PI) * clampf(into * 0.06, 0.0, 0.5)
		return
	if into > 0.0:
		vel -= n * side * into * 1.25
		vel *= 1.0 - clampf(into * 0.012, 0.0, 0.3)
		# Turn the nose toward the wall's direction so the car runs along it instead of sticking.
		var along := track.tang[i] * (1.0 if fwd().dot(track.tang[i]) >= 0.0 else -1.0)
		h += wrapf(atan2(along.x, along.y) - h, -PI, PI) * clampf(into * 0.04, 0.0, 0.5)
		if into > 2.0:
			scraped.emit(into)
			struck.emit(pos + n * side * half_wid, into)


func sync_visual(delta: float) -> void:
	_update_parts(delta)
	position = Vector3(pos.x, y + 0.05 + track.lean(ti, lat), pos.y)
	var want_pitch := 0.0
	if airborne:
		want_pitch = clampf(-vy * 0.03, -0.25, 0.25)
	elif not track.in_gap(s + 1.5):
		want_pitch = -atan((track.height(s + 1.5) - track.height(s - 1.5)) / 3.0) * signf(fwd().dot(track.tang[ti]))
	_pitch = lerpf(_pitch, want_pitch, clampf(delta * 8.0, 0.0, 1.0))
	if not airborne and not track.paving.is_empty() and absf(v_long) > 4.0:   # it jiggles over cobbles and boards
		var under := track.paving_at(s)
		if under == "cobbles":
			position.y += 0.035 * sin(s * 5.1) * sin(s * 2.3 + lat)
			_pitch += 0.006 * sin(s * 4.3)
		elif under == "boards":
			position.y += 0.02 * sin(s * 3.1)
	var side := fwd().dot(track.tang[ti]) * atan(track.tilt[ti])     # leaning with a banked road
	# The outer wheels ride up on a rumble strip and rattle over its teeth.
	var want := 0.0
	if not airborne and track.kerbed[0 if lat >= 0.0 else 1][ti] == 1:
		want = smoothstep(Track.WIDTH * 0.5 - 0.95, Track.WIDTH * 0.5 - 0.35, absf(lat) + half_wid - 0.15) * (1.0 - smoothstep(Track.WIDTH * 0.5 + 0.1, Track.WIDTH * 0.5 + 0.7, absf(lat) - half_wid))
	kerb = lerpf(kerb, want, clampf(delta * 14.0, 0.0, 1.0))
	if kerb > 0.02:
		var teeth := sin(s * TAU / 0.5 * 0.31) * clampf(absf(v_long) * 0.08, 0.0, 1.0)      # not their true number, which would only blur
		position.y += kerb * (0.045 + 0.018 * teeth)
		side += kerb * (0.030 + 0.012 * teeth) * signf(lat) * -signf(fwd().dot(track.tang[ti]))
	rotation = Vector3(_pitch + tilt, h, roll + side)
	_roll = lerpf(_roll, clampf(yaw_rate * v_long * 0.0025, -0.07, 0.07), clampf(delta * 8.0, 0.0, 1.0))
	if _body:
		_body.rotation.z = _roll
	_spin += v_long * PACE * delta / _wheel_r
	for k in _wheels.size():
		var w: Node3D = _wheels[k]
		w.rotation.y = -steer * 0.45 if k < 2 else 0.0
		(w.get_child(0) as Node3D).rotation.x = _spin
	# The cooling fans of a buggy: never quite still, and slow enough for the eye to follow the blades.
	_fan = fmod(_fan + (7.0 + 9.0 * throttle + minf(absf(v_long) * 0.18, 5.0)) * delta, TAU)
	for k in _fans.size():
		_fans[k].rotation.z = _fan if k % 2 else -_fan


## The bodywork, for a second coat: the shell drawn at racing distance first, then the full one. Bumpers and mirrors go without,
## as each would be one more thing to draw for a coat nobody could see.
func painted() -> Array:
	if _model.is_empty():
		return []
	var parts: Array = [_model["seen"]]
	if _body.get_child(0) != parts[0]:
		parts.append(_body.get_child(0))
	return parts.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p is MeshInstance3D)


## Looks only: the bodywork folds in where it was struck, and a really hard hit breaks things. Nothing
## about the handling changes.
func add_damage(at: Vector2, strength: float) -> void:
	if _body == null or strength <= 4.0:
		return
	# The full mesh is only drawn closer than the race camera ever comes, so the far one takes the dents.
	var shell: MeshInstance3D = _model.get("seen", _body.get_child(0))
	var local := at - pos
	var x := clampf(-local.dot(right_axis()), -half_wid, half_wid)   # the model's +x is the car's left
	var z := clampf(local.dot(fwd()), -half_len, half_len)
	var side_hit := absf(x) / half_wid > absf(z) / half_len
	_break(side_hit, x, z, strength)
	if _damage_count >= 24:
		return
	var arrays := _shell_arrays
	var before: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vertices := before.duplicate()
	if _pristine_shell.is_empty():
		_pristine_shell = vertices.duplicate()
		var inks: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in inks.size():
			if inks[i].a < 0.01:
				_lit.append(i)
	var outward := Vector3(signf(x), 0, 0) if side_hit else Vector3(0, 0, signf(z))
	var center := Vector3(x, _model["lamp"].y, z)
	if side_hit:
		center.x = outward.x * half_wid
	else:
		center.z = outward.z * half_len
	var crush := clampf(strength * 0.02, 0.09, 0.36)
	var radius := 0.7 + crush * 2.0
	var bent := {}      # the triangles that move
	var near := radius * radius
	for i in vertices.size():
		var off := _pristine_shell[i] - center
		off.y *= 1.55
		if off.length_squared() < near:
			vertices[i] = _crush_point(_pristine_shell[i], vertices[i], center, outward, radius, crush)
			bent[i - i % 3] = true
	if strength > 7.0:
		_torn_edges(center - outward * crush * 0.5, outward, crush)
	# Keep the thin panes seated in the folded window seals after a side impact.
	var panes := _model.glazing as MeshInstance3D
	if panes:
		var glass_arrays := _glass_arrays
		var points: PackedVector3Array = glass_arrays[Mesh.ARRAY_VERTEX]
		if _pristine_glass.is_empty():
			_pristine_glass = points.duplicate()
		for i in points.size():
			points[i] = _crush_point(_pristine_glass[i],points[i],center,outward,radius,crush)
		glass_arrays[Mesh.ARRAY_VERTEX] = points
		var glass_normals: PackedVector3Array = glass_arrays[Mesh.ARRAY_NORMAL]
		for i in range(0,points.size(),3):
			var normal := (points[i+2]-points[i]).cross(points[i+1]-points[i]).normalized()
			if normal.length_squared()>.5:
				glass_normals[i]=normal
				glass_normals[i+1]=normal
				glass_normals[i+2]=normal
		glass_arrays[Mesh.ARRAY_NORMAL] = glass_normals
		var glass_mesh := ArrayMesh.new()
		glass_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,glass_arrays)
		panes.mesh = glass_mesh
	if not _fitting_arrays.is_empty():
		_bend_fittings(center, outward, radius, crush)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i: int in bent:
		if vertices[i] == before[i] and vertices[i + 1] == before[i + 1] and vertices[i + 2] == before[i + 2]:
			continue
		var normal := (vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i]).normalized()
		if normal.length_squared() > 0.5:
			if normal.dot(normals[i]) < 0.0:
				normal = -normal
			normals[i] = normal
			normals[i + 1] = normal
			normals[i + 2] = normal
			for v in range(i,i+3):
				var shift := before[v].distance_to(vertices[v])
				if shift > 0.035 and normals[v].dot(outward)>0.35:
					var value := colors[v]
					var wear := smoothstep(0.035,0.18,shift)*0.30
					colors[v] = value.lerp(Color(0.28,0.24,0.20,value.a),wear)
	for v in _lit:
		if colors[v].a < 0.01:
			var lo: Vector3 = _pristine_shell[v] - center
			lo.y *= 1.55
			if lo.length() < radius * 0.62:
				colors[v] = Color(0.16, 0.14, 0.13, 1.0)
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_NORMAL] = normals
	var dented := ArrayMesh.new()
	dented.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shell.mesh = dented
	var full := _body.get_child(0) as MeshInstance3D
	if full != shell:                      # from now on the dented one is drawn close by as well (the glass hangs on the full one)
		full.layers = 0
		full.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.visibility_range_begin = 0.0
	_damage_count += 1


## What a big hit breaks: a lamp, then a bumper, mirror or spoiler, then the glass, and at worst the engine.
func _break(side_hit: bool, x: float, z: float, strength: float) -> void:
	_wounds += strength
	if strength > 6.5 and not side_hit and absf(x) > half_wid * 0.2:
		lost["%s%d" % ["head" if z > 0.0 else "tail", int(signf(x))]] = true
	if strength > BIG_HIT:
		_tear_off(side_hit, x, z)
		_crack_glass(Vector3(x, 1.0, z))
	if strength > 14.0 or (strength > BIG_HIT and _wounds > 45.0):
		smoking = minf(smoking + 0.5, 1.0)


## What is bolted on to the detailed car goes in with the bodywork it sits on.
func _bend_fittings(center: Vector3, outward: Vector3, radius: float, crush: float) -> void:
	var points: PackedVector3Array = _fitting_arrays[Mesh.ARRAY_VERTEX]
	var near := radius * radius
	for i in points.size():
		var off := _pristine_fittings[i] - center
		off.y *= 1.55
		if off.length_squared() < near:
			points[i] = _crush_point(_pristine_fittings[i], points[i], center, outward, radius, crush)
	_refit(points)


## And what was on a bumper goes with it.
func _lose_fittings(part: AABB) -> void:
	if _fitting_arrays.is_empty():
		return
	var points: PackedVector3Array = _fitting_arrays[Mesh.ARRAY_VERTEX]
	for one: Array in _model.fitted:
		if part.has_point(one[2]):
			for i in range(one[0], one[1]):
				points[i] = one[2]
				_pristine_fittings[i] = Vector3.ONE * 99.0      # out of reach of the next dent
	_refit(points)


func _refit(points: PackedVector3Array) -> void:
	_fitting_arrays[Mesh.ARRAY_VERTEX] = points
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _fitting_arrays)
	(_model.fittings as MeshInstance3D).mesh = m


## White cracks spread over the glass nearest the blow, and over all of it after a second one.
func _crack_glass(from: Vector3) -> void:
	var panes := _model.glazing as MeshInstance3D
	if panes == null or not panes.material_override is ShaderMaterial:
		return
	var first := _crack == 0.0
	_crack = 0.75 if first else 1.7
	if first:
		panes.material_override = panes.material_override.duplicate()   # every car shares one glass until then
		var points: PackedVector3Array = _glass_arrays[Mesh.ARRAY_VERTEX]
		var near := Vector3.INF
		for p in points:
			if p.distance_squared_to(from) < near.distance_squared_to(from):
				near = p
		var sum := Vector3.ZERO
		var n := 0
		for p in points:
			if p.distance_to(near) < 0.8:
				sum += p
				n += 1
		panes.material_override.set_shader_parameter("crack_at", near.lerp(sum / n, 0.7))
	panes.material_override.set_shader_parameter("crack", _crack)


## Ragged flaps of card standing up round the dent, showing the pale core.
func _torn_edges(center: Vector3, outward: Vector3, crush: float) -> void:
	var b := PaperKit.Builder.new(_damage_count + 5)
	var along := outward.cross(Vector3.UP)
	for k in 7:
		var a := TAU * (k + randf() * 0.6) / 7.0
		var out := along * cos(a) + Vector3.UP * sin(a) * 0.6
		var base := center + out * (0.22 + crush * 0.9)
		var half := out.cross(outward).normalized() * randf_range(0.05, 0.10)
		var tip := base + (out * 0.6 + outward * 0.8 + Vector3.UP * 0.25) * randf_range(0.14, 0.30)
		var n := (outward + Vector3.UP * 0.6 - out * 0.4).normalized()
		b.quad(base - half, base + half, tip, tip, n, PaperKit.lin(PaperKit.CREAM))
		b.quad(base - half, base + half, tip, tip, -n, PaperKit.lin(PaperKit.KRAFT))
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = (_model["seen"] as MeshInstance3D).material_override
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(m)


func _crush_point(original: Vector3, current: Vector3, center: Vector3, outward: Vector3, radius: float, crush: float) -> Vector3:
	var offset := original - center
	offset.y *= 1.55
	if offset.length_squared() >= radius * radius:
		return current
	var falloff := 1.0 - smoothstep(0.0, radius, offset.length())
	var displacement := current - original + (-outward + Vector3.UP * 0.20) * crush * falloff
	return original + displacement.limit_length(0.46)


func _tear_off(side_hit: bool, x: float, z: float) -> void:
	var det: Dictionary = _model.get("detach", {})
	var mirror := "mr" if x > 0.0 else "ml"
	var order: Array = [mirror, "sp"] if side_hit else (["bf", "ml", "mr"] if z > 0.0 else ["sp", "br"])
	for key: String in order:
		if det.has(key) and (det[key] as MeshInstance3D).visible:
			_throw_part(det[key], side_hit, signf(x) if side_hit else signf(z))
			if key in ["bf", "br"]:
				_lose_fittings((det[key] as MeshInstance3D).mesh.get_aabb().grow(0.16))
			return


## The part itself flies off, tumbles, and stays where it comes to rest until the race is over.
func _throw_part(part: MeshInstance3D, side_hit: bool, way: float) -> void:
	var box := part.mesh.get_aabb()
	var middle := box.get_center()
	var piece := Node3D.new()
	piece.top_level = true
	add_child(piece)
	piece.global_transform = part.global_transform * Transform3D(Basis(), middle)
	var shape := part.duplicate() as MeshInstance3D     # with the wing's flaps, if it is the wing
	shape.position = -middle
	piece.add_child(shape)
	part.visible = false
	var out := Vector3(cos(h), 0, -sin(h)) * way if side_hit else Vector3(sin(h), 0, cos(h)) * way
	_parts.append({"node": piece, "ti": ti, "thick": box.size.y * 0.5,
		"vel": out * 2.5 + Vector3(randf_range(-2, 2), randf_range(5.0, 7.5), randf_range(-2, 2)) + Vector3(vel.x, 0, vel.y) * 0.55,
		"turn": Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9))})


## Height of the road's surface, or of the air at the car's own height, beside or under it: banked roads slope.
func level_at(p: Vector2) -> float:
	return y + track.lean(ti, lat + (p - pos).dot(track.nrm[ti]))


func _update_parts(delta: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var pt: Dictionary = _parts[i]
		var n: Node3D = pt.node
		var v: Vector3 = pt.vel
		v.y -= 22.0 * delta
		n.global_position += v * delta
		var turn: Vector3 = pt.turn
		n.global_basis = Basis.from_euler(turn * delta) * n.global_basis
		var at := n.global_position
		var hit := track.project(Vector2(at.x, at.z), pt.ti)
		pt.ti = hit[0]
		var side := 0 if hit[2] >= 0.0 else 1
		var on_deck: bool = absf(hit[2]) < Track.WIDTH * 0.5 + track.extra[side][hit[0]] + 0.45
		var under := (track.height(hit[1]) + track.lean(hit[0], hit[2]) if on_deck else track.ground(Vector2(at.x, at.z)) - 0.08) + 0.05 + float(pt.thick)
		if track.in_gap(hit[1]) and on_deck:
			under = track.ground(Vector2(at.x, at.z)) if track.terrain else -4.0   # down the gap
		if at.y < under and v.y < 0.0:
			n.global_position.y = under
			pt.turn = turn * 0.5
			v = Vector3(v.x * 0.55, -v.y * 0.32, v.z * 0.55)
			if v.y < 1.0:            # at rest, lying flat
				n.global_basis = Basis(Vector3.UP, n.global_rotation.y)
				_parts.remove_at(i)
				continue
		pt.vel = v
		if at.y < -3.0 and not track.terrain:
			n.queue_free()
			_parts.remove_at(i)


func damage_count() -> int:
	return _damage_count
