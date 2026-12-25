class_name CarDamage
extends RefCounted
## What races do to a car. Looks only: nothing about how it drives changes.
##
## It builds up. The first hard knock dents the card, the next ones loosen what is near: a door, the bonnet or the boot
## springs open and swings, a bumper or the wing hangs by one end, a bumper goes on to drag along the road throwing sparks.
## Only then do things fall off, and they stay on the track until the race is over. Doors, lids and the hanging parts are after
## Paper Rally; the torn card, the cracks in the glass and the smoke are this game's own. Two cars that touch leave paint on
## each other. The heavy work is done in dent_job.gd on another thread; hits that come in meanwhile wait for the next turn.

const BIG_HIT := 9.0
const MOST := 26             # dents to a car; after that only what hangs on it changes
const LOOSE := 15.0          # how much one side has to have taken before things there come loose
const OPEN := 20.0           # before the bonnet or the boot springs open
const DRAG := 27.0           # before a hanging bumper touches the road
const FALL := 40.0           # before it falls off
const DRAGGED := 14.0        # seconds of driving after which a dragging bumper wears through
const ENDS := {"front": "bf", "rear": "br"}


## Something that hangs by one end.
class Loose:
	var node: Node3D
	var pivot: Vector3
	var travel: float
	var wing := false
	var dragging := false
	var worn := 0.0
	var amount := 0.0
	var _rate := 4.0
	var _phase := 0.0

	func tick(dt: float, speed: float, shock: float) -> void:
		_phase = fmod(_phase + dt * lerpf(9.0, 18.0, minf(speed / 40.0, 1.0)), TAU)
		var air := smoothstep(0.0, 40.0, speed)
		var shake := sin(_phase) * (0.16 * air + 0.2 * minf(1.0, shock * 0.3))
		var target := (0.45 + 0.34 * air if wing else 0.82 - 0.12 * air) + shake
		if dragging:      # on the road, skipping over it
			target = 1.0 - absf(shake) * 0.35
		var left := minf(0.1, dt)
		while left > 0.0:
			var step := minf(left, 0.012)
			_rate += ((target - amount) * 140.0 - _rate * 8.0) * step
			amount = clampf(amount + _rate * step, 0.0, 1.0)
			left -= step
		var turn := Basis(Vector3.BACK, travel * amount)
		if not wing:
			turn = Basis(Vector3.UP, signf(pivot.z * travel) * 0.055 * amount) * turn
		node.transform = Transform3D(turn, pivot - turn * pivot)


var car: Car
var count := 0
var wounds := 0.0             # every hard knock added up
var lost := {}                # lamps that no longer work: "head1", "head-1", "tail1", "tail-1" (the number is the side)
var smoking := 0.0            # 0 to 1: how badly the engine smokes
var panels := {}              # "left", "right", "front", "rear" -> PanelCut
var hanging := {}             # "bf", "br", "sp" -> Loose
var clock := 0.0
var spark_at := Vector3.INF   # where a bumper is scraping along the road just now
var worked := 0               # microseconds on the other thread, and in the frame that put it on
var fitted_on := 0

var _model: Dictionary
var _finish: CarFinish
var _shape: Dictionary
var _load := {}               # zone -> what it has taken
var _hits := {}
var _parts: Array = []        # what flies through the air
var _lost_panels: Array = []
var _shell: DentJob.Soup
var _glass: DentJob.Soup
var _bolts: DentJob.Soup
var _bars := {}
var _waiting: Array = []
var _past: Array = []
var _flaps := 18              # torn pieces it may still show
var _insides := {}            # nodes made when something opened -> their soups
var _job: DentJob
var _due := false
var _crack := 0.0
var _carried := {}            # a loose part -> the node with its fittings


func _init(owner: Car, model: Dictionary, finish: CarFinish) -> void:
	car = owner
	_model = model
	_finish = finish
	_shape = CarModel.shape(String(model.style))
	if finish:
		_ready_paint()


## A speck of rubbed paint inside the car: the phone prepares its shader at the start, not at the first knock.
func _ready_paint() -> void:
	var speck := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.002
	speck.mesh = quad
	speck.material_override = _scuff_paint()
	speck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	speck.position.y = 0.5
	(_model.body as Node3D).add_child(speck)


func busy() -> bool:
	return _job != null or _due


# --- a knock -------------------------------------------------------------------------------------------------------

## At `at` in the world. `other` is the car it was, if it was one; `when` the time of the race, for a replay that skips ahead.
func hit(at: Vector2, strength: float, other: Car = null, when := -1.0) -> void:
	if when >= 0.0:
		clock = when
	var from := at - car.pos
	var x := clampf(-from.dot(car.right_axis()), -car.half_wid, car.half_wid)      # the model's +x is the car's left
	var z := clampf(from.dot(car.fwd()), -car.half_len, car.half_len)
	var side_hit := absf(x) / car.half_wid > absf(z) / car.half_len
	if other == null and from.length() > 0.1 and from.length() < car.half_wid + 0.05:
		# Off a wall, which only says which way it lies: the corner that is turned toward it takes the blow.
		var way := from.normalized()
		var ahead := way.dot(car.fwd())
		side_hit = absf(ahead) < 0.62
		z = signf(ahead) * car.half_len * (smoothstep(0.10, 0.45, absf(ahead)) * 0.78 if side_hit else 1.0)
		x = signf(x if x != 0.0 else 1.0) * car.half_wid * (1.0 if side_hit else 0.6)
	_rub(x, z, side_hit, strength, other)
	if strength <= 4.0:
		return
	var zone := ("right" if x > 0.0 else "left") if side_hit else ("front" if z > 0.0 else "rear")
	var took := minf(strength, 16.0)
	_hits[zone] = int(_hits.get(zone, 0)) + 1
	_load[zone] = float(_load.get(zone, 0.0)) + took
	# What a corner or an end takes is felt next to it as well.
	var beside := ""
	if side_hit and absf(z) > car.half_len * 0.45:
		beside = "front" if z > 0.0 else "rear"
	elif not side_hit:
		beside = ("right" if x > 0.0 else "left") if absf(x) > car.half_wid * 0.12 else ["left", "right"][_hits[zone] % 2]
	if beside != "":
		_hits[beside] = int(_hits.get(beside, 0)) + 1
		_load[beside] = float(_load.get(beside, 0.0)) + took * 0.45
	_break(side_hit, x, z, strength)
	for where: String in [zone, beside]:
		if where != "":
			_loosen(where, x)
	if count < MOST:
		count += 1
		var outward := Vector3(signf(x), 0, 0) if side_hit else Vector3(0, 0, signf(z))
		var center := Vector3(x, _model.lamp.y, z)
		if side_hit:
			center.x = outward.x * car.half_wid
		else:
			center.z = outward.z * car.half_len
		var crush := clampf(strength * 0.0090, 0.045, 0.13)
		_waiting.append({"center": center, "outward": outward, "crush": crush, "radius": 0.78 + crush * 2.2, "torn": strength > 7.0})
	_work()


## Lamps, glass and engine.
func _break(side_hit: bool, x: float, z: float, strength: float) -> void:
	wounds += strength
	if strength > 6.5 and not side_hit and absf(x) > car.half_wid * 0.2:
		lost["%s%d" % ["head" if z > 0.0 else "tail", int(signf(x))]] = true
	if strength > BIG_HIT:
		_crack_glass(Vector3(x, 1.0, z))
	if strength > 14.0 or (strength > BIG_HIT and wounds > 45.0):
		smoking = minf(smoking + 0.5, 1.0)


func _loosen(zone: String, x: float) -> void:
	var load: float = _load[zone]
	if int(_hits[zone]) < 2 or load < LOOSE:
		return
	var side := 1.0 if x >= 0.0 else -1.0
	if zone in ["left", "right"]:
		var mirror := "mr" if zone == "right" else "ml"
		if load >= OPEN and _there(mirror):
			_throw(_model.detach[mirror], 1.0 if zone == "right" else -1.0, 0.0)
		_open(zone, x)
		return
	var bar: String = ENDS[zone]
	if _there(bar):
		if not hanging.has(bar):
			_hang(bar, side)
		elif load >= FALL:
			_drop(bar)
		elif load >= DRAG:
			hanging[bar].dragging = true
	if zone == "rear" and _there("sp") and not _on_lid():
		if not hanging.has("sp"):
			_hang("sp", side)
		elif load >= FALL:
			_drop("sp")
	if load >= OPEN:
		_open(zone, x)
	if zone == "rear" and load >= FALL * 1.3 and panels.has("rear") and int(_hits[zone]) >= 5:
		var lid: PanelCut = panels.rear
		if not lid.bare:
			_throw(lid, 0.0, -1.0)
			panels.erase("rear")
			_lost_panels.append("rear")


func _there(part: String) -> bool:
	return (_model.detach as Dictionary).has(part) and (_model.detach[part] as Node3D).visible


## A low spoiler sits on the boot lid and goes where that goes.
func _on_lid() -> bool:
	return _shape.get("wing", "none") == "boot"


func _open(zone: String, x: float) -> void:
	if panels.has(zone):
		(panels[zone] as PanelCut).kick()
		return
	if zone in _lost_panels:
		return
	var panel := PanelCut.new()
	if not panel.configure(String(_model.style), zone, _shape):
		panel.free()
		return
	panel.twist = clampf(x / car.half_wid, -1.0, 1.0) * 0.024
	panel.visible = false      # until it has been cut out
	car.body().add_child(panel)
	panels[zone] = panel


func _hang(part: String, side: float) -> void:
	var node: MeshInstance3D = _model.detach[part]
	var box := node.mesh.get_aabb()
	var loose := Loose.new()
	loose.node = node
	loose.wing = part == "sp"
	loose.pivot = box.get_center()
	loose.pivot.x -= side * box.size.x * 0.39
	loose.travel = -side * (0.12 if loose.wing else clampf((box.position.y - 0.075) / maxf(box.size.x * 0.89, 0.01), 0.05, 0.24))
	hanging[part] = loose


func _drop(part: String) -> void:
	var node: MeshInstance3D = _model.detach[part]
	hanging.erase(part)
	_throw(node, 0.0, 1.0 if part == "bf" else -1.0)


# --- every frame ---------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	clock += delta
	_fly(delta)
	spark_at = Vector3.INF
	if panels.is_empty() and hanging.is_empty():
		return
	var speed := car.speed()
	var shock := absf(car.vy) * 0.35 + car.kerb * 2.5 + (1.0 if car.airborne else 0.0)
	var sideways := car.yaw_rate * car.v_long
	for panel: PanelCut in panels.values():
		panel.rattle(delta, speed, shock, sideways)
	for part: String in hanging.keys():
		var loose: Loose = hanging[part]
		if loose.dragging:
			var box := (loose.node as MeshInstance3D).mesh.get_aabb()
			loose.travel = signf(loose.travel) * asin(clampf((box.position.y - 0.02) / maxf(0.01, box.size.x * 0.89), 0.05, 0.38))
			if speed > 6.0 and not car.airborne:
				loose.worn += delta
				if loose.amount > 0.6:
					var lip := box.get_center()
					lip.x = box.end.x if loose.travel < 0.0 else box.position.x
					lip.y = box.position.y
					spark_at = loose.node.global_transform * lip
				if loose.worn > DRAGGED:
					_drop(part)
					continue
		loose.tick(delta, speed, shock)


# --- the other thread ----------------------------------------------------------------------------------------------

func _work() -> void:
	if _job:
		_due = true
		return
	_due = false
	var seen: MeshInstance3D = _model.seen
	if _shell == null:
		_shell = _soup(seen)
		if _finish and _model.laid.pieces_of == null:
			_shell.raised.resize(_shell.rest.size() / 3)
			_shell.raised.fill(1)
			for t in mini(Paintwork._bodywork(car.stats).size(), _shell.raised.size()):
				_shell.raised[t] = 0
		if _model.glazing:
			_glass = _soup(_model.glazing)
		if _model.has("fittings"):
			_bolts = _soup(_model.fittings, _model.fitted)
		for bar: String in ["bf", "br"]:
			if _there(bar):
				_bars[bar] = _soup(_model.detach[bar])
	_job = DentJob.new()
	_job.shell = _shell
	_job.glass = _glass
	_job.bolts = _bolts
	_job.hits = _waiting
	_past = _past + _waiting      # a new one: the other thread may still hold the last
	_job.past = _past
	_job.car = car.stats
	_job.shape = _shape
	_job.flaps_left = _flaps
	for node: MeshInstance3D in _insides:
		_job.others.append(_insides[node])
	_waiting = []
	for bar: String in _bars.keys():
		if _there(bar):
			_job.bars[bar] = _bars[bar]
			if hanging.has(bar):
				_job.owners[bar] = ((_model.detach[bar] as MeshInstance3D).mesh.get_aabb()).grow(0.06)
		else:      # it lies on the road, with all that was on it
			_job.owners["gone " + bar] = (_bars[bar] as DentJob.Soup).get_meta("box")
	for zone: String in panels:
		_job.seams[zone] = panels[zone].seam
		if panels[zone].bare:
			_job.to_furnish.append(zone)
		_job.owners[zone] = panels[zone].seam.bounds.grow(0.03)
	for zone: String in _lost_panels:
		var seam := PanelCut.new()
		seam.configure(String(_model.style), zone, _shape)
		_job.seams[zone] = seam.seam
		_job.owners["gone " + zone] = seam.seam.bounds.grow(0.03)
		seam.free()
		_job.lost.append(zone)
	_job.rubbed = _rubbed.duplicate()
	_job.rub_height = _rub_height()
	_job.finished = _finish != null
	_job.wheel = _model.wheels[0].position
	_job.wheel_r = _model.wheel_r
	_job.half = Vector2(car.half_wid, car.half_len)
	_job.fine = 0.09 if _finish else 0.3
	_job.ready.connect(_put_on, CONNECT_ONE_SHOT)
	_job.start(_finish != null)      # the player's car first


static func _soup(node: MeshInstance3D, parts: Array = []) -> DentJob.Soup:
	var out := DentJob.Soup.new(node.mesh, parts)
	out.set_meta("box", node.mesh.get_aabb().grow(0.16))
	return out


static func _mesh(arrays: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not arrays.is_empty() and not arrays[Mesh.ARRAY_VERTEX].is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _put_on() -> void:
	var began := Time.get_ticks_usec()
	var job := _job
	_job = null
	worked = job.took
	_flaps = job.flaps_left
	var body := car.body()
	var seen: MeshInstance3D = _model.seen
	seen.mesh = _mesh(job.body)
	var full := body.get_child(0) as MeshInstance3D
	if full != seen and full.layers != 0:      # from now on the dented one is drawn close by as well (the glass hangs on the full one)
		full.layers = 0
		full.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seen.visibility_range_begin = 0.0
	if _glass and not job.hits.is_empty():
		_model.glazing.mesh = _mesh(job.pane)
	for bar: String in job.bars:
		if not job.hits.is_empty() and _there(bar):
			_model.detach[bar].mesh = _mesh(job.bars[bar].a)
	for node: MeshInstance3D in _insides:
		if _insides[node] in job.others:
			node.mesh = _mesh(_insides[node].a)
	for zone: String in panels.keys():
		if not job.moving.has(zone):
			continue
		var panel: PanelCut = panels[zone]
		panel.mesh = _mesh(job.moving[zone])
		if panel.bare:
			panel.material_override = seen.material_override
			panel.material_overlay = seen.material_overlay
			var room: Array = job.rooms[zone]
			var nodes := panel.furnish(_mesh(room[0].a), _mesh(room[1].a) if room[1] else null, _model)
			for k in nodes.size():
				if room[k]:
					_insides[nodes[k]] = room[k]
			panel.visible = true
			if zone == "rear" and _on_lid() and _there("sp"):
				(_model.detach.sp as Node3D).reparent(panel, false)
	if _bolts:
		_model.fittings.mesh = _mesh(job.fixings)
		for part: String in job.carried:
			var on := _node_of(part)
			if on == null:
				continue
			if not _carried.has(part):
				var n := MeshInstance3D.new()
				n.material_override = _model.fittings.material_override
				on.add_child(n)
				_carried[part] = n
			_carried[part].mesh = _mesh(job.carried[part])
	for part: String in job.scuffs:
		var on := seen if part == "" else _node_of(part)
		if on == null:
			continue
		if not _scuffs.has(part):
			var n := MeshInstance3D.new()
			n.material_override = _scuff_paint()
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			on.add_child(n)
			_scuffs[part] = n
		_scuffs[part].mesh = _mesh(job.scuffs[part])
	fitted_on = Time.get_ticks_usec() - began
	if _due or not _waiting.is_empty():
		_work()


func _node_of(part: String) -> Node3D:
	if panels.has(part):
		return panels[part]
	return _model.detach[part] if _there(part) else null


## The shells and panels, for the varnish: see Car.painted.
func skins() -> Array:
	return panels.values().filter(func(p: PanelCut) -> bool: return not p.bare)


# --- glass ---------------------------------------------------------------------------------------------------------

## White cracks spread over the glass nearest the blow, and over all of it after a second one.
func _crack_glass(from: Vector3) -> void:
	var panes := _model.glazing as MeshInstance3D
	if panes == null or panes.mesh.get_surface_count() == 0 or not panes.material_override is ShaderMaterial:
		return
	var first := _crack == 0.0
	_crack = 0.75 if first else 1.7
	if first:
		panes.material_override = panes.material_override.duplicate()   # every car shares one glass until then
		var points: PackedVector3Array = _glass.a[Mesh.ARRAY_VERTEX].duplicate() if _glass and not _job else panes.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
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
		for panel: PanelCut in panels.values():
			if panel.side_glass:
				panel.side_glass.material_override = panes.material_override
	panes.material_override.set_shader_parameter("crack", _crack)


## How far the bodywork has been pushed in at a spot, for the lamp glass of photo mode.
func pushed_in(at: Vector3) -> Vector3:
	if _shell == null:
		return Vector3.ZERO
	var nearest := 0
	for i in _shell.rest.size():
		if _shell.rest[i].distance_squared_to(at) < _shell.rest[nearest].distance_squared_to(at):
			nearest = i
	return _shell.a[Mesh.ARRAY_VERTEX][nearest] - _shell.rest[nearest]


# --- rubbed paint --------------------------------------------------------------------------------------------------
# One small picture to a car, made when it is first rubbed: a strip each for the two flanks, the nose and the tail. After
# scrape_paint in Paper Rally's car.gd.

const WALL := Color("#d9cdb6")      # a wall leaves pale scratches
var _map: Image
var _print: ImageTexture
var _paint: ShaderMaterial
var _rubbed := {}
var _scuffs := {}
var _last := -1.0
var _strokes := 0


func _rub_height() -> float:
	return _shape.ride + _shape.low * 0.5


func _scuff_paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://shaders/scuff.gdshader")
		_paint.render_priority = 2      # over the varnish
	return _paint


func _rub(x: float, z: float, side_hit: bool, strength: float, other: Car) -> void:
	if absf(clock - _last) < 0.115:
		return
	var slide := absf(car.v_long if side_hit else car.vel.dot(car.right_axis())) if other == null \
		else absf((other.vel - car.vel).dot(car.fwd() if side_hit else car.right_axis()))
	if strength < 2.0 and slide < 3.0:
		return
	_last = clock
	_strokes += 1
	var face := (0 if x > 0.0 else 1) if side_hit else (2 if z > 0.0 else 3)
	var extent := car.half_len if side_hit else car.half_wid
	var spot := z if side_hit else x
	var rng := RandomNumberGenerator.new()
	rng.seed = PaintJob.number(car.stats) * 719 + face * 67 + _strokes * 104729
	if _map == null:
		_map = Image.create(512 if _finish else 256, 256, false, Image.FORMAT_RGBA8)
	var wide := _map.get_width()
	var scale := wide / (extent * 2.3)
	var way := 1.0 if rng.randf() < 0.5 else -1.0
	if side_hit:
		way = -signf((car.v_long if other == null else (car.vel - other.vel).dot(car.fwd())) + 0.001)
	var span := clampf(0.25 + slide * 0.05 + strength * 0.03, 0.35, extent * 1.2)
	var force := clampf(0.22 + strength * 0.030 + slide * 0.006, 0.28, 0.80)
	var begin := clampf(spot - way * span * 0.4, -extent, extent)
	var middle := (30.0 if side_hit else 38.0) + rng.randf_range(-7.0, 7.0)      # in 64ths of the strip; the nose touches lower down
	var slope := rng.randf_range(-4.0, 4.0)
	var ink: Color = (other.stats.body if other else WALL).srgb_to_linear()
	for lane in 3 + int(force * 8.0):
		var long := maxi(3, int(scale * span * rng.randf_range(0.3, 1.0)))
		var x0 := wide * 0.5 + (begin + way * span * rng.randf_range(-0.13, 0.4)) * scale
		var y0 := middle + rng.randf_range(-9.0, 9.0)
		var deep := force * rng.randf_range(0.5, 1.1)
		for k in long:
			var t := float(k) / long
			var px := int(x0 + way * k)
			if px < 0 or px >= wide or rng.randf() < 0.02 + t * t * 0.28:
				continue
			var py := face * 64 + clampi(64 - roundi(y0 + slope * t + rng.randf_range(-0.3, 0.3)), 1, 62)
			var cut := deep * smoothstep(0.0, 0.08, t) * (1.0 - t * 0.68) * rng.randf_range(0.85, 1.15)
			if cut < 0.025:
				continue
			var old := _map.get_pixel(px, py)
			var a := minf(1.0, maxf(old.a, cut) + minf(old.a, cut) * 0.3)
			var tone := Color(ink.r * a, ink.g * a, ink.b * a, a)
			if old.a > cut * 1.5:      # a light touch does not hide an older, deeper mark
				tone = Color(old.r, old.g, old.b, old.a).lerp(tone, 0.4)
			_map.set_pixel(px, py, tone)
	if _print:
		_print.update(_map)
	else:
		_print = ImageTexture.create_from_image(_map)
		_scuff_paint().set_shader_parameter("rub_map", _print)
	light()
	if not _rubbed.has(face):
		_rubbed[face] = true
		_work()


## The night and the lamps of the level, as the card round it has them.
func light() -> void:
	var like := (_model.seen as MeshInstance3D).material_override as ShaderMaterial
	if like and _paint:
		for k: String in ["w_night", "w_lamps", "w_rect", "leak"]:
			_paint.set_shader_parameter(k, like.get_shader_parameter(k))


# --- what comes off ------------------------------------------------------------------------------------------------

## The part itself flies off with all that is on it, tumbles, and stays where it comes to rest until the race is over.
func _throw(part: MeshInstance3D, sideways: float, ahead: float) -> void:
	if part.mesh == null or part.mesh.get_surface_count() == 0:
		return
	var box := part.mesh.get_aabb()
	var middle := box.get_center()
	var piece := Node3D.new()
	piece.top_level = true
	car.add_child(piece)
	piece.global_transform = part.global_transform * Transform3D(Basis(), middle)
	var shape := MeshInstance3D.new()
	shape.mesh = part.mesh
	shape.material_override = part.material_override
	shape.position = -middle
	for child in part.get_children():
		if child is MeshInstance3D and child.visible:
			var copy := child.duplicate(0) as MeshInstance3D
			shape.add_child(copy)
	piece.add_child(shape)
	part.visible = false
	var h := car.h
	var out := Vector3(cos(h), 0, -sin(h)) * sideways + Vector3(sin(h), 0, cos(h)) * ahead
	var up := randf_range(4.0, 6.5)
	_parts.append({"node": piece, "ti": car.ti, "thick": box.size[box.size.min_axis_index()] * 0.5, "flat": box.size.min_axis_index(),
		"vel": out * 2.5 + Vector3(randf_range(-2, 2), up, randf_range(-2, 2)) + Vector3(car.vel.x, 0, car.vel.y) * 0.55,
		"turn": Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9))})


func _fly(delta: float) -> void:
	var track := car.track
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
			if v.y < 1.0:            # at rest, lying on its flattest side
				var lie := Basis(Vector3.UP, n.global_rotation.y)
				if int(pt.flat) == 0:
					lie = lie * Basis(Vector3.BACK, PI * 0.5)
				elif int(pt.flat) == 2:
					lie = lie * Basis(Vector3.RIGHT, PI * 0.5)
				n.global_basis = lie
				_parts.remove_at(i)
				continue
		pt.vel = v
		if at.y < -3.0 and not track.terrain:
			n.queue_free()
			_parts.remove_at(i)
