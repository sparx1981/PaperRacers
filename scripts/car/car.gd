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
var damage: CarDamage
var struck_by: Car           # whom it is touching while `struck` is sent out, or null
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
	_body.add_child(CarModel.exterior_cabin(String(stats["style"]), m["head"], mat))      # somebody at the wheel
	half_len = float(m["length"]) * 0.5
	half_wid = float(m["width"]) * 0.5
	var form := CarModel.shape(String(stats["style"]))      # the lamps sit about two thirds up the nose and the tail
	head_lamp = Vector3(half_wid * 0.6, form.ride + form.nose * 0.63 + (0.28 if form.lamps == "popup" else 0.0), half_len + 0.04)
	tail_lamp = Vector3(half_wid * 0.63, form.ride + form.tail * 0.73, -half_len - 0.04)
	pipe = Vector3(-half_wid * 0.55, 0.36, -half_len - 0.35)
	damage = CarDamage.new(self, m, finish)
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
	if damage:
		damage.tick(delta)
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
	if damage:
		parts.append_array(damage.skins())
	return parts.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p is MeshInstance3D)


## Looks only: see car_damage.gd. `other` is the car it was, if it was one.
func add_damage(at: Vector2, strength: float, other: Car = null, when := -1.0) -> void:
	if damage and strength > 2.0:
		damage.hit(at, strength, other, when)


## Real lenses over the lamps and reflections in the windows, for photo mode; and away with them again.
func show_glass(lit: float) -> MeshInstance3D:
	return Showcase.dress(_model, String(stats.id), lit, damage.pushed_in)


func hide_glass(glass: MeshInstance3D) -> void:
	Showcase.undress(_model, glass)


## Height of the road's surface, or of the air at the car's own height, beside or under it: banked roads slope.
func level_at(p: Vector2) -> float:
	return y + track.lean(ti, lat + (p - pos).dot(track.nrm[ti]))


func damage_count() -> int:
	return damage.count if damage else 0


func body() -> Node3D:
	return _body
