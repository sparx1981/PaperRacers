class_name TouchPad
extends Control
## On-screen buttons: steer on the left, gas, brake and handbrake on the right. Multi-touch.

var steer := 0.0
var throttle := 0.0
var brake := 0.0
var handbrake := 0.0
var _touches := {}
var _rects := {}
var _tapped := {}
var _station := 1
var _idle := _face(0.20)
var _pressed := _face(0.42)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var w := size.x
	var h := size.y
	var u := minf(h / 720.0, w / 1280.0)
	var b := 150.0 * u
	var m := 36.0 * u
	_rects = {"left": Rect2(m, h - b - m, b, b), "right": Rect2(m * 1.6 + b, h - b - m, b, b),
		"gas": Rect2(w - b * 1.15 - m, h - b * 1.15 - m, b * 1.15, b * 1.15),
		"brake": Rect2(w - b * 2.15 - m * 1.6, h - b * 0.85 - m, b * 0.95, b * 0.85),
		"drift": Rect2(w - b - m * 1.1, h - b * 2.0 - m * 1.7, b * 0.9, b * 0.7),
		"menu": Rect2(w - 92.0 * u - 20.0 * u, 16.0 * u, 92.0 * u, 66.0 * u),
		"view": Rect2(w - 204.0 * u - 20.0 * u, 16.0 * u, 100.0 * u, 66.0 * u),
		"reset": Rect2(w - 324.0 * u - 20.0 * u, 16.0 * u, 108.0 * u, 66.0 * u),
		"radio": Rect2(w - 436.0 * u - 20.0 * u, 16.0 * u, 100.0 * u, 66.0 * u)}
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var k := _hit(event.position)
			if k != "":
				_touches[event.index] = k
				_tapped[k] = true
		else:
			_touches.erase(event.index)
		_refresh()
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var k := _hit(event.position)
		if k != "":
			_touches[event.index] = k
		_refresh()


func _hit(p: Vector2) -> String:
	for k in _rects:
		if (_rects[k] as Rect2).grow(18.0).has_point(p):
			return k
	return ""


func _refresh() -> void:
	var v := _touches.values()
	steer = float(v.has("right")) - float(v.has("left"))
	throttle = float(v.has("gas"))
	brake = float(v.has("brake"))
	handbrake = float(v.has("drift"))
	queue_redraw()


func take_reset() -> bool:
	return _tapped.erase("reset")


func take_menu() -> bool:
	return _tapped.erase("menu")


func release_all() -> void:
	_touches.clear()
	_tapped.clear()
	_refresh()


func take_zoom() -> bool:
	return _tapped.erase("view")


func take_radio() -> bool:
	return _tapped.erase("radio")


## Which station the button shows: 1, 2, or 0 for off.
func show_station(n: int) -> void:
	_station = n
	queue_redraw()


func _draw() -> void:
	var font := PaperCraft.font("cond", 800)
	var labels := {"left": "<", "right": ">", "gas": "GAS", "brake": "BRAKE", "drift": "DRIFT", "reset": "RESET", "view": "", "radio": "", "menu": "II"}
	for k: String in _rects:
		var on: bool = _touches.values().has(k)
		var r: Rect2 = _rects[k]
		var paper: bool = k in ["menu", "view", "reset", "radio"]
		if paper:      # cut-out cards along the top, which go down when pressed
			var u := r.size.y / 70.0
			if on:
				r.position.y += 3.0 * u
			draw_style_box(PaperTheme.box(PaperTheme.CREAM_DOWN if on else PaperTheme.CREAM, PaperTheme.EDGE, 3, 12, 0 if on else 5), r)
			if k == "view":
				_camera(r.get_center(), u)
				continue
			if k == "radio":
				_radio(r.get_center(), u, font)
				continue
		else:      # see-through, so as not to hide the road
			draw_style_box(_pressed if on else _idle, r)
		var words: String = labels[k]
		var points := int(r.size.y * (0.42 if words.length() <= 2 else 0.30 if paper else 0.24))
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points)
		var at := r.get_center() + Vector2(-wide.x * 0.5, wide.y * 0.32)
		if not paper:
			draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 3, Color("#f7f0e0", 0.55))
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, PaperTheme.INK if paper else Color("#3d3026"))


func _camera(c: Vector2, u: float) -> void:
	var ink := PaperTheme.INK
	draw_rect(Rect2(c + Vector2(-24, -13) * u, Vector2(48, 30) * u), ink)
	draw_rect(Rect2(c + Vector2(-11, -20) * u, Vector2(20, 9) * u), ink)
	draw_circle(c + Vector2(0, 2) * u, 10.5 * u, PaperTheme.CREAM)
	draw_circle(c + Vector2(0, 2) * u, 6.0 * u, ink)
	draw_circle(c + Vector2(16, -7) * u, 2.8 * u, PaperTheme.ACCENT)


## A little wireless: its number while it plays, a line through it when it is off.
func _radio(c: Vector2, u: float, font: Font) -> void:
	var ink := PaperTheme.INK
	draw_line(c + Vector2(-14, -13) * u, c + Vector2(12, -25) * u, ink, 3.0 * u)
	draw_rect(Rect2(c + Vector2(-26, -14) * u, Vector2(52, 32) * u), ink)
	draw_circle(c + Vector2(-13, 2) * u, 9.0 * u, PaperTheme.CREAM)
	draw_circle(c + Vector2(-13, 2) * u, 4.5 * u, ink)
	draw_rect(Rect2(c + Vector2(1, -8) * u, Vector2(20, 20) * u), PaperTheme.ACCENT if _station > 0 else Color("#8d8272"))
	var words := str(_station) if _station > 0 else "-"
	var points := int(19.0 * u)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points)
	draw_string(font, c + Vector2(11.0 * u - wide.x * 0.5, 2.0 * u + wide.y * 0.32), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, PaperTheme.CREAM)
	if _station == 0:
		draw_line(c + Vector2(-25, 20) * u, c + Vector2(25, -19) * u, PaperTheme.CREAM, 7.0 * u)
		draw_line(c + Vector2(-25, 20) * u, c + Vector2(25, -19) * u, PaperTheme.ACCENT, 4.0 * u)


static func _face(opacity: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#f7f0e0", opacity)
	style.border_color = Color("#2c2018", 0.56)
	style.set_border_width_all(2)
	style.set_corner_radius_all(24)
	style.corner_detail = 12
	return style
