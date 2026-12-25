class_name PaintShop
extends Control
## The right-hand side and the foot of the paint shop page: tabs for colours, patterns, numbers and stickers, and the
## three designs of the car. The car itself stands on the ramp to the left (`preview`).

const TABS := [["colour", "Colours"], ["pattern", "Pattern"], ["number", "Number"], ["sticker", "Stickers"]]
const ROW := 478.0

static var tab := "colour"
static var part := "body"
static var place := "roof"

var _menu: Menu
var _preview: CarPreview
var _id := ""
var _inside: VBoxContainer
var _foot: HBoxContainer
var _say: Label
var _hold := ""          # what the outline goes back to when the page has been drawn again
var _sure := false


func _init(menu: Menu, preview: CarPreview) -> void:
	_menu = menu
	_preview = preview
	_id = menu.car_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var info := Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	info.offset_left = -588
	info.offset_right = -Menu.EDGE
	info.offset_top = -334
	info.offset_bottom = 234
	add_child(info)
	for look: Array in [["board", {"cut": 16.0, "tilt": 0.006}, 0], ["paper", {"cut": 14.0, "tilt": -0.004, "margins": Vector4(22, 18, 22, 14)}, 16]]:
		var sheet := PanelContainer.new()
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.add_theme_stylebox_override("panel", TornBox.make(look[0], look[1]))
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, look[2])
		info.add_child(sheet)
		if look[2] > 0:
			_inside = VBoxContainer.new()
			_inside.add_theme_constant_override("separation", 12)
			sheet.add_child(_inside)
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 10)
	add_child(_foot)
	_foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_foot.offset_left = Menu.EDGE + 172
	_foot.offset_top = -98
	_foot.offset_bottom = -30


func _ready() -> void:
	_hold = "tab " + tab
	_preview.show_car(_car())
	_fill()


func portrait() -> Image:
	return await _preview.portrait()


func _car() -> Dictionary:
	return PaintJob.painted(Roster.by_id(_id))


func next_tab(by: int) -> void:
	var at := TABS.find_custom(func(t): return t[0] == tab)
	tab = TABS[posmod(at + by, TABS.size())][0]
	_hold = "tab " + tab
	_fill()


func _change(key: String, to: Variant) -> void:
	if not PaintJob.change(_id, key, to):
		_fill("All three designs are in use. Pick one below to change it.")
		return
	_preview.show_car(_car(), false)
	_fill()


func _button(text: String, named: String, what: Callable, wide: float, on := false, tall := 52.0, letters := 21) -> Button:
	var b := _menu._button(text, func():
		_hold = named
		_sure = _sure and named == "wipe"
		what.call(), wide, on)
	b.custom_minimum_size.y = tall
	b.add_theme_font_size_override("font_size", letters)
	if named == _hold:
		b.grab_focus.call_deferred()
	return b


func _row(gap := 10) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	_inside.add_child(r)
	return r


func _grid(columns: int, gap := 8) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap + 2)
	_inside.add_child(g)
	return g


func _fill(say := "") -> void:
	for box: Node in [_inside, _foot]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var tabs := _row(8)
	for t: Array in TABS:
		tabs.add_child(_button(t[1], "tab " + t[0], func():
			tab = t[0]
			_fill(), (ROW - 24.0) / 4.0, t[0] == tab, 52.0, 20))
	_inside.add_child(TornBox.Strip.new(8))
	match tab:
		"colour": _colours()
		"pattern": _patterns()
		"number": _numbers()
		"sticker": _stickers()
	_say = _menu._note(say)
	_say.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_say.custom_minimum_size.y = 26
	_inside.add_child(_say)
	if say == "":
		_say.text = _hint()
	_feet()


func _hint() -> String:
	match tab:
		"colour": return {"accent": "The stripes, the bumpers and wing, and the pattern's first colour.", "stripe": "The stripe along the doors and the pattern's second colour."}.get(part, "")
		"number": return "Where there is a sticker there is no number."
		"sticker": return "The arrows turn the sticker. Draw a finger over the car to see its other side." if PaintJob.open_ones().size() == PaintJob.PRIZES.size() else "Win races and cups for the ones in grey."
	return "" if PaintJob.open_ones().size() == PaintJob.PRIZES.size() else "The colours are those of the two stripes. Win races and cups for the ones in grey."


## The works' own car, the three designs, and starting one afresh.
func _feet() -> void:
	var now := PaintJob.slot(_id)
	for k in PaintJob.SLOTS + 1:
		var used := k == 0 or PaintJob.is_used(_id, k)
		var b := _button("Original" if k == 0 else "Design %d" % k, "slot%d" % k, func():
			PaintJob.choose(_id, k)
			_preview.show_car(_car(), false)
			_fill("" if used else "An empty design. Everything you change is kept here."), 124.0, k == now, 68.0, 20)
		if not used and k != now:
			b.modulate = Color(1, 1, 1, 0.75)
		_foot.add_child(b)
	if now > 0 and PaintJob.is_used(_id, now):
		_foot.add_child(_button("Sure?" if _sure else "Clear", "wipe", func():
			if _sure:
				PaintJob.wipe(_id)
				_preview.show_car(_car(), false)
			_sure = not _sure
			_fill("Tap again to clear design %d." % now if _sure else ""), 100.0, false, 68.0, 20))


func _colours() -> void:
	var car := _car()
	var parts := PaintJob.PARTS.keys()
	if not has_roof(car):
		parts.erase("roof")
		if part == "roof":
			part = "body"
	var row := _row(6)
	for p: String in parts:
		row.add_child(_button(PaintJob.PARTS[p], "part " + p, func():
			part = p
			_fill(), (ROW - 6.0 * (parts.size() - 1)) / parts.size(), p == part, 50.0, 16))
	var g := _grid(6)
	var mine: Dictionary = PaintJob.design(_id)
	for c: String in PaintJob.COLOURS:
		var b := _tile("colour " + c, _change.bind(part, Color(c)), Vector2(73, 57), mine.has(part) and Color(c).is_equal_approx(mine[part]), {"face": Color(c)})
		g.add_child(b)
	_inside.add_child(_button("As it was", "as it was", _change.bind(part, null), 200.0, not mine.has(part), 46.0, 18))
	_inside.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


static func has_roof(car: Dictionary) -> bool:
	return car.style != "buggy" and not CarModel.Concepts.handles(car.style)


func _tile(named: String, what: Callable, big: Vector2, on: bool, look := {}) -> Button:
	var b := _button("", named, what, big.x, false, big.y)
	_menu._dress(b, "paper", {"cut": 6.0, "card": on, "kerb": on}.merged(look))
	return b


func _patterns() -> void:
	var car := _car()
	var now: String = car.get("pattern", "sweep")
	var g := _grid(4)
	for id: String in Paintwork.choices(car):
		g.add_child(_choice(id, func(): _change("pattern", null if id == "sweep" else id), Vector2(113, 82), id == now, car))


func _choice(id: String, what: Callable, big: Vector2, on: bool, car: Dictionary) -> Button:
	var open := PaintJob.is_open(id)
	var b := _tile("pick " + id, what if open else func(): _fill("%s: %s" % [PaintJob.title_of(id), PaintJob.how(id)]), big, on)
	var art := Art.new(id, car, not open)
	b.add_child(art)
	return b


func _numbers() -> void:
	var now := PaintJob.number(_car())
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", TornBox.make("paper", {"card": true, "cut": 12.0}))
	plate.custom_minimum_size = Vector2(260, 190)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := _menu._big(str(now), 150)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(l)
	_inside.add_child(plate)
	var row := _row(12)
	for by: int in [-10, -1, 1, 10]:
		row.add_child(_button("%s%d" % ["+" if by > 0 else "−", absi(by)], "by %d" % by, func(): _change("number", posmod(now + by - 1, 99) + 1), (ROW - 36.0) / 4.0, false, 68.0, 28))


func _stickers() -> void:
	var car := _car()
	var where := spots(car)
	if not place in where:
		place = where[0]
	var row := _row(8)
	for p: String in where:
		row.add_child(_button(Paintwork.PLACES[p], "place " + p, func():
			place = p
			_fill(), (ROW - 8.0 * (where.size() - 1)) / where.size(), p == place, 50.0, 18))
	var now: String = car.get("on_" + place, "")
	var g := _grid(6)
	g.add_child(_choice("", func(): _change("on_" + place, null), Vector2(73, 74), now == "", car))
	for id: String in Stickers.NAMES:
		g.add_child(_choice(id, func(): _change("on_" + place, id), Vector2(73, 74), id == now, car))
	var turn: int = car.get("turn_" + place, 0)
	var turns := _row(8)
	for by: int in [-90, -15, 0, 15, 90]:      # the middle one says how far it is turned, and puts it straight
		var to := posmod(turn + by, 360) if by != 0 else 0
		var b := _button("" if by != 0 else "%d°" % turn, "turn by %d" % by, _change.bind("turn_" + place, to if to > 0 else null), (ROW - 32.0) / 5.0, false, 50.0, 22)
		if by != 0:
			b.add_child(Turn.new(by))
		b.disabled = now == ""
		turns.add_child(b)
	if now == "":
		turns.modulate = Color(1, 1, 1, 0.4)


## A bent arrow and how many degrees it stands for.
class Turn:
	extends Control
	var _by := 0

	func _init(by: int) -> void:
		_by = by
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var way := signf(_by)
		var c := Vector2(size.x * 0.5 + 20.0 * way, size.y * 0.5 + 3.0)
		var bow := PackedVector2Array()
		for i in 13:
			var a := lerpf(-2.7, 0.0, i / 12.0)
			bow.append(c + Vector2(cos(a) * way, sin(a)) * 11.0)
		draw_polyline(bow, TornBox.KERB, 5.0, true)
		var tip := c + Vector2(11.0 * way, 0.0)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-8, -1), tip + Vector2(8, -1), tip + Vector2(0, 9)]), TornBox.KERB)
		draw_string(PaperCraft.font("cond", 900), Vector2(c.x - 28.0 * way - 20.0, size.y * 0.5 + 7.0), "%d°" % absi(_by), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 20, Color("#2c231f"))


## Where this car has a panel a sticker will go on.
static func spots(car: Dictionary) -> Array:
	return Paintwork.PLACES.keys().filter(func(p): return not p in Paintwork.NO_ROOM.get(car.style, ["roof"] if str(car.style).begins_with("concept_") else []))


## What is on a tile: a pattern in the car's own colours, or a sticker.
class Art:
	extends Control
	var _id := ""
	var _car: Dictionary
	var _shut := false

	func _init(id: String, car: Dictionary, shut: bool) -> void:
		_id = id
		_car = car
		_shut = shut
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		if shut:
			modulate = Color(1, 1, 1, 0.38)

	func _draw() -> void:
		var pattern := Paintwork.NAMES.has(_id)
		var text: String = Paintwork.title(_id, _car) if pattern else Stickers.NAMES.get(_id, "None")
		var font := PaperCraft.font("cond", 800)
		var letters := 14 if pattern else 12
		var wide := font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		if wide > size.x:
			letters = int(letters * size.x / wide)
		draw_string(font, Vector2(0, size.y - 2), text.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, letters, Color("#2c231f"))
		var r := Rect2(0, 0, size.x, size.y - 18)
		if pattern:
			if Paintwork.OWN.has(_id) and Paintwork.Liveries.has(_car.style):
				_car = Paintwork.Liveries.dressed(Roster.by_id(_car.id), Paintwork.OWN[_id])      # in the colours it comes in
			draw_rect(r, _car.body)
			var half := Vector2(0.8, 0.8 * r.size.x / r.size.y)      # lying on its side: the nose to the right
			for s: Array in _shapes(half):
				var p := PackedVector2Array()
				for v: Vector2 in s[0]:
					p.append(r.get_center() + Vector2(-v.y, v.x) * r.size.y * 0.5 / half.x)
				for q in Geometry2D.intersect_polygons(p, PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)])):
					if q.size() > 2 and not Geometry2D.triangulate_polygon(q).is_empty():
						draw_colored_polygon(q, s[1])
		elif _id == "":
			draw_line(r.get_center() + Vector2(-14, 14), r.get_center() + Vector2(14, -14), Color("#b89f76"), 5.0, true)
		else:
			var big := minf(r.size.x, r.size.y) * 1.02
			for s: Array in Stickers.layers(_id):
				var p := PackedVector2Array()
				for v: Vector2 in s[0]:
					p.append(r.get_center() + Vector2(v.x, -v.y) * big)
				draw_colored_polygon(p, s[1] if s[1] != Stickers.WHITE else Color("#d9c7a6"))

	func _shapes(half: Vector2) -> Array:
		var one: Color = _car.accent
		if _car.has("look"):
			return _own()
		match _id:
			"plain": return []
			"sweep": return [[Paintwork._box(-0.25, -9, 0.25, 9), one]]
			"twins": return [[Paintwork._box(-0.4, -9, -0.14, 9), one], [Paintwork._box(0.14, -9, 0.4, 9), one]]
			"safari": return [[Paintwork._box(-0.5, -9, 0.5, 9), one]]
		return Paintwork.pattern_top(_id, half, one, _car.stripe)

	## A concept car's own design from above. What is pushed through from the side shows along both flanks, or right across.
	func _own() -> Array:
		var out: Array = []
		for shape: Paintwork.Liveries.Cut in Paintwork.Liveries.shapes(_car):
			if shape.axis == 1:
				out.append([PackedVector2Array(shape.outline.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y) * 0.62)), shape.colour])
			else:
				var ends := shape.outline.map(func(p: Vector2) -> float: return p.x * 0.62)
				var x0 := maxf(shape.box.position.x, -2.0) * 0.62
				var x1 := minf(shape.box.end.x, 2.0) * 0.62
				out.append([Paintwork._box(x0, -float(ends.max()), x1, -float(ends.min())), shape.colour])
		return out
