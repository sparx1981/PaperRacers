class_name PadFeel
extends Node
## What a hand-held controller feels: bumps, landings, loose ground, kerbs, slides and gear changes. Two ways at once, as
## makers do it differently:
##  - by sound: a track so low that a phone's speaker cannot play it. Razer's app turns what a game plays into feedback on
##    its Kishi Ultra, and has these on their own to go by;
##  - by motor: straight to the controller, see tools/pad_motor.

signal changed      # it was found, let in, or lost

const BUS := &"Feel"
const TRYING := "user://pad_motor_try"      # there while the motors are asked for: how many times running the app ended in the middle of that

var on := true
var strength := 0.7
var _road: LoopPlayer
var _slide: LoopPlayer
var _hits: Array[AudioStreamPlayer] = []
var _next := 0
var _gear := 1
var way := 0                 # how to speak to a Razer controller over USB: whichever answers, its stream, its reports, or not (see PadMotor)
var _java: Object
var _knock := 0.0
var _tap := 0.0
var _rough := 0.0
var _drift := 0.0
var _still := true
var _said := -1
var _lost := 0.0             # seconds since the controller went, while it may only be blinking
var _trial := 0.0
const BLINK := 1.2

# What is pressed is heard twice: by the engine, and at the app's window by PadMotor. If only the window hears it, the presses
# are passed on from there.
#
# A QUIET CONTROLLER IS A HEALTHY ONE. It speaks only when something changes: whoever holds the brake at a standstill, or the
# throttle down a straight, sends nothing at all. Up to 0.25.3 the game took that for a fault, let go of the controller,
# restarted it over USB and in the end switched the shaking off for good. Never act on silence.
const OURS := 9              # the controller number under which presses are passed on
const QUIET := 6.0           # seconds with something held down and no word: only noted down for the report
const AGAIN := [2.0, 6.0, 20.0]      # when its motors stop answering: how long until they are asked again
const LAST_REPORT := "user://pad_report.txt"
var _got := 0                # presses and moves from the engine
var _got_then := 0
var _ears := 0               # and at the window: anything, and those the game goes by
var _moves := 0
var _unheard := 0
var _deaf := false
var _faking := false
var _bits := 0
var _sticks := 127
var _silence := 0.0
var _again := 0              # how often the motors have been asked again
var _wait := 0.0
var _ask_later := false      # it came in the middle of a race: Android's question can wait until the next pause
var _racing := false
var _gone: Array[int] = []   # numbers of controllers that went a moment ago
var _old_bits := 0           # what was held when the game last lost sight of the controller, and does not count any more
var _old_sticks := -1
var _trying := false
var _before := tries()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Mixer.open()
	if AudioServer.get_bus_index(BUS) < 0:
		var at := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(at, BUS)
		AudioServer.set_bus_send(at, &"Master")
	_road = LoopPlayer.new(Sfx.loop("feel_road"), BUS)
	_slide = LoopPlayer.new(Sfx.loop("feel_slide"), BUS)
	for k in 4:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		_hits.append(p)
	for p: AudioStreamPlayer in [_road, _slide] + _hits:
		add_child(p)
	set_strength(on, strength)
	_find_motor()
	look()
	Input.joy_connection_changed.connect(func(id: int, there: bool):
		mark("controller %d %s" % [id + 1, "there" if there else "gone"])
		if there:
			for was: int in _gone:
				if was != id:
					_release(was)
			_gone.clear()
			_lost = 0.0
			_again = 0
			_ask_later = _racing
			look(not _racing)
		else:      # Android says so too when it merely counts the parts of the controller anew
			_gone.append(id)
			_lost = 0.001)


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if not _faking and e.device != OURS:
			_got += 1


func _hear(delta: float) -> void:
	if _lost > 0.0:
		_lost += delta
		if _lost > BLINK:
			_lost = 0.0
			for was: int in _gone:
				_release(was)
			_gone.clear()
			if not connected():
				_forget()
				let_go()
	var ears := _got
	if _java:
		ears += _java.heard()
		var moves: int = _java.moves()
		var engine_too := _got != _got_then
		_got_then = _got
		if moves != _moves:
			_moves = moves
			_unheard = 0 if engine_too else _unheard + 1
			if _unheard > 12 and not _deaf:
				_deaf = true
				mark("the engine hears nothing, the window does: passing it on")
				_let_up()
		if _deaf and engine_too:
			_deaf = false
			_unheard = 0
			mark("the engine hears again")
			_pass_on(0, 127)
		if _deaf:
			_pass_on(_java.buttons(), _java.sticks())
	if ears != _ears:
		_ears = ears
		if _silence > QUIET:
			mark("spoke again after %.1f s" % _silence)
		_silence = 0.0
	elif _racing and ears > 0:
		var before := _silence
		_silence += delta
		if before <= QUIET and _silence > QUIET:
			mark("no word for %.0f s, %s held down" % [QUIET, "something" if _busy() else "nothing"])
			_keep_report()


## Is anything held down, as far as anybody knows?
func _busy() -> bool:
	if _java and (_java.buttons() != 0 or (_java.sticks() >> 8) != 0 or absi((_java.sticks() & 255) - 127) > 25):
		return true
	return Input.is_action_pressed("accelerate") or Input.is_action_pressed("brake") or absf(Input.get_axis("steer_left", "steer_right")) > 0.2


## Its motors have stopped answering (state 6). The buttons do not mind, so ask again, a few times, further and further apart.
func _ask_again(delta: float) -> void:
	if not _java or _said != 6 or _again >= AGAIN.size() or not connected():
		_wait = 0.0
		return
	_wait += delta
	if _wait > AGAIN[_again]:
		_again += 1
		_wait = 0.0
		mark("asking its motors again, %d" % _again)
		_said = -1
		look(false)


## The controller as Android's window sees it this moment: steering, gas, brake, handbrake. Empty if there is nothing to go by.
## The car goes by this where it can. The engine adds up what it was told of each controller number, and a controller that comes
## back with another number while the brake is held leaves the brake on for good; and it tells the triggers apart by their order.
func hands() -> Array:
	if not _java or _moves == 0:
		return []
	var bits: int = _java.buttons()
	_old_bits &= bits
	bits &= ~_old_bits
	var sticks: int = _java.sticks()
	if sticks == _old_sticks:
		sticks = 127
	else:
		_old_sticks = -1
	var x := (sticks & 255) / 127.0 - 1.0
	var side := signf(x) * _past(absf(x))
	if bits & (1 << JOY_BUTTON_DPAD_LEFT | 1 << JOY_BUTTON_DPAD_RIGHT):
		side = float(bits >> JOY_BUTTON_DPAD_RIGHT & 1) - float(bits >> JOY_BUTTON_DPAD_LEFT & 1)
	return [side, maxf(_past((sticks >> 8 & 255) / 255.0), bits >> JOY_BUTTON_A & 1), maxf(_past((sticks >> 16 & 255) / 255.0), bits >> JOY_BUTTON_X & 1),
		float(bits >> JOY_BUTTON_B & 1)]


## The same idle play as the engine's actions have.
func _past(v: float) -> float:
	return clampf(inverse_lerp(0.15, 1.0, v), 0.0, 1.0)


func _forget() -> void:
	if _java:
		_old_bits = _java.buttons()
		_old_sticks = _java.sticks()


## Release everything the engine still believes to be held down.
func _let_up() -> void:
	for id: int in Input.get_connected_joypads() + [OURS]:
		_release(id)


func _release(id: int) -> void:
	_faking = true
	for k in 15:
		_press(id, k, false)
	for axis: int in [JOY_AXIS_LEFT_X, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_move(id, axis, 0.0)
	Input.flush_buffered_events()
	_faking = false
	if id != OURS:
		return
	_bits = 0
	_sticks = 127


func _pass_on(bits: int, sticks: int) -> void:
	for k in 15:
		if (bits ^ _bits) >> k & 1:
			_press(OURS, k, bits >> k & 1 == 1)
	if sticks != _sticks:
		_move(OURS, JOY_AXIS_LEFT_X, (sticks & 255) / 127.0 - 1.0)
		_move(OURS, JOY_AXIS_TRIGGER_RIGHT, (sticks >> 8 & 255) / 255.0)
		_move(OURS, JOY_AXIS_TRIGGER_LEFT, (sticks >> 16 & 255) / 255.0)
	_bits = bits
	_sticks = sticks


func _press(id: int, k: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = id
	e.button_index = k as JoyButton
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)


func _move(id: int, axis: int, to: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = id
	e.axis = axis as JoyAxis
	e.axis_value = to
	Input.parse_input_event(e)


## Kept in case the game is closed before anyone looks.
func _keep_report() -> void:
	var f := FileAccess.open(LAST_REPORT, FileAccess.WRITE)
	if f:
		f.store_string(_now())


## Something to feel for a moment, from the settings: three pushes, the middle one light.
func taste() -> void:
	_trial = 1.8
	mark("a try, way %d, state %d" % [way, _said])


## A line for the report.
func mark(line: String) -> void:
	if _java:
		_java.mark(line)


static func connected() -> bool:
	return not Input.get_connected_joypads().is_empty()


func set_strength(yes: bool, k: float) -> void:
	on = yes
	strength = k
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), linear_to_db(clampf(k, 0.05, 1.0)) - 2.0)


## A knock of strength k (0 to 1).
func hit(k: float, sound := "thump") -> void:
	if not on or not connected():
		return
	var p := _hits[_next]
	_next = (_next + 1) % _hits.size()
	p.stop()      # so that nothing is playing when its volume changes: see LoopPlayer
	p.stream = preload("res://audio/hits/feel_thump.wav") if sound == "thump" else preload("res://audio/hits/feel_tick.wav")
	p.volume_db = linear_to_db(clampf(0.25 + 0.75 * k, 0.05, 1.0))
	p.play()
	if sound == "thump":
		_knock = maxf(_knock, 0.35 + 0.65 * k)
	else:
		_tap = 1.0


## Every frame of a race; `car` is null when there is nothing to feel.
func update(car: Car, track: Track, snowy: bool) -> void:
	_racing = car != null
	var there := on and car != null and connected()
	for p: LoopPlayer in [_road, _slide]:
		if there and not p.playing:
			p.play()
		elif not there and p.playing and p.loud <= LoopPlayer.SILENT:
			p.stop()
		if not there:
			p.loud = LoopPlayer.SILENT
	if not there:
		_rough = 0.0
		_drift = 0.0
		return
	if car.gear != _gear:
		_gear = car.gear
		if not car.airborne:
			hit(0.1, "tick")
	var pace := clampf(car.speed() / 34.0, 0.0, 1.0)
	var out := absf(car.lat)
	var half := Track.WIDTH * 0.5
	var rough := 0.0
	if not car.airborne:
		rough = 0.22 if snowy else 0.55 if track.on_mud(car.s) else 0.38 if track.loose(car.s) else 0.05
		if out > half + 0.6:
			rough = 0.8
		elif out > half - 1.0:      # on the kerb
			rough = maxf(rough, 0.6)
	_rough = rough * pace
	_drift = clampf((car.slip - 0.16) * 1.9, 0.0, 0.75) * minf(pace * 2.0, 1.0) if not car.airborne else 0.0
	_road.loud = _db(_rough)
	_slide.loud = _db(_drift)


func hush() -> void:
	update(null, null, false)
	_silence = 0.0
	if _ask_later:
		_ask_later = false
		look()


func _db(k: float) -> float:
	return linear_to_db(k) if k > 0.01 else LoopPlayer.SILENT


# --- motors ------------------------------------------------------------------------------------------

## This version of Godot cannot shake a controller on Android. A small class added to the app does (tools/pad_motor):
## through Android for controllers that have told it of their motors, over USB for a Razer Kishi.
func _find_motor() -> void:
	if OS.get_name() == "Android" and OS.has_feature("pad_motor"):
		if tries() > 2:      # it went wrong three times running: without them this once, and then try afresh
			_tried()
			return
		_java = Engine.get_singleton("JavaClassWrapper").wrap("com.paperracers.pad.PadMotor")
		if _java:
			_java.listenAt(Engine.get_singleton("AndroidRuntime").getActivity())


## `ask` is whether Android may ask about the USB device now: not in the middle of a race.
func look(ask := true) -> void:
	if not _java or not connected():
		return
	if ask:
		_again = 0
	if not _trying:
		_trying = true
		var f := FileAccess.open(TRYING, FileAccess.WRITE)
		if f:
			f.store_string(str(_before + 1))
	_java.start(Engine.get_singleton("AndroidRuntime").getApplicationContext(), ask, way)
	get_tree().create_timer(4.0).timeout.connect(_tried)


## How many times running the app has ended while the motors were being asked for.
static func tries() -> int:
	return int(FileAccess.get_file_as_string(TRYING)) if FileAccess.file_exists(TRYING) else 0


## That went well.
func _tried() -> void:
	_trying = false
	_before = 0
	if FileAccess.file_exists(TRYING):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TRYING))


func let_go() -> void:
	if _java:
		_java.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		let_go()
		_forget()
		_tried()      # closing the app from here on is no fault of the motors
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		look(false)


## Knocks die away; the road and the slides go on as long as they last.
func _process(delta: float) -> void:
	_hear(delta)
	_ask_again(delta)
	if _java and Engine.get_process_frames() % 30 == 0 and _java.state() != _said:
		_said = _java.state()
		mark("state %d" % _said)
		AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS), _said in [1, 4, 5])      # once is enough
		changed.emit()
	_knock = move_toward(_knock, 0.0, delta * 3.6)
	_tap = move_toward(_tap, 0.0, delta * 9.0)
	var low := clampf(maxf(_knock, _rough * 0.55), 0.0, 1.0)
	var high := clampf(maxf(maxf(_tap * 0.6, _knock * 0.5), _drift), 0.0, 1.0)
	if _trial > 0.0:
		_trial -= delta
		var push := int((1.8 - _trial) / 0.3)
		low = 0.9 if push in [0, 4] else 0.0
		high = 0.9 if push in [2, 4] else 0.0
	if not on or low + high < 0.02 and _still:
		return
	_still = low + high < 0.02
	low = 0.0 if _still else low * strength
	high = 0.0 if _still else high * strength
	if _java:
		_java.level(int(low * 255.0), int(high * 255.0))
	elif OS.get_name() != "Android":
		for id in Input.get_connected_joypads():
			Input.start_joy_vibration(id, high, low, 0.1)


## How the feedback gets there, for the settings page.
func how() -> String:
	if not connected():
		return "None connected. Plug one in or pair it, and just start playing"
	var name := Input.get_joy_name(Input.get_connected_joypads()[0])
	if not _java:
		return "%s. Feedback by sound" % name
	return "%s. %s" % [name, ["No motor found: feedback by sound", "Feedback by its own motors", "Android is asking whether we may use it",
		"Android has not let us use it: press Try", "Feedback straight to the Kishi", "Feedback straight to the Kishi", "It stopped answering: feedback by sound. Press Try to start again"][_java.state()]]


func report() -> String:
	var old := FileAccess.get_file_as_string(LAST_REPORT) if FileAccess.file_exists(LAST_REPORT) else ""
	return _now() + ("" if old == "" else "\n\nWhen it last went quiet:\n" + old)


func _now() -> String:
	var told := []
	for what: String in ["steer_left", "steer_right", "accelerate", "brake", "handbrake"]:
		told.append(snappedf(Input.get_action_strength(what), 0.01))
	return "Paper Racers %s, way %d, engine heard %d%s\n%s\nnumbers %s, engine says %s, window says %s\n%s" % [ProjectSettings.get_setting("application/config/version", ""), way, _got,
		", deaf" if _deaf else "", how(), Input.get_connected_joypads(), told, hands(), _java.report() if _java else "no motor class in this build"]
