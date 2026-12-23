class_name PadFeel
extends Node
## What a hand-held controller feels: bumps, landings, loose ground, kerbs, slides and gear changes. Two ways at once, as
## makers do it differently:
##  - by sound: a track so low that a phone's speaker cannot play it. Razer's app turns what a game plays into feedback on
##    its Kishi Ultra, and has these on their own to go by;
##  - by motor: for controllers that tell Android they have one.

const BUS := &"Feel"
const TRYING := "user://pad_motor_try"      # there while the motors are first asked for: found at the start, that went wrong

var on := true
var strength := 0.7
var _road: LoopPlayer
var _slide: LoopPlayer
var _hits: Array[AudioStreamPlayer] = []
var _next := 0
var _gear := 1
var _motors: Array = []
var _effects: Object
var _looked := false
var _busy_until := 0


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
	Input.joy_connection_changed.connect(func(_id: int, _there: bool): _looked = false)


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
	_shake(int(25 + 130 * k) if sound == "thump" else 18, clampf((0.35 + 0.65 * k) * strength, 0.02, 1.0))


## Every frame of a race; `car` is null when there is nothing to feel.
func update(car: Car, track: Track, snowy: bool) -> void:
	var there := on and car != null and connected()
	for p: LoopPlayer in [_road, _slide]:
		if there and not p.playing:
			p.play()
		elif not there and p.playing and p.loud <= LoopPlayer.SILENT:
			p.stop()
		if not there:
			p.loud = LoopPlayer.SILENT
	if not there:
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
	_road.loud = _db(rough * pace)
	_slide.loud = _db(clampf((car.slip - 0.16) * 1.9, 0.0, 0.75) * minf(pace * 2.0, 1.0) if not car.airborne else 0.0)


func hush() -> void:
	update(null, null, false)


func _db(k: float) -> float:
	return linear_to_db(k) if k > 0.01 else LoopPlayer.SILENT


# --- motors ------------------------------------------------------------------------------------------

func _shake(ms: int, force: float) -> void:
	if OS.get_name() != "Android":
		for id in Input.get_connected_joypads():
			Input.start_joy_vibration(id, force * 0.6, force, ms / 1000.0)
		return
	if not _looked:
		_look()
	var now := Time.get_ticks_msec()
	if _motors.is_empty() or now < _busy_until:
		return
	_busy_until = now + 40
	var effect: Variant = _effects.createOneShot(ms, clampi(int(force * 255.0), 1, 255))
	for m: Object in _motors:
		m.vibrate(effect)


## This version of Godot cannot shake a controller on Android, so Android is asked directly.
func _look() -> void:
	_looked = true
	_motors.clear()
	if FileAccess.file_exists(TRYING) or not Engine.has_singleton("JavaClassWrapper"):
		return
	FileAccess.open(TRYING, FileAccess.WRITE).store_string("1")
	var java := Engine.get_singleton("JavaClassWrapper")
	var devices: Object = java.wrap("android.view.InputDevice")
	_effects = java.wrap("android.os.VibrationEffect")
	if devices and _effects:
		for id: int in devices.getDeviceIds():
			var device: Object = devices.getDevice(id)
			if device == null or (int(device.getSources()) & 0x401) != 0x401:      # controllers only
				continue
			var motor: Object = device.getVibrator()
			if motor and motor.hasVibrator():
				_motors.append(motor)
	get_tree().create_timer(3.0).timeout.connect(func(): DirAccess.remove_absolute(ProjectSettings.globalize_path(TRYING)))


## For the settings page.
func about() -> String:
	if not connected():
		return "None connected"
	return Input.get_joy_name(Input.get_connected_joypads()[0])
