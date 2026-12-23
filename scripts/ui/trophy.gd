class_name Trophy
extends Control
## A cup cut out of paper: gold, silver or bronze for a place in the top three, bare card when there is none yet,
## and a padlock when the cup is still closed.

const METAL := {1: Color("#f0b93a"), 2: Color("#c6ccd3"), 3: Color("#cf8a4e")}

var place := 0
var closed := false


func _init(at := 0, shut := false) -> void:
	place = at
	closed = shut
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var k := minf(size.x / 100.0, size.y / 110.0)
	var corner := size * 0.5 - Vector2(50, 55) * k
	draw_set_transform(corner, 0.0, Vector2.ONE * k)
	if closed:
		_lock()
	else:
		_cup(METAL.get(place, Color("#d9c39c")))
		if place in [1, 2, 3]:
			var f := PaperCraft.font("big")
			draw_set_transform(corner)       # at its real size, so that it stays sharp
			draw_string(f, Vector2(20, 47) * k, str(place), HORIZONTAL_ALIGNMENT_CENTER, 60 * k, roundi(34 * k), Color("#4a2f16"))


func _piece(pts: PackedVector2Array, colour: Color) -> void:
	var low := PackedVector2Array()
	for p in pts:
		low.append(p + Vector2(2.5, 4))
	draw_colored_polygon(low, Color(0.25, 0.14, 0.05, 0.28))
	draw_colored_polygon(pts, colour)
	draw_polyline(pts + PackedVector2Array([pts[0]]), colour.lightened(0.45), 1.8, true)


func _cup(c: Color) -> void:
	for way in [-1.0, 1.0]:      # the handles
		var ring := PackedVector2Array()
		for i in 13:
			var a := lerpf(-PI * 0.55, PI * 0.5, i / 12.0)
			ring.append(Vector2(50 + way * (27 + 15 * cos(a)), 28 + 14 * sin(a)))
		var low := PackedVector2Array()
		for p in ring:
			low.append(p + Vector2(2.5, 4))
		draw_polyline(low, Color(0.25, 0.14, 0.05, 0.28), 7.0, true)
		draw_polyline(ring, c.darkened(0.16), 7.0, true)
	_piece(PackedVector2Array([Vector2(26, 100), Vector2(74, 100), Vector2(70, 84), Vector2(30, 84)]), Color("#8a5f38"))
	_piece(PackedVector2Array([Vector2(43, 86), Vector2(57, 86), Vector2(55, 66), Vector2(45, 66)]), c.darkened(0.12))
	var bowl := PackedVector2Array([Vector2(20, 9), Vector2(80, 9)])
	for i in 11:
		var t := i / 10.0
		bowl.append(Vector2(78.0 - 56.0 * t, 14.0 + 58.0 * sin(PI * lerpf(0.13, 0.87, t))))
	_piece(bowl, c)
	draw_colored_polygon(PackedVector2Array([Vector2(28, 15), Vector2(36, 15), Vector2(40, 60), Vector2(33, 50)]), Color(1, 1, 1, 0.34))
	draw_colored_polygon(PackedVector2Array([Vector2(17, 5), Vector2(83, 5), Vector2(81, 13), Vector2(19, 13)]), c.lightened(0.28))


func _lock() -> void:
	var c := Color("#c9b48e")
	var hoop := PackedVector2Array([Vector2(33, 54)])
	for i in 13:
		var a := PI + PI * i / 12.0
		hoop.append(Vector2(50 + 17 * cos(a), 34 + 18 * sin(a)))
	hoop.append(Vector2(67, 54))
	draw_polyline(hoop, c.darkened(0.3), 8.0, true)
	_piece(PackedVector2Array([Vector2(22, 48), Vector2(78, 48), Vector2(80, 92), Vector2(20, 92)]), c)
	draw_circle(Vector2(50, 66), 6.0, Color("#6b5235"))
	draw_colored_polygon(PackedVector2Array([Vector2(47, 66), Vector2(53, 66), Vector2(55, 82), Vector2(45, 82)]), Color("#6b5235"))
