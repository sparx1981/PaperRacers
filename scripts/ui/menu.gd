class_name Menu
extends Control
## Title, pause and results cards. Buttons work by touch, mouse, keys and controller.

signal start(mode: String, level: String, laps: int)
signal resume
signal restart
signal quit_to_title
signal quality_changed(quality: String)

var mode := "race"
var level := "medium"
var laps := 3
var quality := "high"
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font_size = 28
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color("#efe3c8"), "hover": Color("#f6ecd6"), "pressed": Color("#e8b04a"), "focus": Color(0, 0, 0, 0)}[state]
		sb.border_color = Color("#c4302b") if state == "focus" else Color("#5a3d28")
		sb.set_border_width_all(5 if state == "focus" else 3)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(14)
		theme.set_stylebox(state, "Button", sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(c, "Button", Color("#2a1c12"))
	theme.set_color("font_color", "Label", Color("#2a1c12"))
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.97, 0.93, 0.83, 0.96)
	bg.border_color = Color("#5a3d28")
	bg.set_border_width_all(4)
	bg.set_corner_radius_all(14)
	bg.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", bg)
	centre.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	visible = true


func _label(text: String, size := 28) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)


func _button(text: String, parent: Node, pressed: Callable, on := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(190, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on:
		b.toggle_mode = true
		b.button_pressed = true
	b.pressed.connect(pressed)
	parent.add_child(b)
	return b


func _row(options: Array, current: Variant, chosen: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	for o: Array in options:
		_button(o[1], row, func():
			chosen.call(o[0])
			title(), o[0] == current)


func title() -> void:
	_clear()
	_label("PAPER RACERS", 56)
	_row([["race", "Race"], ["trial", "Time trial"]], mode, func(v): mode = v)
	if mode == "race":
		_row([["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]], level, func(v): level = v)
		_row([[1, "1 lap"], [3, "3 laps"], [5, "5 laps"]], laps, func(v): laps = v)
	else:
		_label("Race the see-through car: it is your best lap.", 24)
	_label("Scenery", 22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	for o: Array in [["low", "Low"], ["medium", "Medium"], ["high", "High"]]:
		var b := _button(o[1], row, func():
			quality = o[0]
			quality_changed.emit(o[0]), o[0] == quality)
		b.custom_minimum_size.y = 48
	_button("START", _box, func(): start.emit(mode, level, laps)).grab_focus()


func pause() -> void:
	_clear()
	_label("Paused", 44)
	_button("Carry on", _box, func(): resume.emit()).grab_focus()
	_button("Start again", _box, func(): restart.emit())
	_button("Main menu", _box, func(): quit_to_title.emit())


func results(heading: String, lines: Array) -> void:
	_clear()
	_label(heading, 44)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	_box.add_child(grid)
	for row: Array in lines:
		for cell in row:
			var l := Label.new()
			l.text = str(cell)
			l.add_theme_font_size_override("font_size", 26)
			grid.add_child(l)
	_button("Race again", _box, func(): restart.emit()).grab_focus()
	_button("Main menu", _box, func(): quit_to_title.emit())
