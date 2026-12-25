class_name Benchmark
extends CanvasLayer
## Drives three tracks by itself on Low, Medium and High and counts the frames, so the phone's own figures say which suits it.
## The player's settings are lent for the time it takes: main.gd saves nothing meanwhile, and gets them back at the end.

signal over(finished: bool)

## [track, what it stands for]. Each in its own weather and at its own time of day.
const TRACKS := [["lake", "A quiet one"], ["city", "A busy one"], ["harbour", "Rain at night"]]
const LEVELS := ["low", "medium", "high"]
const CAR := "comet"        # the same for everybody, so phones can be compared
const REST := 8.0           # seconds on a still page before each run: a hot phone slows down, and the last run would look worst
const SETTLE := 2.0         # seconds after the start before it counts
const COUNT := 18.0
const FILE := "user://benchmark.cfg"

static var brisk := false      # for a test of the test: hardly any waiting

var _game: Node3D
var _was := {}
var _stopped := false
var _say: Label


func _init(game: Node3D) -> void:
	_game = game
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS


func stop() -> void:
	_stopped = true


func run() -> void:
	var menu: Menu = _game.menu
	_lend()
	_bar(menu)
	var rows: Array = []
	var total := TRACKS.size() * LEVELS.size()
	for t in TRACKS.size():
		for k in LEVELS.size():
			# Each track begins with another setting, so none of them always gets the coolest phone.
			var level: String = LEVELS[(k + t) % LEVELS.size()]
			var id: String = TRACKS[t][0]
			var title: String = Tracks.by_id(id).name
			_say.text = "%d of %d   %s, %s" % [rows.size() + 1, total, title, level.to_upper()]
			menu.notice("Benchmark\n%s" % title)
			_game.get_tree().paused = true
			await _wait(0.2 if rows.is_empty() or brisk else REST)
			if _stopped:
				break
			_game.wear(level)
			_game.set_track(id)
			menu.weather = _game.track.def.weather
			menu.night = _game.track.def.get("night", false)
			menu.dusk = _game.track.def.get("dusk", false)
			_game._new_race("race", "medium", 3)
			_game.touch.visible = false
			var row: Dictionary = await _count()
			if _stopped:
				break
			rows.append(row.merged({"track": id, "level": level}))
	if not _stopped:
		_keep(rows)
	_give_back()
	over.emit(not _stopped)


func _lend() -> void:
	var menu: Menu = _game.menu
	_was = {"graphics": _game.look.graphics, "track": _game.track.key, "car": _game.car_id, "view": _game.cam.zoom, "popups": _game.popups,
		"weather": menu.weather, "night": menu.night, "dusk": menu.dusk}
	_game.car_id = CAR
	_unfold(true)
	_game.cam.set_view(0)


func _give_back() -> void:
	var menu: Menu = _game.menu
	_game.wear(_was.graphics)
	_game.car_id = _was.car
	_unfold(_was.popups)
	_game.cam.set_view(_was.view)
	_game.set_track(_was.track)
	menu.weather = _was.weather
	menu.night = _was.night
	menu.dusk = _was.dusk


func _unfold(on: bool) -> void:
	_game.popups = on
	if _game.scenery:
		_game.scenery.popups = on


func _bar(menu: Menu) -> void:
	var plate := PanelContainer.new()
	plate.theme = menu.theme
	plate.add_theme_stylebox_override("panel", TornBox.make("paper", {"card": true, "cut": 10.0, "margins": Vector4(26, 8, 10, 10)}))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	plate.add_child(row)
	_say = menu._text("", 24, 800)
	_say.custom_minimum_size.x = 420
	row.add_child(_say)
	var b := menu._button("Stop", stop, 130)
	b.custom_minimum_size.y = 56
	row.add_child(b)
	add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)


func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _stopped:
		await _game.get_tree().process_frame


## Waits for the start, then counts. The clock on the wall, not the engine's: that one is smoothed.
func _count() -> Dictionary:
	while _game.race.time < SETTLE and not _stopped:
		await _game.get_tree().process_frame
	var took := PackedFloat32Array()
	var draws := 0.0
	var tris := 0.0
	var began := Time.get_ticks_usec()
	var last := began
	var long := (3.0 if brisk else COUNT) * 1000000.0
	while last - began < long and not _stopped:
		await _game.get_tree().process_frame
		var now := Time.get_ticks_usec()
		took.append((now - last) / 1000.0)
		last = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	if took.is_empty():
		return {}
	return figures(took).merged({"draws": roundi(draws / took.size()), "tris": roundi(tris / took.size())})


## Frames a second on average, and over the slowest hundredth of the frames, from how many milliseconds each took.
static func figures(took: PackedFloat32Array) -> Dictionary:
	var all := 0.0
	for ms in took:
		all += ms
	var sorted := took.duplicate()
	sorted.sort()
	var few := maxi(ceili(sorted.size() * 0.01), 1)
	var slow := 0.0
	for ms in sorted.slice(-few):
		slow += ms
	return {"fps": 1000.0 * took.size() / all, "low": 1000.0 * few / slow}


static func _keep(rows: Array) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "rows", rows)
	cfg.set_value("run", "when", Time.get_datetime_string_from_system(false, true).left(16))
	cfg.set_value("run", "version", str(ProjectSettings.get_setting("application/config/version")))
	cfg.set_value("run", "screen", DisplayServer.screen_get_refresh_rate())
	cfg.save(FILE)


## The last whole run: "rows", "when", "version" and "screen". Empty if there has been none.
static func last() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return {}
	var rows: Variant = cfg.get_value("run", "rows", [])
	if not rows is Array or rows.size() != TRACKS.size() * LEVELS.size():
		return {}
	return {"rows": rows, "when": cfg.get_value("run", "when", ""), "version": cfg.get_value("run", "version", ""), "screen": float(cfg.get_value("run", "screen", 60.0))}


static func row_of(run: Dictionary, track: String, level: String) -> Dictionary:
	for r: Dictionary in run.rows:
		if r.track == track and r.level == level:
			return r
	return {"fps": 0.0, "low": 0.0, "draws": 0, "tris": 0}


## Whether a setting stays close to 60 frames a second on all three tracks.
static func is_smooth(run: Dictionary, level: String) -> bool:
	var aim := minf(run.screen if run.screen > 1.0 else 60.0, 60.0) * 0.92
	return TRACKS.all(func(t: Array) -> bool: return row_of(run, t[0], level).fps >= aim)


## The best-looking setting that is smooth; Low if none is.
static func best(run: Dictionary) -> String:
	var out := "low"
	for level: String in LEVELS:
		if is_smooth(run, level):
			out = level
	return out


## To paste into a message.
static func report(run: Dictionary) -> String:
	var out: PackedStringArray = ["Paper Racers %s benchmark, %s" % [run.version, run.when],
		"%s, %s, screen %.0f Hz" % [OS.get_model_name(), RenderingServer.get_video_adapter_name(), run.screen]]
	for t: Array in TRACKS:
		for level: String in LEVELS:
			var r := row_of(run, t[0], level)
			out.append("%s, %s: %.0f fps, slowest 1%% %.0f fps, %d draws, %dk triangles" % [Tracks.by_id(t[0]).name, level, r.fps, r.low, r.draws, roundi(r.tris / 1000.0)])
	out.append("Best: %s" % best(run))
	return "\n".join(out)
