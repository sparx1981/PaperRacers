class_name Places
extends RefCounted
## Which script dresses which theme, for the levels built on Place.

const FILES := {"hill": "hill", "greek": "greek", "lakes": "lakes", "mud": "mud_bowl", "jungle": "jungle", "volcano": "volcano", "blossom": "blossom",
	"fair": "night_fair", "quarry": "quarry", "airfield": "airfield", "aurora": "aurora", "desk": "desk", "venice": "venice", "west": "west", "safari": "safari", "polar": "polar", "pyramid": "pyramid", "turbine": "turbine"}


static func script_of(theme: String) -> GDScript:
	return load("res://scripts/world/places/%s.gd" % FILES[theme]) if FILES.has(theme) else null
