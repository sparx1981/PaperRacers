class_name Menu
extends Control
## Paper Rally's menus: cream card pages over the live race. Works by touch, mouse, keys and controller.

signal start(mode: String, level: String, laps: int)
signal resume
signal restart
signal quit_to_title
signal quality_changed(quality: String)
signal popup_changed(style: String)
signal car_sound_changed(which: String)
signal car_changed(id: String)

var mode := "race"
var level := "medium"
var laps := 3
var quality := "high"
var popup := "normal"
var car_sound := "original"
var track_id := "lake"
var weather := "clear"   # the track's own to begin with
var night := false
var car_id := "comet"
var mat: Material
var sfx: Sfx

var _back := Callable()
var showing_art := false    # the title picture covers the screen, so the race behind need not be drawn
var _waiting := false       # for the first tap


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = PaperTheme.get_theme()


## Go back one page. False when there is nowhere to go back to.
func back() -> bool:
	if not _back.is_valid():
		return false
	_back.call()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if visible and _waiting and event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_started()
		return
	if visible and event.is_action_pressed("ui_cancel") and back():
		get_viewport().set_input_as_handled()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_back = Callable()
	showing_art = false
	_waiting = false
	visible = true


func _margin(sides := 40, ends := 24) -> VBoxContainer:
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		mc.add_theme_constant_override("margin_" + side, sides)
	for side in ["top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, ends)
	add_child(mc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	mc.add_child(v)
	return v


## A headed page with a Back button along the bottom. Returns the middle and the bottom bar.
func _page(title_text: String, back_to: Callable) -> Array:
	_clear()
	_back = back_to
	var shade := ColorRect.new()
	shade.color = Color(0.23, 0.13, 0.05, 0.18)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var v := _margin()
	var head := PaperTheme.plate(title_text, 34)
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(head)
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	v.add_child(content)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	v.add_child(bar)
	if back_to.is_valid():
		bar.add_child(_button("Back", back_to, 180))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	return [content, bar]


## Paper Rally's buttons: cream card, or the red folded one for a screen's main action.
func _button(text: String, cb: Callable, min_w := 0.0, on := false, primary := false) -> Button:
	var b := PaperButton.new()
	b.text = text.to_upper()
	b.primary = primary
	b.active = on
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(min_w, 60)
	b.pressed.connect(func():
		if sfx:
			sfx.play("click", -6.0)
		cb.call())
	return b


## The card folds up from its bottom edge with a springy overshoot (Paper Rally's pop-up).
func _pop_in(node: Control, delay: float) -> void:
	node.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(node):
		return
	node.pivot_offset = Vector2(node.size.x * 0.5, node.size.y)
	node.scale = Vector2(0.94, 0.02)
	node.rotation = -0.03
	var t := node.create_tween().set_parallel(true)
	t.tween_property(node, "modulate:a", 1.0, 0.18).set_delay(delay)
	t.tween_property(node, "scale", Vector2.ONE, 0.55).set_delay(delay).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "rotation", 0.0, 0.5).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The first screen: the picture and "Tap to start". A tap anywhere goes on to the main menu.
func tap_screen() -> void:
	_clear()
	showing_art = true
	_waiting = true
	add_child(TitleArt.new(true))
	var all := Button.new()
	all.flat = true
	all.focus_mode = Control.FOCUS_NONE
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		all.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	all.pressed.connect(_started)
	add_child(all)


func _started() -> void:
	if sfx:
		sfx.play("click", -6.0)
	title()


func title() -> void:
	_clear()
	showing_art = true
	add_child(TitleArt.new(false))
	var v := _margin(48, 24)
	v.alignment = BoxContainer.ALIGNMENT_END    # below the painted title
	var tray := PanelContainer.new()
	tray.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tray.add_theme_stylebox_override("panel", PaperBox.make(Color("#4a3b2c"), Color("#2c2018"), {"radius": 8.0, "shadow": 1.2, "light": 0.5, "margins": Vector4(8, 8, 8, 8)}))
	v.add_child(tray)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tray.add_child(tv)
	var ribbon := PaperBox.make(PaperCraft.RED, PaperCraft.RED_DARK, {"radius": 6.0, "fold": 16.0, "flap": Color("#f08a74"), "shadow": 0.5, "light": 0.8})
	var plain := PaperTheme.card(PaperTheme.CREAM, PaperTheme.EDGE, 3, 1)
	var first: Button = null
	for item: Array in [["Race", func():
			mode = "race"
			car_select()], ["Time Trial", func():
			mode = "trial"
			car_select()], ["Settings", settings], ["Quit", func(): get_tree().quit()]]:
		var b := _button(item[0], item[1], 360)
		b.custom_minimum_size.y = 58
		b.add_theme_stylebox_override("normal", plain)
		for state in ["pressed", "hover", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(state, ribbon)
		for colour in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(colour, Color("#f7f0e0"))
		b.add_theme_color_override("font_color", PaperTheme.INK)
		b.add_theme_font_size_override("font_size", 30)
		tv.add_child(b)
		if first == null:
			first = b
	_pop_in(tray, 0.05)
	first.grab_focus.call_deferred()


func settings() -> void:
	var page := _page("Settings", title)
	var content: VBoxContainer = page[0]
	var sub := PaperTheme.strip("Graphics: scenery, weather and effects", 24)
	sub.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	content.add_child(row)
	for o: Array in [["low", "Low"], ["medium", "Medium"], ["high", "High"]]:
		var b := _button(o[1], func():
			quality = o[0]
			quality_changed.emit(o[0]), 200, o[0] == quality)
		row.add_child(b)
		if o[0] == quality:
			b.grab_focus.call_deferred()
	var how := PaperTheme.strip("Pop-up scenery", 24)
	how.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(how)
	var styles := HBoxContainer.new()
	styles.add_theme_constant_override("separation", 14)
	content.add_child(styles)
	for o: Array in [["normal", "Normal"], ["bouncy", "Big bouncy"]]:
		styles.add_child(_button(o[1], func(): popup_changed.emit(o[0]), 240, o[0] == popup))
	var engines := PaperTheme.strip("Car sounds (Rally: from Trollvei 84 by @matthewabides, CC BY 4.0)", 24)
	engines.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(engines)
	var sounds := HBoxContainer.new()
	sounds.add_theme_constant_override("separation", 14)
	content.add_child(sounds)
	for o: Array in [["original", "Original"], ["rally", "Rally (test)"]]:
		sounds.add_child(_button(o[1], func(): car_sound_changed.emit(o[0]), 240, o[0] == car_sound))


func car_select() -> void:
	var page := _page("Choose your car  -  %s" % ("Race" if mode == "race" else "Time Trial"), title)
	var content: VBoxContainer = page[0]
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	content.add_child(row)
	var preview := CarPreview.new()
	preview.mat = mat
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(preview)
	var info := PaperSheet.new(8)
	info.deco = PaperSheet.Deco.CLIP
	info.stack = false
	info.custom_minimum_size.x = 500
	row.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	info.add_child(iv)
	var name_l := Label.new()
	name_l.add_theme_font_override("font", PaperCraft.font("cond", 900))
	name_l.add_theme_font_size_override("font_size", 34)
	var name_wrap := PanelContainer.new()
	name_wrap.add_theme_stylebox_override("panel", PaperBox.make(PaperTheme.CREAM, PaperTheme.EDGE, {"radius": 3.0, "shadow": 0.5, "margins": Vector4(16, 2, 16, 4)}))
	name_wrap.add_child(name_l)
	iv.add_child(name_wrap)
	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 17)
	desc.custom_minimum_size = Vector2(430, 70)
	iv.add_child(desc)
	var bars := {}
	for stat in [["Top speed", "top"], ["Acceleration", "accel"], ["Grip", "grip"], ["Handling", "steer"], ["Off road", "offroad"]]:
		var l := Label.new()
		l.text = String(stat[0]).to_upper()
		l.add_theme_font_override("font", PaperCraft.font("cond", 800))
		l.add_theme_font_size_override("font_size", 15)
		iv.add_child(l)
		var sb := StatBar.new()
		sb.custom_minimum_size = Vector2(430, 12)
		iv.add_child(sb)
		bars[stat[1]] = sb
	var cars := Roster.cars()
	var refresh := func():
		var c := Roster.by_id(car_id)
		name_l.text = String(c["name"]).to_upper()
		desc.text = "%s  -  %s drive\n%s" % [c["class"], {"rwd": "Rear", "fwd": "Front", "awd": "Four-wheel"}[c["drive"]], c["desc"]]
		for k in bars.keys():
			# Scaled between the weakest and strongest car in the garage.
			var values := cars.map(func(other): return float(Roster.handling(other.id)[k]))
			bars[k].value = 0.08 + 0.92 * inverse_lerp(values.min(), values.max(), float(Roster.handling(car_id)[k]))
			bars[k].queue_redraw()
		preview.show_car(c)
	var step := func(dir: int):
		var i := cars.find(Roster.by_id(car_id))
		car_id = cars[posmod(i + dir, cars.size())].id
		car_changed.emit(car_id)
		refresh.call()
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	iv.add_child(nav)
	nav.add_child(_button("<", func(): step.call(-1), 90))
	nav.add_child(_button(">", func(): step.call(1), 90))
	var go := _button("Select", func():
		track_select(), 220, false, true)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(go)
	refresh.call()
	go.grab_focus.call_deferred()


## One card per circuit: its picture, a map and a line about it.
func track_select() -> void:
	var page := _page("Choose your track", car_select)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	page[0].add_child(row)
	for id: String in Tracks.LIST:
		var def: Dictionary = Tracks.LIST[id]
		var card := _button("", func():
			track_id = id
			weather = def.weather
			night = false
			race_setup(), 0, id == track_id)
		card.custom_minimum_size = Vector2(500, 420)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
		v.add_theme_constant_override("separation", 6)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := TrackCard.new()
		pic.def = def
		pic.photo = load("res://assets/tracks/%s.jpg" % id)
		pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(pic)
		for line: Array in [[String(def.name).to_upper(), 36, 900], [def.blurb, 20, 500]]:
			var l := Label.new()
			l.text = line[0]
			l.add_theme_font_size_override("font_size", line[1])
			if line[2] == 900:
				l.add_theme_font_override("font", PaperCraft.font("cond", 900))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		card.add_child(v)
		row.add_child(card)
		if id == track_id:
			card.grab_focus.call_deferred()


## Shown while another circuit is put together.
func building(track_name: String) -> void:
	_clear()
	showing_art = true
	add_child(TitleArt.new(false))
	var v := _margin()
	v.alignment = BoxContainer.ALIGNMENT_END
	var note := PaperTheme.plate("Unfolding %s..." % track_name, 34)
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(note)


func race_setup() -> void:
	var page := _page("Race" if mode == "race" else "Time Trial", track_select)
	var content: VBoxContainer = page[0]
	if mode == "race":
		var sub := PaperTheme.strip("Choose your rivals", 22)
		sub.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		content.add_child(sub)
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 30)
		content.add_child(row)
		var i := 0
		for o: Array in [["easy", "Easy", "Gentle rivals. Time to learn the jumps."], ["medium", "Medium", "A proper race. One mistake costs places."], ["hard", "Hard", "Fast and tidy. You will need every metre."]]:
			var card := _button("", func():
				level = o[0]
				race_setup(), 320, o[0] == level)
			card.custom_minimum_size = Vector2(320, 170)
			card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var iv := VBoxContainer.new()
			iv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
			iv.alignment = BoxContainer.ALIGNMENT_CENTER
			iv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for line: Array in [[o[1], 46], [o[2], 21]]:
				var l := Label.new()
				l.text = line[0]
				l.add_theme_font_size_override("font_size", line[1])
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.mouse_filter = Control.MOUSE_FILTER_IGNORE
				iv.add_child(l)
			card.add_child(iv)
			row.add_child(card)
			i += 1
		var lap_row := HBoxContainer.new()
		lap_row.alignment = BoxContainer.ALIGNMENT_CENTER
		lap_row.add_theme_constant_override("separation", 14)
		content.add_child(lap_row)
		for n: int in [1, 3, 5]:
			lap_row.add_child(_button("%d lap%s" % [n, "" if n == 1 else "s"], func():
				laps = n
				race_setup(), 170, n == laps))
	var sub := PaperTheme.strip("Weather  (%s is usually %s)" % [Tracks.by_id(track_id).name, String(Weather.KINDS[Tracks.by_id(track_id).weather].name).to_lower()], 22)
	sub.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(sub)
	var sky := HBoxContainer.new()
	sky.alignment = BoxContainer.ALIGNMENT_CENTER
	sky.add_theme_constant_override("separation", 12)
	content.add_child(sky)
	for k: String in Weather.KINDS:
		sky.add_child(_button(Weather.KINDS[k].name, func():
			weather = k
			race_setup(), 150, k == weather))
	var gap := Control.new()
	gap.custom_minimum_size.x = 30
	sky.add_child(gap)
	for dark: bool in [false, true]:
		sky.add_child(_button("Night" if dark else "Day", func():
			night = dark
			race_setup(), 150, dark == night))
	var go := _button("Start", func(): start.emit(mode, level, laps), 260, false, true)
	page[1].add_child(go)
	go.grab_focus.call_deferred()


func _card() -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PaperSheet.new(18)
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	_pop_in(panel, 0.0)
	return v


func _heading(v: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", PaperCraft.font("cond", 900))
	l.add_theme_font_size_override("font_size", 46)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)


func pause() -> void:
	_clear()
	_back = func(): resume.emit()
	var v := _card()
	_heading(v, "Paused")
	var on := _button("Carry on", func(): resume.emit(), 320, false, true)
	v.add_child(on)
	v.add_child(_button("Start again", func(): restart.emit(), 320))
	v.add_child(_button("Main menu", func(): quit_to_title.emit(), 320))
	on.grab_focus.call_deferred()


func results(heading: String, lines: Array) -> void:
	_clear()
	_back = func(): quit_to_title.emit()
	var v := _card()
	_heading(v, heading)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	v.add_child(grid)
	for row: Array in lines:
		for cell in row:
			var l := Label.new()
			l.text = str(cell)
			grid.add_child(l)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	v.add_child(buttons)
	var again := _button("Race again", func(): restart.emit(), 260, false, true)
	buttons.add_child(again)
	buttons.add_child(_button("Main menu", func(): quit_to_title.emit(), 240))
	again.grab_focus.call_deferred()


class StatBar:
	extends Control
	var value := 0.5

	func _draw() -> void:
		draw_style_box(PaperTheme.box(Color("#e2d2b2"), PaperTheme.EDGE, 2, 5, 0), Rect2(Vector2.ZERO, size))
		var sb := StyleBoxFlat.new()
		sb.bg_color = PaperTheme.ACCENT
		sb.set_corner_radius_all(3)
		draw_style_box(sb, Rect2(Vector2(3, 3), Vector2((size.x - 6) * value, size.y - 6)))


## A photograph of a circuit with its map in the corner.
class TrackCard:
	extends Control
	var def: Dictionary
	var photo: Texture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		var frame := Vector2(photo.get_size())
		var k := maxf(size.x / frame.x, size.y / frame.y)
		draw_texture_rect(photo, Rect2((size - frame * k) * 0.5, frame * k), false)
		var pts := PackedVector2Array()
		var box := Rect2(def.verts[0][0], def.verts[0][1], 0, 0)
		for i in def.verts.size():
			var here := Vector2(def.verts[i][0], def.verts[i][1])
			var before: Array = def.verts[i - 1]
			var after: Array = def.verts[(i + 1) % def.verts.size()]
			var a := here.move_toward(Vector2(before[0], before[1]), def.verts[i][2])
			var b := here.move_toward(Vector2(after[0], after[1]), def.verts[i][2])
			for n in 7:   # round the corner
				var t := n / 6.0
				pts.append(a.lerp(here, t).lerp(here.lerp(b, t), t))
			box = box.expand(here)
		pts.append(pts[0])
		var pad := Rect2(size - Vector2(178, 138), Vector2(168, 128))
		draw_style_box(PaperTheme.box(PaperTheme.CREAM, PaperTheme.EDGE, 2, 4, 3), pad)
		var scale := minf(pad.size.x - 28.0, 200.0) / box.size.x
		scale = minf(scale, (pad.size.y - 28.0) / box.size.y)
		for i in pts.size():   # north up, as driven: x to the right, z up the page
			var q := (pts[i] - box.get_center()) * scale
			pts[i] = pad.get_center() + Vector2(q.x, -q.y)
		draw_polyline(pts, PaperTheme.INK, 7.0, true)
		draw_polyline(pts, PaperTheme.ACCENT, 3.5, true)
		draw_circle(pts[0], 5.0, PaperTheme.INK)
