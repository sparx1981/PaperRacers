class_name Championship
extends RefCounted
## Five cups of five races, one for each page of the track book. Points add up over a cup, against the same seven
## rivals, and a top three place opens the next cup. Any race can be run again: the better result counts.
## The last page is the Grand Final, a single race that opens once all five cups have been won.
## Kept on the phone after every race.

const POINTS := [10, 8, 6, 5, 4, 3, 2, 1]
const LAPS := 3
const GOOD := 3              # this place or better opens the next cup
const ME := "You"
const CUPS := 5
const FINAL := CUPS          # the page after the last cup

var path := "user://championship.cfg"
var runs := {}               # cup -> {"level", "car", "orders": a list of names in finishing order for each race run}
var best := {}               # cup -> {"place", "level"}: the best the cup has ever ended
var cup := 0
var round := 0               # the race being run, of `cup`


static func size(k: int) -> int:
	return Tracks.GROUPS[k][1].size()


static func title(k: int) -> String:
	return Tracks.GROUPS[k][0] + (" Cup" if k != FINAL else "")


static func track(k: int, n: int) -> String:
	return Tracks.GROUPS[k][1][n]


func load_book() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for k in Tracks.GROUPS.size():
		var name := "cup%d" % k
		var orders: Variant = cfg.get_value(name, "orders", [])
		if cfg.has_section_key(name, "car") and orders is Array and orders.size() <= size(k) and orders.all(func(o): return o is Array and ME in o):
			runs[k] = {"level": str(cfg.get_value(name, "level", "medium")), "car": str(cfg.get_value(name, "car")), "orders": orders}
			if not AIDriver.LEVELS.has(runs[k].level):
				runs[k].level = "medium"
		var place := int(cfg.get_value(name, "best", 0))
		if place > 0:
			best[k] = {"place": place, "level": str(cfg.get_value(name, "best_level", "medium"))}


func save_book() -> void:
	var cfg := ConfigFile.new()
	for k: int in runs:
		cfg.set_value("cup%d" % k, "car", runs[k].car)
		cfg.set_value("cup%d" % k, "level", runs[k].level)
		cfg.set_value("cup%d" % k, "orders", runs[k].orders)
	for k: int in best:
		cfg.set_value("cup%d" % k, "best", best[k].place)
		cfg.set_value("cup%d" % k, "best_level", best[k].level)
	cfg.save(path)


func is_open(k: int) -> bool:
	if k == 0 or runs.has(k) or best.has(k):
		return true
	return won() == CUPS if k == FINAL else best.has(k - 1) and best[k - 1].place <= GOOD


## How many of the five cups have been won outright, with any rivals.
func won() -> int:
	return range(CUPS).filter(func(k): return best.has(k) and best[k].place == 1).size()


func begin(k: int, level: String, car: String) -> void:
	runs[k] = {"level": level, "car": car, "orders": []}
	save_book()


func give_up(k: int) -> void:
	runs.erase(k)
	save_book()


func done(k: int) -> int:
	return runs[k].orders.size() if runs.has(k) else 0


func complete(k: int) -> bool:
	return done(k) == size(k)


## Your place in a race of the cup, or 0 if it has not been run.
func place_in(k: int, n: int) -> int:
	return runs[k].orders[n].find(ME) + 1 if n < done(k) else 0


static func points_for(place: int) -> int:
	return POINTS[place - 1] if place >= 1 and place <= POINTS.size() else 0


## The race just run, as names in finishing order. Returns true if it counts (a second go only does when it went better).
func record(order: Array) -> bool:
	var run: Dictionary = runs[cup]
	var opened := range(Tracks.GROUPS.size()).filter(is_open)
	if round < run.orders.size():
		if order.find(ME) > run.orders[round].find(ME):
			return false
		run.orders[round] = order
	else:
		run.orders.append(order)
	if complete(cup):
		var place := standing(cup)
		var hard := ["easy", "medium", "hard"]
		if not best.has(cup) or place < best[cup].place or (place == best[cup].place and hard.find(run.level) > hard.find(best[cup].level)):
			best[cup] = {"place": place, "level": run.level}
	var now := range(Tracks.GROUPS.size()).filter(func(k): return k not in opened and is_open(k))
	if not now.is_empty():
		just_opened = now[-1]
	save_book()
	return true


var just_opened := -1        # the cup, or the final, that the last race opened; the menu says so once


## [[name, points]...], the leader first. Level on points: whoever did better in the latest race is ahead.
func table(k: int) -> Array:
	var sum := {}
	if not runs.has(k) or runs[k].orders.is_empty():
		return []
	for order: Array in runs[k].orders:
		for i in order.size():
			sum[order[i]] = sum.get(order[i], 0) + points_for(i + 1)
	var last: Array = runs[k].orders[-1]
	var rows := sum.keys().map(func(name): return [name, sum[name]])
	rows.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else last.find(a[0]) < last.find(b[0]))
	return rows


func standing(k: int) -> int:
	return table(k).find_custom(func(row): return row[0] == ME) + 1
