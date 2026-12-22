class_name Boot
extends Node
## Test-build start-up, for finding a crash on a phone we cannot reach. The game first loads with no
## weather code at all, which that phone is known to open. Then the weather is put back one piece at a
## time. If a piece closes the app, the next launch leaves it out, carries on with the rest, and asks
## Android what happened. The result can be copied from the screen.

const FILE := "user://boot.cfg"
const VERSION := "0.8.5 test"
const SHADERS := ["res://shaders/paper.gdshader", "res://shaders/surface.gdshader", "res://shaders/water.gdshader"]
const INCLUDE := '#include "res://shaders/weather.gdshaderinc"'
const FLAGS := ["NIGHT", "WATER_FX", "LAMPS", "HEADLIGHTS", "CARD_TRACKS", "SNOW", "TRACKS", "WET", "REFLECTIONS"]
const BUILT := "lamp posts and images"
# name, the shader flag it switches on, the piece it needs first
const PROBES := [
	["weather settings", "", ""],
	["night setting", "NIGHT", "weather settings"],
	["water changes", "WATER_FX", "weather settings"],
	["lamp light", "LAMPS", "night setting"],
	["headlights", "HEADLIGHTS", "night setting"],
	["snow on cards", "CARD_TRACKS", "weather settings"],
	["snow on the ground", "SNOW", "weather settings"],
	["snow tracks", "TRACKS", "snow on the ground"],
	["wet ground", "WET", "weather settings"],
	["reflections and rain rings", "REFLECTIONS", "wet ground"],
	[BUILT, "", ""],
	["rain", "", BUILT],
	["snow", "", BUILT],
	["fog", "", BUILT],
]
const MOST_CLOSES := 4   # then stop and report: the pattern is clear enough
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

static var off: Array = []   # "weather" while testing: nothing of it is built until it is tried
static var _node: Boot

var _cfg := ConfigFile.new()
var _passed: Array = []
var _failed: Array = []
var _closes: Array = []       # what Android said each time
var _together_failed := false
var _shaders: Array = []
var _original: Array = []
var _game: Node
var _built := false
var _label: Label
var _panel: PanelContainer
var _box: VBoxContainer


## Called by the game before each part of its start-up. Does nothing when run without this screen.
static func step(name: String) -> void:
	if _node == null:
		return
	await _node._frames(8)
	_node._say("starting: " + name)
	_node._note("start-up: " + name)
	await _node._frames(2)


## The game says it is up.
static func started() -> void:
	if _node != null:
		_node._run()


func _ready() -> void:
	_node = self
	off = ["weather"]
	_cfg.load(FILE)
	if _cfg.get_value("boot", "version", "") != VERSION:
		_cfg.clear()
	_passed = _cfg.get_value("boot", "passed", [])
	_failed = _cfg.get_value("boot", "failed", [])
	_closes = _cfg.get_value("boot", "closes", [])
	_together_failed = _cfg.get_value("boot", "together_failed", false)
	_build_screen()
	if _cfg.get_value("boot", "running", false):
		var at := str(_cfg.get_value("boot", "current", "?"))
		_cfg.set_value("boot", "running", false)
		if at == "together":
			_together_failed = true
		elif not at.begins_with("start-up") and not _failed.has(at):
			_failed.append(at)
		_save()
		_closes.append("Closed at: %s\n%s" % [at, _android_says()])
		_save()
	for p: String in SHADERS:
		var s: Shader = load(p)
		_shaders.append(s)
		_original.append(s.code)
	_set_shaders([])
	await Boot.step("loading the game")
	_game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_game)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save() -> void:
	_cfg.set_value("boot", "version", VERSION)
	_cfg.set_value("boot", "passed", _passed)
	_cfg.set_value("boot", "failed", _failed)
	_cfg.set_value("boot", "closes", _closes)
	_cfg.set_value("boot", "together_failed", _together_failed)
	_cfg.save(FILE)


## Note on disk what is about to be tried, so that a crash can be put down to it.
func _note(current: String) -> void:
	_cfg.set_value("boot", "current", current)
	_cfg.set_value("boot", "running", true)
	_save()
	print("boot: ", current)


func _say(text: String) -> void:
	_label.text = "%s · %s\nIf it closes, just open it again." % [VERSION, text]


func _run() -> void:
	await _frames(20)
	_game.menu.visible = false
	if not _together_failed and not _passed.is_empty():
		_say("putting back what has already passed")
		_note("together")
		await _apply(_passed)
	var n := 0
	for probe: Array in PROBES:
		n += 1
		var name: String = probe[0]
		if _together_failed or _failed.size() >= MOST_CLOSES:
			break
		if _passed.has(name) or _failed.has(name) or (probe[2] != "" and not _passed.has(probe[2])):
			continue
		_say("testing %s (%d of %d)" % [name, n, PROBES.size()])
		await _frames(3)
		_note(name)
		await _apply(_passed + [name])
		_passed.append(name)
		_save()
	_note("tidying up")
	_quiet()
	await _frames(40)
	_cfg.set_value("boot", "running", false)
	_save()
	_game.menu.visible = true
	_report()


# --- putting the weather back ---------------------------------------------------------------------

## Make the game use just these pieces, and draw them long enough for a fault to show.
func _apply(pieces: Array) -> void:
	_set_shaders(pieces)
	if pieces.has(BUILT):
		if not _built:
			_built = true
			off = []
			_game._weather.setup(_game.track, _game._lake, _game._world, _game._sfx)
		for kind: String in ["rain", "snow", "fog"]:
			if pieces.has(kind):
				_game._set_weather(kind, true)
				if kind == "snow":
					_game._weather.try_tracks(_game.car.pos)
				await _frames(40)
		_game._set_weather("clear", false)
	_loud()
	await _frames(45)


func _set_shaders(pieces: Array) -> void:
	var head := ""
	for flag: String in FLAGS:
		if not PROBES.any(func(p): return p[1] == flag and pieces.has(p[0])):
			head += "#define NO_%s\n" % flag
	var instead: String = head + (INCLUDE if pieces.has("weather settings") else STUB)
	for i in _shaders.size():
		var code: String = (_original[i] as String).replace(INCLUDE, instead)
		if (_shaders[i] as Shader).code != code:
			(_shaders[i] as Shader).code = code


## Set every weather value high, so the new parts of the shaders really run.
func _loud() -> void:
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.3, 0.2, 0.1, 0.5))
	var map := ImageTexture.create_from_image(image)
	_values({"w_night": 1.0, "w_wet": 1.0, "w_snow": 1.0, "w_groove": Vector4(2, 0.001, 200, 0), "w_rect": Vector4(-200, -200, 0.0025, 0.0025),
		"w_head0": Vector4(_game.car.pos.x, _game.car.pos.y, 0, 1), "w_lamps": map, "w_grooves": map}, 0.92)


func _quiet() -> void:
	_values({"w_night": 0.0, "w_wet": 0.0, "w_snow": 0.0, "w_groove": Vector4.ZERO, "w_head0": Vector4.ZERO}, 0.0)
	if _built:
		_game._set_weather("clear", false)


func _values(values: Dictionary, winter: float) -> void:
	for m: ShaderMaterial in _game._world.materials:
		for k: String in values:
			m.set_shader_parameter(k, values[k])
	for m: ShaderMaterial in _game._world.wintry:
		m.set_shader_parameter("winter", winter)


# --- what Android has to say ---------------------------------------------------------------------

## The app's own crash lines: its log, and Android's record of the last time it stopped.
func _android_says() -> String:
	if OS.get_name() != "Android":
		return "(not an Android phone)"
	var lines: Array = []
	var out: Array = []
	OS.execute("logcat", ["-d", "-b", "main", "-b", "crash", "-t", "2000"], out)
	if not out.is_empty():
		for line: String in str(out[0]).split("\n"):
			for mark: String in ["Fatal signal", "F DEBUG", "F libc", " #0", "SIGSEGV", "SIGABRT", "Adreno", "SHADER ERROR", "E godot"]:
				if line.contains(mark):
					lines.append(line.right(-19).strip_edges().left(150))
					break
	var said := "Log:\n" + "\n".join(lines.slice(maxi(0, lines.size() - 25)))
	# Reading the record calls into Android itself; if that ever closed the app, do not try again.
	if Engine.has_singleton("AndroidRuntime") and not _cfg.get_value("boot", "reading_record", false):
		_cfg.set_value("boot", "reading_record", true)
		_cfg.save(FILE)
		said += "\nRecord:\n" + _record()
		_cfg.set_value("boot", "reading_record", false)
		_cfg.save(FILE)
	return said


func _record() -> String:
	var runtime = Engine.get_singleton("AndroidRuntime")
	var context = runtime.getApplicationContext()
	if context == null:
		return "(no context)"
	var manager = context.getSystemService("activity")
	if manager == null:
		return "(no activity manager)"
	var list = manager.getHistoricalProcessExitReasons(context.getPackageName(), 0, 1)
	if list == null or list.size() == 0:
		return "(nothing recorded)"
	var info = list.get(0)
	var said := "reason %s, status %s, %s" % [str(info.getReason()), str(info.getStatus()), str(info.getDescription())]
	var stream = info.getTraceInputStream()
	if stream == null:
		return said + " (no trace)"
	var bytes := PackedByteArray()
	var until := Time.get_ticks_msec() + 6000
	while bytes.size() < 1500000 and Time.get_ticks_msec() < until:
		var b = stream.read()
		if b == null or b < 0:
			break
		bytes.append(b)
	return said + "\n" + read_tombstone(bytes)


## Android's crash record is a protobuf "tombstone". Take the signal and the crashed thread's call stack.
static func read_tombstone(bytes: PackedByteArray) -> String:
	var top := _fields(bytes)
	var tid := 0
	var out: Array = []
	for f: Array in top:
		if f[0] == 6:
			tid = f[1]
		elif f[0] == 10 and f[1] is PackedByteArray:
			var words: Array = []
			for g: Array in _fields(f[1]):
				if (g[0] == 2 or g[0] == 4) and g[1] is PackedByteArray:
					words.append((g[1] as PackedByteArray).get_string_from_utf8())
			out.append("signal " + " ".join(words))
		elif f[0] == 14 and f[1] is PackedByteArray:
			out.append("abort: " + (f[1] as PackedByteArray).get_string_from_utf8().left(200))
	for f: Array in top:
		if f[0] != 16 or not f[1] is PackedByteArray:
			continue
		var key := 0
		var thread := PackedByteArray()
		for g: Array in _fields(f[1]):
			if g[0] == 1:
				key = g[1]
			elif g[0] == 2 and g[1] is PackedByteArray:
				thread = g[1]
		if key != tid:
			continue
		var count := 0
		for g: Array in _fields(thread):
			if g[0] == 2 and g[1] is PackedByteArray:
				out.append("thread " + (g[1] as PackedByteArray).get_string_from_utf8())
			elif g[0] == 4 and g[1] is PackedByteArray and count < 24:
				var fn := ""
				var file := ""
				var pc := 0
				for h: Array in _fields(g[1]):
					if h[0] == 1:
						pc = h[1]
					elif h[0] == 4 and h[1] is PackedByteArray:
						fn = (h[1] as PackedByteArray).get_string_from_utf8()
					elif h[0] == 6 and h[1] is PackedByteArray:
						file = (h[1] as PackedByteArray).get_string_from_utf8()
				out.append("#%d %s +%x %s" % [count, file.get_file(), pc, fn.left(90)])
				count += 1
	return "\n".join(out) if not out.is_empty() else "(%d bytes, nothing readable)" % bytes.size()


## The fields of one protobuf message: [number, value], where the value is an int or the bytes.
static func _fields(b: PackedByteArray) -> Array:
	var out: Array = []
	var at := [0]
	var varint := func() -> int:
		var v := 0
		var shift := 0
		while at[0] < b.size() and shift < 64:
			var c := b[at[0]]
			at[0] += 1
			v |= (c & 0x7f) << shift
			shift += 7
			if c < 0x80:
				break
		return v
	while at[0] < b.size():
		var key: int = varint.call()
		var wire := key & 7
		if wire == 0:
			out.append([key >> 3, varint.call()])
		elif wire == 2:
			var length: int = varint.call()
			if length < 0 or at[0] + length > b.size():
				break
			out.append([key >> 3, b.slice(at[0], at[0] + length)])
			at[0] += length
		elif wire == 1:
			at[0] += 8
		elif wire == 5:
			at[0] += 4
		else:
			break
	return out


# --- the box on screen ----------------------------------------------------------------------------

func _build_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_panel = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.08, 0.1, 0.93)
	back.set_content_margin_all(14)
	back.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", back)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	_panel.add_child(_box)
	_label = Label.new()
	_label.custom_minimum_size.x = 900
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.text = VERSION
	_box.add_child(_label)


func report_text() -> String:
	var tried := func(list: Array) -> String:
		return "none" if list.is_empty() else ", ".join(list)
	var left := PROBES.map(func(p): return p[0]).filter(func(n): return not _passed.has(n) and not _failed.has(n))
	var lines := ["%s report" % VERSION,
		"Phone: %s · %s · %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"Works: " + tried.call(_passed),
		"Closed the game: " + tried.call(_failed),
		"Not tried: " + tried.call(left)]
	if _together_failed:
		lines.append("The working pieces closed the game when put back together.")
	lines.append_array(_closes.slice(maxi(0, _closes.size() - 4)))
	return "\n".join(lines)


func _report() -> void:
	var full := report_text()
	var shown := full.split("\n")
	var headline := "FINISHED. Tap COPY REPORT, then paste it into the chat."
	if _failed.is_empty() and not _together_failed:
		headline = "EVERYTHING WORKS. Screenshot this, tap HIDE, then try a snow race at night."
	_label.text = headline + "\n" + "\n".join(shown.slice(0, 5))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_box.add_child(row)
	for choice: Array in [["COPY REPORT", true], ["HIDE", false]]:
		var b := Button.new()
		b.text = choice[0]
		b.custom_minimum_size = Vector2(260, 64)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func():
			if choice[1]:
				DisplayServer.clipboard_set(full)
				b.text = "COPIED"
			else:
				_panel.hide())
		row.add_child(b)
