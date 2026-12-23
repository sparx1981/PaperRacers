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
	"aurora": ["brrr", "deer", "yeti", "snow", "owl", "bolt"], "desk": ["bend", "scissors", "fold", "kings", "fragile", "corners"]}
const ANY := ["send", "turbo", "fold", "corners", "bolt", "wheel", "crown", "faster", "drift", "bomb", "cat", "car", "kings", "sendit", "skull"]
## Walls put up for the painters: what they are made of, their colours, how many, and how many bays long.
const WALLS := {"harbour": ["tin", ["#5f7f8c", "#a8543a", "#6b7078"], 2, 4], "city": ["brick", ["#8a4a3a", "#6f5560", "#9a6a4a"], 4, 4], "stadium": ["card", ["#8d8a84", "#7a7872"], 3, 5],
	"beach": ["planks", ["#6fa8b0", "#e0c79a", "#d88a72"], 2, 4], "mud": ["tin", ["#8a7a68", "#a86a3c", "#6d6a66"], 3, 4], "quarry": ["card", ["#9a958c", "#87827a"], 2, 5], "airfield": ["tin", ["#7c8468", "#8f9288", "#6a7258"], 2, 5],
	"fair": ["planks", ["#a8453c", "#3f6f9a", "#c9973c"], 3, 4], "lake": ["planks", ["#a87a4c", "#946a42"], 1, 4], "mountain": ["planks", ["#8a5f3a", "#a5784c"], 1, 4], "hill": ["stone", ["#8f8a80", "#a39c8e"], 1, 5],
	"greek": ["card", ["#f0ece2", "#e4ded0"], 2, 4], "lakes": ["stone", ["#c9b893", "#b5a47e"], 1, 5], "jungle": ["stone", ["#8a8a6c", "#76785c"], 2, 4], "volcano": ["tin", ["#5a4c4a", "#7a4a3a"], 2, 4],
	"blossom": ["planks", ["#b8503c", "#d8c8a4"], 1, 4], "aurora": ["planks", ["#a83c34", "#8f342e"], 1, 4], "desk": ["card", ["#c79f6e", "#b5875a"], 2, 5], "forest": ["planks", ["#6d5238", "#7d6044"], 1, 4]}
const BAY := 6.0

static var _mat: StandardMaterial3D

var _ink := SurfaceTool.new()


func _init() -> void:
	_ink.begin(Mesh.PRIMITIVE_TRIANGLES)


static func material() -> StandardMaterial3D:
	if not _mat:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = preload("res://assets/tracks/graffiti.png")
		_mat.vertex_color_use_as_albedo = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.roughness = 0.95
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat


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
func on_road(track: Track) -> void:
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
	for q: Array in spots:
		if _smooth_at(track, q[0]):
			_lay(track, q[0], q[1], 8.6)


func _smooth_at(track: Track, s: float) -> bool:
	var i := track.index_at(s)
	for d: float in [-6.0, 0.0, 6.0]:
		var k := track.index_at(s + d)
		if track.in_gap(s + d) or track.tang[k].dot(track.tang[i]) < 0.965 or absf(track.height(s + d) - track.height(s)) > 2.4 or absf(track.height(s + d) - track.elev[k]) > 0.4 \
				or track.ice.any(func(c: Dictionary) -> bool: return absf(wrapf(s + d - c.s, -track.length * 0.5, track.length * 0.5)) < c.len * 0.5 + 2.0):
			return false
	return true


## One picture on the road, the way up it is seen from a car coming to it.
func _lay(track: Track, s: float, name: String, size: float) -> void:
	var i := track.index_at(s)
	var ahead := track.tang[i]
	var right := Vector2(-ahead.y, ahead.x)
	var picture := NAMES.find(name)
	var cells := 6
	var spot := func(u: float, v: float) -> Vector3:
		var off := (right * (u - 0.5) + ahead * (v - 0.5)) * size
		var along := off.dot(ahead)
		var lat := off.dot(track.nrm[i])
		var at := track.index_at(s + along)
		var p := track.pts[at] + track.nrm[at] * lat
		return Vector3(p.x, track.height(s + along) + track.lean(at, lat) + 0.05, p.y)
	for a in cells:
		for b in cells:
			var u0 := float(a) / cells
			var v0 := float(b) / cells
			var one := 1.0 / cells
			_patch([spot.call(u0, v0), spot.call(u0 + one, v0), spot.call(u0 + one, v0 + one), spot.call(u0, v0 + one)], picture, Rect2(u0, v0, one, one), Vector3.UP, Color(1, 1, 1, 0.86))


func _patch(at: Array, picture: int, part: Rect2, normal: Vector3, tint: Color) -> void:
	var cell := Vector2(picture % ACROSS, picture / ACROSS)
	for k: int in [0, 2, 1, 0, 3, 2]:
		var u := part.position.x if k in [0, 3] else part.end.x
		var v := part.position.y if k < 2 else part.end.y
		_ink.set_color(tint)
		_ink.set_uv((cell + Vector2(lerpf(0.01, 0.99, u), 1.0 - lerpf(0.01, 0.99, v))) / ACROSS)
		_ink.set_normal(normal)
		_ink.add_vertex(at[k])


## One picture on a flat place: bottom left, bottom right, top right, top left.
func quad(at: Array, name: String, normal: Vector3, tint := Color.WHITE) -> void:
	_patch(at, NAMES.find(name), Rect2(0, 0, 1, 1), normal, tint)


func mesh() -> ArrayMesh:
	return _ink.commit()


static func node(m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = material()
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
	b.skin = {"tin": PaperKit.TIN, "brick": PaperKit.BRICK, "planks": PaperKit.PLANKS, "stone": PaperKit.STONE}.get(how[0], PaperKit.CARD)
	b.prism(PackedVector2Array([Vector2(0, -0.6), Vector2(-back, high), Vector2(-back - 0.35, high), Vector2(-0.35, -0.6)]), -BAY * 0.5, BAY * 0.5, Transform3D(), paint)
	b.skin = PaperKit.CARD
	b.box(Vector3(0, high + 0.06, -back - 0.17), Vector3(BAY + 0.02, 0.16, 0.6), Transform3D(), paint.darkened(0.3), Color("#e9dcc2"))
	for x: float in [-BAY * 0.5, BAY * 0.5]:
		Folds.strut(b, Vector3(x, -0.4, 0.05), Vector3(x, high, -back + 0.05), 0.22, paint.darkened(0.25))
		Folds.strut(b, Vector3(x, high * 0.8, -back - 0.2), Vector3(x, -0.4, -back - 1.7), 0.18, Color("#8a5f3a"))
	var out := MeshInstance3D.new()
	out.mesh = b.mesh()
	out.material_override = card
	var ink := Chalk.new()
	var up := Vector3(0, high, -back).normalized()
	var face := Vector3(0, back, high).normalized()
	var mid := Vector3(sin(k * 4.1) * 0.35, 0, 0) + up * (high * 0.53) + face * 0.09
	var half := 2.2
	ink.quad([mid + Vector3(-half, 0, 0) - up * half, mid + Vector3(half, 0, 0) - up * half, mid + Vector3(half, 0, 0) + up * half, mid + Vector3(-half, 0, 0) + up * half], name, face)
	ink.finish(out)
	return out
