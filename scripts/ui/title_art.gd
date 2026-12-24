class_name TitleArt
extends Control
## The title picture filling the screen, with the version number and, at launch, "Tap to start" on it.
## Places are given in the picture's own pixels (tools/title_art.py cuts from the same art).

const ART := preload("res://assets/title/title.jpg")
const TAP := Rect2(916, 876, 744, 118)
const VERSION := Rect2(2336, 1076, 194, 76)

var _dust: TitleDust
var _tap: PanelContainer
var _tap_label: Label
var _version: PanelContainer
var _version_label: Label
var _time := 0.0


func _init(with_tap: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dust = TitleDust.new()
	add_child(_dust)
	_version = _card(Color("#f4e8cd"), Color("#70563e"), 4)
	_version_label = _version.get_child(0)
	_version_label.text = "V" + str(ProjectSettings.get_setting("application/config/version", ""))
	if with_tap:
		_tap = _card(Color(0.93, 0.89, 0.84, 0.84), Color(0.80, 0.68, 0.53, 0.9), 2)
		_tap_label = _tap.get_child(0)
		_tap_label.text = "»   TAP TO START   «"


func _card(fill: Color, edge: Color, border: int) -> PanelContainer:
	var p := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(4)
	box.shadow_color = Color(0.25, 0.14, 0.05, 0.25)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.add_theme_font_override("font", PaperCraft.font("cond", 800))
	l.add_theme_color_override("font_color", Color("#4a3c30"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	add_child(p)
	return p


## How the picture sits: it covers the screen, and on squarer screens it is the right-hand side that is cut,
## so that the title stays whole.
func to_screen(r: Rect2) -> Rect2:
	var art := Vector2(ART.get_size())
	var k := maxf(size.x / art.x, size.y / art.y)
	var at := (size - art * k) * 0.5
	at.x = maxf(at.x, -40.0 * k)
	return Rect2(at + r.position * k, r.size * k)


func _process(delta: float) -> void:
	_time += delta
	if _tap:
		_tap.modulate.a = 0.82 + 0.18 * cos(_time * 3.0)
	var all := to_screen(Rect2(Vector2.ZERO, ART.get_size()))
	_dust.position = all.position
	_dust.scale = Vector2.ONE * all.size.x / ART.get_size().x
	_place(_version, _version_label, to_screen(VERSION))
	if _tap:
		_place(_tap, _tap_label, to_screen(TAP))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _place(card: PanelContainer, label: Label, r: Rect2) -> void:
	label.add_theme_font_size_override("font_size", maxi(int(r.size.y * 0.5), 12))
	r.position.x = minf(r.position.x, size.x - r.size.x - 12.0)
	card.position = r.position
	card.size = r.size


func _draw() -> void:
	draw_texture_rect(ART, to_screen(Rect2(Vector2.ZERO, ART.get_size())), false)
