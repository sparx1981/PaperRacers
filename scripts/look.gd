class_name Look
extends RefCounted
## How much of the picture is drawn. Low, Medium and High are fixed mixes; switching any one effect makes it Custom.

const EFFECTS := [["colour", "Colour mood"], ["glow", "Lamp glow"], ["sun", "Sun rays"], ["shine", "Reflections"], ["car", "Detailed car"]]
const MIXES := {
	"low": {"scenery": "low", "colour": false, "glow": false, "sun": false, "shine": false, "car": false},
	"medium": {"scenery": "medium", "colour": true, "glow": true, "sun": false, "shine": false, "car": true},
	"high": {"scenery": "high", "colour": true, "glow": true, "sun": true, "shine": true, "car": true},
}

var graphics := "high"      # low, medium, high or custom
var custom: Dictionary = MIXES.high.duplicate()


func mix() -> Dictionary:
	return custom if graphics == "custom" else MIXES[graphics]


func scenery() -> String:
	return mix().scenery


func has(effect: String) -> bool:
	return mix()[effect]


func change(what: String, to: Variant) -> void:
	custom = mix().duplicate()
	custom[what] = to
	graphics = "custom"


func write(cfg: ConfigFile) -> void:
	cfg.set_value("graphics", "look", graphics)
	for what: String in custom:
		cfg.set_value("graphics", "my_" + what, custom[what])


func read(cfg: ConfigFile) -> void:
	for what: String in custom:
		var to: Variant = cfg.get_value("graphics", "my_" + what, custom[what])
		if typeof(to) == typeof(custom[what]) and (what != "scenery" or MIXES.has(to)):
			custom[what] = to
	graphics = str(cfg.get_value("graphics", "look", cfg.get_value("graphics", "scenery", "high")))      # as earlier versions kept it
	if graphics != "custom" and not MIXES.has(graphics):
		graphics = "high"
	if not cfg.has_section_key("graphics", "look") and not cfg.get_value("graphics", "glow", true):
		change("glow", false)
