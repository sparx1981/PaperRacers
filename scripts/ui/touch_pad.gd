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
		"menu": Rect2(w - 370.0 * u - m, m, 110.0 * u, 64.0 * u),
		"reset": Rect2(w - 110.0 * u - m, m, 110.0 * u, 64.0 * u),
		"view": Rect2(w - 240.0 * u - m, m, 110.0 * u, 64.0 * u)}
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


func _draw() -> void:
	var font := get_theme_default_font()
	var labels := {"left": "<", "right": ">", "gas": "GAS", "brake": "BRAKE", "drift": "DRIFT", "reset": "RESET", "view": "VIEW", "menu": "MENU"}
	for k in _rects:
		var r: Rect2 = _rects[k]
		draw_rect(r, Color(1.0, 0.96, 0.88, 0.34 if _touches.values().has(k) else 0.14))
		draw_rect(r, Color(1, 1, 1, 0.5), false, 3.0)
		var fs := int(r.size.y * (0.42 if labels[k].length() <= 2 else 0.22))
		var ts := font.get_string_size(labels[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string_outline(font, r.get_center() + Vector2(-ts.x * 0.5, ts.y * 0.32), labels[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.16, 0.1, 0.06, 0.85))
		draw_string(font, r.get_center() + Vector2(-ts.x * 0.5, ts.y * 0.32), labels[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.98, 0.94))
