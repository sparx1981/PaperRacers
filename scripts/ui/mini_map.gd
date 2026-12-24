class_name MiniMap
extends Control
## The whole circuit drawn straight on to the picture, with a dot for every car. Seen from above, so a right turn on
## the road is a right turn on the map.

const BOX := Vector2(214, 158)
const MARGIN := 17.0

var _line := PackedVector2Array()
var _gaps: Array = []        # the leaps, drawn as breaks in the road
var _middle := Vector2.ZERO
var _scale := 1.0
var _dots: Dots


static var _disc: ImageTexture


## A plain round dot, white, to be tinted.
static func disc() -> ImageTexture:
	if _disc == null:
		var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				img.set_pixel(x, y, Color(1, 1, 1, clampf(15.5 - Vector2(x - 15.5, y - 15.5).length(), 0.0, 1.0)))
		_disc = ImageTexture.create_from_image(img)
	return _disc


func _init() -> void:
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.92
	_dots = Dots.new()
	_dots.size = BOX
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)


func show_track(track: Track) -> void:
	var box: Rect2 = track.bounds
	_middle = box.get_center()
	_scale = minf((BOX.x - MARGIN * 2.0) / box.size.x, (BOX.y - MARGIN * 2.0) / box.size.y)
	_line.clear()
	for i in range(0, track.pts.size(), 6):
		_line.append(_spot(track.pts[i]))
	_line.append(_line[0])
	_gaps.clear()
	for j: Dictionary in track.jumps:
		_gaps.append([_spot(track.pos_at(j.lip)), _spot(track.pos_at(j.lip + j.gap))])
	queue_redraw()


func _spot(p: Vector2) -> Vector2:
	return BOX * 0.5 + (p - _middle) * _scale


func show_cars(race: Race) -> void:
	_dots.at.clear()
	for e: Dictionary in race.entries:
		if e != race.player:
			_dots.at.append(_spot(e.car.pos))
	_dots.at.append(_spot((race.player if not race.player.has("out") else race.order()[0]).car.pos))     # last, so it lies on top
	_dots.queue_redraw()


func _draw() -> void:
	draw_polyline(_line, Color(PaperCraft.INK, 0.75), 10.0, true)
	draw_polyline(_line, Color("#fbf3e2"), 5.0, true)
	for g: Array in _gaps:
		draw_line(g[0], g[1], TornBox.KERB, 5.0, true)


## Drawn on its own, so moving the dots does not draw the road again. The dots are pictures, not draw_circle: that
## would make the graphics driver set up and throw away sixteen new shapes every frame.
class Dots:
	extends Control
	var at := PackedVector2Array()

	func _draw() -> void:
		for i in at.size():
			var mine := i == at.size() - 1
			_dot(at[i], 7.5 if mine else 5.0, PaperCraft.INK)
			_dot(at[i], 5.5 if mine else 3.4, TornBox.KERB if mine else Color("#f7f0e0"))

	func _dot(p: Vector2, r: float, ink: Color) -> void:
		draw_texture_rect(MiniMap.disc(), Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, ink)
