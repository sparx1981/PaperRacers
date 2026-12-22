class_name Race
extends Node3D
## One race or time trial: the grid, countdown, laps, positions, finishing and car-to-car contact.

signal lap_done(entry: Dictionary, time: float)
signal player_finished
signal respawned(entry: Dictionary)

const LINE_S := 21.5          # the chequered line
const FIELD := 8
const COUNTDOWN := 3.0
## Rival paint: roster ids used for looks only; every car has the same engine and tyres.
const LOOKS := ["pip", "stiletto", "tempest", "nimbus", "vortex", "mule", "verbena"]

var track: Track
var entries: Array = []       # {car, driver (AIDriver or null), name, laps, lap_start, best, finish, falls, resets}
var player: Dictionary
var laps_total := 3           # 0 = time trial: laps for ever
var time := -COUNTDOWN


func setup(trk: Track, mat: Material, level_id: String, laps: int, field: int, auto_player := false) -> void:
	track = trk
	laps_total = laps
	var base: Dictionary = Roster.cars().filter(func(c): return c.id == "comet")[0].duplicate()
	base["drive"] = "rwd"
	base["top"] = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in field:
		# The player starts at the back of the grid.
		var is_player := i == field - 1
		var stats := base.duplicate()
		var display := "You"
		if not is_player:
			var look: Dictionary = Roster.cars().filter(func(c): return c.id == LOOKS[i % LOOKS.size()])[0]
			for k in ["style", "body", "accent", "stripe", "id"]:
				stats[k] = look[k]
			display = look.name
			var level: Dictionary = AIDriver.LEVELS[level_id]
			stats["top"] *= level.top
			stats["accel"] *= level.accel
		var car := Car.new()
		add_child(car)
		car.setup(stats, track, mat)
		var entry := {"car": car, "driver": null, "name": display, "laps": 0, "lap_start": 0.0, "best": INF, "finish": INF, "falls": 0, "resets": 0, "last": INF}
		if not is_player:
			entry.driver = AIDriver.new(car, level_id, rng.randf_range(0.9, 1.05), rng.randf() * TAU)
		else:
			player = entry
			if auto_player:
				entry.driver = AIDriver.new(car, level_id, 1.0, 0.0)
		entries.append(entry)
		var slot := i if field > 1 else 1
		car.place(LINE_S - 4.0 - (slot / 2) * 4.8 - (slot % 2) * 1.2, (2.8 if slot % 2 == 0 else -2.8) if field > 1 else 0.0)
		car.progress = car.s - LINE_S
		car.frozen = true
		car.fell.connect(_on_fell.bind(entry))


func started() -> bool:
	return time >= 0.0


func _on_fell(entry: Dictionary) -> void:
	entry.falls += 1
	respawn(entry, Track.JUMP_LIP + Track.JUMP_GAP + 4.0)


func respawn(entry: Dictionary, at_s: float) -> void:
	var car: Car = entry.car
	car.progress += wrapf(at_s - car.s, -track.length * 0.5, track.length * 0.5)
	car.place(at_s)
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
		if e.driver != null:
			if e.driver.update(dt, cars, time):
				e.resets += 1
				respawn(e, car.s if not track.in_gap(car.s) else Track.JUMP_LIP + Track.JUMP_GAP + 4.0)
			if e.finish != INF:   # cool-down lap after the flag
				car.throttle = minf(car.throttle, 0.0 if car.speed() > 12.0 else 0.5)
		car.step(dt)
	_contacts()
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


## Each car is two circles, nose and tail. Overlaps are pushed apart and share momentum.
func _contacts() -> void:
	for i in entries.size():
		var a: Car = entries[i].car
		for j in range(i + 1, entries.size()):
			var b: Car = entries[j].car
			if a.pos.distance_squared_to(b.pos) > 25.0 or absf(a.y - b.y) > 1.4:
				continue
			for oa: float in [-1.0, 1.0]:
				for ob: float in [-1.0, 1.0]:
					var d := (b.pos + b.fwd() * ob * 0.95) - (a.pos + a.fwd() * oa * 0.95)
					var gap := d.length()
					if gap >= 1.9 or gap < 0.001:
						continue
					var n := d / gap
					a.pos -= n * (1.9 - gap) * 0.5
					b.pos += n * (1.9 - gap) * 0.5
					var closing := (a.vel - b.vel).dot(n)
					if closing > 0.0:
						a.vel -= n * closing * 0.6
						b.vel += n * closing * 0.6


## Entries in race order: finishers by time, then everyone else by distance covered.
func order() -> Array:
	var list := entries.duplicate()
	list.sort_custom(func(a, b):
		if a.finish != b.finish:
			return a.finish < b.finish
		return a.car.progress > b.car.progress)
	return list


func position_of(entry: Dictionary) -> int:
	return order().find(entry) + 1
