class_name PaintJob
extends RefCounted
## The player's own designs: three for every car, kept on the phone, and what has been won for the paint shop.
## A design holds only what differs from the car as it left the works: colours "body", "roof", "accent", "stripe" and
## "wheels", "number", "pattern" (Paintwork.NAMES) and stickers "on_roof", "on_bonnet", "on_door" and "on_back" (Stickers.NAMES),
## each with a "turn_roof" and so on when it is not upright: degrees clockwise.

const SLOTS := 3
const COLOURS := ["#fbf7ec", "#efe3c8", "#b9b3a6", "#6f6c68", "#35302c", "#1f1d1c",
	"#c8302d", "#8a2230", "#e2763a", "#c8553d", "#f0a028", "#f5cb3c",
	"#c9d83a", "#6fa03c", "#2f7d4a", "#1f4a3a", "#2f8a8a", "#7fd0c4",
	"#6f9bb0", "#3f86d8", "#2f4f9a", "#6a4aa8", "#c85a9c", "#f0a8b8"]
const PARTS := {"body": "Body", "roof": "Roof", "accent": "Stripe 1", "stripe": "Stripe 2", "wheels": "Wheels"}
## What has to be won: so many races, or a cup. Anything not named here is there from the start.
const PRIZES := {"tiger": 1, "camo": 3, "waves": 6, "stars": 10, "harlequin": "cup0", "flames": "cup1", "splats": "cup3", "rays": "cup4",
	"pizza": 2, "rocket": 4, "snow": 8, "skull": 15, "crane": "cup0", "crab": "cup2", "cactus": "cup4", "crown": "cup5"}

static var path := "user://paint.cfg"
static var cups: Championship      # to see which have been won
static var wins := 0
static var _cars := {}             # id -> {"now": the design in use, 0 for the works', 1: {...}, 2: {...}, 3: {...}}


static func load_book(championship: Championship) -> void:
	cups = championship
	_cars = {}
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		wins = 0      # races won in cups before there was a paint shop count as well
		for run: Dictionary in cups.runs.values():
			wins += run.orders.filter(func(order): return order[0] == Championship.ME).size()
		return
	wins = maxi(int(cfg.get_value("won", "races", 0)), 0)
	for c: Dictionary in Roster.cars():
		var id: String = c.id
		if not cfg.has_section(id):
			continue
		var book := {"now": clampi(int(cfg.get_value(id, "now", 0)), 0, SLOTS)}
		for k in range(1, SLOTS + 1):
			book[k] = _sound(cfg.get_value(id, "design%d" % k, {}))
		if book.now > 0 and book[book.now].is_empty():
			book.now = 0
		_cars[id] = book


static func save_book() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("won", "races", wins)
	for id: String in _cars:
		cfg.set_value(id, "now", _cars[id].now)
		for k in range(1, SLOTS + 1):
			cfg.set_value(id, "design%d" % k, _cars[id][k])
	cfg.save(path)


## Only what this version knows, whatever the file says.
static func _sound(from: Variant) -> Dictionary:
	var out := {}
	if not from is Dictionary:
		return out
	for key: Variant in from:
		var is_ok := false
		if key in PARTS:
			is_ok = from[key] is Color
		elif key is String and key == "number":
			is_ok = from[key] is int and from[key] >= 1 and from[key] <= 99
		elif key is String and key == "pattern":
			is_ok = from[key] is String and Paintwork.NAMES.has(from[key])
		elif key is String and key.begins_with("on_") and Paintwork.PLACES.has(key.trim_prefix("on_")):
			is_ok = from[key] is String and Stickers.NAMES.has(from[key])
		elif key is String and key.begins_with("turn_") and Paintwork.PLACES.has(key.trim_prefix("turn_")):
			is_ok = from[key] is int and from[key] > 0 and from[key] < 360
		if is_ok:
			out[key] = from[key]
	return out


static func _book(id: String) -> Dictionary:
	if not _cars.has(id):
		_cars[id] = {"now": 0, 1: {}, 2: {}, 3: {}}
	return _cars[id]


static func slot(id: String) -> int:
	return _cars[id].now if _cars.has(id) else 0


static func is_used(id: String, k: int) -> bool:
	return _cars.has(id) and k > 0 and not _cars[id][k].is_empty()


static func choose(id: String, k: int) -> void:
	_book(id).now = k
	save_book()


## The design in use; empty for the works' own.
static func design(id: String) -> Dictionary:
	var mine: Dictionary = _cars[id][_cars[id].now] if slot(id) > 0 else {}
	var car := Roster.by_id(id)
	if Paintwork.OWN.get(mine.get("pattern", ""), 0) > 0 and Paintwork.Liveries.has(car.style):
		# A concept car's second and third designs come in their own colours, unless the player has chosen others.
		var own := Paintwork.Liveries.dressed(car, Paintwork.OWN[mine.pattern])
		return {"body": own.body, "accent": own.accent, "stripe": own.stripe}.merged(mine, true)
	return mine


## The car as the player has painted it.
static func painted(car: Dictionary) -> Dictionary:
	return car.merged(design(car.id), true)


static func number(car: Dictionary) -> int:
	return car.get("number", hash(car.id) % 90 + 1)


## Changes one thing about the design in use; null goes back to how the works had it. On the works' own car this starts
## the first design that is free. False when there is none.
static func change(id: String, key: String, to: Variant) -> bool:
	var book := _book(id)
	if book.now == 0:
		for k in range(1, SLOTS + 1):
			if book[k].is_empty():
				book.now = k
				break
		if book.now == 0:
			return false
	if to == null:
		book[book.now].erase(key)
	else:
		book[book.now][key] = to
	save_book()
	return true


static func wipe(id: String) -> void:
	var book := _book(id)
	if book.now > 0:
		book[book.now] = {}
		save_book()


# --- prizes ------------------------------------------------------------------------------------------------

static func is_open(id: String) -> bool:
	var need: Variant = PRIZES.get(id, 0)
	if need is int:
		return wins >= need
	var k := int(str(need).trim_prefix("cup"))
	return cups != null and cups.best.has(k) and cups.best[k].place == 1


static func how(id: String) -> String:
	var need: Variant = PRIZES.get(id, 0)
	if need is int:
		return "Win %d more %s to get this." % [need - wins, "race" if need - wins == 1 else "races"]
	var k := int(str(need).trim_prefix("cup"))
	return "Win the %s to get this." % Championship.title(k)


static func open_ones() -> Array:
	return PRIZES.keys().filter(is_open)


static func title_of(id: String) -> String:
	return Paintwork.NAMES[id] if Paintwork.NAMES.has(id) else Stickers.NAMES[id]


# --- pictures of painted cars ---------------------------------------------------------------------------------

static func _picture_path(id: String) -> String:
	return "user://painted/%s.png" % id


static func keep_picture(id: String, img: Image) -> void:
	img = img.get_region(img.get_used_rect())
	if img.is_empty():
		return
	img.resize(220, 220 * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("user://painted")
	img.save_png(_picture_path(id))


static func picture(id: String) -> Texture2D:
	if slot(id) > 0 and FileAccess.file_exists(_picture_path(id)):
		var img := Image.load_from_file(_picture_path(id))
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return load("res://assets/cars/%s.png" % id)


# --- rivals ------------------------------------------------------------------------------------------------------

static func _apart(a: Color, b: Color) -> float:
	var warm := (a.r + b.r) * 0.5
	var d := Vector3((a.r - b.r) * sqrt(2.0 + warm), (a.g - b.g) * 2.0, (a.b - b.b) * sqrt(3.0 - warm))
	return d.length()


## A rival in much the same paint as the player's own is given another colour, so it stays clear who is who.
static func keep_apart(stats: Dictionary, mine: Dictionary, taken: Array) -> void:
	if not mine.has("body") or _apart(stats.body, mine.body) > 0.45:
		return
	var best := 0.0
	var to: Color = stats.body
	for c: String in COLOURS:
		var far := minf(_apart(Color(c), mine.body), 1.2)
		for other: Color in taken:
			far = minf(far, _apart(Color(c), other) * 1.6)
		if far > best:
			best = far
			to = Color(c)
	stats["body"] = to
	if _apart(stats.accent, to) < 0.5:
		stats["accent"] = Color("#efe3c8") if to.get_luminance() < 0.4 else Color("#35302c")
