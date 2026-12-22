class_name Boot
extends Node
## Test-build start-up, for finding a crash on a phone we cannot reach. The game is loaded one step at a
## time, noting each step on disk. If the app closed last time, the next launch switches off one more new
## feature, and once it starts, a box on screen says what was off and where it stopped before.

const FILE := "user://boot.cfg"
const VERSION := "0.8.2 test"
const DEFINES := {"reflections": "NO_REFLECTIONS", "snow tracks": "NO_TRACKS", "headlights": "NO_HEADLIGHTS"}
const ORDER := ["reflections", "snow tracks", "headlights", "weather", "surfaces", "water", "smoothing", "shadows", "scenery"]
const STUB := """
const float w_night = 0.0;
const float w_wet = 0.0;
const float w_snow = 0.0;
const vec4 w_rect = vec4(0.0);
const vec4 w_groove = vec4(0.0);
uniform sampler2D w_lamps : hint_default_black;
uniform sampler2D w_grooves : hint_default_black;
vec2 w_uv(vec3 wp) { return vec2(0.0); }
vec3 night_light(vec3 wp) { return vec3(0.0); }
float w_snow_height(vec2 uv) { return 0.0; }
"""

static var off: Array = []
static var _node: Boot

var _history: Array = []
var _stage := ""
var _label: Label
var _panel: PanelContainer
var _errors := ""
var _kept: Array = []   # changed shaders, held so the game gets these copies


## Called by the game before each part of its start-up. Does nothing when run without this screen.
static func step(name: String) -> void:
	if _node == null:
		return
	await _node._frames(12)   # the part before is drawn first, so a crash is still put down to it
	_node._note(name, true)
	await _node._frames(2)


static func active() -> bool:
	return _node != null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _ready() -> void:
	_node = self
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	if cfg.get_value("boot", "version", "") != VERSION:
		cfg.clear()   # a new build starts again with everything switched on
	off = cfg.get_value("boot", "off", [])
	_history = cfg.get_value("boot", "history", [])
	if cfg.get_value("boot", "running", false):
		_history.append(str(cfg.get_value("boot", "stage", "?")))
		for k: String in ORDER:
			if not off.has(k):
				off.append(k)
				break
		_errors = _last_errors()
	_build_screen()
	await Boot.step("opening")
	await Boot.step("loading the game")
	const INCLUDE := '#include "res://shaders/weather.gdshaderinc"'
	var instead := STUB
	if not off.has("weather"):
		instead = ""
		for k: String in DEFINES:
			if off.has(k):
				instead += "#define %s\n" % DEFINES[k]
		instead += INCLUDE
	if instead != INCLUDE:
		for p: String in ["res://shaders/paper.gdshader", "res://shaders/surface.gdshader", "res://shaders/water.gdshader"]:
			var s: Shader = load(p)
			s.code = s.code.replace(INCLUDE, instead)
			_kept.append(s)
	if off.has("smoothing"):
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)


## The game says it is up. Watch it run for a few seconds before calling it good.
static func started() -> void:
	if _node == null:
		return
	_node._note("first seconds of the title screen", true)
	await _node.get_tree().create_timer(5.0, true).timeout
	_node._note("running", false)
	_node._report()


func _note(stage: String, running: bool) -> void:
	_stage = stage
	var cfg := ConfigFile.new()
	cfg.set_value("boot", "version", VERSION)
	cfg.set_value("boot", "off", off)
	cfg.set_value("boot", "history", _history)
	cfg.set_value("boot", "stage", stage)
	cfg.set_value("boot", "running", running)
	cfg.save(FILE)
	print("boot: ", stage)
	if _label and running:
		_label.text = "%s · starting: %s%s" % [VERSION, stage, "" if off.is_empty() else "\nswitched off: " + ", ".join(off)]


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_panel = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.08, 0.1, 0.9)
	box.set_content_margin_all(14)
	box.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.text = VERSION
	_panel.add_child(_label)


func _report() -> void:
	var lines := ["%s · STARTED OK · please screenshot this box (tap it to hide)" % VERSION,
		"Phone: %s · %s · %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"Switched off: " + ("nothing" if off.is_empty() else ", ".join(off)),
		"Closed before at: " + ("never" if _history.is_empty() else " / ".join(_history))]
	if _errors != "":
		lines.append("Errors last time:\n" + _errors)
	_label.text = "\n".join(lines)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_panel.hide())


## The error lines of the log the last run left behind.
func _last_errors() -> String:
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return ""
	var old := Array(dir.get_files()).filter(func(f: String): return f != "godot.log" and f.ends_with(".log"))
	if old.is_empty():
		return ""
	old.sort()
	var out: Array = []
	for line: String in FileAccess.get_file_as_string("user://logs/" + str(old[-1])).split("\n"):
		if line.contains("ERROR") or line.contains("SHADER"):
			out.append(line.strip_edges().left(110))
	return "\n".join(out.slice(maxi(0, out.size() - 5)))
