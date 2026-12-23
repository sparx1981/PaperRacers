extends SceneTree
## The game's own title picture, with the dust blowing from the wheels and the camera slowly closing in, for the ends of the video.
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 1920x1080 --script tools/promo/splash.gd -- <folder> <seconds> <zoom from> <zoom to>

var art: TitleArt
var out := ""
var frames := 0
var from := 1.0
var to := 1.06
var n := -20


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


func _process(_d: float) -> bool:
	if n > 0:
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [out, n - 1], 0.97)
		if n == frames:
			return true
	n += 1
	var k := clampf(float(n) / frames, 0.0, 1.0)
	art.pivot_offset = Vector2(960, 500)
	art.scale = Vector2.ONE * lerpf(from, to, k)
	return false
