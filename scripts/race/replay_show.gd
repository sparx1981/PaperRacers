class_name ReplayShow
extends Control
## The race shown again as on television: which car, which camera, and a bar to go forward and back. Main moves the cars
## (Race.play) and calls `aim` for every picture instead of letting the camera follow in its usual way.

signal closed
signal sought(time: float)

const VIEWS := ["Director", "Trackside", "Helicopter", "Low chase", "On the car"]
const TURNS := [1, 1, 3, 1, 2, 4, 1, 1, 2, 3, 1, 4]      # what the director goes through
const SHORTEST := 4.5
const LONGEST := 9.0
const HIDE := 4.0
var menu: Menu
var cam: RaceCamera
var race: Race
var tape: ReplayTape
var mat_track: Track
var who := 0                 # number of the car on the tape
var view := 0
var fresh := true            # a new shot: whatever it sees should stand already
var _shot := 1               # what is shown now, a number of VIEWS
var _turn := 0
var _for := 0.0              # how long already
var _spot := Vector3.ZERO    # of the trackside camera
var _spot_s := -1.0
var _at := Vector3.ZERO      # what the camera looks at
var _yaw := 0.0
var _round := 0.0
var _was: Array
var _bar: PanelContainer
var _slider: HSlider
var _clock: Label
var _play: Button
var _cam_button: Button
var _car_button: Button
var _name: PanelContainer
var _tag: PanelContainer
var _quiet := 0.0
var _dragging := false
var stadium: Stadium
var _hidden := 0.0           # for how long yet the helicopter would see only the road above the car


func _init(m: Menu, c: RaceCamera, t: ReplayTape) -> void:
	menu = m
	cam = c
	tape = t


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_was = [cam.zoom, cam.fov, cam.near]
	cam.zoom = RaceCamera.VIEWS.size() - 1
	cam.posing = true
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.closer = 1.0
	_tag = Hud.plate("REPLAY", 26, Vector2(170, 52))
	add_child(_tag)
	_tag.position = Vector2(Menu.EDGE, 18)
	_name = Hud.plate("", 28, Vector2(330, 58))
	add_child(_name)
	_name.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_name.offset_left = Menu.EDGE
	_buttons()
	_place_name()


func show_race(r: Race) -> void:
	race = r
	mat_track = r.track
	_spot_s = -1.0
	fresh = true


func _buttons() -> void:
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", TornBox.make("paper", {"cut": 8.0, "margins": Vector4(18, 10, 18, 14)}))
	add_child(_bar)
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.offset_left = Menu.EDGE
	_bar.offset_right = -Menu.EDGE
	_bar.offset_top = -152
	_bar.offset_bottom = -18
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_bar.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	_slider = HSlider.new()
	_slider.min_value = -Race.COUNTDOWN
	_slider.max_value = tape.length()
	_slider.step = 0.1
	_slider.custom_minimum_size.y = 40
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.drag_started.connect(func(): _dragging = true)
	_slider.drag_ended.connect(func(_moved: bool):
		_dragging = false
		sought.emit(_slider.value))
	top.add_child(_slider)
	_clock = Hud._words("", 22)
	_clock.custom_minimum_size.x = 150
	top.add_child(_clock)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var list: Array = [["Back", back, 1.0], ["- 10 s", jump.bind(-10.0), 1.0], ["Pause", toggle, 1.1], ["+ 10 s", jump.bind(10.0), 1.0], ["", next_view, 2.3], ["", next_car, 2.3]]
	var made: Array = []
	for item: Array in list:
		var b := menu._button(item[0], item[1], 0.0, false, false)
		b.custom_minimum_size = Vector2(0, 56)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 21)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = item[2]
		row.add_child(b)
		made.append(b)
	_play = made[2]
	_cam_button = made[4]
	_car_button = made[5]
	_play.grab_focus.call_deferred()
	_label()


func _label() -> void:
	_cam_button.text = "Camera: %s" % VIEWS[view]
	_car_button.text = "Car: %s" % _called(who)
	_play.text = "Play" if get_tree().paused else "Pause"


func _called(which: int) -> String:
	return "You" if which == tape.cars.size() - 1 else race.shown[which].name if race else ""


func back() -> void:
	closed.emit()


func toggle() -> void:
	if get_tree().paused and race.time >= tape.length() - 0.05:      # at the end: once more
		sought.emit(-Race.COUNTDOWN)
	get_tree().paused = not get_tree().paused
	_label()


## It has come to the end.
func over() -> void:
	get_tree().paused = true
	_wake()
	_label()


func jump(by: float) -> void:
	sought.emit(clampf(race.time + by, -Race.COUNTDOWN, tape.length() - 0.2))


func next_view() -> void:
	view = (view + 1) % VIEWS.size()
	_cut(view if view > 0 else TURNS[_turn])
	_label()


func next_car() -> void:
	for k in tape.cars.size():
		who = posmod(who - 1, tape.cars.size())
		if not race.shown[who].has("out"):
			break
	_cut(_shot)
	_label()


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion and absf(e.axis_value) < 0.4:
		return
	_wake()


func _wake() -> void:
	_quiet = 0.0
	_bar.visible = true
	_place_name()


func _place_name() -> void:
	var foot := -166.0 if _bar.visible else -24.0
	_name.offset_top = foot - 58.0
	_name.offset_bottom = foot


func _process(delta: float) -> void:
	if race == null:
		return
	if not get_tree().paused and not _dragging:
		_quiet += delta
		if _quiet > HIDE and _bar.visible:
			_bar.visible = false
			_place_name()
	if not _dragging:
		_slider.set_value_no_signal(race.time)
	var now: float = maxf(_slider.value, 0.0)
	_clock.text = "%d:%02d / %d:%02d" % [int(now / 60.0), int(now) % 60, int(tape.length() / 60.0), int(tape.length()) % 60]
	var e: Dictionary = race.shown[who]
	Hud._put(_name, "%s   %s" % [Menu.ordinal(race.position_of(e)).to_upper(), _called(who).to_upper()])


# --- cameras -------------------------------------------------------------------------------------------------

func car() -> Car:
	return race.shown[who].car


func _cut(to: int) -> void:
	_shot = to
	_for = 0.0
	_spot_s = -1.0
	fresh = true


## Under a roof of some kind only a camera close behind the car sees anything.
func _covered(s: float) -> bool:
	if mat_track.in_tunnel(s, 8.0) or mat_track.shelter(s, 30.0, 34.0) > 0.4:
		return true
	return mat_track.halls.any(func(h: Array): return s > float(h[0]) - 6.0 and s < float(h[1]) + 6.0)


func aim(delta: float) -> void:
	_for += delta
	if race.shown[who].has("out") and race.time - float(race.shown[who].out) > 2.6:      # folded up: on with whoever leads
		who = race.shown.find(race.order()[0])
		_cut(_shot)
		_label()
	var c := car()
	var covered := _covered(c.s)
	if view == 0 and not fresh:
		var gone := _shot == 1 and _spot_s >= 0.0 and _past(c) > 34.0
		if (_for > LONGEST or gone) and _for > 2.0 or _for > SHORTEST and _shot in [3, 4] and not covered and _for > SHORTEST + 1.5:
			_turn = (_turn + 1) % TURNS.size()
			_cut(TURNS[_turn])
	elif _shot == 1 and _spot_s >= 0.0 and (_past(c) > 40.0 or _past(c) < -130.0):
		_cut(1)
	var shot := 3 if covered and _shot in [1, 2] else _shot
	if race.shown[who].has("rescue") and not covered:      # the crane is worth seeing, and from the bank there may be nothing to see
		shot = 2
	if shot == 2:
		_hidden = maxf(_hidden - delta, 0.0)
		var from := Vector3(c.pos.x, c.y + 1.2, c.pos.y)
		if c.y > mat_track.deck(c.s) - 1.0 and mat_track.road_between(from + Vector3(cos(_round) * 34.0, 30.0, sin(_round) * 34.0), from):
			_hidden = 1.5
		if _hidden > 0.0:
			shot = 3
	if shot == 1 and _spot_s < 0.0 and not _find_spot(c):
		shot = 3
	var road := mat_track.deck(c.s) + mat_track.lean(c.ti, c.lat)
	var body := Vector3(c.pos.x, c.y, c.pos.y)
	match shot:
		1: _trackside(body + Vector3.UP * 0.6 + Vector3(c.vel.x, 0, c.vel.y) * 0.12, delta)
		2: _helicopter(body, road, delta)
		3: _chase(c, body, delta)
		4: _on_board(c)
	cam.focus = c.pos
	cam.seen = c.pos
	cam.seen_y = c.y
	cam.ground = road


## How far the car is past the trackside camera, along the lap.
func _past(c: Car) -> float:
	return wrapf(c.s - _spot_s, -mat_track.length * 0.5, mat_track.length * 0.5)


## A place beside the road somewhat further on, from which the road can be seen: clear of all tarmac, not under anything, and
## with no hill in between.
func _find_spot(c: Car) -> bool:
	var t := mat_track
	var ahead := clampf(c.speed() * 1.9, 22.0, 62.0)
	var first := 1.0 if randf() < 0.5 else -1.0
	for off: float in [3.0, 6.0, 9.0]:
		for ds: float in [0.0, 9.0, -9.0, 18.0, 27.0]:
			var s := fposmod(c.s + ahead + ds, t.length)
			if _covered(s) or t.in_gap(s):
				continue
			for side: float in [first, -first]:
				var i := t.index_at(s)
				var p := t.pos_at(s, side * (Track.WIDTH * 0.5 + t.extra[0 if side > 0.0 else 1][i] + off))
				if t.clearance(p) < 2.0:
					continue
				var eye := Vector3(p.x, maxf(t.deck(s) + 4.2, t.ground(p) + 3.0), p.y)
				if stadium and stadium.hot(eye):
					continue
				if eye.y > t.deck(s) + 11.0 or not _open(eye, s):
					continue
				_spot = eye
				_spot_s = s
				return true
	return false


func _open(eye: Vector3, s: float) -> bool:
	for d: float in [-42.0, -28.0, -14.0, 0.0, 14.0]:
		var p := mat_track.pos_at(s + d)
		var to := Vector3(p.x, mat_track.deck(s + d) + 0.8, p.y)
		for k: float in [0.25, 0.5, 0.75]:
			var x := eye.lerp(to, k)
			if mat_track.ground(Vector2(x.x, x.z)) > x.y - 0.2:
				return false
		if mat_track.road_between(eye, to + Vector3.UP * 0.7):
			return false
	return true


func _trackside(to: Vector3, delta: float) -> void:
	_at = to if fresh else _at.lerp(to, 1.0 - exp(-11.0 * delta))
	cam.near = 0.5
	cam.position = _spot
	cam.look_at(_at, Vector3.UP)
	var want := clampf(rad_to_deg(2.0 * atan(6.0 / maxf(_spot.distance_to(_at), 1.0))), 15.0, 52.0)
	cam.fov = want if fresh else lerpf(cam.fov, want, 1.0 - exp(-6.0 * delta))


func _helicopter(body: Vector3, road: float, delta: float) -> void:
	_round += delta * 0.13
	var to := Vector3(body.x, lerpf(road, body.y, 0.5), body.z)
	_at = to if fresh else _at.lerp(to, 1.0 - exp(-5.0 * delta))
	cam.near = 2.0
	cam.fov = 36.0
	cam.position = _at + Vector3(cos(_round) * 34.0, 31.0, sin(_round) * 34.0)
	cam.look_at(_at, Vector3.UP)


func _chase(c: Car, body: Vector3, delta: float) -> void:
	var want := atan2(c.vel.x, c.vel.y) if c.speed() > 4.0 and c.v_long > 0.0 else c.h
	_yaw = want if fresh else _yaw + wrapf(want - _yaw, -PI, PI) * (1.0 - exp(-3.6 * delta))
	var y := maxf(body.y, mat_track.deck(c.s) if not mat_track.in_gap(c.s) else body.y)
	_at = Vector3(body.x, y, body.z) if fresh else Vector3(body.x, lerpf(_at.y, y, 1.0 - exp(-9.0 * delta)), body.z)
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw))
	var eye := _at - ahead * 8.5 + Vector3.UP * 2.7
	var in_hall := mat_track.keep_in(Vector2(eye.x, eye.z), 1.5)
	eye = Vector3(in_hall.x, eye.y, in_hall.y)
	# Never down in the road behind, on the way over a crest.
	eye.y = maxf(eye.y, maxf(mat_track.deck(c.s - 8.5) + 1.4 if absf(mat_track.deck(c.s - 8.5) - y) < 6.0 else eye.y, mat_track.ground(in_hall) + 1.2 if not mat_track.over_water(in_hall) else eye.y))
	cam.near = 0.4
	cam.fov = 54.0
	cam.position = eye
	cam.look_at(_at + ahead * 5.0 + Vector3.UP * 1.0, Vector3.UP)


## Over the bonnet: it leans and pitches with the car.
func _on_board(c: Car) -> void:
	cam.near = 0.15
	cam.fov = 62.0
	var turn := Basis.from_euler(c.rotation)
	cam.position = c.position + turn * Vector3(0, 1.5, c.half_len * 0.36)
	cam.basis = turn * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.13)


func leave() -> void:
	cam.posing = false
	cam.set_view(_was[0])
	cam.fov = _was[1]
	get_tree().paused = false
