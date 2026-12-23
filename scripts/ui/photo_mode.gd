class_name PhotoMode
extends Control
## Photo mode, off the pause page: the race stands still and the camera goes round the car. Drag to go round it, pinch or
## scroll to come closer; on a controller the right stick turns and the triggers come closer. After Paper Rally's.

signal closed

const COLOURS := [["As raced", Vector3.ONE, 1.0, 1.0], ["Warm", Vector3(1.09, 1.0, 0.86), 1.08, 1.03], ["Cool", Vector3(0.90, 0.99, 1.12), 1.0, 1.03],
	["Faded", Vector3(1.05, 1.0, 0.92), 0.62, 0.88], ["Black and white", Vector3(1.03, 1.0, 0.95), 0.0, 1.10]]
const BLURS := [["Off", 0.0], ["Soft", 0.8], ["Strong", 1.7]]
const FRAMES := ["None", "Border", "Postcard"]
const NEAR := 5.0
const FAR := 85.0
const FOLDER := "user://photos"

var menu: Menu
var cam: RaceCamera
var car: Car
var place := ""         # what the postcard says
var sfx: Sfx

var _yaw := 0.0
var _pitch := 0.3
var _dist := 16.0
var _colour := 0
var _blur := 0
var _frame := 0
var _bar: HBoxContainer
var _say: PanelContainer
var _words: Label
var _sheet: CanvasLayer
var _look: ShaderMaterial
var _border: Border
var _touches := {}
var _pinch := 0.0
var _tap := Vector2.INF      # a finger put down while the buttons are hidden: letting go brings them back
var _busy := false
var _last := ""              # the picture saved last, for sharing
var _was: Array              # how the camera stood in the race


func _init(m: Menu, c: RaceCamera, who: Car, where: String, sounds: Sfx) -> void:
	menu = m
	cam = c
	car = who
	place = where
	sfx = sounds


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_was = [cam.transform, cam.fov, cam.near, cam.h_offset, cam.v_offset]
	_yaw = car.h + 0.6        # from the front, a little to one side
	cam.posing = true
	cam.near = 0.6
	cam.fov = 46.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	_sheet = CanvasLayer.new()      # over the race's colours and under the buttons
	_sheet.layer = -4
	add_child(_sheet)
	_look = ShaderMaterial.new()
	_look.shader = preload("res://shaders/photo.gdshader")
	var pane := ColorRect.new()
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.material = _look
	_sheet.add_child(pane)
	_border = Border.new()
	_border.words = place
	add_child(_border)
	_say = PanelContainer.new()
	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_say.add_theme_stylebox_override("panel", TornBox.make("paper", {"cut": 8.0, "margins": Vector4(24, 9, 24, 11)}))
	_words = menu._text("Drag to go round the car. Pinch to come closer.", 22, 700)
	_say.add_child(_words)
	_say.position = Vector2(Menu.EDGE, 24)
	add_child(_say)
	_buttons()
	_place()
	_apply()


func _buttons(hold := 0) -> void:
	if _bar:
		_bar.queue_free()
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 12)
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_left = Menu.EDGE
	_bar.offset_right = -Menu.EDGE
	_bar.offset_top = -98
	_bar.offset_bottom = -30
	add_child(_bar)
	var list: Array = [["Back", func(): closed.emit(), 116], ["Colour: %s" % COLOURS[_colour][0], _turn.bind("colour"), 300], ["Blur: %s" % BLURS[_blur][0], _turn.bind("blur"), 196],
		["Frame: %s" % FRAMES[_frame], _turn.bind("frame"), 232], ["Hide", _hide, 108]]
	if _last != "":
		list.append(["Share", _share, 116])
	list.append(["Save", _save, 132])
	for k in list.size():
		var b := menu._button(list[k][0], list[k][1], 0.0, false, k == list.size() - 1)
		b.custom_minimum_size.x = list[k][2]
		b.add_theme_font_size_override("font_size", 21)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bar.add_child(b)
		if k == hold:
			b.grab_focus.call_deferred()


func _turn(what: String) -> void:
	match what:
		"colour": _colour = (_colour + 1) % COLOURS.size()
		"blur": _blur = (_blur + 1) % BLURS.size()
		"frame": _frame = (_frame + 1) % FRAMES.size()
	_buttons({"colour": 1, "blur": 2, "frame": 3}[what])
	_apply()


func _apply() -> void:
	var c: Array = COLOURS[_colour]
	_look.set_shader_parameter("tint", c[1])
	_look.set_shader_parameter("rich", c[2])
	_look.set_shader_parameter("hard", c[3])
	_look.set_shader_parameter("blur", BLURS[_blur][1])
	_sheet.visible = _colour > 0 or _blur > 0
	_border.style = _frame
	_border.queue_redraw()


func _hide() -> void:
	_bar.hide()
	_say.hide()
	_tap = Vector2.INF


func _show_all() -> void:
	_bar.show()
	(_bar.get_child(4) as Button).grab_focus()


func leave() -> void:
	cam.posing = false
	cam.transform = _was[0]
	cam.fov = _was[1]
	cam.near = _was[2]
	cam.h_offset = _was[3]
	cam.v_offset = _was[4]


## The phone's back button, or the like, on a controller.
func back() -> void:
	if _busy:
		return
	if _bar.visible:
		closed.emit()
	else:
		_show_all()


# --- the picture -----------------------------------------------------------------------------------

func _save() -> void:
	if _busy:
		return
	_busy = true
	_bar.hide()
	_say.hide()
	for k in 2:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if sfx:
		sfx.play("shutter", -3.0)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.35).finished.connect(flash.queue_free)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var title := "PaperRacers_%s.jpg" % Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "_")
	var path := FOLDER + "/" + title
	# Packing the picture takes the phone a moment, so it is done beside the game.
	var job := WorkerThreadPool.add_task(func(): img.save_jpg(path, 0.94))
	while not WorkerThreadPool.is_task_completed(job):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	_last = ""
	_words.text = _keep(path, title)
	_say.show()
	_buttons(6 if _last != "" else 5)
	_busy = false


## Puts a saved picture where other apps find it. Gives back what to tell the player.
func _keep(path: String, title: String) -> String:
	if not FileAccess.file_exists(path):
		return "The picture could not be saved."
	var full := ProjectSettings.globalize_path(path)
	if Engine.has_singleton("AndroidRuntime"):
		var album: Variant = JavaClassWrapper.wrap("com.paperracers.pad.Album")
		var said: String = str(album.keep(Engine.get_singleton("AndroidRuntime").getApplicationContext(), full, title)) if album else ""
		if said.begins_with("content:"):
			_last = said
			return "Saved to your gallery, in the album Paper Racers."
		return "Saved inside the game only: the phone would not take it (%s)." % said
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pictures != "" and DirAccess.make_dir_recursive_absolute(pictures + "/Paper Racers") == OK and DirAccess.copy_absolute(path, pictures + "/Paper Racers/" + title) == OK:
		return "Saved: %s/Paper Racers/%s" % [pictures, title]
	return "Saved: " + full


func _share() -> void:
	var album: Variant = JavaClassWrapper.wrap("com.paperracers.pad.Album")
	if album:
		album.share(Engine.get_singleton("AndroidRuntime").getActivity(), _last)


# --- moving the camera -------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _bar.visible and not _busy and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_show_all()


func _gui_input(event: InputEvent) -> void:
	if not _bar.visible and not _busy and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_tap = event.position
		elif _tap.distance_to(event.position) < 14.0:
			_show_all()
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch = 0.0
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			var at: Array = _touches.values()
			var wide: float = (at[0] as Vector2).distance_to(at[1])
			if _pinch > 0.0:
				_closer(_pinch / maxf(wide, 1.0))
			_pinch = wide
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _touches.size() < 2:
		_go_round(-event.relative.x * 0.006, event.relative.y * 0.005)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_closer(0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)


func _go_round(by: float, up: float) -> void:
	_yaw = wrapf(_yaw + by, -PI, PI)
	_pitch = clampf(_pitch + up, 0.03, 1.5)


func _closer(by: float) -> void:
	_dist = clampf(_dist * by, NEAR, FAR)


func _process(delta: float) -> void:
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if stick.length() > 0.18:
			_go_round(-stick.x * delta * 1.7, stick.y * delta * 1.1)
		var pull := Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT)
		if absf(pull) > 0.12:
			_closer(1.0 - pull * delta * 1.2)
	_place()


func _place() -> void:
	var at := car.global_position + Vector3.UP * 0.7
	var eye := at + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist
	eye.y = maxf(eye.y, maxf(car.track.ground(Vector2(eye.x, eye.z)), 0.0) + 0.7)
	cam.look_at_from_position(eye, at, Vector3.UP)
	cam.focus = car.pos
	cam.seen = car.pos
	cam.seen_y = car.y
	_look.set_shader_parameter("focus_y", cam.unproject_position(at).y / maxf(get_viewport_rect().size.y, 1.0))


## A paper edge round the picture; the postcard also says where it was taken.
class Border extends Control:
	const PAPER := Color("#f6eedd")
	const INK := Color("#2c231f")

	var style := 0
	var words := ""

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if style == 0:
			return
		var edge := size.y * 0.032
		var foot := edge if style == 1 else size.y * 0.135
		# Cut by hand: the inner edge is not quite straight.
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var inner := Rect2(edge, edge, size.x - edge * 2.0, size.y - edge - foot)
		var corners := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
		var outer := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
		for k in 4:
			var a: Vector2 = corners[k]
			var b: Vector2 = corners[(k + 1) % 4]
			var side := PackedVector2Array([outer[(k + 1) % 4], outer[k]])
			var line := PackedVector2Array([a])
			var n := maxi(3, int(a.distance_to(b) / 42.0))
			for i in range(1, n):
				line.append(a.lerp(b, float(i) / n) + (b - a).normalized().orthogonal() * rng.randf_range(-1.6, 1.6))
			line.append(b)
			var shade := PackedVector2Array()
			for p in line:
				shade.append(p)
			for i in range(line.size() - 1, -1, -1):
				shade.append(line[i] - (b - a).normalized().orthogonal() * 5.0)
			draw_colored_polygon(shade, Color(0.1, 0.05, 0.0, 0.22))
			side.append_array(line)
			draw_colored_polygon(side, PAPER)
		if style == 2:
			var big := PaperCraft.font("big")
			var tall := int(foot * 0.46)
			var base := size.y - foot * 0.33
			draw_string(big, Vector2(edge * 1.6, base), words.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, tall, INK)
			var name := "PAPER RACERS"
			var wide := big.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
			draw_string(big, Vector2(size.x - edge * 1.6 - wide, base), name, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Color("#cf3b30"))
