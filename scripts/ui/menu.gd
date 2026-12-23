class_name Menu
extends Control
## The menus, in torn paper on cardboard like the title picture. Works by touch, mouse, keys and controller.

const EDGE := 34.0    # from the sides of the screen

signal start(mode: String, level: String, laps: int)
signal resume
signal restart
signal quit_to_title
signal quality_changed(quality: String)
signal map_changed(on: bool)
signal cards_changed(on: bool)
signal glow_changed(on: bool)
signal jump_zoom_changed(on: bool)
signal pad_way_changed(to: int)
signal miles_changed(on: bool)
signal popups_changed(on: bool)
signal haptics_changed(on: bool, strength: float)
signal haptics_tried(what: String)
signal volume_changed(group: String, k: float)
signal volume_tried(group: String)
signal car_changed(id: String)

var mode := "race"
var level := "medium"
var laps := 3
var quality := "high"
var minimap := true
var bend_cards := true
var glow := true
var haptics := true
var jump_zoom := true
var miles := false
var popups := true
var haptic_strength := 0.7
var volumes := Mixer.NORMAL.duplicate()
var track_id := "lake"
var weather := "clear"   # the track's own to begin with
var night := false
var dusk := false       # starts at sunset and gets dark on the way
var car_id := "comet"
var mat: Material
var sfx: Sfx

var _back := Callable()
var showing_art := false    # the title picture covers the screen, so the race behind need not be drawn
var _tab := "look"          # the page of settings last open
var _waiting := false       # for the first tap
var _page_now := ""
var pad_feel: PadFeel

var _fresh := true          # this page has just been opened, rather than drawn again after a choice
var paused := false         # opened from the pause page: settings go back there, and the race stays behind them
var _touched := ""          # the line of choices last used, so keys and controllers carry on from there


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = PaperTheme.get_theme()


## Go back one page. False when there is nowhere to go back to.
func back() -> bool:
	if not _back.is_valid():
		return false
	_back.call()
	return true


## The outline round the chosen button is only wanted by people without a finger on the screen.
func _input(event: InputEvent) -> void:
	var keys := event is InputEventKey or event is InputEventJoypadButton
	if visible and keys != TornBox.show_ring and (keys or event is InputEventMouseButton or event is InputEventScreenTouch):
		TornBox.show_ring = keys
		var held := get_viewport().gui_get_focus_owner()
		if held:
			held.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _waiting and event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		_started()
		return
	if visible and _page_now == "Settings" and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var tabs := ["look", "sound", "shake", "pad", "more"]
		_tab = tabs[posmod(tabs.find(_tab) + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), tabs.size())]
		settings()
		get_viewport().set_input_as_handled()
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


## The picture behind a page. `garage` has the cardboard ramp for the chosen car to stand on.
func _backdrop(garage := false) -> void:
	showing_art = true
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/garage.jpg" if garage else "res://assets/ui/desk.jpg")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if garage:   # placed with the car in car_select()
		pic.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	add_child(pic)


func _shade() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.23, 0.13, 0.05, 0.3)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _big(text: String, font_size: int, colour := Color("#2c231f")) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", PaperCraft.font("big"))
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _text(text: String, font_size: int, weight := 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", PaperCraft.font("cond", weight))
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A page heading on torn paper, a little crooked, with an optional small tag hanging off it.
func _heading(text: String, note := "") -> void:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", TornBox.make("paper", {"card": true, "cut": 14.0, "margins": Vector4(30, 11, 34, 13)}))
	plate.add_child(_big(text, 46))
	plate.position = Vector2(EDGE, 24)
	plate.rotation = -0.028
	add_child(plate)
	if note != "":
		var tag := PanelContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_stylebox_override("panel", TornBox.make("paper", {"cut": 6.0, "margins": Vector4(22, 3, 22, 5)}))
		tag.add_child(_text(note.to_upper(), 21, 800))
		tag.rotation = -0.028
		add_child(tag)
		tag.position = Vector2(EDGE + plate.get_combined_minimum_size().x - tag.get_combined_minimum_size().x * 0.75, 92)


## A headed page with a Back button in the bottom corner.
func _page(title_text: String, back_to: Callable, note := "", garage := false) -> void:
	_fresh = title_text + note != _page_now
	_page_now = title_text + note
	if _fresh:
		_touched = ""
	_clear()
	_back = back_to
	if paused:
		_shade()
	else:
		_backdrop(garage)
	_heading(title_text, note)
	_corner(_button("Back", back_to, 150), false)


## Put a button in the bottom left or bottom right corner.
func _corner(b: Control, right: bool) -> void:
	add_child(b)
	var wide := b.custom_minimum_size
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT)
	b.offset_left = -EDGE - wide.x if right else EDGE
	b.offset_right = -EDGE if right else EDGE + wide.x
	b.offset_top = -30 - wide.y
	b.offset_bottom = -30


## The big red button that moves on.
func _go(text: String, cb: Callable, wide := 386) -> Button:
	var b := _button(text, cb, wide, false, true)
	b.custom_minimum_size.y = 84
	b.add_theme_font_override("font", PaperCraft.font("big"))
	b.add_theme_font_size_override("font_size", 38)
	_corner(b, true)
	if _touched == "":
		b.grab_focus.call_deferred()
	return b


## Torn paper; red with a turned-up corner when it is chosen or is the main thing to press.
func _button(text: String, cb: Callable, min_w := 0.0, on := false, primary := false) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(min_w, 68)
	b.add_theme_font_override("font", PaperCraft.font("cond", 900))
	b.add_theme_font_size_override("font_size", 25)
	var red := on or primary
	var look := {"card": true, "fold": red, "under": Color("#b9a080") if primary else TornBox.FACE["paper"]}
	_dress(b, "red" if red else "paper", look)
	if red:
		for state in ["", "_hover", "_pressed", "_focus", "_hover_pressed"]:
			b.add_theme_color_override("font%s_color" % state, Color("#fff6e8"))
		b.add_theme_color_override("font_shadow_color", Color("#8d1d15"))
		b.add_theme_constant_override("shadow_offset_x", 0)
		b.add_theme_constant_override("shadow_offset_y", 2)
	b.pressed.connect(func():
		if sfx:
			sfx.play("click", -6.0)
		cb.call())
	return b


func _dress(b: Button, kind: String, look: Dictionary) -> void:
	b.add_theme_stylebox_override("normal", TornBox.make(kind, look))
	b.add_theme_stylebox_override("hover", TornBox.make(kind, look.merged({"light": 0.06})))
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, TornBox.make(kind, look.merged({"down": true})))
	b.add_theme_stylebox_override("focus", TornBox.make(kind, {"ring": true, "cut": look.get("cut", 9.0)}))


## Paper on a cardboard board, held in the middle of the space between the heading and the bottom buttons.
## Returns the column to fill.
func _board(wide: float, top := 104.0, bottom := 122.0) -> VBoxContainer:
	var space := CenterContainer.new()
	space.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	space.offset_top = top
	space.offset_bottom = -bottom
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(space)
	var board := PanelContainer.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.custom_minimum_size.x = minf(wide, size.x - 60.0)
	board.add_theme_stylebox_override("panel", TornBox.make("board", {"cut": 18.0, "margins": Vector4(20, 18, 20, 20)}))
	space.add_child(board)
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel", TornBox.make("paper", {"cut": 14.0, "crease": true, "margins": Vector4(40, 26, 40, 28)}))
	board.add_child(sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	sheet.add_child(v)
	if _fresh:
		_pop_in(board, 0.0)
	return v


## One line of a board: what it is on the left, the choices on the right. `choices` is [[value, label]...].
func _choice(v: VBoxContainer, heading: String, note: String, choices: Array, chosen: Variant, pick: Callable, wide := 566.0, locked := false) -> void:
	if v.get_child_count() > 0:
		v.add_child(TornBox.Strip.new(8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(_big(heading, 27))
	var small := _text(note, 18)
	small.add_theme_color_override("font_color", Color("#5d4a3a"))
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(small)
	var each := (wide - 18.0 * (choices.size() - 1)) / maxi(choices.size(), 1)
	for o: Array in choices:
		var b := _button(o[1], func():
			_touched = heading
			pick.call(o[0]), each, o[0] == chosen)
		b.disabled = locked
		if o[0] == chosen and not locked and (heading == _touched or (_touched == "" and v.get_child_count() == 1)):
			b.grab_focus.call_deferred()    # a Start button on the page takes it back
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	if locked:
		row.modulate = Color(1, 1, 1, 0.45)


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
	paused = false
	_clear()
	_page_now = ""
	_fresh = true
	showing_art = true
	add_child(TitleArt.new(false))
	var tray := PanelContainer.new()    # below the painted title
	tray.add_theme_stylebox_override("panel", TornBox.make("dark", {"cut": 12.0, "margins": Vector4(12, 12, 12, 16)}))
	add_child(tray)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	tray.add_child(tv)
	var first: Button = null
	for item: Array in [["Race", func():
			mode = "race"
			car_select()], ["Time Trial", func():
			mode = "trial"
			car_select()], ["Settings", settings], ["Quit", func(): get_tree().quit()]]:
		var b := _button(item[0], item[1], 350, false, first == null)
		b.custom_minimum_size.y = 54
		b.add_theme_font_size_override("font_size", 28)
		tv.add_child(b)
		if first == null:
			first = b
	tray.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	tray.position.x = 48
	_pop_in(tray, 0.05)
	first.grab_focus.call_deferred()


func on_page(tab: String) -> bool:
	return _page_now == "Settings" and _tab == tab


## The pages of settings: what is seen, what is heard, and what is felt.
func settings() -> void:
	_page("Settings", pause if paused else title)
	for k: Array in [["more", "More", 0], ["pad", "Controller", 1], ["shake", "Vibration", 2], ["sound", "Sound", 3], ["look", "Picture", 4]]:
		var tab := _button(k[1], func():
			_tab = k[0]
			_page_now = ""
			settings(), 158, _tab == k[0])
		add_child(tab)
		tab.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		tab.offset_right = -EDGE - 166.0 * float(k[2])
		tab.offset_left = tab.offset_right - 158.0
		tab.offset_top = 18
		tab.offset_bottom = 86
	var v := _board(1260)
	if _tab == "sound":
		for k: Array in [["World", "Sound effects", "Weather, water, crowds, birds and crashes"], ["Engine", "Engine", "Your car, its tyres, and rivals close by"], ["Music", "Music", "Two radio stations on every level. Change over or switch off with the radio button"]]:
			_slider(v, k[1], k[2], volumes[k[0]], true, func(to: float): volume_changed.emit(k[0], to), 0.0, func(): volume_tried.emit(k[0]))
		return
	if _tab == "more":
		_choice(v, "Speed", "How your speed is shown", [[false, "km/h"], [true, "mph"]], miles, func(o): miles_changed.emit(o))
		_choice(v, "Mini map", "The whole track and every car on it", [[false, "Off"], [true, "On"]], minimap, func(o): map_changed.emit(o))
		_choice(v, "Bend cards", "Which way the next bend goes, and how sharp", [[false, "Off"], [true, "On"]], bend_cards, func(o): cards_changed.emit(o))
		_choice(v, "Jump zoom", "The view closes in on your car as it flies (test)", [[false, "Off"], [true, "On"]], jump_zoom, func(o): jump_zoom_changed.emit(o))
		var stop := BlackBox.last_stop()
		if stop != "" and not paused:
			_choice(v, "If the game stopped by itself", "What the phone said about it the last time", [["show", "Show me"]], null, func(_o): stopped(stop), 280.0)
		return
	if _tab == "pad":
		_choice(v, "Controller", pad_feel.how(), [["report", "Copy report"], ["rumble", "Try"]], null, func(o: String):
			if o == "report":
				DisplayServer.clipboard_set(pad_feel.report())
			else:
				pad_feel.look()
				pad_feel.taste(), 390.0, not PadFeel.connected())
		_choice(v, "Razer Kishi feedback", "Without Razer Nexus. If you feel nothing with Way 1, try Way 2", [[3, "Off"], [0, "Way 1"], [2, "Way 2"]], pad_feel.way, func(o):
			pad_way_changed.emit(o)
			pad_feel.taste(), 390.0)
		_choice(v, "Driving", "Stick or D-pad steers. Right trigger or A goes, left trigger or X brakes, B is the handbrake, Y puts you back on the track", [], null, Callable(), 0.0)
		_choice(v, "Other buttons", "Menu pauses, View changes the camera, right shoulder changes the radio. In these pages A chooses, B goes back, and the shoulders turn the page", [], null, Callable(), 0.0)
		return
	if _tab == "shake":
		_choice(v, "Vibration", "The phone shakes with bumps, landings and crashes", [[false, "Off"], [true, "On"]], haptics, func(o): haptics_changed.emit(o, haptic_strength))
		_slider(v, "Vibration strength", "Slide and let go to feel it", haptic_strength, haptics, func(k): haptics_changed.emit(haptics, k))
		_choice(v, "Try the vibration", "Tap one to feel it now", [["bump", "Bump"], ["landing", "Landing"], ["crash", "Big crash"]], null, func(o): haptics_tried.emit(o))
		return
	_choice(v, "Graphics", "Scenery, weather and effects" if not paused else "Can only be changed from the main menu", [["low", "Low"], ["medium", "Medium"], ["high", "High"]], quality, func(o):
		quality = o
		quality_changed.emit(o), 566.0, paused)
	_choice(v, "Pop-up scenery", "Trees and buildings unfold as you reach them, or simply stand there", [[false, "Off"], [true, "Standard"]], popups, func(o): popups_changed.emit(o))
	_choice(v, "Glow and lens flare", "Halos round lights. Turn off for more speed", [[false, "Off"], [true, "On"]], glow, func(o): glow_changed.emit(o))


## A line of a board with a slider up to 100 percent. `pick` is called once the finger lifts; with a
## `let_go`, `pick` is called all the way and that one when the finger lifts.
func _slider(v: VBoxContainer, heading: String, note: String, value: float, on: bool, pick: Callable, least := 0.05, let_go := Callable()) -> void:
	v.add_child(TornBox.Strip.new(8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(_big(heading, 27))
	var small := _text(note, 18)
	small.add_theme_color_override("font_color", Color("#5d4a3a"))
	words.add_child(small)
	var bar := HSlider.new()
	bar.min_value = least
	bar.max_value = 1.0
	bar.step = 0.05
	bar.value = value
	bar.editable = on
	bar.custom_minimum_size = Vector2(462, 68)
	var figure := _text("%d%%" % roundi(value * 100.0), 27, 800)
	figure.custom_minimum_size.x = 86
	figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value_changed.connect(func(k: float):
		figure.text = "%d%%" % roundi(k * 100.0)
		if let_go.is_valid():
			pick.call(k))
	var done := let_go if let_go.is_valid() else func(): pick.call(bar.value)
	bar.drag_ended.connect(func(_changed: bool): done.call())
	bar.gui_input.connect(func(e: InputEvent):       # keys and controllers do not drag
		if e.is_action_released("ui_left") or e.is_action_released("ui_right"):
			done.call())
	row.add_child(bar)
	row.add_child(figure)
	if not on:
		row.modulate = Color(1, 1, 1, 0.45)


func car_select() -> void:
	_page("Choose your car", title, "Race" if mode == "race" else "Time trial", true)
	# The car stands on the painted ramp, so both move together to stay clear of the card on the right.
	var k := maxf(size.x / 1700.0, size.y / 720.0)
	var room := size.x - 588.0
	var shift := minf(0.0, room * 0.5 + 10.0 - 505.0 * k)
	var pic: TextureRect = get_child(0)
	pic.size = Vector2(1700, 720) * k
	pic.position.x = shift
	var fit := k * minf(1.0, (room - 130.0) / (620.0 * k))
	var spot := Vector2(505.0 * k + shift, 470.0 * k)     # the middle of the ramp on the screen
	var shadow := TextureRect.new()
	shadow.texture = _soft_spot()
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.position = spot + Vector2(-297, -90) * fit
	shadow.size = Vector2(610, 190) * fit
	shadow.rotation = 0.15
	add_child(shadow)
	var preview := CarPreview.new()
	preview.mat = mat
	preview.position = spot + Vector2(-519, -519) * fit
	preview.size = Vector2(1000, 819) * fit
	add_child(preview)
	move_child(shadow, 1)
	move_child(preview, 2)

	var info := Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	info.offset_left = -588
	info.offset_right = -EDGE
	info.offset_top = -334
	info.offset_bottom = 226
	add_child(info)
	var board := Panel.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel", TornBox.make("board", {"cut": 16.0, "tilt": 0.012}))
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	info.add_child(board)
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel", TornBox.make("paper", {"cut": 14.0, "crease": true, "tilt": -0.007, "margins": Vector4(30, 20, 30, 24)}))
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	info.add_child(sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	sheet.add_child(v)
	var name_l := _big("", 52)
	v.add_child(name_l)
	v.add_child(TornBox.Strip.new(12))
	var type_l := _text("", 20, 800)
	v.add_child(type_l)
	var desc := _text("", 20)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.custom_minimum_size.y = 80
	desc.max_lines_visible = 3
	v.add_child(desc)
	var bars := {}
	for stat in [["Top speed", "top"], ["Acceleration", "accel"], ["Grip", "grip"], ["Handling", "steer"], ["Off road", "offroad"]]:
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var l := _text(String(stat[0]).to_upper(), 19, 800)
		l.custom_minimum_size.x = 136
		row.add_child(l)
		var sb := StatBar.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sb)
		v.add_child(row)
		bars[stat[1]] = sb

	var cars := Roster.cars()
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 14
	scroll.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	scroll.offset_left = 204
	scroll.offset_right = -EDGE - 386 - 20
	scroll.offset_top = -138
	scroll.offset_bottom = -8
	add_child(scroll)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 0)
	scroll.add_child(strip)
	var thumbs := []
	var refresh := func():
		var c := Roster.by_id(car_id)
		name_l.text = String(c["name"]).to_upper()
		var fits := 52
		while fits > 28 and name_l.get_theme_font("font").get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fits).x > 450.0:
			fits -= 2
		name_l.add_theme_font_size_override("font_size", fits)
		name_l.custom_minimum_size.y = 60
		type_l.text = "%s   •   %s DRIVE" % [String(c["class"]).to_upper().replace("0S", "0s"), {"rwd": "REAR", "fwd": "FRONT", "awd": "FOUR-WHEEL"}[c["drive"]]]
		desc.text = c["desc"]
		for stat in bars.keys():
			# Scaled between the weakest and strongest car in the garage.
			var values := cars.map(func(other): return float(Roster.handling(other.id)[stat]))
			bars[stat].value = inverse_lerp(values.min(), values.max(), float(Roster.handling(car_id)[stat]))
			bars[stat].queue_redraw()
		preview.show_car(c)
		for t: Thumb in thumbs:
			t.choose(t.id == car_id)
			if t.id == car_id:
				var to := t.position.x + t.size.x * 0.5 - scroll.size.x * 0.5
				scroll.create_tween().tween_property(scroll, "scroll_horizontal", int(maxf(to, 0.0)), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var pick := func(id: String):
		if id == car_id:
			return
		car_id = id
		car_changed.emit(car_id)
		refresh.call()
	var step := func(dir: int):
		pick.call(cars[posmod(cars.find_custom(func(c): return c.id == car_id) + dir, cars.size())].id)
	for i in cars.size():
		var t := Thumb.new(cars[i], [-0.017, 0.0, 0.02, -0.012, 0.014, -0.02][i % 6])
		var b := _button("", func(): pick.call(cars[i].id))
		t.hold(b)
		strip.add_child(t)
		thumbs.append(t)
	for dir: int in [-1, 1]:
		var b := _button("", func(): step.call(dir), 86)
		b.add_child(Chevron.new(dir))
		b.position = Vector2(minf(92.0, room - 660.0 + 56.0) if dir < 0 else minf(836.0 * k, room - 96.0), size.y * 0.5 - 42)
		b.size = Vector2(86, 84)
		add_child(b)
	_go("Select", track_select)
	await get_tree().process_frame    # the row of cars has to be laid out before it can be scrolled
	if is_instance_valid(scroll) and scroll.is_inside_tree():
		refresh.call()


static func _soft_spot() -> Texture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.24, 0.12, 0.03, 0.72))
	g.gradient.set_color(1, Color(0.24, 0.12, 0.03, 0.0))
	g.gradient.add_point(0.55, Color(0.24, 0.12, 0.03, 0.5))
	return g


## One card per circuit: its picture, a map and a line about it. Five to a page, a tab for every page.
func track_select(group := -1) -> void:
	if group < 0:
		group = Tracks.group_of(track_id)
	_page("Choose your track", car_select, "Race" if mode == "race" else "Time trial")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 16)
	add_child(tabs)
	tabs.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tabs.offset_left = EDGE + 190.0
	tabs.offset_right = -EDGE
	tabs.offset_top = -98
	tabs.offset_bottom = -30
	for k in Tracks.GROUPS.size():
		var tab := _button(Tracks.GROUPS[k][0], track_select.bind(k), 0.0, k == group)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		if k == group and group != Tracks.group_of(track_id):
			tab.grab_focus.call_deferred()
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 14
	scroll.follow_focus = true
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 128
	scroll.offset_bottom = -118
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 34)
	scroll.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	pad.add_child(row)
	# The row slides sideways; part of the next card always shows, so it is plain there are more.
	var room := get_viewport_rect().size.x - 34.0
	var wide := room / (roundf(room / 350.0) - 0.45) - 20.0
	var n := 0
	for id: String in Tracks.GROUPS[group][1]:
		var def: Dictionary = Tracks.LIST[id]
		var on: bool = id == track_id
		var card := _button("", func():
			track_id = id
			weather = def.weather
			night = def.get("night", false)
			dusk = def.get("dusk", false)
			race_setup())
		_dress(card, "paper", {"card": true, "cut": 14.0, "kerb": on})
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.custom_minimum_size = Vector2(wide, 440)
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
		v.add_child(_big(def.name, 33 if wide > 400.0 else 29 if wide > 320.0 else 22, TornBox.KERB if on else Color("#2c231f")))
		var line := _text(def.blurb, 20)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.y = 52 if wide > 320.0 else 80
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		v.add_child(line)
		card.add_child(v)
		row.add_child(card)
		_pop_in(card, 0.06 * mini(n, 5))
		if on:
			card.grab_focus.call_deferred()
			var middle := n * (wide + 20.0) + 34.0 - (room + 34.0 - wide) * 0.5
			(func():
				await get_tree().process_frame
				if is_instance_valid(scroll):
					scroll.scroll_horizontal = int(middle)).call_deferred()
		n += 1


## Shown while another circuit is put together.
func building(track_name: String) -> void:
	_clear()
	_page_now = ""
	_fresh = false
	_backdrop()
	var v := _board(760, 0.0, 0.0)
	var note := _big("Unfolding\n%s..." % track_name, 50)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(TornBox.Strip.new(12))
	v.add_child(note)
	v.add_child(TornBox.Strip.new(12))


func race_setup() -> void:
	var def := Tracks.by_id(track_id)
	_page("Race" if mode == "race" else "Time trial", track_select, def.name)
	var v := _board(1330, 118.0, 120.0)
	v.add_theme_constant_override("separation", 12)
	if mode == "race":
		_choice(v, "Rivals", {"easy": "Gentle. Time to learn the jumps.", "medium": "A proper race. One mistake costs places.", "hard": "Fast and tidy. You will need every metre."}[level],
				[["easy", "Easy"], ["medium", "Medium"], ["hard", "Hard"]], level, func(o):
			level = o
			race_setup(), 660.0)
		_choice(v, "Laps", "How long the race is", [[1, "1 lap"], [3, "3 laps"], [5, "5 laps"]], laps, func(o):
			laps = o
			race_setup(), 660.0)
	_choice(v, "Weather", "Usually %s here" % String(Weather.KINDS[def.weather].name).to_lower(), Weather.KINDS.keys().map(func(k): return [k, Weather.KINDS[k].name]), weather, func(o):
		weather = o
		race_setup(), 660.0)
	var hours := [["day", "Day"], ["night", "Night"]]
	if def.get("dusk", false):
		hours.insert(1, ["dusk", "Sunset"])
	_choice(v, "Time of day", "It gets dark as you race" if dusk else "Headlights come on at night", hours, "dusk" if dusk else "night" if night else "day", func(o):
		night = o == "night"
		dusk = o == "dusk"
		race_setup(), 660.0)
	_go("Start", func(): start.emit(mode, level, laps))


func pause() -> void:
	paused = true
	_clear()
	_page_now = ""
	_fresh = true
	_back = func(): resume.emit()
	_shade()
	_heading("Paused")
	var v := _board(500, 60.0, 30.0)
	var on := _button("Carry on", func(): resume.emit(), 0, false, true)
	v.add_child(on)
	v.add_child(_button("Start again", func(): restart.emit()))
	v.add_child(_button("Settings", settings))
	v.add_child(_button("Main menu", func(): quit_to_title.emit()))
	on.grab_focus.call_deferred()


## After the game stopped by itself: what it was doing, to be sent on as a picture of the screen.
func stopped(report: String) -> void:
	_page("The game stopped last time", title)
	var v := _board(1260)
	_choice(v, "Please send this to Claude", "A picture of this page, or tap Copy and paste it. It says what went wrong", [["copy", "Copy"]], null, func(_o): DisplayServer.clipboard_set(report), 280.0)
	var small := _text(report, 17)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(small)


## `mine` is the player's own line.
func results(heading: String, lines: Array, mine := -1) -> void:
	paused = false
	_clear()
	_page_now = ""
	_fresh = true
	_back = func(): quit_to_title.emit()
	_shade()
	_heading(heading)
	var v := _board(820, 112.0, 122.0)
	v.add_theme_constant_override("separation", 3)
	for i in lines.size():
		var strip := PanelContainer.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var flat := StyleBoxEmpty.new()
		flat.content_margin_left = 18
		flat.content_margin_right = 18
		flat.content_margin_top = 3
		flat.content_margin_bottom = 4
		strip.add_theme_stylebox_override("panel", TornBox.make("red", {"cut": 6.0, "margins": Vector4(18, 3, 18, 4)}) if i == mine else flat)
		var row := HBoxContainer.new()
		strip.add_child(row)
		for cell in 3:
			var l := _text(str(lines[i][cell]), 25, 800 if i == mine else 600)
			if i == mine:
				l.add_theme_color_override("font_color", Color("#fff6e8"))
			if cell == 0:
				l.custom_minimum_size.x = 60
			elif cell == 1:
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
		v.add_child(strip)
	_corner(_button("Main menu", func(): quit_to_title.emit(), 240), false)
	_go("Race again", func(): restart.emit())


## Twelve leaning blocks, red and white like a kerb, as far as the car scores.
class StatBar:
	extends Control
	const BLOCKS := 12
	var value := 0.5

	func _init() -> void:
		custom_minimum_size = Vector2(200, 20)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var each := (size.x - 5.0) / BLOCKS
		var lit := 1 + roundi(value * (BLOCKS - 1))
		for i in BLOCKS:
			var x := i * each
			var p := PackedVector2Array([Vector2(x + 5, 0), Vector2(x + each + 2, 0), Vector2(x + each - 3, size.y), Vector2(x, size.y)])
			var red := i % 2 == 0
			draw_colored_polygon(p, Color("#dccbaa") if i >= lit else (TornBox.KERB if red else Color("#fffaf0")))
			if i >= lit or not red:
				p.append(p[0])
				draw_polyline(p, Color("#b89f76") if i >= lit else TornBox.KERB, 1.4, true)


class Chevron:
	extends Control
	var dir := 1

	func _init(way: int) -> void:
		dir = way
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var c := size * 0.5
		draw_polyline(PackedVector2Array([c + Vector2(-13 * dir, -27), c + Vector2(13 * dir, 0), c + Vector2(-13 * dir, 27)]), TornBox.KERB, 16.0, true)


## One small picture in the row of cars. The chosen one stands up on card with a kerb along its top.
class Thumb:
	extends Control
	var id := ""
	var _tilt := 0.0
	var _name := ""
	var _b: Button

	func _init(car: Dictionary, tilt: float) -> void:
		id = car.id
		_tilt = tilt
		_name = String(car.name).get_slice(" ", 0).to_upper()
		custom_minimum_size = Vector2(150, 124)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func hold(b: Button) -> void:
		_b = b
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2.ZERO
		b.size = Vector2(130, 88)
		b.position = Vector2(10, 18)
		b.pivot_offset = b.size * 0.5
		add_child(b)
		var pic := TextureRect.new()
		pic.texture = load("res://assets/cars/%s.png" % id)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(22, 5)
		pic.size = Vector2(86, 56)
		pic.self_modulate = Color(1.22, 1.22, 1.22)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var l := Label.new()
		l.text = _name
		l.add_theme_font_override("font", PaperCraft.font("cond", 800))
		l.add_theme_font_size_override("font_size", 15)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 62)
		l.size = Vector2(130, 20)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)

	func choose(on: bool) -> void:
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			_b.add_theme_stylebox_override(state, TornBox.make("paper", {"cut": 7.0, "card": on, "kerb": on, "down": state.ends_with("pressed") and not on}))
		_b.scale = Vector2.ONE * (1.1 if on else 1.0)
		_b.rotation = 0.0 if on else _tilt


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
		draw_style_box(TornBox.make("paper", {"cut": 6.0}), pad)
		var scale := minf(pad.size.x - 28.0, 200.0) / box.size.x
		scale = minf(scale, (pad.size.y - 28.0) / box.size.y)
		for i in pts.size():   # seen from above, so a right turn is a right turn
			var q := (pts[i] - box.get_center()) * scale
			pts[i] = pad.get_center() + q
		draw_polyline(pts, PaperCraft.INK, 7.0, true)
		draw_polyline(pts, TornBox.KERB, 3.5, true)
		draw_circle(pts[0], 5.0, PaperCraft.INK)
