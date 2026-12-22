class_name Mood
extends RefCounted
## Colour grading: a small table per weather and time of day that the finished picture is looked up in.
## Clear but natural: golden autumn, grey-blue rain, creamy fog, cold snow, deep blue night with warm lamps.

const SIZE := 20
## dark / light: tint of the shadows and the highlights. contrast, sat: 0 and 1 change nothing.
const LOOKS := {
	"clear": {"dark": Color(0.98, 0.98, 1.04), "light": Color(1.02, 1.0, 0.95), "contrast": 0.10, "sat": 1.02},
	"rain": {"dark": Color(0.92, 0.99, 1.08), "light": Color(0.95, 1.0, 1.04), "contrast": 0.16, "sat": 0.86},
	"fog": {"dark": Color(1.02, 1.0, 1.01), "light": Color(1.03, 1.0, 0.96), "contrast": 0.04, "sat": 0.90},
	"snow": {"dark": Color(0.90, 0.98, 1.12), "light": Color(0.93, 0.98, 1.04), "contrast": 0.14, "sat": 1.0},
	"dusk": {"dark": Color(0.99, 0.99, 1.14), "light": Color(1.03, 1.0, 0.95), "contrast": 0.08, "sat": 1.04},
	"night": {"dark": Color(1.02, 1.10, 1.30), "light": Color(1.08, 1.0, 0.88), "contrast": 0.02, "sat": 1.05},
}
static var _made := {}


static func table(kind: String, night: bool, dusk := false) -> ImageTexture3D:
	var id := "dusk" if dusk else "night" if night else kind
	if not _made.has(id):
		_made[id] = _make(LOOKS[id])
	return _made[id]


static func _make(look: Dictionary) -> ImageTexture3D:
	var layers: Array[Image] = []
	var dark: Color = look.dark
	var light: Color = look.light
	var top := float(SIZE - 1)
	for b in SIZE:
		var bytes := PackedByteArray()
		bytes.resize(SIZE * SIZE * 3)
		var o := 0
		for g in SIZE:
			for r in SIZE:
				var v := Vector3(r, g, b) / top
				# Contrast: an S-curve about the middle, so black and white stay put.
				var s := v * v * (Vector3.ONE * 3.0 - v * 2.0)
				v = v.lerp(s, look.contrast)
				var grey := v.dot(Vector3(0.3, 0.59, 0.11))
				v = Vector3.ONE * grey + (v - Vector3.ONE * grey) * float(look.sat)
				var k := smoothstep(0.1, 0.85, grey)
				v *= Vector3(lerpf(dark.r, light.r, k), lerpf(dark.g, light.g, k), lerpf(dark.b, light.b, k))
				for n in 3:
					bytes[o + n] = clampi(roundi(v[n] * 255.0), 0, 255)
				o += 3
		layers.append(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, bytes))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, SIZE, SIZE, SIZE, false, layers)
	return t
