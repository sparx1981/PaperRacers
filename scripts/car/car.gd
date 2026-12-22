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
const MU := 17.0
const BRAKE := 28.0
const HANDBRAKE_DRAG := 3.6
const GRAVITY := 19.0
## Ramps help slow cars over: with the throttle held, a car is brought up to RAMP_SPEED by the lip. One
## crawling slower than RAMP_MIN (after a crash on the run-up) still drops in.
const RAMP_SPEED := 26.0
const RAMP_MIN := 9.0
const DISPLAY_KPH := 4.6
## How fast the car's physics runs against the clock. Raising it makes the car quicker everywhere while
## it keeps the same lines, drift and jump distance.
const PACE := 1.3

var stats: Dictionary
var era: Dictionary
var gear := 1
var rpm := 900.0
var _ratio := 1.0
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
var _model: Dictionary
var _pristine_shell := PackedVector3Array()
var _pristine_glass := PackedVector3Array()
var _damage_count := 0
var _parts: Array = []
var _wheels: Array = []
var _wheel_r := 0.4
var _spin := 0.0
var _pitch := 0.0
var _roll := 0.0


func setup(car_stats: Dictionary, trk: Track, mat: Material) -> void:
	stats = car_stats
	era = CarEraProfile.for_stats(stats)
	track = trk
	var m := CarModel.build(stats, hash(stats.id) % 90 + 1, mat)
	add_child(m["root"])
	_body = m["body"]
	_model = m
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
	tilt = 0.0
	roll = 0.0
	sync_visual(0.0)


func fwd() -> Vector2:
	return Vector2(sin(h), cos(h))


func right_axis() -> Vector2:
	return Vector2(-cos(h), sin(h))


func speed() -> float:
	return vel.length()


func _ramp_help(dt: float) -> void:
	if airborne or frozen or throttle < 0.5:
		return
	var going := vel.dot(fwd())
	if going < RAMP_MIN or going >= RAMP_SPEED:
		return
	for jump: Dictionary in track.jumps:
		var to_lip: float = -track.past_lip(s, jump)
		var along := (track.pts[(ti + 1) % track.pts.size()] - track.pts[ti]).normalized()
		if to_lip > 0.0 and to_lip < float(jump.ramp_len) + 8.0 and fwd().dot(along) > 0.7:
			var need := (RAMP_SPEED * RAMP_SPEED - going * going) / (2.0 * maxf(to_lip, 1.5))
			vel += fwd() * minf(need, 40.0) * dt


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
	_ramp_help(dt)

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
	# Tyres by era, as in Paper Rally: later cars grip harder and gain downforce with speed.
	var tyres := float(era.grip_peak) / float(CarEraProfile.CLASSIC.grip_peak) * (1.0 + float(era.aero) * clampf(pow(absf(vl) / top_speed(), 2.0), 0.0, 1.2))
	var cap := Vector2(front_w, 1.0 - front_w) * MU * float(stats["grip"]) * tyres * grounded * surface_grip * (1.0 - 0.35 * off_road * (1.0 - 0.7 * float(stats["offroad"])))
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
	vt *= 1.0 - clampf(dt * lerpf(0.6, 0.30, hb), 0.0, 1.0) * grounded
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
			struck.emit(pos + n * side * half_wid, into)


func sync_visual(delta: float) -> void:
	_update_parts(delta)
	position = Vector3(pos.x, y + 0.05, pos.y)
	var want_pitch := 0.0
	if airborne:
		want_pitch = clampf(-vy * 0.03, -0.25, 0.25)
	elif not track.in_gap(s + 1.5):
		want_pitch = -atan((track.height(s + 1.5) - track.height(s - 1.5)) / 3.0) * signf(fwd().dot(track.tang[ti]))
	_pitch = lerpf(_pitch, want_pitch, clampf(delta * 8.0, 0.0, 1.0))
	rotation = Vector3(_pitch + tilt, h, roll)
	_roll = lerpf(_roll, clampf(yaw_rate * v_long * 0.0025, -0.07, 0.07), clampf(delta * 8.0, 0.0, 1.0))
	if _body:
		_body.rotation.z = _roll
	_spin += v_long * PACE * delta / _wheel_r
	for k in _wheels.size():
		var w: Node3D = _wheels[k]
		w.rotation.y = -steer * 0.45 if k < 2 else 0.0
		(w.get_child(0) as Node3D).rotation.x = _spin


## Looks only: the bodywork folds in where it was struck. Nothing about the handling changes.
func add_damage(at: Vector2, strength: float) -> void:
	if _body == null or strength <= 4.0 or _damage_count >= 20:
		return
	var shell := _body.get_child(0) as MeshInstance3D
	var arrays := shell.mesh.surface_get_arrays(0)
	var before: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vertices := before.duplicate()
	if _pristine_shell.is_empty():
		_pristine_shell = vertices.duplicate()
	var local := at - pos
	var x := clampf(local.dot(right_axis()), -half_wid, half_wid)
	var z := clampf(local.dot(fwd()), -half_len, half_len)
	var side_hit := absf(x) / half_wid > absf(z) / half_len
	var outward := Vector3(signf(x), 0, 0) if side_hit else Vector3(0, 0, signf(z))
	var center := Vector3(x, _model["lamp"].y, z)
	if side_hit:
		center.x = outward.x * half_wid
	else:
		center.z = outward.z * half_len
	var crush := clampf(strength * 0.012, 0.06, 0.24)
	var radius := 0.75 + crush * 2.2
	for i in vertices.size():
		var original := _pristine_shell[i]
		vertices[i] = _crush_point(original, vertices[i], center, outward, radius, crush)
	# Keep the thin panes seated in the folded window seals after a side impact.
	var panes := _model.glazing as MeshInstance3D
	if panes:
		var glass_arrays := panes.mesh.surface_get_arrays(0)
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
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(0, vertices.size(), 3):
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
	for v in vertices.size():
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
	_damage_count += 1
	if strength > 9.0 and _damage_count >= 3:
		_tear_off(side_hit, x, z)


func _crush_point(original: Vector3, current: Vector3, center: Vector3, outward: Vector3, radius: float, crush: float) -> Vector3:
	var offset := original - center
	offset.y *= 1.55
	if offset.length_squared() >= radius * radius:
		return current
	var falloff := 1.0 - smoothstep(0.0, radius, offset.length())
	var displacement := current - original + (-outward + Vector3.UP * 0.20) * crush * falloff
	return original + displacement.limit_length(0.30)


func _tear_off(side_hit: bool, x: float, z: float) -> void:
	var det: Dictionary = _model.get("detach", {})
	var key := ""
	if side_hit:
		key = "mr" if x > 0.0 else "ml"
	else:
		key = "bf" if z > 0.0 else "br"
	if not det.has(key):
		return
	var node: MeshInstance3D = det[key]
	if not node.visible:
		# Already gone: the other bumper or mirror goes next.
		key = {"bf": "br", "br": "bf", "ml": "mr", "mr": "ml"}[key]
		if not det.has(key):
			return
		node = det[key]
		if not node.visible:
			return
	node.visible = false
	var out := Vector3.ZERO
	var size := Vector3(0.9, 0.12, 0.2)
	var col := Color("#d8d4cc")
	if key == "ml" or key == "mr":
		out = Vector3(right_axis().x, 0, right_axis().y) * (1.0 if key == "mr" else -1.0)
		size = Vector3(0.18, 0.16, 0.12)
		col = Color("#2b2b2e")
	else:
		out = Vector3(fwd().x, 0, fwd().y) * (1.0 if key == "bf" else -1.0)
	var at := global_position + out * (half_len if key.begins_with("b") else half_wid) + Vector3(0, 0.45, 0)
	_throw_part(at, out, col, size)


func _throw_part(at_world: Vector3, outward: Vector3, colour: Color, size: Vector3) -> void:
	if _parts.size() > 6:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var sm := StandardMaterial3D.new()
	sm.albedo_color = colour
	sm.roughness = 1.0
	bm.material = sm
	mi.mesh = bm
	mi.top_level = true
	add_child(mi)
	mi.global_position = at_world
	_parts.append({"node": mi, "vel": outward * 4.0 + Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1)) + Vector3(vel.x, 0, vel.y) * 0.5, "life": 5.0})


func _update_parts(delta: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var pt: Dictionary = _parts[i]
		pt.life = float(pt.life) - delta
		var n: MeshInstance3D = pt.node
		var v: Vector3 = pt.vel
		v.y -= 22.0 * delta
		n.global_position += v * delta
		n.rotate_x(5.0 * delta)
		n.rotate_z(3.0 * delta)
		var gh := y + 0.05
		if n.global_position.y < gh and v.y < 0.0:
			n.global_position.y = gh
			v.y = -v.y * 0.3
			v.x *= 0.6
			v.z *= 0.6
		pt.vel = v
		if float(pt.life) <= 0.0:
			n.queue_free()
			_parts.remove_at(i)


func damage_count() -> int:
	return _damage_count
