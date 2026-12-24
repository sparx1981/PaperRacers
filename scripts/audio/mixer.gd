class_name Mixer
extends RefCounted
## Three groups of sound, each with a volume of its own in the settings: the world (weather, crowds, crashes),
## the engines and tyres, and the music. Everything is sent through one of them.

const GROUPS: Array[StringName] = [&"World", &"Engine", &"Music"]
const NORMAL := {"World": 0.9, "Engine": 0.8, "Music": 0.65}
const TOP := {"World": 1.0, "Engine": 1.8, "Music": 1.0}      # how loud each can be made, 1 being as recorded


static func open() -> void:
	if AudioServer.get_bus_index(GROUPS[0]) >= 0:
		return
	for name in GROUPS:
		var at := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(at, name)
		AudioServer.set_bus_send(at, &"Master")
		turn(name, NORMAL[String(name)])
	# A crash on top of a loud tune must not crackle.
	var lid := AudioEffectHardLimiter.new()
	lid.ceiling_db = -0.6
	AudioServer.add_bus_effect(0, lid)


## `k` is where the slider stands, 0 to 1: half way sounds about half as loud.
static func turn(group: StringName, k: float) -> void:
	var at := AudioServer.get_bus_index(group)
	AudioServer.set_bus_mute(at, k < 0.01)
	AudioServer.set_bus_volume_db(at, linear_to_db(pow(clampf(k, 0.01, 1.0), 1.6) * float(TOP[String(group)])))
