class_name PadFeel
extends Node
## What a hand-held controller feels: bumps, landings, loose ground, kerbs, slides and gear changes. Two ways at once, as
## makers do it differently:
##  - by sound: a track so low that a phone's speaker cannot play it. Razer's app turns what a game plays into feedback on
##    its Kishi Ultra, and has these on their own to go by;
##  - by motor: straight to the controller, see tools/pad_motor.

signal changed      # it was found, let in, or lost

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
var _quiet := 0.0            # seconds the player has been driving without the controller saying anything
var _trial := 0.0
var _freed := -1.0           # seconds since feedback was let go because of that
const BLINK := 1.2
const DUMB := 7.0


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
		_quiet = 0.0
		if _freed >= 0.0:
			mark("buttons are back %.1f s after letting go" % _freed)
			_freed = -1.0


## Feedback must never cost the player the controls: should the controller fall silent on the move, it is left alone.
func _listen(delta: float, driving: bool) -> void:
	if _lost > 0.0:
		_lost += delta
		if _lost > BLINK:
			_lost = 0.0
			let_go()
	if _freed >= 0.0:
		_freed += delta
	_quiet = _quiet + delta if driving else 0.0
	if _quiet > DUMB and _java and _said in [4, 5]:
		mark("no buttons for %d s: let go" % DUMB)
		_quiet = 0.0
		_freed = 0.0
		let_go()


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
	var there := on and car != null and connected()
	_listen(get_process_delta_time(), there and car.speed() > 8.0 and not car.airborne)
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


func _db(k: float) -> float:
	return linear_to_db(k) if k > 0.01 else LoopPlayer.SILENT


# --- motors ------------------------------------------------------------------------------------------

## This version of Godot cannot shake a controller on Android. A small class added to the app does (tools/pad_motor):
## through Android for controllers that have told it of their motors, over USB for a Razer Kishi.
func _find_motor() -> void:
	if OS.get_name() == "Android" and OS.has_feature("pad_motor") and not FileAccess.file_exists(TRYING):
		_java = Engine.get_singleton("JavaClassWrapper").wrap("com.paperracers.pad.PadMotor")


## `ask` is whether Android may ask about the USB device now: not in the middle of a race.
func look(ask := true) -> void:
	if not _java or not connected():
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
	if _java and Engine.get_process_frames() % 30 == 0 and _java.state() != _said:
		_said = _java.state()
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
	return "%s\n%s" % [how(), _java.report() if _java else "no motor class in this build"]
