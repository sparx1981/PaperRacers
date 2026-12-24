class_name LoopPlayer
extends AudioStreamPlayer
## A sound that plays round and round while its loudness changes all the time: engines, tyres, crowds, rain.
##
## Set `loud`, never `volume_db`. Changing the volume of a playing sound makes Godot 4.4 throw away a record two
## drawn frames later, whether or not the sound thread has finished reading it. At 120 frames a second, with every
## loop changed in every frame, the game sooner or later stopped with a memory fault. So each loop has a mixer
## channel to itself, and the channel is turned up and down instead: that is only a number, and nothing is thrown away.

const SILENT := -80.0

static var _spare: Array[StringName] = []
static var _made := 0

var loud := SILENT       # decibels, what the loop is to be heard at
var _now := 0.0          # as heard, 0 to 1: it follows within a few frames, so there are no clicks
var _set := INF


func _init(sound: AudioStream = null, group := &"World") -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	stream = sound
	bus = _channel()
	var at := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(at, SILENT)
	AudioServer.set_bus_send(at, group)


## Channels are kept and used again by the next level, as taking one away would disturb the sound thread.
static func _channel() -> StringName:
	Mixer.open()
	if not _spare.is_empty():
		return _spare.pop_back()
	_made += 1
	var at := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(at, "Loop%d" % _made)
	return AudioServer.get_bus_name(at)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and bus != &"Master":
		_spare.append(bus)


func heard() -> bool:
	return _now > 0.002


func _process(delta: float) -> void:
	_now = lerpf(_now, db_to_linear(loud) if loud > SILENT else 0.0, 1.0 - exp(-delta * 45.0))
	var db := maxf(linear_to_db(maxf(_now, 0.0001)), SILENT)
	if absf(db - _set) > 0.05:
		_set = db
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), db)
