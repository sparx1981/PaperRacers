class_name BlackBox
extends Node
## Notes down what the game is doing, so that if it stops by itself the next launch can say where, and what
## Android gave as the reason. Nothing leaves the phone.

const FILE := "user://last_run.txt"
const KEPT := "user://last_stop.txt"      # the last such report, until the next
const KEEP := 9           # lines shown
const REASONS := ["unknown", "the game closed itself", "stopped by a signal", "out of memory", "crash in the game", "crash in native code",
	"stopped responding", "failed to start", "permission change", "used too much", "closed by you", "stopped by you", "a part it needs stopped", "other", "frozen", "app updated", "app state changed"]

var report := ""          # empty unless the last run ended badly
var _lines: PackedStringArray = []
var _wait := 0.0
var _phone := ""          # what the whole app holds, the graphics driver's share included


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var old := FileAccess.get_file_as_string(FILE) if FileAccess.file_exists(FILE) else ""
	# Written over first: should asking Android fail, it is not asked again at every launch.
	note("started %s, %s" % [ProjectSettings.get_setting("application/config/version"), OS.get_model_name()])
	var lines := old.strip_edges().split("\n", false)
	if lines.size() > 0 and not lines[-1].begins_with("away"):
		report = "\n".join(lines.slice(-KEEP)) + "\n" + _android()
		print("last run ended badly:\n", report)
		var f := FileAccess.open(KEPT, FileAccess.WRITE)
		if f:
			f.store_string(report)
			f.close()


## The last report there was, "" if the game has never stopped by itself.
static func last_stop() -> String:
	return FileAccess.get_file_as_string(KEPT) if FileAccess.file_exists(KEPT) else ""


func note(what: String) -> void:
	_lines.append("%s  %s  [%d fps, %d MB, video %d MB%s]" % [Time.get_time_string_from_system(), what, Engine.get_frames_per_second(),
		OS.get_static_memory_usage() / 1048576, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), _phone])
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
		WorkerThreadPool.add_task(_weigh)      # its answer goes in with the next line


## What the system says this app holds: memory in all, and pieces of it. The game's own count leaves out the
## graphics driver, and an app is stopped at 65,530 pieces however small they are.
func _weigh() -> void:
	var up := "user://" + "../".repeat(12)      # the only way past Android's own file rules
	var f := FileAccess.open(up + "proc/self/status", FileAccess.READ)
	if f == null:
		return
	var mb := 0
	for line in f.get_buffer(8192).get_string_from_ascii().split("\n"):
		if line.begins_with("VmRSS"):
			mb = int(line.trim_prefix("VmRSS:").strip_edges().get_slice(" ", 0)) / 1024
	f = FileAccess.open(up + "proc/self/maps", FileAccess.READ)
	var pieces := 0
	while f:
		var some := f.get_buffer(65536)
		pieces += some.count(10)
		if some.size() < 1:
			break
	_set_phone.call_deferred(", all %d MB in %d pieces" % [mb, pieces])


func _set_phone(said: String) -> void:
	_phone = said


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
			var where := _where(bytes) if why == 5 else ""
			said += "\n" + (where if where != "" else _telling(bytes))
	return said


## Android's crash record is a protocol buffer (tombstone.proto). From it: the signal, the part of the game that
## was running, and the places in the code it had come through. "" if it cannot be made out.
func _where(bytes: PackedByteArray) -> String:
	var top := _fields(bytes)
	var who: int = top.get(6, [0])[0]
	var said := ""
	if top.has(10):
		var sig := _fields(top[10][0])
		said = "%s %s at %x" % [_words(sig, 2), _words(sig, 4), int(sig.get(9, [0])[0])]
	if top.has(14):
		said += "  " + _words(top, 14).left(160)
	for entry: Variant in top.get(16, []):
		var pair := _fields(entry)
		if int(pair.get(1, [0])[0]) != who or not pair.has(2):
			continue
		var thread := _fields(pair[2][0])
		said += "\nin %s:" % _words(thread, 2)
		for frame: Variant in thread.get(4, []).slice(0, 14):
			var f := _fields(frame)
			said += "  %s+%x %s" % [_words(f, 6).get_file(), int(f.get(1, [0])[0]), _words(f, 4).left(40)]
	return said


## The fields of one protocol buffer message: number -> [values], a value being a whole number or bytes.
func _fields(bytes: PackedByteArray) -> Dictionary:
	var out := {}
	var at := [0]
	while at[0] < bytes.size():
		var key := _varint(bytes, at)
		var value: Variant = null
		match key & 7:
			0:
				value = _varint(bytes, at)
			1:
				at[0] += 8
			2:
				var n := _varint(bytes, at)
				if n < 0 or at[0] + n > bytes.size():
					return out
				value = bytes.slice(at[0], at[0] + n)
				at[0] += n
			5:
				at[0] += 4
			_:
				return out
		if value != null:
			out.get_or_add(key >> 3, []).append(value)
	return out


func _varint(bytes: PackedByteArray, at: Array) -> int:
	var v := 0
	var shift := 0
	while at[0] < bytes.size() and shift < 64:
		var b := bytes[at[0]]
		at[0] += 1
		v |= (b & 127) << shift
		if b < 128:
			break
		shift += 7
	return v


func _words(fields: Dictionary, n: int) -> String:
	var v: Variant = fields.get(n, [""])[0]
	return (v as PackedByteArray).get_string_from_utf8() if v is PackedByteArray else ""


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
