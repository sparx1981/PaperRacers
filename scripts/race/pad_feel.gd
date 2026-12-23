class_name PadFeel
extends Node
## What a hand-held controller feels: bumps, landings, loose ground, kerbs, slides and gear changes. Two ways at once, as
## makers do it differently:
##  - by sound: a track so low that a phone's speaker cannot play it. Razer's app turns what a game plays into feedback on
##    its Kishi Ultra, and has these on their own to go by;
##  - by motor: straight to the controller, see tools/pad_motor.

signal changed      # it was found, let in, or lost
signal troubled(what: String)      # the controller has gone silent, or is back: something to tell the player

const BUS := &"Feel"
const TRYING := "user://pad_motor_try"      # there while the motors are first asked for: found at the start, that went wrong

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

# Buttons that stop working (seen on a Kishi Ultra, with both ways of shaking it). What is pressed is heard twice: by the
# engine, and at the app's window by PadMotor. If only the window hears it, the presses are passed on from there. If nobody
# does, the shaking is eased off, then let go of, and at last the controller is started afresh.
const OURS := 9              # the controller number under which presses are passed on
const REST := 3.0
const RELEASE := 5.5
const WAKE := 8.0
const GIVE_UP := 15.0
const LAST_REPORT := "user://pad_report.txt"
var strikes := 0             # how often shaking has cost the player the buttons: 1 leaves only knocks, 2 none at all
var _got := 0                # presses and moves from the engine
var _got_then := 0
var _ears := 0               # and at the window: anything, and those the game goes by
var _moves := 0
var _unheard := 0
var _deaf := false
var _faking := false
var _bits := 0
var _sticks := 127
var _by_hand := false        # the screen was touched last
var _silence := 0.0
var _held := false           # something was held down when it fell silent
var _rung := 0               # how far up the ladder: 0 nothing done, 1 rest, 2 let go, 3 started afresh, 4 given up
var _racing := false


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
			_lost = 0.0
			look()
		elif not connected():
			_lost = 0.001)      # Android says so too when it merely counts the parts of the controller anew


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if not _faking and e.device != OURS:
			_got += 1
			_by_hand = false
	elif e is InputEventScreenTouch and e.pressed:
		_by_hand = true


func _hear(delta: float) -> void:
	if _lost > 0.0:
		_lost += delta
		if _lost > BLINK:
			_lost = 0.0
			let_go()
	var ears := _got
	if _java:
		ears += _java.heard()
		var moves: int = _java.moves()
		var engine_too := _got != _got_then
		_got_then = _got
		if moves != _moves:
			_moves = moves
			_by_hand = false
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
		if _rung > 0:
			_answered()
		_silence = 0.0
	elif _racing and not _by_hand and ears > 0:
		if _silence == 0.0:
			_held = _busy()
		_silence += delta
		_climb()


## Is anything held down, as far as anybody knows?
func _busy() -> bool:
	if _java and (_java.buttons() != 0 or (_java.sticks() >> 8) != 0 or absi((_java.sticks() & 255) - 127) > 25):
		return true
	return Input.is_action_pressed("accelerate") or Input.is_action_pressed("brake") or absf(Input.get_axis("steer_left", "steer_right")) > 0.2


func _climb() -> void:
	if _rung == 0 and _silence > REST:
		_rung = 1
		if _java:
			_java.rest(true)
	elif _rung == 1 and _silence > RELEASE:
		_rung = 2
		mark("silent for %.0f s, %s: let go" % [_silence, "with something held down" if _held else "nothing held down"])
		let_go()
	elif _rung == 2 and _silence > WAKE and _held:
		_rung = 3
		mark("still silent: starting it afresh")
		_let_up()
		if _java:
			_java.wake()
		troubled.emit("Controller went quiet. Waking it up")
	elif _rung == 3 and _silence > GIVE_UP:
		_rung = 4
		mark("nothing helped")
		_keep_report()


## It speaks again. Was it the shaking?
func _answered() -> void:
	var how := ["", "easing off", "letting go", "starting afresh", "giving up"]
	if _rung > 1:
		mark("it speaks again after %.1f s, since %s" % [_silence, how[_rung]])
	if _java:
		_java.rest(false)
	if _rung > 1 and _held:
		strikes += 1
		mark("strike %d for way %d" % [strikes, way])
		_keep_report()
		troubled.emit("Controller is back. " + ("Gentler vibration from now on" if strikes == 1 else "Vibration is off to keep the buttons working"))
	if _rung > 1 and strikes < 2:
		look(false)
	_rung = 0


## Release everything the engine still believes to be held down.
func _let_up() -> void:
	_faking = true
	for id: int in Input.get_connected_joypads() + [OURS]:
		for k in 15:
			_press(id, k, false)
		for axis: int in [JOY_AXIS_LEFT_X, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			_move(id, axis, 0.0)
	Input.flush_buffered_events()
	_faking = false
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


func _db(k: float) -> float:
	return linear_to_db(k) if k > 0.01 else LoopPlayer.SILENT


# --- motors ------------------------------------------------------------------------------------------

## This version of Godot cannot shake a controller on Android. A small class added to the app does (tools/pad_motor):
## through Android for controllers that have told it of their motors, over USB for a Razer Kishi.
func _find_motor() -> void:
	if OS.get_name() == "Android" and OS.has_feature("pad_motor") and not FileAccess.file_exists(TRYING):
		_java = Engine.get_singleton("JavaClassWrapper").wrap("com.paperracers.pad.PadMotor")
		if _java:
			_java.listenAt(Engine.get_singleton("AndroidRuntime").getActivity())


## `ask` is whether Android may ask about the USB device now: not in the middle of a race.
func look(ask := true) -> void:
	if not _java or not connected() or strikes > 1:
		return
	FileAccess.open(TRYING, FileAccess.WRITE).store_string("1")
	_java.start(Engine.get_singleton("AndroidRuntime").getApplicationContext(), ask, way)
	get_tree().create_timer(4.0).timeout.connect(func(): DirAccess.remove_absolute(ProjectSettings.globalize_path(TRYING)))


func let_go() -> void:
	if _java:
		_java.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		let_go()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		look(false)


## Knocks die away; the road and the slides go on as long as they last.
func _process(delta: float) -> void:
	_hear(delta)
	if _java and Engine.get_process_frames() % 30 == 0 and _java.state() != _said:
		_said = _java.state()
		AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS), _said in [1, 4, 5])      # once is enough
		changed.emit()
	_knock = move_toward(_knock, 0.0, delta * 3.6)
	_tap = move_toward(_tap, 0.0, delta * 9.0)
	var steady := 1.0 if strikes == 0 else 0.0
	var low := clampf(maxf(_knock, _rough * 0.55 * steady), 0.0, 1.0)
	var high := clampf(maxf(maxf(_tap * 0.6, _knock * 0.5), _drift * steady), 0.0, 1.0)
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
	if strikes > 1:
		return "%s. Vibration is off because it stopped the buttons. Choose a way below to try again" % name
	return "%s. %s" % [name, ["No motor found: feedback by sound", "Feedback by its own motors", "Android is asking whether we may use it",
		"Android has not let us use it: press Try", "Feedback straight to the Kishi", "Feedback straight to the Kishi", "It stopped answering: feedback by sound. Press Try to start again"][_java.state()]]


func report() -> String:
	var old := FileAccess.get_file_as_string(LAST_REPORT) if FileAccess.file_exists(LAST_REPORT) else ""
	return _now() + ("" if old == "" else "\n\nWhen it last went quiet:\n" + old)


func _now() -> String:
	return "Paper Racers %s, way %d, strikes %d, engine heard %d%s\n%s\n%s" % [ProjectSettings.get_setting("application/config/version", ""), way, strikes, _got,
		", deaf" if _deaf else "", how(), _java.report() if _java else "no motor class in this build"]
