extends SceneTree
## The words of the marketing video as transparent pictures: the game's own title lettering on its torn paper and card.
##   xvfb-run godot --path . --rendering-driver opengl3 --script tools/promo/labels.gd -- <folder> <size> "name=TEXT" ...

var vp: SubViewport
var todo: Array = []
var out := ""
var size := 96
var n := 0
var plate: PanelContainer


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	size = int(a[1])
	todo = Array(a).slice(2)
	vp = SubViewport.new()
	vp.size = Vector2i(2200, 620)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)


func _process(_d: float) -> bool:
	n += 1
	if n % 4 == 1:
		if todo.is_empty():
			return true
		plate = PanelContainer.new()
		var k := size / 46.0
		plate.add_theme_stylebox_override("panel", TornBox.make("paper", {"card": true, "cut": 14.0 * k, "margins": Vector4(30, 9, 34, 12) * k}))
		var l := Label.new()
		l.text = (todo[0] as String).get_slice("=", 1).replace("|", "\n")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", -int(size * 0.12))
		l.add_theme_font_override("font", PaperCraft.font("big"))
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", Color("#2c231f"))
		plate.add_child(l)
		plate.position = Vector2(60, 60)
		vp.add_child(plate)
	elif n % 4 == 0:
		var r := Rect2(plate.position, plate.size).grow(48.0)
		var name := (todo.pop_front() as String).get_slice("=", 0)
		vp.get_texture().get_image().get_region(Rect2i(r.position, r.size)).save_png("%s/%s.png" % [out, name])
		print("LABEL %s %s" % [name, plate.size])
		plate.queue_free()
	return false
