class_name Neon
extends RefCounted
## Signs with some body to them: glowing tubes bent into letters and pictures, and printed adverts on card.

const DARK := Color("#24222c")
const STEEL := Color("#4a4b57")
const PINK := Color("#ff3c96")
const BLUE := Color("#28c8ff")
const GOLD := Color("#ffb428")
const RED := Color("#ff3626")
const GREEN := Color("#2eff8c")
const VIOLET := Color("#a85cff")
const WHITE := Color("#ffe9c8")
## Strokes, each letter in a box from -1 to 1. Capital letters, then the Japanese ones the city uses.
const STROKES := {
	"A": [[-.7, -1, 0, 1, .7, -1], [-.42, -.25, .42, -.25]], "B": [[-.6, -1, -.6, 1, .3, 1, .55, .7, .55, .35, .25, .05, -.6, .05], [.25, .05, .65, -.25, .65, -.7, .35, -1, -.6, -1]],
	"C": [[.65, .65, .3, 1, -.3, 1, -.65, .6, -.65, -.6, -.3, -1, .3, -1, .65, -.65]], "E": [[.6, 1, -.6, 1, -.6, -1, .6, -1], [-.6, 0, .4, 0]],
	"F": [[.6, 1, -.6, 1, -.6, -1], [-.6, 0, .4, 0]], "H": [[-.65, 1, -.65, -1], [.65, 1, .65, -1], [-.65, 0, .65, 0]], "I": [[0, 1, 0, -1]],
	"N": [[-.65, -1, -.65, 1, .65, -1, .65, 1]], "O": [[-.3, 1, .3, 1, .68, .6, .68, -.6, .3, -1, -.3, -1, -.68, -.6, -.68, .6, -.3, 1]],
	"P": [[-.6, -1, -.6, 1, .35, 1, .65, .7, .65, .3, .35, 0, -.6, 0]], "R": [[-.6, -1, -.6, 1, .35, 1, .65, .7, .65, .3, .35, 0, -.6, 0], [.1, 0, .65, -1]],
	"S": [[.6, .7, .3, 1, -.3, 1, -.6, .7, -.6, .35, -.3, .05, .3, -.05, .6, -.35, .6, -.7, .3, -1, -.3, -1, -.6, -.7]], "U": [[-.65, 1, -.65, -.6, -.3, -1, .3, -1, .65, -.6, .65, 1]],
	"D": [[-.6, -1, -.6, 1, .2, 1, .65, .5, .65, -.5, .2, -1, -.6, -1]], "G": [[.65, .65, .3, 1, -.3, 1, -.65, .6, -.65, -.6, -.3, -1, .3, -1, .65, -.65, .65, -.05, .15, -.05]], "K": [[-.6, 1, -.6, -1], [.6, 1, -.6, -.1, .65, -1]], "L": [[-.55, 1, -.55, -1, .6, -1]],
	"M": [[-.75, -1, -.75, 1, 0, -.1, .75, 1, .75, -1]], "T": [[-.7, 1, .7, 1], [0, 1, 0, -1]], "W": [[-.8, 1, -.4, -1, 0, .3, .4, -1, .8, 1]], "Y": [[-.65, 1, 0, .05, .65, 1], [0, .05, 0, -1]], "2": [[-.6, .6, -.3, 1, .3, 1, .6, .6, .6, .25, -.6, -1, .65, -1]], "4": [[.35, -1, .35, 1, -.65, -.35, .7, -.35]],
	"ラ": [[-.5, .8, .5, .8], [-.65, .25, .65, .25, .45, -.35, -.15, -.95]], "ー": [[0, .8, 0, -.8]], "メ": [[.45, .9, .1, 0, -.6, -.9], [-.45, .35, .55, -.55]],
	"ン": [[-.65, .75, -.15, .4], [-.65, -.85, .1, -.45, .65, .5]], "カ": [[-.7, .4, .6, .4, .5, -.7, .2, -.85], [0, .95, -.1, 0, -.65, -.9]],
	"オ": [[-.7, .45, .7, .45], [.2, .95, .2, -.9, -.1, -.8], [.2, .4, -.7, -.6]], "ケ": [[-.25, .95, -.7, 0], [-.42, .5, .75, .5], [.25, .5, .15, -.35, -.25, -.95]],
	"ホ": [[-.75, .4, .75, .4], [0, .95, 0, -.9, -.22, -.8], [-.42, 0, -.7, -.6], [.42, 0, .7, -.6]], "テ": [[-.45, .85, .45, .85], [-.75, .3, .75, .3], [.05, .3, 0, -.35, -.35, -.95]],
	"ル": [[-.35, .75, -.35, 0, -.7, -.85], [.1, .85, .1, -.8, .75, -.1]], "ゲ": [[-.35, .95, -.75, 0], [-.5, .5, .5, .5], [.12, .5, .02, -.35, -.35, -.95], [.6, .95, .74, .68], [.84, 1.0, .98, .74]],
	"ム": [[-.1, .9, -.55, -.6, .6, -.5], [.2, .05, .7, -.9]],
}
const WORDS := [["カラオケ", PINK], ["ホテル", BLUE], ["ラーメン", RED], ["ゲーム", GREEN]]       # hung up and down the fronts


## Bent tubes, to be drawn with neon.gdshader.
class Tubes:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	## Along points given as x, y pairs in the plane of `at`.
	func bend(flat: Array, at: Transform3D, scale: Vector2, thin: float, col: Color, does := 0, turn := 0.0, dark := 0.1) -> void:
		var r := thin * 1.5
		var ink := PaperKit.lin(col)
		var far := 0.0
		for k in flat.size() / 2 - 1:
			var p := Vector3(flat[k * 2] * scale.x, flat[k * 2 + 1] * scale.y, 0)
			var q := Vector3(flat[k * 2 + 2] * scale.x, flat[k * 2 + 3] * scale.y, 0)
			var way := (q - p).normalized()
			var long := p.distance_to(q)
			var side := Vector3(-way.y, way.x, 0)
			var a := p - way * r * 0.6
			var e := q + way * r * 0.6
			var ring := [side, Vector3.BACK, -side]      # nothing sees behind it
			for j in 2:
				var n0: Vector3 = ring[j]
				var n1: Vector3 = ring[j + 1]
				var pts := [a + n0 * r, a + n1 * r, e + n1 * r, e + n0 * r]
				for i: int in [0, 1, 2, 0, 2, 3]:
					v.append(at * (pts[i] as Vector3))
					n.append((at.basis * (n0 if i == 0 or i == 3 else n1)).normalized())
					c.append(ink)
					uv.append(Vector2(far + (0.0 if i < 2 else long), does))
					uv2.append(Vector2(turn, dark))
			far += long

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## A word across (or down), its middle at `at`. Letters are `tall` high.
static func word(t: Tubes, text: String, at: Transform3D, tall: float, col: Color, does := 0, dark := 0.1, down := false) -> void:
	var step := tall * (1.18 if down else 0.86)
	var size := text.length()
	for k in size:
		var off := (k - (size - 1) * 0.5) * step
		var here := at * Transform3D(Basis(), Vector3(0, -off, 0) if down else Vector3(off, 0, 0))
		for stroke: Array in STROKES.get(text[k], []):
			t.bend(stroke, here, Vector2(tall * (0.5 if down else 0.44), tall * 0.5), tall * 0.062, col, does, float(k) / size, dark)


static func ring(r: float, n := 14, from := 0.0, to := TAU, x := 0.0, y := 0.0) -> Array:
	var out: Array = []
	for k in n + 1:
		var a := lerpf(from, to, float(k) / n)
		out.append_array([x + cos(a) * r, y + sin(a) * r])
	return out


static func frame(w: float, h: float) -> Array:
	var c := minf(w, h) * 0.12
	return [-w + c, h, w - c, h, w, h - c, w, -h + c, w - c, -h, -w + c, -h, -w, -h + c, -w, h - c, -w + c, h]


const ROOF := 8
## The big signs on the roofs: a picture that moves, most with a word. Fills the kit with the boards behind, and
## gives [mesh of tubes, half width, half height, colour]. Its foot is at the origin and it faces +z, leaning back.
static func roof_sign(which: int, b: PaperKit.Builder) -> Array:
	var t := Tubes.new()
	var half: Vector2 = [Vector2(4.4, 2.1), Vector2(2.9, 2.5), Vector2(4.3, 2.0), Vector2(2.6, 2.6), Vector2(3.9, 2.1), Vector2(3.6, 2.0), Vector2(4.3, 1.9), Vector2(3.0, 2.5)][which]
	var tint: Color = [GOLD, BLUE, RED, GOLD, VIOLET, GREEN, BLUE, PINK][which]
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.52), Vector3(0, 0.9 + half.y * 0.87, 0))
	b.box(Vector3(0, 0, -0.2), Vector3(half.x * 2.0, half.y * 2.0, 0.3), lean, Color("#17151f"), tint.darkened(0.45))
	b.box(Vector3(0, half.y + 0.05, -0.2), Vector3(half.x * 2.0 + 0.2, 0.16, 0.42), lean, tint.darkened(0.35))
	b.box(Vector3(0, -half.y - 0.05, -0.2), Vector3(half.x * 2.0 + 0.2, 0.16, 0.42), lean, tint.darkened(0.5))
	for side: float in [-0.7, 0.7]:
		var foot := Vector3(side * half.x, 0, 0)
		Harbour._strut(b, foot + Vector3(0, 0, 0.4), lean * Vector3(side * half.x, -half.y * 0.6, -0.4), 0.2, STEEL)
		Harbour._strut(b, foot + Vector3(0, 0, -2.4), lean * Vector3(side * half.x, half.y * 0.5, -0.4), 0.2, STEEL)
	var at := lean * Transform3D(Basis(), Vector3(0, 0, 0.1))
	var by := func(x: float, y: float) -> Transform3D: return at * Transform3D(Basis(), Vector3(x, y, 0))
	t.bend(frame(half.x - 0.22, half.y - 0.22), at, Vector2.ONE, 0.085, tint, 2 if which in [1, 3, 5, 7] else 0)
	match which:
		0:       # a bowl of noodles, steaming
			var here: Transform3D = by.call(-2.5, -0.1)
			t.bend(ring(1.25, 10, PI, TAU, 0, -0.1) + [-1.25, -0.1], here, Vector2.ONE, 0.10, GOLD)
			t.bend([-0.5, -1.45, 0.5, -1.45], here, Vector2.ONE, 0.10, GOLD)
			for k in 3:
				for f in 2:
					var w := 0.18 if f == 0 else -0.18
					t.bend([k * 0.55 - 0.7, 0.15, k * 0.55 - 0.7 + w, 0.5, k * 0.55 - 0.7 - w, 0.95, k * 0.55 - 0.7 + w, 1.35], here, Vector2.ONE, 0.07, WHITE, 3, float(f))
			t.bend([0.35, 0.0, 1.4, 1.3], here, Vector2.ONE, 0.07, RED)
			t.bend([0.65, 0.0, 1.65, 1.1], here, Vector2.ONE, 0.07, RED)
			word(t, "ラーメン", by.call(1.5, 0.0), 1.45, RED, 1)
		1:       # a paper crane beating its wings
			var here: Transform3D = by.call(0.0, -0.2)
			t.bend([-2.0, 0.5, -1.55, 0.75, -0.5, -0.6, 0.0, -1.2, 0.7, -0.5, 1.9, 0.6, 0.8, -0.05, -0.5, -0.6], here, Vector2.ONE, 0.09, WHITE)
			t.bend([-0.5, -0.6, -0.5, 1.7, 0.75, -0.1], here, Vector2.ONE, 0.09, BLUE, 3, 0.0)
			t.bend([-0.5, -0.6, 0.35, 1.45, 0.8, -0.1], here, Vector2.ONE, 0.09, BLUE, 3, 0.0)
			t.bend([-0.5, -0.6, -1.3, -1.5, 0.75, -0.55], here, Vector2.ONE, 0.09, BLUE, 3, 1.0)
			t.bend([-0.4, -0.7, 0.6, -1.7, 0.8, -0.5], here, Vector2.ONE, 0.09, BLUE, 3, 1.0)
		2:       # a racing car with the wind behind it
			var here: Transform3D = by.call(0.9, -0.2)
			t.bend([-1.35, -0.7, -2.3, -0.6, -2.35, 0.15, -1.5, 0.3, -0.8, 1.15, 0.8, 1.15, 1.5, 0.3, 2.5, 0.05, 2.6, -0.6, 2.05, -0.7], here, Vector2.ONE, 0.10, RED)
			t.bend([-0.45, -0.7, 1.15, -0.7], here, Vector2.ONE, 0.10, RED)
			t.bend([-0.95, 0.3, -0.55, 0.85, 0.6, 0.85, 1.0, 0.3, -0.95, 0.3], here, Vector2.ONE, 0.07, BLUE)
			for x: float in [-0.9, 1.6]:
				t.bend(ring(0.45, 10, 0, TAU, x, -0.75), here, Vector2.ONE, 0.09, WHITE)
			for k in 3:
				t.bend([-4.4 + k * 0.35, 0.8 - k * 0.65, -2.9, 0.8 - k * 0.65], here, Vector2.ONE, 0.07, GOLD, 2)
		3:       # the lucky cat, beckoning
			var here: Transform3D = by.call(0.0, 0.1)
			t.bend([-1.2, 1.7, -1.25, 0.4, -0.9, -0.35, 0.9, -0.35, 1.25, 0.4, 1.2, 1.7, 0.6, 1.2, -0.6, 1.2, -1.2, 1.7], here, Vector2.ONE, 0.10, GOLD)
			for x: float in [-0.5, 0.5]:
				t.bend([x - 0.22, 0.45, x, 0.65, x + 0.22, 0.45], here, Vector2.ONE, 0.07, WHITE)
				t.bend([x * 1.9, 0.1, x * 3.3, 0.2], here, Vector2.ONE, 0.05, WHITE)
			t.bend([-0.25, -0.02, 0, 0.12, 0.25, -0.02], here, Vector2.ONE, 0.06, RED)
			t.bend([-0.85, -0.6, 0.85, -0.6], here, Vector2.ONE, 0.09, RED)
			t.bend([-0.95, -0.7, -1.25, -1.95, 1.25, -1.95, 0.95, -0.7], here, Vector2.ONE, 0.10, GOLD)
			t.bend([1.0, -0.8, 1.75, -0.3, 1.8, 0.75, 1.45, 0.8, 1.4, 0.1], here, Vector2.ONE, 0.09, GOLD, 3, 0.0)
			t.bend([1.0, -0.8, 1.8, -1.0, 2.05, -0.2, 1.75, -0.1, 1.5, -0.6], here, Vector2.ONE, 0.09, GOLD, 3, 1.0)
		4:       # a cocktail
			var here: Transform3D = by.call(-2.2, 0.0)
			t.bend([-1.15, 1.15, 1.15, 1.15, 0.0, -0.15, -1.15, 1.15], here, Vector2.ONE, 0.10, VIOLET)
			t.bend([0, -0.15, 0, -1.5], here, Vector2.ONE, 0.10, VIOLET)
			t.bend([-0.7, -1.5, 0.7, -1.5], here, Vector2.ONE, 0.10, VIOLET)
			t.bend([-0.75, 0.72, 0.75, 0.72], here, Vector2.ONE, 0.07, PINK)
			t.bend([0.15, 0.4, 1.1, 1.65], here, Vector2.ONE, 0.06, GOLD)
			t.bend(ring(0.24, 8, 0, TAU, 0.55, 1.2), here, Vector2.ONE, 0.07, GREEN)
			word(t, "BAR", by.call(1.3, 0.0), 1.9, PINK, 1)
		5:
			word(t, "24H", by.call(0.0, 0.0), 2.5, GREEN)
		6:       # a fish that wags its tail
			var here: Transform3D = by.call(-2.6, 0.0) * Transform3D(Basis.from_scale(Vector3(0.86, 0.86, 0.86)), Vector3.ZERO)
			t.bend([0.75, 0.15, 0.2, 0.75, -0.6, 0.8, -1.35, 0.0, -0.6, -0.8, 0.2, -0.75, 0.75, -0.15], here, Vector2.ONE, 0.10, BLUE)
			t.bend(ring(0.13, 6, 0, TAU, -0.8, 0.2), here, Vector2.ONE, 0.06, WHITE)
			t.bend([-0.3, 0.45, -0.05, 0.0, -0.3, -0.45], here, Vector2.ONE, 0.06, BLUE)
			t.bend([0.75, 0.15, 1.5, 0.95, 1.4, 0.1, 1.2, -0.45, 0.75, -0.15], here, Vector2.ONE, 0.09, GOLD, 3, 0.0)
			t.bend([0.75, 0.15, 1.2, 0.45, 1.4, -0.1, 1.5, -0.95, 0.75, -0.15], here, Vector2.ONE, 0.09, GOLD, 3, 1.0)
			word(t, "SUSHI", by.call(1.5, 0.0), 1.2, RED, 1)
		7:       # an invader from the arcade
			var here: Transform3D = by.call(0.0, 0.55)
			t.bend([-0.6, 1.2, 0.6, 1.2, 0.6, 0.9, 1.1, 0.9, 1.1, 0.3, 1.5, 0.3, 1.5, -0.3, -1.5, -0.3, -1.5, 0.3, -1.1, 0.3, -1.1, 0.9, -0.6, 0.9, -0.6, 1.2], here, Vector2.ONE, 0.10, GREEN)
			for x: float in [-0.5, 0.5]:
				t.bend([x - 0.16, 0.5, x + 0.16, 0.5], here, Vector2.ONE, 0.13, WHITE)
				t.bend([x * 1.4, -0.3, x * 2.6, -0.85], here, Vector2.ONE, 0.10, GREEN, 3, 0.0)
				t.bend([x * 1.4, -0.3, x * 0.7, -0.85], here, Vector2.ONE, 0.10, GREEN, 3, 1.0)
			word(t, "ゲーム", by.call(0.0, -1.35), 1.15, PINK, 1)
	return [t.mesh(), half, tint, lean]


# --- print -------------------------------------------------------------------------------------------------

const TALL := 16      # adverts from here on, five of them, are twice as tall: 2 to 1, where the others are 4 to 1

## Advert number `which` on the sheet (tools/boards.py draws it), as a flat card facing +z of `at`, added to `st`.
static func poster(st: SurfaceTool, which: int, at: Transform3D, w: float, h: float, lit := 0.0) -> void:
	var tall := which >= TALL
	var cell := Vector2(which % 2, (which - TALL) / 2 + 4 if tall else which / 2)
	for k: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
		st.set_color(Color(lit, 0, 0))
		st.set_uv((cell + Vector2(0.5 + 0.495 * k[0], 0.5 - 0.485 * k[1])) / Vector2(2, 7 if tall else 14))
		st.set_normal(at.basis.z.normalized())
		st.add_vertex(at * Vector3(k[0] * w * 0.5, k[1] * h * 0.5, 0))


static func sheet() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## A node for something already made, throwing no shadow.
static func node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
