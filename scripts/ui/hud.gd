class_name Hud
extends Control
## What is shown while driving, as in Paper Rally: the time on a taped plate with a line of times below it, the place and
## the lap at the top right, a card for the bend or jump that comes next, a strip with every car's place round the lap,
## and speed and gear at the bottom. Everything that changes all the time is lettering or a picture that slides about: a
## shape drawn afresh every frame would have the phone's graphics driver set up new storage every time.

const GREEN := Color("#2f8a4f")
const RED := Color("#c23a2a")

var map: MiniMap
var fps: Label
var show_map := true
var miles := false
var show_cards := true
var _time: PanelContainer
var _sub: PanelContainer
var _gap: Label
var _place: PanelContainer
var _lap: PanelContainer
var _speed: PanelContainer
var _card: PaceNote
var _strip: Strip
var _big: PanelContainer
var _hint: PanelContainer
var _said := ""
var _hot := false
var _skip: Button              # while watching the rest of a knock-out race
var _seen: PanelContainer
signal skipped
var _note: PanelContainer      # which view, which station: a slip that goes again
var _note_way: Tween
var _notes: Array = []      # [lap distance where it starts, where it ends, kind, way (-1 left, 1 right), how sharp 1-6, hairpin]
var _track: Track


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = PaperTheme.get_theme()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_time = plate("0:00.00", 38, Vector2(214, 66))
	add_child(_time)
	_time.position = Vector2(20, 14)
	_sub = chip("", 22)
	add_child(_sub)
	_sub.position = Vector2(26, 86)
	_gap = _words("", 22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var said := _sub.get_child(0)
	_sub.remove_child(said)
	_sub.add_child(row)
	row.add_child(said)
	row.add_child(_gap)
	map = MiniMap.new()
	add_child(map)
	map.position = Vector2(20, 132)
	_place = _corner(plate("1/8", 40, Vector2(148, 70)), 92.0, 168.0)
	_lap = _corner(chip("LAP 1/3", 24), 172.0, 138.0)
	_note = _corner(chip("", 24), 226.0, 250.0)
	_note.visible = false
	_speed = plate("0 KM/H   1", 30, Vector2(258, 60))
	add_child(_speed)
	_speed.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_speed.position = Vector2(-129, -86) + Vector2(size.x * 0.5, size.y)
	_speed.offset_left = -129
	_speed.offset_right = 129
	_speed.offset_top = -86
	_speed.offset_bottom = -26
	_strip = Strip.new()
	add_child(_strip)
	_strip.anchor_left = 0.27
	_strip.anchor_right = 0.71
	_strip.offset_top = 8
	_strip.offset_bottom = 34
	_card = PaceNote.new()
	add_child(_card)
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.offset_left = -92
	_card.offset_right = 92
	_card.offset_top = 42
	_card.offset_bottom = 148
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.offset_bottom = -150
	_big = plate("", 84)
	middle.add_child(_big)
	_big.visible = false
	_seen = chip("", 26)
	add_child(_seen)
	_seen.anchor_left = 0.5
	_seen.anchor_right = 0.5
	_seen.anchor_top = 1.0
	_seen.anchor_bottom = 1.0
	_seen.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_seen.offset_top = -136
	_seen.offset_bottom = -96
	_skip = Button.new()
	_skip.text = "RESULTS"
	_skip.add_theme_font_override("font", PaperCraft.font("cond", 800))
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 28)
	add_child(_skip)
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.anchor_top = 1.0
	_skip.anchor_bottom = 1.0
	_skip.offset_left = -240
	_skip.offset_right = -28
	_skip.offset_top = -98
	_skip.offset_bottom = -28
	_skip.pressed.connect(func(): skipped.emit())
	watch("")
	fps = _words("", 18)
	fps.add_theme_color_override("font_color", Color("#fff6e6"))
	fps.add_theme_color_override("font_outline_color", Color("#2a1c12"))
	fps.add_theme_constant_override("outline_size", 8)
	add_child(fps)
	fps.position = Vector2(248, 24)


## A small cut-out label.
static func chip(text: String, points: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", PaperTheme.card(PaperTheme.CREAM, Color("#c4aa78"), 8, 4))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_words(text, points))
	return p


## A large one on torn paper, taped to a scrap of cardboard.
static func plate(text: String, points: int, least := Vector2.ZERO) -> PanelContainer:
	var p := PaperPlate.new()
	p.seed_v = points * 37 + int(least.x)
	p.custom_minimum_size = least
	p.add_child(_words(text, points))
	return p


static func _words(text: String, points: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", PaperCraft.font("cond", 800))
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", PaperCraft.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _corner(c: PanelContainer, top: float, wide: float) -> PanelContainer:
	add_child(c)
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.offset_left = -wide - 20.0
	c.offset_right = -20.0
	c.offset_top = top
	return c


static func _put(c: PanelContainer, text: String) -> void:
	var l := c.get_child(0) as Label
	if l.text != text:
		l.text = text


static func clock(t: float) -> String:
	return "--" if t == INF else "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]


# --- each frame ----------------------------------------------------------------------------------------------

func show_track(track: Track) -> void:
	_track = track
	map.show_track(track)
	_find_notes()


## The big card in the middle: the countdown, a new best. Nothing for an empty text.
func shout(text: String) -> void:
	if text == _said:
		return
	_said = text
	_big.visible = text != ""
	if text == "":
		return
	_put(_big, text)
	_big.reset_size()
	_big.pivot_offset = _big.size * Vector2(0.5, 1.0)      # it flips up about the crease at its foot
	_big.rotation = -0.25
	var tw := _big.create_tween()
	tw.tween_property(_big, "rotation", 0.03, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_big, "rotation", -0.015, 0.12)
	tw.tween_property(_big, "rotation", 0.0, 0.1)


## Out of the race and looking on: whose car this is, and a button to have done with it. Nothing for an empty name.
func watch(who: String) -> void:
	_seen.visible = who != ""
	_skip.visible = who != ""
	if who != "":
		_put(_seen, "WATCHING  %s" % who.to_upper())


## A few words under the buttons for a moment.
func note(text: String) -> void:
	_put(_note, text)
	_note.visible = true
	_note.modulate.a = 1.0
	if _note_way:
		_note_way.kill()
	_note_way = _note.create_tween()
	_note_way.tween_interval(1.7)
	_note_way.tween_property(_note, "modulate:a", 0.0, 0.3)
	_note_way.tween_callback(func(): _note.visible = false)


func drive(car: Car, race: Race, trial: bool, best: float) -> void:
	var p: Dictionary = race.player
	map.visible = show_map
	if show_map:
		map.show_cars(race)
	var lap_time := maxf(race.time - float(p.lap_start), 0.0)
	_place.visible = not trial
	if trial:
		_put(_time, clock(lap_time))
		_put(_lap, "LAP %d" % (int(p.laps) + 1))
		_line("BEST %s" % clock(best), "LAST %s" % clock(p.last) if p.last != INF else "", p.last <= best + 0.001)
	elif race.knockout:
		_put(_time, clock(maxf(race.time if p.finish == INF else p.finish, 0.0)))
		var left := race.entries.size()
		var at := race.position_of(p)
		_put(_place, "%d/%d" % [at, left if at <= left else Race.FIELD])
		var soon := ceili(race.knock_in())
		_put(_lap, "WINNER" if left < 2 else "LAST CAR OUT  0:%02d" % mini(soon, int(Race.EVERY)))
		var hot := left > 1 and soon <= 10
		if hot != _hot:
			_hot = hot
			(_lap.get_child(0) as Label).add_theme_color_override("font_color", RED if hot else PaperCraft.INK)
		# How far from trouble: ahead of the last car, or behind the one to be caught.
		var gap := ""
		if race.started() and at <= left and left > 1:
			var list := race.order()
			var other: Dictionary = list[left - 2 if at == left else left - 1]
			gap = "%d m" % absi(roundi(car.progress - other.car.progress))
		_line("" if p.has("out") else "YOU ARE LAST: CATCH UP" if at == left and left > 1 else "AHEAD OF LAST BY", gap, at < left)
		_sub.visible = gap != ""
	else:
		_put(_time, clock(maxf(race.time if p.finish == INF else p.finish, 0.0)))
		_put(_place, "%d/%d" % [race.position_of(p), race.entries.size()])
		_put(_lap, "LAP %d/%d" % [mini(int(p.laps) + 1, race.laps_total), race.laps_total])
		_line("LAP %s" % clock(lap_time), "LAST %s" % clock(p.last) if p.last != INF else "", p.last <= float(p.best) + 0.001)
	_put(_speed, "%d %s   %s" % [roundi(car.speed() * Car.PACE * Car.DISPLAY_KPH * (0.6214 if miles else 1.0)), "MPH" if miles else "KM/H", "R" if car.vel.dot(car.fwd()) < -0.5 else str(car.gear)])
	_strip.show_cars(race, _track.length)
	_card.visible = show_cards
	if show_cards:
		_card.show_note(_next(car.s), car.s, _track.length)


func _line(text: String, last: String, good: bool) -> void:
	var l := _sub.get_child(0).get_child(0) as Label
	if l.text != text:
		l.text = text
	_gap.visible = last != ""
	if _gap.text != last:
		_gap.text = last
		_gap.add_theme_color_override("font_color", GREEN if good else RED)
		_sub.reset_size()


# --- what is coming ------------------------------------------------------------------------------------------

func _find_notes() -> void:
	_notes.clear()
	var n := _track.pts.size()
	var step := _track.length / n
	var i := 0
	while i < n:
		var k := _track.curvature(i)
		if absf(k) < 0.012:
			i += 1
			continue
		var from := i
		var way := signf(k)
		var turned := 0.0
		var sharp := 0.0
		var flat := 0
		while i < n and flat < int(6.0 / step):
			k = _track.curvature(i) * way
			flat = 0 if k > 0.012 else flat + 1
			turned += maxf(k, 0.0) * step
			sharp = maxf(sharp, k)
			i += 1
			if k < -0.012:
				break
		if turned > 0.3:
			var r := 1.0 / sharp
			var grade := 1 if r < 13.5 else 2 if r < 18.5 else 3 if r < 25.0 else 4 if r < 34.0 else 5 if r < 48.0 else 6
			_notes.append([from * step, i * step, "bend", -way, mini(grade + (1 if turned < 0.75 else 0), 6), turned > 2.6 and r < 24.0])
	for j: Dictionary in _track.jumps:
		_notes.append([j.lip - j.ramp_len, j.lip + j.gap, "JUMP", 0.0, 0, false])
	for m: Vector2 in _track.mud:
		_notes.append([m.x, m.x + 6.0, "SAND" if _track.def.theme == "beach" else "MUD", 0.0, 0, false])
	for k: Dictionary in _track.ice:
		_notes.append([k.s - k.len, k.s, "ICE", 0.0, 0, false])
	if _track.tunnel.x >= 0.0:
		_notes.append([_track.tunnel.x, _track.tunnel.x + 6.0, "TUNNEL", 0.0, 0, false])
	_notes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


## The next thing within sight of the co-driver; the one being driven through until half way round it.
func _next(s: float) -> Array:
	var best: Array = []
	var near := 95.0
	for e: Array in _notes:
		var d := wrapf(float(e[0]) - s, -_track.length * 0.5, _track.length * 0.5)
		if d < -0.45 * (float(e[1]) - float(e[0])):
			continue
		if d < near:
			near = d
			best = e
	return best


## A co-driver's card: which way, and how sharp from 1 (slow) to 6 (flat out), or what the hazard is.
class PaceNote:
	extends Control
	var _note: Array = []
	var _far: Label
	var _number: Label
	var _name: Label

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		_number = Hud._words("", 50)
		_name = Hud._words("", 27)
		_far = Hud._words("", 19)
		for l: Label in [_number, _name, _far]:
			add_child(l)

	func show_note(e: Array, s: float, lap: float) -> void:
		if e.is_empty():
			visible = false
			return
		if e != _note:
			_note = e
			var bend: bool = e[2] == "bend"
			_number.visible = bend
			_name.visible = not bend
			var hot: bool = e[2] in ["JUMP", "ICE"] or bend and (e[5] or int(e[4]) <= 2)
			var ink := PaperTheme.ACCENT if hot else PaperCraft.INK
			if bend:
				_number.text = "HP" if e[5] else str(e[4])
				_number.add_theme_color_override("font_color", ink)
				_number.reset_size()
				_number.position = Vector2(size.x * (0.70 if e[3] > 0.0 else 0.30) - _number.size.x * 0.5, 4)
			else:
				_name.text = e[2]
				_name.add_theme_color_override("font_color", ink)
				_name.reset_size()
				_name.position = Vector2((size.x - _name.size.x) * 0.5, 44)
			queue_redraw()
		var d := maxi(int(wrapf(float(e[0]) - s, -lap * 0.5, lap * 0.5) / 5.0) * 5, 0)
		var words := "%d m" % d if d > 0 else "NOW"
		if _far.text != words:
			_far.text = words
			_far.reset_size()
			_far.position = Vector2((size.x - _far.size.x) * 0.5, size.y - 34.0)

	func _draw() -> void:
		draw_style_box(PaperTheme.card(PaperTheme.CREAM, Color("#c4aa78"), 10, 5), Rect2(Vector2.ZERO, size))
		if _note.is_empty():
			return
		var c := Vector2(size.x * 0.5, 34)
		if _note[2] == "bend":
			var d: float = _note[3]
			c = Vector2(size.x * (0.27 if d > 0.0 else 0.73), 44)
			var shape := PackedVector2Array([c + Vector2(-13 * d, 28), c + Vector2(3 * d, 28), c + Vector2(3 * d, 0), c + Vector2(11 * d, 0), c + Vector2(11 * d, 13), c + Vector2(32 * d, -6), c + Vector2(11 * d, -25), c + Vector2(11 * d, -13), c + Vector2(-13 * d, -13)])
			if _note[5]:      # doubles back on itself
				shape = PackedVector2Array([c + Vector2(-20 * d, 26), c + Vector2(-6 * d, 26), c + Vector2(-6 * d, -9), c + Vector2(8 * d, -9), c + Vector2(8 * d, 4), c + Vector2(-1 * d, 4), c + Vector2(15 * d, 26), c + Vector2(31 * d, 4), c + Vector2(22 * d, 4), c + Vector2(22 * d, -23), c + Vector2(-20 * d, -23)])
			if d < 0.0:
				shape.reverse()
			draw_colored_polygon(shape, PaperTheme.ACCENT if _note[5] or int(_note[4]) <= 2 else PaperCraft.INK)
			return
		match _note[2]:
			"JUMP":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-46, 13), c + Vector2(8, 13), c + Vector2(8, -13)]), PaperTheme.ACCENT)
				draw_arc(c + Vector2(28, 11), 20.0, PI * 1.05, PI * 1.85, 10, PaperCraft.INK, 4.0)
			"TUNNEL":
				draw_polyline(PackedVector2Array([c + Vector2(-34, 14), c + Vector2(-34, -6), c + Vector2(-22, -19), c + Vector2(22, -19), c + Vector2(34, -6), c + Vector2(34, 14)]), PaperCraft.INK, 5.0)
			_:
				var ink := Color("#6c84b0") if _note[2] == "ICE" else Color("#7a5230") if _note[2] == "MUD" else Color("#c99a4a")
				for row in 2:
					var wave := PackedVector2Array()
					for k in 13:
						wave.append(c + Vector2(-44.0 + k * 7.4, -8.0 + row * 14.0 + sin(k * 1.4 + row) * 4.5))
					draw_polyline(wave, ink, 5.0)


## The lap laid out straight, with a bead for every car.
class Strip:
	extends Control
	var _beads: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(PaperTheme.box(PaperTheme.CREAM, PaperTheme.EDGE, 2, 6, 3), Rect2(0, size.y * 0.32, size.x, size.y * 0.36))

	func show_cars(race: Race, lap: float) -> void:
		while _beads.size() < race.entries.size():
			var b := Bead.new()
			add_child(b)
			_beads.append(b)
		for k in _beads.size():
			var b: Bead = _beads[k]
			b.visible = k < race.entries.size()
			if not b.visible:
				continue
			var e: Dictionary = race.entries[k]
			var mine: bool = e == race.player
			b.dress(e.car.stats.body if not mine else PaperTheme.ACCENT, 20.0 if mine else 14.0)
			b.z_index = 1 if mine else 0
			b.position = Vector2(clampf(fposmod(e.car.s, lap) / lap, 0.0, 1.0) * size.x, size.y * 0.5) - b.size * 0.5


class Bead:
	extends Control
	var _ink := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func dress(ink: Color, wide: float) -> void:
		if ink == _ink and size.x == wide:
			return
		_ink = ink
		size = Vector2(wide, wide)
		queue_redraw()

	func _draw() -> void:
		var disc := MiniMap.disc()
		draw_texture_rect(disc, Rect2(Vector2.ZERO, size), false, PaperTheme.EDGE)
		draw_texture_rect(disc, Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0), false, _ink)
