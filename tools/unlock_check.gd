extends SceneTree
## What a free player can and cannot do. Run with:  godot --headless --script tools/unlock_check.gd -- --free
var _main: Node
var _frame := 0
var _bad := 0


func _initialize() -> void:
	DirAccess.remove_absolute("user://entitlements.cfg")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _ok(what: String, good: bool) -> void:
	if not good:
		_bad += 1
	print(("ok    " if good else "FAIL  ") + what)


func _buttons(n: Node, out: Array) -> Array:
	if n is Button and not n.is_queued_for_deletion():
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)
	return out


func _press(menu: Node, start: String) -> bool:
	for b: Button in _buttons(menu, []):
		if b.text.begins_with(start):
			b.pressed.emit()
			return true
	return false


func _process(_dt: float) -> bool:
	_frame += 1
	if _frame == 5:
		var U: Script = load("res://scripts/unlock.gd")
		var menu: Node = _main.menu
		_ok("free version", not U.is_full())
		_ok("starts on a free car and track", U.car_open(_main.car_id) and U.track_open(menu.track_id, menu.reverse))
		_ok("three free tracks, one way", U.track_open("lake") and U.track_open("canyon") and U.track_open("pass") and not U.track_open("lake", true) and not U.track_open("city"))
		_ok("only race", U.mode_open("race") and not U.mode_open("trial") and not U.mode_open("cup") and not U.mode_open("knockout"))
		for mode: String in ["Championship", "Knock-out", "Time trial", "Get the full"]:
			menu.title()
			_press(menu, mode.to_upper())
			_ok("%s opens the full game page" % mode, menu._page_now.begins_with("Full game"))
		menu.mode = "race"
		menu.car_select()
		menu.car_id = "comet"
		_press(menu, "SELECT")
		_ok("a locked car cannot be taken on", menu._page_now.begins_with("Full game"))
		_main._start_race("race", "medium", 1)    # car is free in main, but:
		menu.track_id = "city"
		_main._start_race("race", "medium", 1)
		_ok("a locked track cannot be raced", menu._page_now.begins_with("Full game"))
		_main._store.set_full(true, "debug")
		_ok("unlocked", U.is_full() and U.race_open("cup", "comet", "city", true))
		_main._store.set_full(false, "debug")
		_ok("locked again", not U.is_full())
		_ok("an offer between a race and what follows", _main._offer(_main._show_title) and menu._page_now.begins_with("Full game"))
		_ok("one offer only", not _main._offer(_main._show_title))
		DirAccess.remove_absolute("user://entitlements.cfg")
		print("%d failed" % _bad)
		quit(1 if _bad else 0)
		return true
	return false
