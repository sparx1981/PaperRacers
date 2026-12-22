class_name Menu
extends Control
## Paper Rally's menus: cream card pages over the live race. Works by touch, mouse, keys and controller.

signal start(mode: String, level: String, laps: int)
signal resume
signal restart
signal quit_to_title
signal quality_changed(quality: String)
signal car_changed(id: String)

var mode := "race"
var level := "medium"
var laps := 3
var quality := "high"
var car_id := "comet"
var mat: Material
var sfx: Sfx

var _back := Callable()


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
	if visible and event.is_action_pressed("ui_cancel") and back():
		get_viewport().set_input_as_handled()


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_back = Callable()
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
	var head := PaperTheme.tag(title_text, 34)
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


func _button(text: String, cb: Callable, min_w := 0.0, on := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 60)
	if on:
		b.add_theme_stylebox_override("normal", PaperTheme.box(PaperTheme.CREAM_DOWN, PaperTheme.ACCENT, 4))
		b.add_theme_stylebox_override("hover", PaperTheme.box(PaperTheme.CREAM_DOWN, PaperTheme.ACCENT, 4))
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


func title() -> void:
	_clear()
	var v := _margin(48, 32)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var items: Array = [PaperTheme.tag("PAPER RACERS", 64), PaperTheme.tag("a cut-and-fold racing game", 22)]
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	items.append(gap)
	var race := _button("Race", func():
		mode = "race"
		car_select(), 360)
	items.append(race)
	items.append(_button("Time Trial", func():
		mode = "trial"
		car_select(), 360))
	items.append(_button("Settings", settings, 360))
	items.append(_button("Quit", func(): get_tree().quit(), 360))
	for i in items.size():
		var c: Control = items[i]
		c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(c)
		if c != gap:
			_pop_in(c, 0.04 * i)
	race.grab_focus.call_deferred()


func settings() -> void:
	var page := _page("Settings", title)
	var content: VBoxContainer = page[0]
	var sub := PaperTheme.tag("Scenery: how much pops up", 24)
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
	var info := PanelContainer.new()
	info.custom_minimum_size.x = 470
	row.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	info.add_child(iv)
	var name_l := Label.new()
	name_l.add_theme_font_size_override("font_size", 32)
	iv.add_child(name_l)
	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 18)
	desc.custom_minimum_size = Vector2(430, 92)
	iv.add_child(desc)
	var bars := {}
	for stat in [["Top speed", "top"], ["Acceleration", "accel"], ["Grip", "grip"], ["Handling", "steer"], ["Off road", "offroad"]]:
		var l := Label.new()
		l.text = stat[0]
		l.add_theme_font_size_override("font_size", 16)
		iv.add_child(l)
		var sb := StatBar.new()
		sb.custom_minimum_size = Vector2(430, 14)
		iv.add_child(sb)
		bars[stat[1]] = sb
	var cars := Roster.cars()
	var refresh := func():
		var c := Roster.by_id(car_id)
		name_l.text = c["name"]
		desc.text = "%s  -  %s drive\n%s" % [c["class"], {"rwd": "Rear", "fwd": "Front", "awd": "Four-wheel"}[c["drive"]], c["desc"]]
		for k in bars.keys():
			bars[k].value = clampf((float(c[k]) - 0.8) / 0.38 if k != "offroad" else float(c[k]), 0.05, 1.0)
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
		if mode == "race":
			race_setup()
		else:
			start.emit(mode, level, laps), 220)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(go)
	refresh.call()
	go.grab_focus.call_deferred()


func race_setup() -> void:
	var page := _page("Race", car_select)
	var content: VBoxContainer = page[0]
	var sub := PaperTheme.tag("Choose your rivals", 22)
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
		card.custom_minimum_size = Vector2(320, 240)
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
	var go := _button("Start", func(): start.emit(mode, level, laps), 240)
	page[1].add_child(go)
	go.grab_focus.call_deferred()


func _card() -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	_pop_in(panel, 0.0)
	return v


func _heading(v: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 44)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)


func pause() -> void:
	_clear()
	_back = func(): resume.emit()
	var v := _card()
	_heading(v, "Paused")
	var on := _button("Carry on", func(): resume.emit(), 320)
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
	var again := _button("Race again", func(): restart.emit(), 240)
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
