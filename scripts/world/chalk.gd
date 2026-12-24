class_name Chalk
extends RefCounted
## Graffiti: pieces, tags, stencils and characters off one sheet (tools/graffiti.py), on roads, walls and containers.
## Every level sprays its own set, never the same picture twice running.

const ACROSS := 8
const NAMES := ["send", "turbo", "gap", "devils", "corners", "fold", "leafit", "snow", "lost", "ship", "nosleep", "boom", "surf", "up", "opa", "ohla",
	"muck", "rawr", "hot", "bloom", "whee", "rock", "nobrakes", "brrr", "bend", "sendit", "drift", "kings", "wayup", "fragile", "faster", "holdon",
	"bomb", "cat", "car", "cactus", "crown", "arrow", "leaf", "duck", "yeti", "skull", "snake", "owl", "mushroom", "octopus", "robot", "flame",
	"crab", "wave", "sheep", "bead", "frog", "pig", "monkey", "tiger", "dragon", "koi", "ghost", "shark", "deer", "scissors", "wheel", "bolt"]
const BEFORE_JUMPS := ["gap", "sendit", "arrow", "holdon", "send"]
## What each level paints, best first. The rest of the time it is anybody's: ANY.
const SETS := {
	"lake": ["leafit", "duck", "leaf", "owl", "mushroom", "turbo", "car"], "mountain": ["snow", "yeti", "brrr", "deer", "drift", "holdon"],
	"canyon": ["devils", "cactus", "snake", "skull", "send", "wheel", "bomb"], "forest": ["lost", "owl", "mushroom", "deer", "leafit", "ghost"],
	"harbour": ["ship", "octopus", "crab", "fragile", "wave", "wayup", "skull"], "city": ["nosleep", "robot", "cat", "drift", "kings", "bolt", "dragon"],
	"stadium": ["boom", "flame", "bomb", "skull", "send", "kings", "wheel"], "beach": ["surf", "crab", "wave", "duck", "octopus", "whee"],
	"hill": ["up", "sheep", "faster", "deer", "crown", "turbo"], "greek": ["opa", "bead", "octopus", "wave", "crown", "cat"],
	"lakes": ["ohla", "frog", "duck", "car", "koi", "crown"], "mud": ["muck", "pig", "boom", "wheel", "devils", "frog"],
	"jungle": ["rawr", "monkey", "tiger", "snake", "lost", "frog"], "volcano": ["hot", "dragon", "flame", "bomb", "boom", "skull"],
	"blossom": ["bloom", "koi", "dragon", "cat", "drift", "fold"], "fair": ["whee", "ghost", "crown", "monkey", "nosleep", "duck"],
	"quarry": ["rock", "bomb", "boom", "wheel", "nobrakes", "skull"], "airfield": ["nobrakes", "shark", "wayup", "faster", "bolt", "skull"],
	"aurora": ["brrr", "deer", "yeti", "snow", "owl", "bolt"], "desk": ["bend", "scissors", "fold", "kings", "fragile", "corners"],
	"venice": ["wave", "crown", "cat", "octopus", "drift", "ship"], "west": ["devils", "skull", "wheel", "send", "cactus", "bomb"],
	"safari": ["rawr", "snake", "tiger", "monkey", "faster", "lost"], "polar": ["brrr", "snow", "wave", "yeti", "shark", "ship"],
	"pyramid": ["hot", "snake", "lost", "bead", "skull", "crown"], "turbine": ["bolt", "boom", "nobrakes", "robot", "turbo", "flame", "wheel"]}
const ANY := ["send", "turbo", "fold", "corners", "bolt", "wheel", "crown", "faster", "drift", "bomb", "cat", "car", "kings", "sendit", "skull"]
## Walls put up for the painters: what they are made of, their colours, how many, and how many bays long.
const WALLS := {"harbour": ["tin", ["#5f7f8c", "#a8543a", "#6b7078"], 4], "city": ["brick", ["#8a4a3a", "#6f5560", "#9a6a4a"], 5], "stadium": ["granite", ["#8d8a84", "#7a7872"], 4],
	"beach": ["planks", ["#6fa8b0", "#e0c79a", "#d88a72"], 4], "mud": ["tin", ["#8a7a68", "#a86a3c", "#6d6a66"], 4], "quarry": ["granite", ["#9a958c", "#87827a"], 4], "airfield": ["tin", ["#7c8468", "#8f9288", "#6a7258"], 4],
	"fair": ["planks", ["#a8453c", "#3f6f9a", "#c9973c"], 4], "lake": ["planks", ["#a87a4c", "#946a42"], 3], "mountain": ["planks", ["#8a5f3a", "#a5784c"], 3], "hill": ["stone", ["#8f8a80", "#a39c8e"], 3],
	"greek": ["plaster", ["#f0ece2", "#e4ded0"], 4], "lakes": ["blocks", ["#c9b893", "#b5a47e"], 3], "jungle": ["blocks", ["#8a8a6c", "#76785c"], 4], "volcano": ["tin", ["#5a4c4a", "#7a4a3a"], 4],
	"blossom": ["planks", ["#b8503c", "#d8c8a4"], 3], "aurora": ["planks", ["#a83c34", "#8f342e"], 3], "desk": ["card", ["#c79f6e", "#b5875a"], 4], "forest": ["planks", ["#6d5238", "#7d6044"], 3],
	"venice": ["brick", ["#b0705a", "#c98f72"], 3], "west": ["planks", ["#a87850", "#8f6440"], 4], "safari": ["planks", ["#9a7a4c", "#86683e"], 3], "polar": ["tin", ["#c4482f", "#5f7f96"], 3],
	"pyramid": ["blocks", ["#d8bd86", "#c9ab72"], 4], "turbine": ["brick", ["#8f3f35", "#a04a3c"], 4]}
const BAY := 6.0

static var _mat: ShaderMaterial      # for walls; new for each level, as it carries that level's weather

var skin := PaperKit.CARD            # what the wall is made of, for the pictures that follow
var _ink := SurfaceTool.new()


func _init() -> void:
	_ink.begin(Mesh.PRIMITIVE_TRIANGLES)


static func fresh() -> ShaderMaterial:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/graffito.gdshader")
	_mat.set_shader_parameter("sheet", preload("res://assets/tracks/graffiti.png"))
	_mat.set_shader_parameter("skins", preload("res://assets/textures/skins.png"))
	_mat.set_shader_parameter("grain_tex", preload("res://assets/textures/surf_ground.png"))
	_mat.render_priority = -10      # over spilt gravel, under skid marks, dust and shadows
	return _mat


## Paint for a road: the very surface it lies on, in other colours (shaders/paint.gdshader).
static func on(surface: ShaderMaterial, loose: bool) -> ShaderMaterial:
	var m: ShaderMaterial = surface.duplicate()
	m.shader = preload("res://shaders/paint.gdshader")
	m.set_shader_parameter("sheet", preload("res://assets/tracks/graffiti.png"))
	m.set_shader_parameter("firm", 0.0 if loose else 1.0)
	m.render_priority = -10
	return m


## An endless run of pictures for a level: two of its own to one of anybody's, words and characters by turns.
static func run(theme: String, seed_v: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme) + seed_v
	var own: Array = SETS.get(theme, ANY).duplicate()
	var rest: Array = ANY.filter(func(n: String) -> bool: return not own.has(n))
	for pile: Array in [own, rest]:
		var from := 2 if pile == own and seed_v == 0 else 0      # the level's best two come first, on the road
		for k in range(pile.size() - 1, from, -1):
			var j := rng.randi_range(from, k)
			var t: String = pile[k]
			pile[k] = pile[j]
			pile[j] = t
	var out: Array = []
	for k in 36:
		out.append(own[(k * 2 / 3 + (1 if k % 3 == 1 else 0)) % own.size()] if k % 3 != 2 else rest[k / 3 % rest.size()])
	for k in range(1, out.size()):      # no twins next to each other
		if out[k] == out[k - 1] or k > 1 and out[k] == out[k - 2]:
			out[k] = rest[(k * 5) % rest.size()]
	return out


## Down the road, wherever it runs straight enough: a picture every so often and a warning before each jump.
## `beds`: what the road is laid with at each point, or null for boards, steel and card. Gives back the materials it made.
static func on_road(track: Track, beds: Array, parent: Node3D) -> Array:
	var theme: String = track.def.theme
	var spots: Array = []
	for k in track.jumps.size():
		var j: Dictionary = track.jumps[k]
		spots.append([fposmod(j.lip - j.get("ramp_len", 8.0) - 13.0, track.length), BEFORE_JUMPS[(k + absi(hash(theme))) % 5]])
	var pictures := run(theme, 0)
	var next := 0
	var s := 46.0
	while s < track.length - 40.0:
		var clear := spots.all(func(q: Array) -> bool: return absf(wrapf(s - q[0], -track.length * 0.5, track.length * 0.5)) > 42.0)
		if clear and _smooth_at(track, s):
			spots.append([s, pictures[next]])
			next += 1
			s += 62.0
		s += 6.0
	var inks := {}
	for q: Array in spots:
		if _smooth_at(track, q[0]):
			var bed: ShaderMaterial = beds[track.index_at(q[0])]
			if not inks.has(bed):
				inks[bed] = Chalk.new()
				inks[bed].skin = PaperKit.PLANKS if bed == null else PaperKit.CARD
			inks[bed]._lay(track, q[0], q[1], 8.6)
	var made: Array = []
	for bed: Variant in inks:
		var ink: Chalk = inks[bed]
		if bed:
			made.append(on(bed, bed.get_shader_parameter("wear") == null))
		parent.add_child(node(ink.mesh(), made[-1] if bed else null))
	return made


static func _smooth_at(track: Track, s: float) -> bool:
	var i := track.index_at(s)
	for d: float in [-6.0, 0.0, 6.0]:
		var k := track.index_at(s + d)
		if track.in_gap(s + d) or track.tang[k].dot(track.tang[i]) < 0.965 or absf(track.height(s + d) - track.height(s)) > 2.4 or absf(track.height(s + d) - track.elev[k]) > 0.4 \
				or track.ice.any(func(c: Dictionary) -> bool: return absf(wrapf(s + d - c.s, -track.length * 0.5, track.length * 0.5)) < c.len * 0.5 + 2.0):
			return false
	return true


## One picture on the road, the way up it is seen from a car coming to it. It is cut into the same half-metre strips as the road
## and laid on their corners, so it goes over every hump and dip with it, and measured along the slope, so it is not stretched.
func _lay(track: Track, s: float, name: String, size: float) -> void:
	var n := track.pts.size()
	var step := track.length / n
	var picture := NAMES.find(name)
	var on := func(i: int, lat: float) -> Vector3:
		var p := track.pts[i] + track.nrm[i] * lat
		return Vector3(p.x, track.height(i * step) + 0.05 + track.lean(i, lat), p.y)
	var middle := track.index_at(s)
	var half := size * 0.5
	var turned: float = signf(Vector2(-track.tang[middle].y, track.tang[middle].x).dot(track.nrm[middle]))
	for way: int in [1, -1]:
		var gone := 0.0
		var k := middle
		while gone < half:
			var next := posmod(k + way, n)
			if track.in_gap(next * step):
				break
			var long: float = (on.call(k, 0.0) as Vector3).distance_to(on.call(next, 0.0))
			var part := minf(1.0, (half - gone) / long)
			for side: float in [-1.0, 0.0]:
				var l0 := half * side
				var l1 := half * (side + 1.0)
				var a: Vector3 = on.call(k, l0)
				var c: Vector3 = on.call(k, l1)
				var e: Vector3 = a.lerp(on.call(next, l0), part)
				var g: Vector3 = c.lerp(on.call(next, l1), part)
				var v0 := 0.5 + way * gone / size
				var v1 := 0.5 + way * (gone + long * part) / size
				var u0 := 0.5 + turned * l0 / size
				var u1 := 0.5 + turned * l1 / size
				var normal := (c - a).cross(e - a).normalized()
				_face([a, c, g, e], [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)], picture, normal if normal.y > 0.0 else -normal)
			gone += long
			k = next


## Any four corners in turn and where each is on the picture (0,0 bottom left), facing `normal`.
func _face(at: Array, spots: Array, picture: int, normal: Vector3) -> void:
	var cell := Vector2(picture % ACROSS, picture / ACROSS)
	var turn := (at[1] - at[0] as Vector3).cross(at[3] - at[0]).dot(normal) > 0.0      # front faces run clockwise
	for k: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
		_ink.set_color(Color(1, 1, 1, skin))
		_ink.set_uv((cell + Vector2(lerpf(0.01, 0.99, spots[k].x), 1.0 - lerpf(0.01, 0.99, spots[k].y))) / ACROSS)
		_ink.set_normal(normal)
		_ink.add_vertex(at[k])


func _patch(at: Array, picture: int, part: Rect2, normal: Vector3) -> void:
	var cell := Vector2(picture % ACROSS, picture / ACROSS)
	for k: int in [0, 2, 1, 0, 3, 2]:
		var u := part.position.x if k in [0, 3] else part.end.x
		var v := part.position.y if k < 2 else part.end.y
		_ink.set_color(Color(1, 1, 1, skin))
		_ink.set_uv((cell + Vector2(lerpf(0.01, 0.99, u), 1.0 - lerpf(0.01, 0.99, v))) / ACROSS)
		_ink.set_normal(normal)
		_ink.add_vertex(at[k])


## One picture on a flat place: bottom left, bottom right, top right, top left.
func quad(at: Array, name: String, normal: Vector3) -> void:
	_patch(at, NAMES.find(name), Rect2(0, 0, 1, 1), normal)


func mesh() -> ArrayMesh:
	return _ink.commit()


static func node(m: Mesh, paint: Material = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = paint if paint else _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func finish(parent: Node3D) -> void:
	parent.add_child(node(mesh()))


## A bay of wall for painting on, leaning back a little, its foot at z = 0 and its face to +z.
static func bay(theme: String, k: int, name: String, card: Material) -> Node3D:
	var how: Array = WALLS[theme]
	var b := PaperKit.Builder.new(k + 40)
	var paint := Color(how[1][k % how[1].size()]).lightened(0.12)
	var high: float = 4.7 + 0.25 * sin(k * 2.3)
	var back := 2.4
	var skin_of: float = {"tin": PaperKit.TIN, "brick": PaperKit.BRICK, "planks": PaperKit.PLANKS, "stone": PaperKit.STONE, "blocks": PaperKit.BLOCKS, "plaster": PaperKit.PLASTER, "granite": PaperKit.GRANITE}.get(how[0], PaperKit.CARD)
	b.skin = skin_of
	b.prism(PackedVector2Array([Vector2(0, -0.6), Vector2(-back, high), Vector2(-back - 0.35, high), Vector2(-0.35, -0.6)]), -BAY * 0.5, BAY * 0.5, Transform3D(), paint)
	b.skin = PaperKit.CARD
	b.box(Vector3(0, high + 0.06, -back - 0.17), Vector3(BAY + 0.02, 0.16, 0.6), Transform3D(), paint.darkened(0.3), Color("#e9dcc2"))
	for x: float in [-BAY * 0.5, BAY * 0.5]:
		Folds.strut(b, Vector3(x, -0.4, 0.05), Vector3(x, high, -back + 0.05), 0.22, paint.darkened(0.25))
		Folds.strut(b, Vector3(x, high * 0.8, -back - 0.2), Vector3(x, -0.4, -back - 1.7), 0.18, Color("#8a5f3a"))
	# The back of it, which the cars see as often as the front: studs and rails, and a prop in the middle.
	var timber := [Color("#9a6d42"), Color("#8a5f3a"), Color("#a5784c")]
	for q in 4:
		var x := (q / 3.0 - 0.5) * (BAY - 0.5)
		Folds.strut(b, Vector3(x, -0.4, -0.52), Vector3(x, high - 0.05, -back - 0.42), 0.17, timber[q % 3])
	for q: float in [0.16, 0.52, 0.88]:
		var y := lerpf(-0.6, high, q)
		Folds.strut(b, Vector3(-BAY * 0.5, y, -0.60 - back * q), Vector3(BAY * 0.5, y, -0.60 - back * q), 0.15, timber[int(q * 5.0) % 3])
	Folds.strut(b, Vector3(0, high * 0.62, -back * 0.75 - 0.4), Vector3(0, -0.4, -back - 1.9), 0.16, timber[1])
	var out := MeshInstance3D.new()
	out.mesh = b.mesh()
	out.material_override = card
	var ink := Chalk.new()
	ink.skin = skin_of
	var up := Vector3(0, high, -back).normalized()
	var face := Vector3(0, back, high).normalized()
	var mid := Vector3(sin(k * 4.1) * 0.35, 0, 0) + up * (high * 0.53) + face * 0.09
	var half := 2.2
	ink.quad([mid + Vector3(-half, 0, 0) - up * half, mid + Vector3(half, 0, 0) - up * half, mid + Vector3(half, 0, 0) + up * half, mid + Vector3(-half, 0, 0) + up * half], name, face)
	ink.finish(out)
	return out
