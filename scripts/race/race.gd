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
var props: Props
var player_car := "comet"


func setup(trk: Track, mat: Material, level_id: String, laps: int, field: int, auto_player := false) -> void:
	track = trk
	laps_total = laps
	# Rivals all drive like the Comet, so each level is as hard whichever car you pick.
	var base := Roster.handling("comet")
	var looks := LOOKS.filter(func(id): return id != player_car)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in field:
		# The player starts at the back of the grid.
		var is_player := i == field - 1
		var stats := Roster.handling(player_car) if is_player else base.duplicate()
		var display := "You"
		if not is_player:
			var look := Roster.by_id(looks[i % looks.size()])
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
		var behind := 4.0 + (slot / 2) * 8.0 + (slot % 2) * 3.5
		car.place(LINE_S - behind, (2.8 if slot % 2 == 0 else -2.8) if field > 1 else 0.0)
		car.progress = -behind   # the back rows sit across the lap's start point, so do not use car.s
		car.frozen = true
		car.fell.connect(_on_fell.bind(entry))


func started() -> bool:
	return time >= 0.0


func _on_fell(entry: Dictionary) -> void:
	entry.falls += 1
	respawn(entry, track.safe_s(entry.car.s))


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
				respawn(e, track.safe_s(car.s))
			if e.finish != INF:   # cool-down lap after the flag
				car.throttle = minf(car.throttle, 0.0 if car.speed() > 12.0 else 0.5)
		car.step(dt)
	_contacts()
	if props:
		for e: Dictionary in entries:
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
				touched = true
				var n := push / deep
				a.pos -= n * deep * 0.5
				b.pos += n * deep * 0.5
				var closing := (a.vel - b.vel).dot(n)
				if closing > 2.0:
					var at := (a.pos + b.pos) * 0.5
					a.struck.emit(at, closing)
					b.struck.emit(at, closing)
				if closing > 0.0:
					a.vel -= n * closing * 0.6
					b.vel += n * closing * 0.6
		if not touched:
			return
		for e: Dictionary in entries:
			if not e.car.airborne:
				e.car._walls()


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
