class_name Race
extends Node3D
## One race, knock-out race or time trial: the grid, countdown, laps, positions, finishing and car-to-car contact.

signal lap_done(entry: Dictionary, time: float)
signal player_finished
signal put_out(entry: Dictionary)      # a knock-out race: this one is out
signal fallen(entry: Dictionary)
signal decided                         # and only one is left
signal respawned(entry: Dictionary)
signal splashed(entry: Dictionary, at: Vector3, strength: float)
signal thumped(entry: Dictionary, at: Vector3, strength: float)

const LINE_S := 21.5          # the chequered line
const FIELD := 8
const COUNTDOWN := 3.0
const EVERY := 30.0           # knock-out race: how often the last car goes
var track: Track
var _mat: Material
var entries: Array = []       # {car, driver (AIDriver or null), name, laps, lap_start, best, finish, falls, resets}
var player: Dictionary
var laps_total := 3           # 0 = time trial: laps for ever
var time := -COUNTDOWN
var props: Props
var knockout := false
var shown: Array = []         # all entries as they stood on the grid, for a replay
var _next_event := 0
var out: Array = []           # entries that were knocked out, the first to go first. `out` in an entry says when
var player_car := "comet"
var finish: CarFinish      # for the player's car, if it is to be the detailed one
var day := -1                 # in a cup: which race it is. Every rival has better and worse days


func setup(trk: Track, mat: Material, level_id: String, laps: int, field: int, auto_player := false) -> void:
	track = trk
	_mat = mat
	laps_total = laps
	# Rivals are the cars nearest yours in pace and drive like yours, so each level is as hard in any car.
	var base := Roster.handling(player_car)
	var looks := Roster.rivals_of(player_car, FIELD - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var form := RandomNumberGenerator.new()
	form.seed = 101 + day * 37
	var mine := PaintJob.design(player_car)
	var worn: Array = []
	for i in field:
		# The player starts at the back of the grid.
		var is_player := i == field - 1
		var stats := base.duplicate()
		var display := "You"
		if not is_player:
			var look: Dictionary = looks[i % looks.size()]
			for k in ["style", "body", "accent", "stripe", "id"]:
				stats[k] = look[k]
			PaintJob.keep_apart(stats, mine, worn)
			worn.append(stats.body)
			display = look.name
			var level: Dictionary = AIDriver.LEVELS[level_id]
			stats["top"] *= level.top
			stats["accel"] *= level.accel
		else:
			stats.merge(mine, true)
		var car := Car.new()
		add_child(car)
		car.setup(stats, track, mat, finish if is_player else null)
		var entry := {"car": car, "driver": null, "name": display, "laps": 0, "lap_start": 0.0, "best": INF, "finish": INF, "falls": 0, "resets": 0, "last": INF}
		if not is_player:
			car.ramp_share = Car.RAMP_SHARE_RIVAL
			var skill := rng.randf_range(0.9, 1.05)
			if day >= 0:
				skill = lerpf(skill, form.randf_range(0.9, 1.05), 0.55)
			entry.driver = AIDriver.new(car, level_id, skill, rng.randf() * TAU)
		else:
			player = entry
			if auto_player:
				entry.driver = AIDriver.new(car, level_id, 1.0, 0.0)
		entries.append(entry)
		var slot := i if field > 1 else 1
		var behind := 4.0 + (slot / 2) * 8.0 + (slot % 2) * 3.5
		car.place(LINE_S - behind, (2.8 if slot % 2 == 0 else -2.8) if field > 1 else 0.0)
		car.progress = -behind   # the back rows sit across the lap's start point, so do not use car.s
		car.frozen = true
		car.fell.connect(_on_fell.bind(entry))


## Shows what is on the tape instead of racing.
func play(tape: ReplayTape, dt: float) -> void:
	if shown.is_empty():
		shown = entries.duplicate()
	var steps := maxi(ceili(dt * 60.0), 1)
	for n in steps:
		time = minf(time + dt / steps, tape.length())
		while _next_event < tape.events.size() and tape.events[_next_event][0] <= time:
			_again(tape.events[_next_event], tape)
			_next_event += 1
		for e: Dictionary in entries.duplicate():
			if e.has("rescue"):
				e.rescue.step(dt / steps)
			else:
				_pose(e, tape)
				if props:
					props.collide(e.car)
		if props:
			props.step(dt / steps)
	for e: Dictionary in entries:
		if not e.has("rescue"):
			_pose(e, tape)


func _pose(e: Dictionary, tape: ReplayTape) -> void:
	tape.pose(e.car, shown.find(e), time)
	e.laps = maxi(int(e.car.progress / track.length), 0)
	if laps_total > 0 and e.laps >= laps_total and e.finish == INF:
		e.finish = time


func _again(event: Array, tape: ReplayTape) -> void:
	var e: Dictionary = shown[event[2]]
	var car: Car = e.car
	if e.has("out"):
		return
	match event[1]:
		"hit":
			if not e.has("rescue"):
				tape.pose(car, event[2], event[0])
			car.struck_by = _hitter(event)
			car.struck.emit(event[3], event[4])
			car.struck_by = null
		"land":
			car.landed.emit(event[3])
		"fell":
			for k in 8:
				car.set(["pos", "y", "h", "s", "lat", "vel", "vy", "over_edge"][k], event[3 + k])
			car.ti = track.index_at(car.s)
			_on_fell(e)
		"out":
			if not e.has("rescue"):
				tape.pose(car, event[2], event[0])
			_knock_out(e)


## The car that did it, if the tape says it was one.
func _hitter(event: Array) -> Car:
	return shown[event[5]].car if event.size() > 5 and event[5] >= 0 else null


## Straight on to a later moment. Dents are there and cars that are out are gone, but nothing is seen or heard of it.
func skip(tape: ReplayTape, to: float) -> void:
	if shown.is_empty():
		shown = entries.duplicate()
	for e: Dictionary in entries:
		if e.has("rescue"):
			e.rescue.queue_free()
			e.erase("rescue")
	while _next_event < tape.events.size() and tape.events[_next_event][0] <= to:
		var event: Array = tape.events[_next_event]
		_next_event += 1
		var e: Dictionary = shown[event[2]]
		if event[1] == "hit" and event[4] > 4.0 and not e.has("out"):
			tape.pose(e.car, event[2], event[0])
			e.car.add_damage(event[3], event[4], _hitter(event), event[0])
		elif event[1] == "out" and not e.has("out"):
			e["out"] = event[0]
			entries.erase(e)
			out.append(e)
			e.car.visible = false
	time = to
	for e: Dictionary in entries:
		_pose(e, tape)


func started() -> bool:
	return time >= 0.0


func _on_fell(entry: Dictionary) -> void:
	fallen.emit(entry)
	entry.falls += 1
	var car: Car = entry.car
	var water := false
	for jump: Dictionary in track.jumps:
		var d: float = track.past_lip(car.s, jump)
		if d > -1.0 and d < jump.gap + 1.0:
			water = jump.water
	water = water or track.over_water(car.pos)
	var rescue := Rescue.new()
	var out := track.nrm[car.ti] * signf(car.lat)
	if car.over_edge and not water and track.over_water(car.pos + out * 2.0):     # tipping over the lip of a quay
		water = true
		rescue.push = out * 5.0
	add_child(rescue)
	rescue.setup(car, water, track.safe_s(car.s), _mat)
	# Several in at the same place: each has a lane of its own to come back to, and the rivals' cranes take turns.
	var lanes := [0.0, 2.9, -2.9]
	var ahead := 0
	for e: Dictionary in entries:
		if e.has("rescue") and absf(wrapf(e.rescue.to_s - rescue.to_s, -track.length * 0.5, track.length * 0.5)) < 5.0:
			lanes.erase(e.rescue.to_lat)
			ahead += 1
	if ahead > 2:
		rescue.to_s = fposmod(rescue.to_s + 6.0, track.length)
		lanes = [[0.0, 2.9, -2.9][ahead % 3]]
	rescue.to_lat = lanes[0] if not lanes.is_empty() else 0.0
	if entry != player:
		rescue.late = 0.3 * mini(ahead, 3)
	rescue.splashed.connect(func(at, k): splashed.emit(entry, at, k))
	rescue.thumped.connect(func(at, k): thumped.emit(entry, at, k))
	rescue.done.connect(_on_rescued.bind(entry, rescue))
	entry["rescue"] = rescue


func _on_rescued(entry: Dictionary, rescue: Rescue) -> void:
	entry.erase("rescue")   # the crane flies off and frees itself
	respawn(entry, rescue.to_s, true, rescue.to_lat)


func respawn(entry: Dictionary, at_s: float, set_down := false, lat := 0.0) -> void:
	if entry.has("rescue"):
		return
	var car: Car = entry.car
	car.progress += wrapf(at_s - car.s, -track.length * 0.5, track.length * 0.5)
	car.place(at_s, lat)
	if not set_down:
		respawned.emit(entry)


func step(dt: float) -> void:
	var was := time
	time += dt
	if was < 0.0 and time >= 0.0:
		for e: Dictionary in entries:
			e.car.frozen = false
	var cars := entries.map(func(e): return e.car)
	for e: Dictionary in entries:
		var car: Car = e.car
		if e.has("rescue"):
			e.rescue.step(dt)
			continue
		if e.driver != null:
			var lead: float = 0.0 if e == player or player.has("out") else player.car.progress - car.progress
			if e.driver.update(dt, cars, time, lead):
				e.resets += 1
				respawn(e, track.safe_s(car.s))
			# Cool-down lap after the flag: ease off, but never on the run-up to a jump.
			if e.finish != INF and not track.jumps.any(func(j): return track.past_lip(car.s, j) > -60.0 and track.past_lip(car.s, j) < j.gap):
				car.throttle = minf(car.throttle, 0.0 if car.speed() > 12.0 else 0.5)
		car.step(dt)
	_contacts()
	if props:
		for e: Dictionary in entries:
			if not e.has("rescue"):
				props.collide(e.car)
		props.step(dt)
	for e: Dictionary in entries:
		if time < 0.0 or e.finish != INF:
			continue
		if e.car.progress >= track.length * (e.laps + 1):
			e.laps += 1
			e.last = time - e.lap_start
			e.best = minf(e.best, e.last)
			e.lap_start = time
			lap_done.emit(e, e.last)
			if laps_total > 0 and e.laps >= laps_total:
				e.finish = time
				if e == player:
					player_finished.emit()
	if knockout and entries.size() > 1 and time >= EVERY * (out.size() + 1):
		_knock_out(order()[entries.size() - 1])


## How long until the last car goes.
func knock_in() -> float:
	return maxf(EVERY * (out.size() + 1) - time, 0.0)


## Taken off the list, so nothing that goes through the cars finds it any more. The car itself stays until the race is cleared.
func _knock_out(entry: Dictionary) -> void:
	entry["out"] = time
	entries.erase(entry)
	out.append(entry)
	var car: Car = entry.car
	if entry.has("rescue"):      # it had fallen: the sheet of paper comes up from there
		entry.rescue.queue_free()
		entry.erase("rescue")
		car.place(car.s, clampf(car.lat, -4.0, 4.0))
	car.frozen = true
	car.throttle = 0.0
	car.brake = 0.0
	car.vel = Vector2.ZERO
	car.v_long = 0.0
	car.slip = 0.0
	car.rpm = 900.0
	car.sync_visual(0.0)
	var fold := PaperFold.new()
	add_child(fold)
	fold.setup(car, _mat, track.nrm[car.ti] * (1.0 if car.lat >= 0.0 else -1.0))
	if entries.size() == 1:
		entries[0].finish = time
	put_out.emit(entry)
	if entries.size() == 1:
		decided.emit()


## Cars are solid rectangles the size of their bodies. Overlapping pairs are pushed apart along the
## shortest way out and share momentum. Several passes, so a squeezed pack or a wall cannot leave them merged.
func _contacts() -> void:
	for n_pass in 6:
		var touched := false
		for i in entries.size():
			var a: Car = entries[i].car
			for j in range(i + 1, entries.size()):
				var b: Car = entries[j].car
				var reach := a.half_len + b.half_len + 1.0
				if a.pos.distance_squared_to(b.pos) > reach * reach or absf(a.y - b.y) > 1.4:
					continue
				var push := _overlap(a, b)
				var deep := push.length()
				if deep < 0.001:
					continue
				if entries[i].has("rescue") or entries[j].has("rescue"):
					_make_room(entries[i], entries[j], push)
					continue
				touched = true
				var n := push / deep
				a.pos -= n * deep * 0.5
				b.pos += n * deep * 0.5
				var closing := (a.vel - b.vel).dot(n)
				if closing > 2.0:
					var at := (a.pos + b.pos) * 0.5
					a.struck_by = b
					b.struck_by = a
					a.struck.emit(at, closing)
					b.struck.emit(at, closing)
					a.struck_by = null
					b.struck_by = null
				if closing > 0.0:
					a.vel -= n * closing * 0.6
					b.vel += n * closing * 0.6
		if not touched:
			return
		for e: Dictionary in entries:
			if not e.car.airborne:
				e.car._walls()


## One of them (or both) has fallen, or hangs from a crane. Whoever can still move gives way; nobody is slowed.
func _make_room(a: Dictionary, b: Dictionary, push: Vector2) -> void:
	var fast_a: bool = a.has("rescue") and not a.rescue.loose()
	var fast_b: bool = b.has("rescue") and not b.rescue.loose()
	if fast_a and fast_b:
		return
	if not fast_b:
		b.car.pos += push * (1.0 if fast_a else 0.5)
	if not fast_a:
		a.car.pos -= push * (1.0 if fast_b else 0.5)


## Separating-axis test. Returns how far, and which way, `b` must move to clear `a`; zero if clear.
func _overlap(a: Car, b: Car) -> Vector2:
	var least := INF
	var out := Vector2.ZERO
	var af := a.fwd()
	var ar := a.right_axis()
	var bf := b.fwd()
	var br := b.right_axis()
	var between := b.pos - a.pos
	for axis: Vector2 in [af, ar, bf, br]:
		var ra := absf(axis.dot(af)) * a.half_len + absf(axis.dot(ar)) * a.half_wid
		var rb := absf(axis.dot(bf)) * b.half_len + absf(axis.dot(br)) * b.half_wid
		var along := axis.dot(between)
		var deep := ra + rb - absf(along)
		if deep <= 0.0:
			return Vector2.ZERO
		if deep < least:
			least = deep
			out = axis if along >= 0.0 else -axis
	return out * least


## Entries in race order: finishers by time, then everyone else by distance covered, then those knocked out.
func order() -> Array:
	var list := entries.duplicate()
	list.sort_custom(func(a, b):
		if a.finish != b.finish:
			return a.finish < b.finish
		return a.car.progress > b.car.progress)
	for k in range(out.size() - 1, -1, -1):
		list.append(out[k])
	return list


func position_of(entry: Dictionary) -> int:
	return order().find(entry) + 1
