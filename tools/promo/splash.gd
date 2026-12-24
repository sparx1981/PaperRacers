extends SceneTree
## The game's own title picture, with the dust blowing from the wheels and the camera slowly closing in, for the ends of the video.
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 1920x1080 --script tools/promo/splash.gd -- \
##       <folder> <seconds> <zoom from> <zoom to> <folder with bare.png and tag.png, from title_art.py> [when the small card lands] [first tape] [second tape]
## The small card, "Paper Rally's crazier sibling", is not there to begin with: a hand slaps it on and tapes it down, and the camera moves in
## on it and the name. Without times it is there from the start.

const TAG_AT := Vector2(534, 439)      # in the picture's own pixels, as title_art.py says
const FALL := 0.17                     # seconds from leaving the hand to lying flat

var art: TitleArt
var out := ""
var frames := 0
var from := 1.0
var to := 1.06
var n := -20
var card: Stuck


## The title without its small card, the card, and the tape.
class Stuck extends Control:
	var bare: Texture2D
	var tag: Texture2D
	var land := -1.0
	var tapes := [-1.0, -1.0]
	var now := 0.0
	var bits: Array = []

	func _init(folder: String) -> void:
		bare = _load(folder + "/bare.png")
		tag = _load(folder + "/tag.png")
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for k in 34:      # scraps and dust knocked up all round its edge
			var a := TAU * k / 34.0 + rng.randf_range(-0.1, 0.1)
			bits.append([a, rng.randf_range(160.0, 420.0), rng.randf_range(3.0, 9.0), rng.randf_range(-9.0, 9.0), k % 4])

	func _load(path: String) -> Texture2D:
		var im := Image.load_from_file(path)
		im.generate_mipmaps()
		return ImageTexture.create_from_image(im)

	func _draw() -> void:
		draw_texture(bare, Vector2.ZERO)
		var t := (now - land) / FALL + 1.0      # 0 leaving the hand, 1 lying flat
		if t < 0.0:
			return
		var middle := TAG_AT + tag.get_size() * 0.5
		var up := maxf(1.0 - t, 0.0)
		var after := maxf(now - land, 0.0)
		var squash := 0.0 if t < 1.0 else 0.055 * exp(-after * 17.0) * cos(after * 52.0)
		var big := 1.0 + 1.5 * up * up + 0.5 * up - squash
		var turn := -0.30 * up + (0.0 if t < 1.0 else 0.022 * exp(-after * 13.0) * sin(after * 47.0))
		var off := Vector2(300, 330) * up * (0.4 + 0.6 * up)
		var half := tag.get_size() * 0.5
		for k in 5:      # its shadow draws in under it
			var s := 1.0 + k * 0.012 * (1.0 + 3.0 * up)
			draw_set_transform(middle + off * 0.55 + Vector2(4, 7) + Vector2(46, 80) * up, turn, Vector2.ONE * big * s)
			draw_texture(tag, -half, Color(0.12, 0.06, 0.02, 0.085 * (1.0 - 0.55 * up)))
		if t >= 1.0 and after < 0.55:
			_dust(middle, half, after)
		draw_set_transform(middle + off, turn, Vector2.ONE * big)
		draw_texture(tag, -half, Color(1, 1, 1, clampf(t * 5.0, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO)
		_tape(TAG_AT + Vector2(24, 40), -0.80, 128.0, tapes[0])
		_tape(TAG_AT + Vector2(350, 14), 0.72, 128.0, tapes[1])

	func _dust(middle: Vector2, half: Vector2, after: float) -> void:
		var u := after / 0.55
		draw_set_transform(Vector2.ZERO)
		for b: Array in bits:
			var way := Vector2(cos(b[0]), sin(b[0]))
			var edge := way * minf(half.x / maxf(absf(way.x), 0.01), half.y / maxf(absf(way.y), 0.01)) * 0.96
			var p := middle + edge + way * float(b[1]) * (1.0 - pow(1.0 - u, 2.6)) * 0.42 + Vector2(0, 60.0 * u * u)
			var s: float = b[2]
			if int(b[4]) == 0:
				draw_set_transform(p, float(b[3]) * u, Vector2.ONE)
				draw_rect(Rect2(-s, -s * 0.6, s * 2.0, s * 1.2), Color(0.95, 0.91, 0.82, 1.0 - u * u))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(p, s * (1.0 + 2.4 * u), Color(0.93, 0.85, 0.70, 0.34 * (1.0 - u) * (1.0 - u)))

	## A strip of sticky tape: put down at one end and smoothed along to the other.
	func _tape(at: Vector2, turn: float, long: float, when: float) -> void:
		var u := clampf((now - when) / 0.13, 0.0, 1.0)
		if u <= 0.1:
			return
		var wide := 34.0
		var stretch := long * u
		var pts := PackedVector2Array()
		for k in 7:
			pts.append(Vector2(-long * 0.5 + (4.0 if k % 2 else 0.0), -wide * 0.5 + wide * k / 6.0))
		for k in 7:
			pts.append(Vector2(-long * 0.5 + stretch - (4.0 if k % 2 else 0.0), wide * 0.5 - wide * k / 6.0))
		draw_set_transform(at + Vector2(2, 4), turn, Vector2.ONE)
		draw_colored_polygon(pts, Color(0.15, 0.08, 0.02, 0.20))
		draw_set_transform(at, turn, Vector2.ONE)
		draw_colored_polygon(pts, Color(0.93, 0.83, 0.60, 0.80))
		draw_rect(Rect2(-long * 0.5 + 4.0, -wide * 0.5 + 3.0, maxf(stretch - 8.0, 0.0), 5.0), Color(1, 1, 1, 0.26))
		for k in 5:      # creases
			var x := -long * 0.5 + long * (0.14 + 0.17 * k)
			if x < -long * 0.5 + stretch - 6.0:
				draw_line(Vector2(x, -wide * 0.5 + 2.0), Vector2(x + 5.0 * sin(k * 2.7), wide * 0.5 - 2.0), Color(0.70, 0.55, 0.30, 0.20), 1.6, true)
		if u < 1.0:      # the end still lifted, catching the light
			draw_rect(Rect2(-long * 0.5 + stretch - 9.0, -wide * 0.5 - 2.0, 11.0, wide + 4.0), Color(1, 0.97, 0.88, 0.85))
		draw_set_transform(Vector2.ZERO)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	frames = int(float(a[1]) * 60.0)
	from = float(a[2])
	to = float(a[3])
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	art = TitleArt.new(false)
	art._version.visible = false
	root.add_child(art)
	if a.size() > 4:
		card = Stuck.new(a[4])
		card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if a.size() > 5:
			card.land = float(a[5])
			card.tapes = [float(a[6]), float(a[7])]
		art.add_child(card)
		art.move_child(card, 0)


func _process(_d: float) -> bool:
	if n > 0:
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [out, n - 1], 0.97)
		if n == frames:
			return true
	n += 1
	var k := clampf(float(n) / frames, 0.0, 1.0)
	var knock := 0.0
	if card:
		card.now = maxf(n, 0) / 60.0
		var all := art.to_screen(Rect2(Vector2.ZERO, TitleArt.ART.get_size()))
		card.size = TitleArt.ART.get_size()
		card.position = all.position
		card.scale = Vector2.ONE * all.size.x / TitleArt.ART.get_size().x
		card.queue_redraw()
		var after: float = card.now - card.land
		if card.land >= 0.0 and after >= 0.0:      # the whole picture feels it
			knock = 0.011 * exp(-after * 11.0) * cos(after * 38.0)
	var middle := Vector2(960, 500)
	var zoom := lerpf(from, to, k) + knock
	var spot := middle * (1.0 - zoom)
	if card and card.land >= 0.0:
		var u := clampf((card.now - card.land + 0.10) / 1.5, 0.0, 1.0)
		var more := 1.0 + 0.42 * (1.0 - pow(1.0 - u, 3.0)) + 0.012 * maxf(card.now - card.land, 0.0)
		var at := Vector2(-20, 10)      # from this corner, so that the whole name stays in the picture
		spot = at + (spot - at) * more
		zoom *= more
	art.pivot_offset = Vector2.ZERO
	art.position = spot
	art.scale = Vector2.ONE * zoom
	return false
