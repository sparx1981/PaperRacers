class_name BlackBox
extends Node
## Notes down what the game is doing, so that if it stops by itself the next launch can say where, and what
## Android gave as the reason. Nothing leaves the phone.

const FILE := "user://last_run.txt"
const KEEP := 9           # lines shown
const REASONS := ["unknown", "the game closed itself", "stopped by a signal", "out of memory", "crash in the game", "crash in native code",
	"stopped responding", "failed to start", "permission change", "used too much", "closed by you", "stopped by you", "a part it needs stopped", "other", "frozen", "app updated", "app state changed"]

var report := ""          # empty unless the last run ended badly
var _lines: PackedStringArray = []
var _wait := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var old := FileAccess.get_file_as_string(FILE) if FileAccess.file_exists(FILE) else ""
	# Written over first: should asking Android fail, it is not asked again at every launch.
	note("started %s, %s" % [ProjectSettings.get_setting("application/config/version"), OS.get_model_name()])
	var lines := old.strip_edges().split("\n", false)
	if lines.size() > 0 and not lines[-1].begins_with("away"):
		report = "\n".join(lines.slice(-KEEP)) + "\n" + _android()
		print("last run ended badly:\n", report)


func note(what: String) -> void:
	_lines.append("%s  %s  [%d fps, %d MB, video %d MB]" % [Time.get_time_string_from_system(), what, Engine.get_frames_per_second(),
		OS.get_static_memory_usage() / 1048576, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	if _lines.size() > KEEP + 6:
		_lines = _lines.slice(-KEEP)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines) + "\n")
		f.close()


func _process(delta: float) -> void:
	_wait += delta
	if _wait > 10.0:      # so the last line is never old
		_wait = 0.0
		if _lines[-1].contains("  running  "):
			_lines.remove_at(_lines.size() - 1)
		note("running")


## Leaving or closing the game is a proper ending; Android may do as it likes with it after that.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		_away()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		note("back again")


func _away() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines) + "\naway\n")
		f.close()


## Android 11 and later remember why an app last ended, with the crash itself for native code.
func _android() -> String:
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var version: Variant = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if version == null or int(version.SDK_INT) < 30:
		return "Android is too old to say why"
	var context: Variant = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var manager: Variant = context.getSystemService("activity") if context else null
	var list: Variant = manager.getHistoricalProcessExitReasons(context.getPackageName(), 0, 1) if manager else null
	if list == null or list.size() == 0:
		return "Android gave no reason"
	var end: Variant = list.get(0)
	var why := int(end.getReason())
	var said := "Android: %s (%d, status %d), using %d MB. %s" % [REASONS[why] if why < REASONS.size() else "?", why, end.getStatus(), int(end.getPss()) / 1024, str(end.getDescription())]
	var stream: Variant = end.getTraceInputStream() if why in [5, 6] else null
	if stream:
		var bytes: Variant = stream.readAllBytes()
		if bytes is PackedByteArray:
			said += "\n" + _telling(bytes)
	return said


## The readable words of a crash record that name a library, a function or a signal.
func _telling(bytes: PackedByteArray) -> String:
	var found: PackedStringArray = []
	var word := PackedByteArray()
	for b in bytes.slice(0, 400000):
		if b >= 32 and b < 127:
			word.append(b)
			continue
		if word.size() > 5:
			var w := word.get_string_from_ascii()
			if (w.contains(".so") or w.begins_with("SIG") or w.begins_with("SEGV") or w.contains("gl") or w.contains("abort") or w.contains("Godot")) and not found.has(w) and found.size() < 16:
				found.append(w.right(70))
		word.clear()
	return "  ".join(found)
