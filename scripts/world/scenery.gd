class_name Scenery
extends Node3D
## Trees, bushes and rocks that lie flat until they come onto the screen, spring up there where you can
## see it happen, and fold flat again once they are left behind, so every lap unfolds afresh.

const PAL := {"f_dark": "#a8331f", "f_mid": "#d9662a", "f_light": "#eda23a", "trunk": "#6e4630", "accent": "#c8553d",
	"accent2": "#e8b04a", "wall": "#efe3c8", "roof": "#b5523b", "wood": "#8a5a3b", "stone": "#9d958a", "flower": "#f0cf4a",
	"ground": "#789343", "blossom": "#f0cf4a"}
const LEAVES := [["#a8331f", "#d9662a", "#eda23a"], ["#b98a12", "#e3b824", "#f4d85a"], ["#8e1630", "#c4243c", "#e0546a"], ["#355f27", "#5c8f33", "#8fb848"], ["#b0481c", "#e5761f", "#f7a93a"]]
## Scenery setting: how far apart pieces stand. Fewer for slower phones.
const SPACING := {"low": 6.2, "medium": 4.8, "high": 3.7}
const SPECIAL_PAL := {"accent": "#c8553d", "accent2": "#3f6fa8"}

## The kinds of country the lap passes through: tall pieces, low pieces, and how much clear ground (higher = more).
const BIOMES := [
	{"tall": ["pine0", "pine1", "pine0", "tree3"], "low": ["fern0", "bush3", "moss", "logs", "rock0"], "open": -0.2},
	{"tall": ["tree0", "tree4", "birch0"], "low": ["bush0", "bush4", "fern1", "tuft1", "logs"], "open": -0.15},
	{"tall": ["birch1", "tree1", "birch4"], "low": ["flowers", "tuft0", "bush1", "tuft1", "bale"], "open": 0.15},
	{"tall": ["tree2", "tree0", "pine1"], "low": ["heather", "bush2", "rock2", "fern1", "moss"], "open": -0.05},
	{"tall": ["pine1", "birch2"], "low": ["rock0", "rock1", "rock2", "heather", "tuft0"], "open": 0.2},
	{"tall": ["tree4", "tree1", "tree0", "birch1"], "low": ["bush4", "bush1", "flowers", "fern0"], "open": -0.25},
]
## The same for the mountain: snow-laden firs over drifts and boulders.
const SNOWY := [
	{"tall": ["fir0", "fir1", "fir2"], "low": ["drift0", "crag0", "bush3", "drift1"], "open": -0.4},
	{"tall": ["fir1", "fir2"], "low": ["drift0", "drift1", "crag1", "drift2"], "open": -0.15},
	{"tall": ["fir0", "fir2", "birch3"], "low": ["crag2", "crag0", "drift1", "crag1"], "open": 0.1},
]
## And for the desert: cacti and boulders, well spread out.
const DESERT := [
	{"tall": ["cactus0", "cactus1", "cactus2"], "low": ["agave0", "stone0", "pear0", "agave1", "stone2"], "open": 0.05},
	{"tall": ["cactus1", "stone1"], "low": ["stone0", "stone2", "agave1", "stone1", "agave1"], "open": 0.2},
	{"tall": ["cactus2", "cactus0", "cactus1"], "low": ["pear0", "pear1", "agave0", "agave2", "stone2"], "open": -0.1},
]
## And for the deep woods: bright leaves, dark firs, ferns and toadstools, close together.
const FOREST := [
	{"tall": ["oak0", "oak1", "spruce0", "oak2"], "low": ["fern0", "fern2", "bush5", "shroom0", "cushion"], "open": -0.42},
	{"tall": ["spruce0", "spruce1", "spruce0", "oak1"], "low": ["fern0", "rock0", "timber", "fern2", "bush5"], "open": -0.40},
	{"tall": ["ash0", "oak0", "ash1"], "low": ["bloom", "fern2", "bush5", "tuft0", "shroom1"], "open": -0.12},
	{"tall": ["oak2", "ash0", "spruce1", "oak0"], "low": ["fern2", "cushion", "bloom", "fern0", "rock2"], "open": -0.30},
]
## And the quayside: whatever has been left lying about.
const DOCKS := [
	{"tall": [], "low": ["barrel0", "pallet0", "ropes", "pallet1", "barrel1"], "open": 9.0},
	{"tall": [], "low": ["pots", "ropes", "barrel2", "cones", "pallet1"], "open": 9.0},
	{"tall": [], "low": ["pallet0", "barrel1", "cones", "pots", "tuft1"], "open": 9.0},
]
## In town: fields before the river, gardens, then whatever stands on a pavement.
const COUNTRY := [
	{"tall": ["oak0", "ash0", "oak1"], "low": ["bush5", "fern2", "tuft1", "bale", "cushion"], "open": 0.05},
	{"tall": ["ash1", "oak2", "ash0"], "low": ["bloom", "tuft0", "bush5", "tuft1", "bale"], "open": 0.15},
	{"tall": ["oak1", "oak0", "spruce0"], "low": ["bloom", "bush5", "rock2", "fern2", "tuft0"], "open": 0.0},
]
const GARDENS := {"tall": ["ash1", "oak2", "ash0"], "low": ["bloom", "bush5", "tuft0", "cushion", "bush5"], "open": 0.10}
const STREET := {"tall": [], "low": ["ginkgo0", "vend0", "planter", "ginkgo1", "bins", "bike", "vend1", "cones", "lantern", "stall0", "taxi0", "taxi1", "stall1", "taxi2", "ginkgo0", "vend1", "planter", "taxi0", "bike", "taxi4", "lantern", "stall0", "taxi5", "ginkgo1", "taxi3"], "open": 9.0}
var quality := ""
var total := 0
## The arena: whatever has been left by the track, and the car parks and trees outside.
const ARENA := {"tall": [], "low": ["tuft1", "cones", "stone2", "tuft0", "barrel0", "stone2", "tuft1", "pallet1", "barrel2"], "open": 9.0}
## The seaside: the sand, the promenade's paving, and the gardens behind the town.
const SANDS := {"tall": ["palm0", "palm1", "palm2"], "low": ["parasol0", "parasol1", "castle0", "parasol2", "tuft1", "ball", "parasol3", "castle1", "stone2", "parasol4", "tuft1", "parasol5"], "open": 0.33}
const PROMENADE := {"tall": ["palm0", "palm1", "palm2"], "low": ["planter", "bench", "planter", "bench", "bloom"], "open": 0.05}
const VILLAS := {"tall": ["palm1", "ash1", "oak0", "ash0"], "low": ["bush5", "bloom", "tuft0", "bush5", "cushion"], "open": -0.05}
const PARKING := {"tall": ["ash1", "oak0", "ash0"], "low": ["taxi3", "taxi1", "taxi2", "taxi4", "taxi5", "bush5", "taxi1", "taxi0"], "open": 0.18}
var city: City               # where the buildings stand, in town
var stadium: Stadium
var beach: Beach
var place: Place             # a level with a script of its own

const CHUNK := 40.0
## The part of the screen (fractions, from the top left) a piece must reach to unfold, and the wider part it
## may stray over before folding again. The band between the top of the screen and UP is where the flat
## ground shows, so the pop is seen. Nothing folds while any of it can still be seen: how tall and how broad
## a piece is counts on top of KEEP.
const UP := Rect2(0.03, 0.10, 0.94, 0.91)
const KEEP := Rect2(-0.12, -0.10, 1.24, 1.17)
const AHEAD := Rect2(-0.10, -0.08, 1.20, 1.13)      # with no pop-ups: all but what is about to be put away
const LOOK_EVERY := 1.0 / 40.0


var _pieces: Array = []      # landmarks: {node, up, pos, size}; batched plants: {batch, index, xf, up, pos, size}
var _cells := {}             # Vector2i -> the pieces standing in that square
var _moving: Array = []
var _up: Array = []          # pieces standing or on their way up
var _since := LOOK_EVERY
var prints: Material              # for whatever has an advert on it
var _keep_clear: Array = []  # [centre, radius] around the landmarks
var _shade := {}             # Vector2i -> [transform] of the soft shadows in that square
var _shadows := {}           # Vector2i -> their MultiMesh
var _beds := {}              # MultiMesh -> [its node, how many of its pieces are up]
var _track: Track
var _afloat: Array = []      # [boat, height, phase]: they rock on the swell
var _swell := 0.0
var _level := 0.0            # height of the ground in view


## Card that stands still, for what is built rather than grown.
var still: Material
var _track_mat: Material
var world: World          # for the shows, which need its smoke
var shows: Shows
var hearths := Hearths.new()
var _lake: Lake
var materials: Array = []      # where the weather finds what it has to light
var popups := true           # unfold what comes onto the screen; otherwise it already stands when it gets there


func build(track: Track, mat: Material, quality_id: String, lake: Lake) -> void:
	_track_mat = mat
	quality = quality_id
	_track = track
	_lake = lake
	var desert: bool = track.def.theme == "canyon"
	var woods: bool = track.def.theme == "forest"
	var docks: bool = track.def.theme == "harbour"
	var biomes: Array = place.biomes() if place else COUNTRY if city else DOCKS if docks else DESERT if desert else FOREST if woods else (SNOWY if track.terrain else BIOMES)
	var spacing: float = SPACING[quality] * (place.spacing() if place else 1.7 if stadium else 1.35 if beach else 1.9 if docks else 1.25 if city else 1.35 if desert else 1.06 if woods else 1.0)
	if place:
		place.scenery = self
		place.scenery_mat = mat
	PaperKit.lean = true
	var lib := _library()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	if place:
		place.furnish()
		_chevrons(track, mat)
	elif desert:
		_desert(track, mat, _palette(3), rng)
	elif woods:
		_grove(track, mat, _palette(3), rng)
	elif docks:
		_quayside(track, mat, _palette(3), rng)
	elif city:
		_town(track, mat, _palette(3), rng)
	elif stadium:
		_arena(track, mat, _palette(3), rng)
		_balloons(track, 62.0)
	elif beach:
		_seafront(track, mat, _palette(3), rng)
		_balloons(track, 95.0)
	elif track.terrain:
		_village(track, mat, _palette(3), rng)
	else:
		_set_pieces(track, mat, lake, _palette(3), rng)
	if track.def.has("canopy"):
		_canopy(track, mat)
	if world:
		shows = Shows.new()
		add_child(shows)
		shows.build(track, world, self)
	_graffiti_walls(track)
	_animals(track)
	PaperKit.lean = false
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.035
	var region := FastNoiseLite.new()
	region.seed = 77
	region.frequency = 0.013
	var batches := {}        # [chunk, variant name] -> Array of transforms
	var street: Array = []   # [where, how wide] of what stands on the pavements
	var area := track.bounds.grow(85.0)
	var x := area.position.x
	while x < area.end.x:
		var z := area.position.y
		while z < area.end.y:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42)) * spacing
			z += spacing
			var road := track.clearance(p)
			# Far from the road, fewer pieces.
			if road > 30.0 and rng.randf() < 0.45:
				continue
			var wet := lake.field(p)
			if wet > -0.2 or _keep_clear.any(func(c): return p.distance_to(c[0]) < c[1]):
				continue
			if docks and track.ground(p) > 1.0:
				continue
			var paved := false
			if city:
				if city.built(p):
					continue
				paved = City.urban(p) and not City.suburb(p)
				if paved and (road > 24.0 or rng.randf() > 0.6):
					continue
			if track.terrain and (track.terrain.normal(p).y < (0.66 if not desert else 0.9) or _in_gorge(p)):
				continue
			# Each square of ground has its own character, so the lap passes through different places.
			var chunk := Vector2i((p / CHUNK).floor())
			var centre := (Vector2(chunk) + Vector2(0.5, 0.5)) * CHUNK
			var biome: Dictionary = biomes[int(clampf((region.get_noise_2d(centre.x, centre.y) + 0.55) / 1.1, 0.0, 0.999) * biomes.size())]
			if paved:
				biome = STREET
			elif city and City.suburb(p):
				biome = GARDENS
			elif stadium:
				biome = ARENA if stadium.inside(p) else PARKING
				if biome == ARENA and rng.randf() > 0.42:
					continue
			elif beach:
				biome = VILLAS if Beach.lawn(p) else PROMENADE if Beach.paved(p) else SANDS
				if biome == PROMENADE and rng.randf() > 0.3 or biome == SANDS and rng.randf() > 0.74:
					continue
			if place:
				var here: Variant = place.biome_at(p)
				if here != null:
					if here.is_empty() or rng.randf() > here.get("share", 1.0):
						continue
					biome = here
			var name := ""
			var big := false
			if wet > -1.8:   # the water's edge: reeds and boulders
				if rng.randf() > 0.6 or road < Track.WIDTH * 0.5 + 1.8:
					continue
				name = ["bulrush", "bulrush", "reedgrass", "rock1"][rng.randi() % 4]
			else:
				var wood := noise.get_noise_2d(p.x, p.y)
				if wood > biome.open and rng.randf() < 0.68 and not biome.tall.is_empty():
					big = true
					name = biome.tall[rng.randi() % biome.tall.size()]
				else:
					name = biome.low[rng.randi() % biome.low.size()]
				if stadium and name.begins_with("taxi") and (_floor(p, 0.4) > 3.0 or absf(track.ground(p + Vector2(2, 0)) - track.ground(p - Vector2(2, 0))) + absf(track.ground(p + Vector2(0, 2)) - track.ground(p - Vector2(0, 2))) > 0.4):      # nobody parks on a hillside
					big = true
					name = biome.tall[rng.randi() % biome.tall.size()]
				# Tall pieces stand further back so they never hide the car; near the road they give way to small ones.
				if big and road < Track.WIDTH * 0.5 + 4.6:
					big = false
					name = biome.low[rng.randi() % biome.low.size()]
				if big and track.terrain and _hides(p, road):
					big = false
					name = biome.low[rng.randi() % biome.low.size()]
				if road < Track.WIDTH * 0.5 + (2.6 if track.terrain else 1.8):
					continue
			var size := rng.randf_range(0.75, 1.2) if not paved else 1.0
			if big and road < Track.WIDTH * 0.5 + 8.0:
				size *= 0.78
			if woods and big:
				size *= 1.2
			var key := [chunk, name]
			if not batches.has(key):
				batches[key] = []
			var yaw := rng.randf() * TAU
			if stadium and name.begins_with("taxi"):      # parked in rows
				yaw = PI * float(rng.randi() % 2)
				p = Vector2(snappedf(p.x, 3.0), snappedf(p.y, 7.0))
				if _keep_clear.any(func(c): return p.distance_to(c[0]) < maxf(c[1], 1.6)):
					continue
				_keep_clear.append([p, 2.0])
			if paved:      # no taxi parked in a market stall
				var wide := 2.6 if name.begins_with("taxi") else 1.7 if name.begins_with("stall") else 0.6
				if street.any(func(c): return p.distance_to(c[0]) < wide + c[1]):
					continue
				street.append([p, wide])
			var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(p.x, _floor(p, 0.4), p.y))
			var shadow := -1
			if name not in ["flowers", "heather", "reedgrass", "tuft0", "tuft1"] and not name.begins_with("flat_"):
				shadow = _blob(chunk, p, ((2.0 if big else 0.8) if not desert else (1.15 if big else 0.55)) * size)
			batches[key].append([xf, shadow])
		x += spacing
	for key: Array in batches:
		var list: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lib[key[1]]
		mm.instance_count = list.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = Boards.skin(mm.mesh, mat)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var corner: Vector2 = Vector2(key[0]) * CHUNK
		node.custom_aabb = AABB(Vector3(corner.x - 5.0, -1.0, corner.y - 5.0), Vector3(CHUNK + 10.0, 70.0 if track.terrain else 14.0, CHUNK + 10.0))
		node.visible = false
		add_child(node)
		_beds[mm] = [node, 0]
		batches[key] = [mm, list]
	# Soft printed shadows under the plants: far cheaper than casting real ones. Each grows with its plant.
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.2, 0.12, 0.04, 0.28) if track.terrain == null or desert or woods or docks or city or stadium or beach or place and not track.look.get("snow", false) else Color(0.16, 0.24, 0.5, 0.17)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var disc := PaperKit.Builder.new(8)
	for k in 7:
		var a := Vector3(cos(TAU * k / 7.0), 0, sin(TAU * k / 7.0))
		var c := Vector3(cos(TAU * (k + 1) / 7.0), 0, sin(TAU * (k + 1) / 7.0))
		disc.quad(Vector3.ZERO, a, c, c, Vector3.UP, Color.WHITE)
	var disc_mesh := disc.mesh()
	for chunk: Vector2i in _shade:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = disc_mesh
		mm.instance_count = _shade[chunk].size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = dark
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var corner: Vector2 = Vector2(chunk) * CHUNK
		node.custom_aabb = AABB(Vector3(corner.x - 6.0, -1.0, corner.y - 6.0), Vector3(CHUNK + 12.0, 60.0 if track.terrain else 2.0, CHUNK + 12.0))
		node.visible = false
		add_child(node)
		_beds[mm] = [node, 0]
		_shadows[chunk] = mm
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), _shade[chunk][i].origin))
	for key: Array in batches:
		var mm: MultiMesh = batches[key][0]
		var list: Array = batches[key][1]
		for i in list.size():
			var xf: Transform3D = list[i][0]
			var piece := {"batch": mm, "index": i, "xf": xf, "up": false, "pos": Vector2(xf.origin.x, xf.origin.z), "y": maxf(xf.origin.y, 0.0), "size": 0.4}
			if list[i][1] >= 0:
				piece["shadow"] = [_shadows[key[0]], list[i][1], _shade[key[0]][list[i][1]]]
			_add_piece(piece)
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), xf.origin))
	add_child(hearths)
	hearths.build(track.def.theme, materials)


## Note a shadow of radius r beside p; returns its number within the square.
func _blob(chunk: Vector2i, p: Vector2, r: float) -> int:
	if not _shade.has(chunk):
		_shade[chunk] = []
	var at := Vector2(p.x + r * 0.55, p.y + r * 0.75)
	if _track.terrain:   # laid on the slope
		var n := _track.terrain.normal(at)
		var side := n.cross(Vector3.BACK).normalized()
		_shade[chunk].append(Transform3D(Basis(side * r, n, side.cross(n) * r), Vector3(at.x, _track.ground(at) + 0.12, at.y)))
	else:
		_shade[chunk].append(Transform3D(Basis().scaled(Vector3(r, 1.0, r)), Vector3(at.x, 0.0, at.y)))
	return _shade[chunk].size() - 1


func _library() -> Dictionary:
	var lib := {}
	var green := _palette(3)
	for spec: Array in [["rock0", "rock", 3, 92], ["rock1", "rock", 3, 93], ["rock2", "rock", 3, 95],
			["bulrush", "bulrush", 3, 61], ["reedgrass", "tuft", 1, 62], ["tuft0", "tuft", 3, 63], ["tuft1", "tuft", 1, 64], ["fern0", "fern", 3, 65], ["fern1", "fern", 4, 66],
			["heather", "heather", 2, 67], ["flowers", "flowers", 4, 73], ["logs", "logs", 3, 71], ["moss", "moss", 3, 72], ["bale", "bale", 1, 74]]:
		lib[spec[0]] = Pieces.make(spec[1], _palette(spec[2]), spec[3])["mesh"]
		if spec[1] == "heather":   # a third of the triangles, and no difference to be seen from up here
			lib[spec[0]] = Pieces.area_lod(lib[spec[0]], 0.005)
	# The broad and pointed trees are stacked sheets of corrugated board.
	for li in LEAVES.size():
		var tones: Array = LEAVES[li].map(func(c: String) -> Color: return Color(c))
		lib["tree%d" % li] = Boards.broad(300 + li, 4.6 + 0.3 * (li % 3), 2.2, tones, Color(PAL.trunk), 5)
		lib["birch%d" % li] = Boards.broad(320 + li, 5.4, 1.7, [tones[1], tones[2], tones[1]], Color("#d9d2c4"), 4)
		lib["bush%d" % li] = Boards.shrub(340 + li, 1.15, 1.0, tones, 6)
	for k in 3:
		lib["fir%d" % k] = Boards.fir(360 + k, 5.4 + 0.7 * k, 1.75 + 0.12 * k, [Color("#2f5f4a"), Color("#3d7258"), Color("#35684f")], Color(PAL.trunk), 6, true)
		lib["oak%d" % k] = Boards.broad(370 + k, 4.8 + 0.4 * k, 2.3, [Forest.LEAF[1], Forest.LEAF[0], Forest.LEAF[2]] if k < 2 else [Forest.LEAF[2], Forest.LEAF[1], Forest.LEAF[3]], Color(PAL.trunk), 5)
	for k in 2:
		lib["pine%d" % k] = Boards.fir(380 + k, 6.0 + 0.8 * k, 1.8, [Color("#2f5a2c"), Color("#477a35"), Color("#3a6a30")], Color(PAL.trunk))
		lib["spruce%d" % k] = Boards.fir(390 + k, 6.4 + 0.8 * k, 1.85, [Color("#24523a"), Color("#35704a"), Color("#2c6041")], Color(PAL.trunk))
		lib["ash%d" % k] = Boards.broad(400 + k, 5.4, 1.8, [Forest.LEAF[2], Forest.LEAF[3], Forest.LEAF[1]], Color("#cfc6b4"), 4)
	lib["bush5"] = Boards.shrub(410, 1.15, 1.0, [Forest.LEAF[2], Forest.LEAF[1], Forest.LEAF[3]], 6)
	var leafy := _palette(3)
	for c: Array in [["f_dark", Forest.LEAF[0]], ["f_mid", Forest.LEAF[1]], ["f_light", Forest.LEAF[2]], ["accent", Color("#f4efdc")], ["flower", Color("#f4efdc")]]:
		leafy[c[0]] = c[1]
	leafy.erase("blossom")
	var pale := leafy.duplicate()
	for c: Array in [["f_dark", Forest.LEAF[1]], ["f_mid", Forest.LEAF[2]], ["f_light", Forest.LEAF[3]]]:
		pale[c[0]] = c[1]
	for spec: Array in [["fern2", "fern", pale, 843], ["bloom", "flowers", _palette(2), 847], ["timber", "logs", green, 851], ["cushion", "moss", green, 853]]:
		lib[spec[0]] = Pieces.make(spec[1], spec[2], spec[3])["mesh"]
		if spec[1] not in ["fern"]:     # the woods are thick, so the finest slivers are left out
			lib[spec[0]] = Pieces.area_lod(lib[spec[0]], 0.014)
	for spec: Array in [["barrel0", "barrel", 900], ["barrel1", "barrel", 901], ["barrel2", "barrel", 902], ["pallet0", "pallet", 910], ["pallet1", "pallet", 911], ["ropes", "ropes", 920], ["pots", "pots", 921], ["cones", "cones", 922]]:
		lib[spec[0]] = Harbour.clutter(spec[1], spec[2])
	if beach:
		for k in 6:
			lib["parasol%d" % k] = Seaside.parasol(960 + k)
		for k in 3:
			lib["palm%d" % k] = Seaside.palm(970 + k)
		for spec: Array in [["castle0", "castle", 980], ["castle1", "castle", 981], ["ball", "ball", 982], ["bench", "bench", 983]]:
			lib[spec[0]] = Seaside.trinket(spec[1], spec[2])
	if city or stadium or beach:
		for spec: Array in [["ginkgo0", "ginkgo", 940], ["ginkgo1", "ginkgo", 941], ["vend0", "vend", 942], ["vend1", "vend", 943], ["planter", "planter", 944], ["bins", "bins", 945], ["bike", "bike", 946], ["lantern", "lantern", 947], ["stall0", "stall", 948], ["stall1", "stall", 949]]:
			lib[spec[0]] = Tower.clutter(spec[1], spec[2])
		for k in Parked.STREET.size():
			lib["taxi%d" % k] = Parked.street(k)
	lib["shroom0"] = Forest.toadstool(850)
	lib["shroom1"] = Forest.toadstool(851)
	for k in 3:
		lib["cactus%d" % k] = Canyon.saguaro(700 + k)
		lib["pear%d" % k] = Canyon.pear(710 + k)
		lib["agave%d" % k] = Canyon.agave(720 + k, k == 1)
		lib["stone%d" % k] = _lump(730 + k, [1.1, 1.9, 0.6][k], [1.0, 1.7, 0.5][k], true, [Color("#bd9a78"), Color("#ab8562"), Color("#c9a988")], [Color("#a07654"), Color("#ab8160"), Color("#8f6546")])
		lib["drift%d" % k] = _lump(500 + k, [1.5, 2.1, 1.1][k], [0.7, 0.8, 0.95][k], false)
		lib["crag%d" % k] = _lump(510 + k, [1.0, 1.5, 0.75][k], [1.5, 1.9, 1.0][k], true)
	if place:      # last, so that its own stones and crags take the place of these
		place.library(lib)
	return lib


## A folded-paper lump: a snowdrift, or a boulder with snow lying on it.
func _lump(seed_v: int, r: float, h: float, stone: bool, snow := [Color("#eef3fb"), Color("#d6e1f0"), Color("#e4ecf7")], rock := [Color("#6d6f7a"), Color("#85868f"), Color("#5a5e6b")]) -> Mesh:
	if stone:
		return Folds.rock(seed_v, r, h, snow, rock)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var sides := 7
	var rings: Array = []
	for level: Array in [[1.0, 0.0], [0.66, 0.62], [0.3, 1.0]]:
		var ring: Array = []
		for k in sides:
			var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / sides
			var out: float = r * level[0] * rng.randf_range(0.8, 1.15)
			ring.append(Vector3(cos(a) * out, h * level[1] * rng.randf_range(0.85, 1.1) - 0.1, sin(a) * out * 0.8))
		rings.append(ring)
	var tip := Vector3(0, h * 1.04, 0)
	for k in sides:
		var n := (k + 1) % sides
		for f: Array in [[rings[0][k], rings[0][n], rings[1][n]], [rings[0][k], rings[1][n], rings[1][k]], [rings[1][k], rings[1][n], rings[2][n]], [rings[1][k], rings[2][n], rings[2][k]], [rings[2][k], rings[2][n], tip]]:
			var nm: Vector3 = (f[1] - f[0]).cross(f[2] - f[0]).normalized()
			if nm.y < 0.0:
				nm = -nm
			var c := PaperKit.lin(snow[rng.randi() % 3])
			b.tri3(f[0], f[1], f[2], nm, c, c, c)
	return b.mesh()


## A dome of snow blocks, each course laid half a block round, with an arched way in toward +z.
func _igloo(r: float) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r * 10.0)
	var b := PaperKit.Builder.new(5)
	b.skin = PaperKit.STONE
	var cols := [Color("#f3f7fd"), Color("#dce6f4"), Color("#e8eff9"), Color("#cfdcee")]
	var spot := func(a: float, up: float, out: float) -> Vector3:
		return Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up)) * out
	var courses := 6
	for c in courses:
		var low := PI * 0.5 * c / courses
		var high := PI * 0.5 * (c + 1) / courses
		var blocks: int = [14, 14, 12, 10, 7, 4][c]
		for k in blocks:
			var gap := 0.035
			var a0 := TAU * (k + 0.5 * (c % 2) + gap) / blocks
			var a1 := TAU * (k + 1 + 0.5 * (c % 2) - gap) / blocks
			var out := r * rng.randf_range(0.99, 1.03)
			var p := [spot.call(a0, low + 0.02, out), spot.call(a1, low + 0.02, out), spot.call(a1, high - 0.02, out), spot.call(a0, high - 0.02, out)]
			var col := PaperKit.lin(cols[rng.randi() % 4])
			b.quad(p[0], p[1], p[2], p[3], (p[0] + p[1] + p[2] + p[3]).normalized(), col)
			# The dome behind shows as blue seams.
			b.quad(spot.call(a0 - 0.05, low, r * 0.95), spot.call(a1 + 0.05, low, r * 0.95), spot.call(a1 + 0.05, high, r * 0.95), spot.call(a0 - 0.05, high, r * 0.95), (p[0] + p[2]).normalized(), PaperKit.lin(Color("#8fa9cf")))
	var wide := r * 0.36
	var front := r * 1.42
	for k in 6:
		var a := PI * k / 6.0
		var d := PI * (k + 1) / 6.0
		var p := Vector3(cos(a) * wide, sin(a) * wide * 1.35, 0)
		var q := Vector3(cos(d) * wide, sin(d) * wide * 1.35, 0)
		var n := (p + q).normalized()
		b.quad(p + Vector3(0, 0, r * 0.8), q + Vector3(0, 0, r * 0.8), q + Vector3(0, 0, front), p + Vector3(0, 0, front), n, PaperKit.lin(cols[k % 4]))
		b.quad(p + Vector3(0, 0, front), q + Vector3(0, 0, front), q * 0.7 + Vector3(0, 0, front), p * 0.7 + Vector3(0, 0, front), Vector3.BACK, PaperKit.lin(Color("#f6f9ff")))
		b.quad(p * 0.7 + Vector3(0, 0, front - 0.02), q * 0.7 + Vector3(0, 0, front - 0.02), Vector3(0, 0, front - 0.02), Vector3(0, 0, front - 0.02), Vector3.BACK, PaperKit.lin(Color("#33405e")))
	return b.mesh()


func _add_piece(piece: Dictionary) -> void:
	var node: Node3D = piece.get("node")
	var mesh: Mesh = piece.batch.mesh if node == null else (node as MeshInstance3D).mesh if node is MeshInstance3D else null
	var own: Object = mesh if mesh and mesh.has_meta("hearths") else node if node and node.has_meta("hearths") else null
	if own:
		var xf: Transform3D = node.transform if node else piece.xf
		piece["fires"] = []
		for h: Array in own.get_meta("hearths"):
			piece.fires.append(hearths.add(xf * (h[0] as Vector3), float(h[1]) * xf.basis.y.length()))
	_measure(piece, mesh)
	var key := Vector2i((piece.pos / CHUNK).floor())
	if not _cells.has(key):
		_cells[key] = []
	_cells[key].append(piece)
	_pieces.append(piece)
	total = _pieces.size()


## How high it stands and how far it reaches from its foot, in metres.
func _measure(piece: Dictionary, mesh: Mesh) -> void:
	var box := AABB()
	var size := Vector3.ONE
	if piece.has("node"):
		var node: Node3D = piece.node
		size = node.scale
		box = _box_of(node, Transform3D())
	elif mesh:
		box = mesh.get_aabb()
		size = (piece.xf as Transform3D).basis.get_scale()
	var far := Vector2(maxf(absf(box.position.x), absf(box.end.x)) * size.x, maxf(absf(box.position.z), absf(box.end.z)) * size.z)
	piece["tall"] = clampf(box.end.y * size.y, 0.0, 26.0)
	piece["wide"] = clampf(far.length(), 0.0, 22.0)


static func _box_of(node: Node3D, xf: Transform3D) -> AABB:
	var box := AABB()
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		box = xf * (node as MeshInstance3D).mesh.get_aabb()
	for c in node.get_children():
		if c is Node3D:
			var part := _box_of(c, xf * (c as Node3D).transform)
			if part.has_surface():
				box = box.merge(part) if box.has_surface() else part
	return box


func _palette(li: int) -> Dictionary:
	var pal := {}
	for k in PAL:
		pal[k] = Color(PAL[k])
	pal["f_dark"] = Color(LEAVES[li][0])
	pal["f_mid"] = Color(LEAVES[li][1])
	pal["f_light"] = Color(LEAVES[li][2])
	return pal


func _variant(kind: String, pal: Dictionary, seed_v: int) -> Dictionary:
	if kind == "board":
		return hoarding(seed_v)
	if kind == "spectators":
		return {"kind": kind, "folk": seed_v}
	if kind == "house":
		return {"kind": kind, "mesh": City.home(seed_v)}
	return {"kind": kind, "mesh": Pieces.make(kind, pal, seed_v)["mesh"]}


## A big printed advert on a timber frame, leaning back so the cars' camera can read it, with lamps along the top.
static func hoarding(seed_v: int) -> Dictionary:
	var b := PaperKit.Builder.new(seed_v)
	var tall := seed_v % 2 == 1
	var w := 5.6 if tall else 6.8
	var h := 2.8 if tall else 1.7
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 0.85 + h * 0.5, 0))
	var wood := Color("#7a5538")
	var half := h * 0.5 + 0.07
	b.box(Vector3(0, 0, -0.09), Vector3(w + 0.3, h + 0.2, 0.14), lean, Color("#c9a06a"), Color("#e0bd8a"))
	for e: Array in [[Vector3(0, half, 0), Vector3(w + 0.36, 0.14, 0.2)], [Vector3(0, -half, 0), Vector3(w + 0.36, 0.14, 0.2)], [Vector3(w * 0.5 + 0.12, 0, 0), Vector3(0.14, h + 0.2, 0.2)], [Vector3(-w * 0.5 - 0.12, 0, 0), Vector3(0.14, h + 0.2, 0.2)]]:
		b.box(e[0], e[1], lean, wood.lightened(0.12))
	for x: float in [-w * 0.36, 0.0, w * 0.36]:
		Harbour._strut(b, Vector3(x, 0, 0.2), lean * Vector3(x, 0.2, -0.2), 0.17, wood)
		Harbour._strut(b, Vector3(x, 0, -1.3 - h * 0.2), lean * Vector3(x, h * 0.4, -0.2), 0.13, wood.darkened(0.15))
	for x: float in [-w * 0.31, 0.0, w * 0.31]:
		Harbour._strut(b, lean * Vector3(x, half, 0), lean * Vector3(x, half + 0.33, 0.55), 0.06, Color("#3c3d46"))
		b.box(Vector3(x, half + 0.32, 0.6), Vector3(0.5, 0.12, 0.24), lean, Color("#ffe9b8"), Color(-1, 0, 0), true)
	var st := Neon.sheet()
	Neon.poster(st, Neon.TALL + seed_v / 2 % 5 if tall else seed_v / 2 % 5, Transform3D(lean.basis, lean * Vector3(0, 0, 0.01)), w, h, 0.4)
	return {"kind": "board", "mesh": b.mesh(), "poster": st.commit()}


func _place(v: Dictionary, mat: Material, p: Vector2, yaw: float, size: float, flap: float) -> void:
	if v.has("folk"):
		_stand(Crowd.group(v.folk, still if still else mat), p, yaw, _floor(p, 1.0), flap)
		return
	var node := MeshInstance3D.new()
	node.mesh = v.mesh
	node.material_override = Boards.skin(v.mesh, still if still else mat)
	node.position = Vector3(p.x, _floor(p, flap * 3.0), p.y)
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	node.visible = false
	add_child(node)
	if v.has("poster"):
		node.add_child(Neon.node(v.poster, prints))
	if v.has("ink"):
		node.add_child(Chalk.node(v.ink))
	_add_piece({"node": node, "up": false, "pos": p, "y": maxf(node.position.y, 0.0), "size": flap})


## Hand-placed landmarks: cabins by the water, tents and a crowd by the start, flags on the jump.
func _set_pieces(track: Track, mat: Material, lake: Lake, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	# Generated landmarks: [kind, place, turn, length in metres, how far it is sunk]
	for m: Array in [["cabin", Vector2(22, 61), 2.4, 8.5, 0.0], ["cabin", Vector2(12, -18), 0.2, 8.0, 0.0], ["cabin", Vector2(-64, 112), 1.0, 9.0, 0.0], ["cabin", Vector2(162, 140), -2.2, 8.0, 0.0],
			["rocks", Vector2(66, 24), 0.4, 6.5, 0.3], ["rocks", Vector2(20, 26), 2.1, 4.5, 0.3], ["rocks", Vector2(34, 65), 4.0, 5.0, 0.3], ["rocks", Vector2(-18, 23), 1.0, 6.0, 0.3],
			["rocks", Vector2(108, -16), 5.0, 5.5, 0.3], ["rocks", Vector2(45, 160), 0.0, 6.0, 0.3], ["rocks", Vector2(-20, -20), 1.7, 8.0, 0.3], ["rocks", Vector2(172, 70), 0.9, 8.0, 0.3], ["rocks", Vector2(120, 140), 2.2, 9.0, 0.3], ["rocks", Vector2(-58, 60), 4.4, 7.0, 0.3], ["rocks", Vector2(110, 40), 3.3, 4.5, 0.3],
			["jetty", Vector2(42, 22), PI * 0.5, 10.0, 0.25], ["jetty", Vector2(184, 6), PI * 0.5, 11.0, 0.25]]:
		var at: Vector2 = m[1]
		var need := Track.WIDTH * 0.5 + float(m[3]) * 0.55
		for k in 60:      # on the road: the nearest dry, open ground instead
			if track.clearance(at) >= need + (1.5 if k > 0 else 0.0) and (k == 0 or lake.field(at) < -4.0 and _keep_clear.all(func(c: Array) -> bool: return at.distance_to(c[0]) > float(c[1]) + float(m[3]) * 0.5)):
				break
			at = (m[1] as Vector2) + Vector2.from_angle(k * 2.4) * (4.0 + k * 0.6)
		if track.clearance(at) < need:
			push_warning("landmark too near the road: %s %s" % [m[0], at])
			continue
		var node := Models.make(m[0], m[3], m[4])
		node.position = Vector3(at.x, -0.04, at.y)
		node.rotation.y = m[2]
		node.visible = false
		add_child(node)
		_add_piece({"node": node, "up": false, "pos": at, "y": 0.0, "size": 0.6})
		_keep_clear.append([at, float(m[3]) * 0.6])
	var spots := [["logs", Vector2(26, 62), 0.4], ["net_shed", Vector2(66, 62), -2.2], ["wood_store", Vector2(-20, 158), 0.5],
		["barn", Vector2(176, 100), -1.2], ["house", Vector2(170, 122), 2.0], ["house", Vector2(188, 112), 0.6], ["bale", Vector2(172, 112), 0.2], ["bale", Vector2(176, 116), 1.4], ["gate_fence", Vector2(166, 92), 0.0],
		["house", Vector2(-66, 140), 1.6], ["barn", Vector2(-72, 160), 0.4], ["tent", Vector2(30, 176), 0.3], ["tent", Vector2(40, 180), -0.4], ["tent", Vector2(21, 182), 0.9],
		["board", Vector2(46, -11), 0.0], ["board", Vector2(128, -11), 0.0], ["board", Vector2(156, 44), -PI * 0.5], ["board", Vector2(96, 126), PI], ["lamp", Vector2(8, -9), 0.0], ["lamp", Vector2(34, -9), 0.0]]
	for k in 8:
		spots.append(["spectators", Vector2(16 + k * 3.4, -8.6), 0.0])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var i := track.index_at(jump.lip - 9.0 + k * 11.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[i] + track.nrm[i] * side * 8.6, 0.0 if side > 0.0 else PI])
	rounds([[Vector2(164, 108), 0.4], [Vector2(200, 60), 0.0], [Vector2(-60, 168), 0.0], [Vector2(150, 122), 0.6], [Vector2(-46, -24), 0.0]], 10.0, 5.0, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
		return Works.tractor(card, Color("#c8402f"), "bales", loop, 2.6, ground))
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or lake.field(p) > -0.5:
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)


## Where a piece this wide stands: the lowest ground under it, so no edge hangs over a slope.
func _floor(p: Vector2, r: float) -> float:
	if _track.terrain == null:
		return -0.04
	var low := _track.ground(p)
	for k in 4:
		low = minf(low, _track.ground(p + Vector2(r, 0).rotated(k * PI * 0.5)))
	return low - 0.04


func _in_gorge(p: Vector2) -> bool:
	return _track.terrain != null and _track.terrain.in_gorge(p)


## Would a tall tree here stand between the camera and a car on the road beside it?
func _hides(p: Vector2, road: float) -> bool:
	var i := _track.nearest(p)
	return i >= 0 and _track.ground(p) - _track.elev[i] + 6.5 > (road - 2.0) * 1.35


## The ski village by the start: chalets, stalls, flags and a crowd. More firs and signs up the mountain.
func _village(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	for k in track.def.cabins.size():
		var at := Vector2(track.def.cabins[k][0], track.def.cabins[k][1])
		if k % 2 == 0:
			var node := Models.make("cabin", 8.5, 0.2)
			node.position = Vector3(at.x, _floor(at, 3.0), at.y)
			node.rotation.y = 0.25 * sin(k * 2.3) + (PI if at.y > 0.0 else 0.0)
			node.visible = false
			add_child(node)
			_add_piece({"node": node, "up": false, "pos": at, "y": node.position.y, "size": 0.6})
		else:
			_place(_variant("cabin", pal, 300 + k), mat, at, 0.3 * sin(k * 1.7) + (PI if at.y > 0.0 else 0.0), 1.75, 0.6)
		_keep_clear.append([at, 6.0])
	for g: Array in track.def.igloos:
		var at := Vector2(g[0], g[1])
		_place({"mesh": _igloo(g[2])}, mat, at, atan2(-at.x + track.pts[track.nearest(at)].x, -at.y + track.pts[track.nearest(at)].y), 1.0, 0.6)
		_keep_clear.append([at, float(g[2]) + 2.6])
	for m: Array in track.def.snowmen:
		_keep_clear.append([Vector2(m[0], m[1] + m[2]) if absf(m[2]) > 8.0 else Vector2(INF, INF), 1.6])
	# The lift's line is cut through the trees.
	for k in 40:
		_keep_clear.append([Mountain.LIFT_FROM.lerp(Mountain.LIFT_TO, k / 39.0), 3.4])
	rounds([[Vector2(124, 19), 0.0], [Vector2(112, 19), 0.0], [Vector2(118, -19), 0.0], [Vector2(40, -19), 0.0], [Vector2(-20, -19), 0.0], [Vector2(-2, 66), 0.0]], 10.0, 4.6, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
		return Works.groomer(card, Color("#d8402f"), loop, 2.4, ground), 0.35)
	var spots := [["tent", Vector2(39, -12.5), 0.2], ["tent", Vector2(106, -12.5), -0.2], ["crates", Vector2(74, -11.5), 0.6], ["crates", Vector2(36, 11), 1.6],
		["board", Vector2(88, -10.5), 0.0], ["board", Vector2(128, -10.5), 0.0], ["board", Vector2(-20, 118.5), PI], ["warn", Vector2(-30, 141.5), PI], ["warn", Vector2(-24, 162), 0.0]]
	for k in 12:
		spots.append(["spectators", Vector2(14 + k * 3.3, -9.4 if k % 5 != 4 else -11.0), 0.0])
	for k in 5:
		spots.append(["spectators", Vector2(20 + k * 3.6, 9.6), PI])
	for k in 9:
		spots.append(["flag", Vector2(12 + k * 12.0, -8.9), 0.0])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var i := track.index_at(jump.lip - 13.0 + k * (jump.gap + 26.0) / 3.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[i] + track.nrm[i] * side * 9.2, 0.0 if side > 0.0 else PI])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or _in_gorge(p):
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)


## The woods: a camp by the start, trees leaning over the road, and the hollow tree across it.
func _grove(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	for k in track.def.cabins.size():
		var at := Vector2(track.def.cabins[k][0], track.def.cabins[k][1])
		var node := Models.make("cabin", 8.5, 0.2)
		node.position = Vector3(at.x, _floor(at, 3.0), at.y)
		node.rotation.y = 0.3 * sin(k * 2.3) + (PI if at.y > 0.0 else 0.0)
		node.visible = false
		add_child(node)
		_add_piece({"node": node, "up": false, "pos": at, "y": node.position.y, "size": 0.6})
		_keep_clear.append([at, 6.0])
	# The fallen tree comes up a ring at a time as the cars near it.
	var from := track._stretch(track.def.trunk)
	var rings := 6
	var long := (from.y - from.x) / rings
	for k in rings:
		var i := track.index_at(from.x + (k + 0.5) * long)
		var ring := MeshInstance3D.new()
		ring.mesh = Forest.trunk(k, rings, long)
		ring.material_override = mat
		ring.position = Vector3(track.pts[i].x, track.elev[i] - 0.2, track.pts[i].y)
		ring.rotation.y = atan2(-track.tang[i].x, -track.tang[i].y)
		ring.visible = false
		add_child(ring)
		_add_piece({"node": ring, "up": false, "pos": track.pts[i], "y": ring.position.y, "size": 0.9})
		_keep_clear.append([track.pts[i], 13.5])
	_place({"mesh": Forest.campfire()}, mat, Vector2(38, -14), 0.0, 1.1, 0.4)
	var fire := Blaze.of([[Vector3(38, _track.ground(Vector2(38, -14)) + 0.25, -14), 1.35, 2.3]])
	add_child(fire)
	_keep_clear.append([Vector2(38, -14), 4.0])
	var spots := [["tent", Vector2(34, -20), 0.4], ["tent", Vector2(42, -21), -0.3], ["tent", Vector2(27, 13), PI], ["logs", Vector2(45, -13), 0.6], ["wood_store", Vector2(45, 16), PI], ["crates", Vector2(17, -11.5), 0.6],
		["board", Vector2(64, -10.5), 0.0], ["board", Vector2(-12, -10.5), 0.0], ["warn", Vector2(134, 142.5), PI], ["warn", Vector2(-101, 96), PI]]
	for k in 11:
		spots.append(["spectators", Vector2(6 + k * 4.0, -9.2), 0.0])
	for k in 6:
		spots.append(["flag", Vector2(8 + k * 9.0, -8.2), 0.0])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var at := track.index_at(jump.lip - 13.0 + k * (jump.gap + 26.0) / 3.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[at] + track.nrm[at] * side * 9.2, 0.0 if side > 0.0 else PI])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or _in_gorge(p):
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)
	_chevrons(track, mat)


## How far p is from the middle of the nearest stretch of road, whatever lies beside it.
static func _from_road(track: Track, p: Vector2) -> float:
	var best := 99.0
	var key := Vector2i((p / Track.CELL).floor())
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for i: int in track._grid.get(key + Vector2i(dx, dz), PackedInt32Array()):
				best = minf(best, p.distance_to(track.pts[i]))
	return best


## Trees that lean out over the road, first from one side and then from the other, and hide the cars for a moment.
func _canopy(track: Track, mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 870
	var apart: Vector2 = {"beach": Vector2(9.0, 13.0), "greek": Vector2(9.0, 14.0)}.get(track.def.theme, Vector2(6.5, 9.5))
	var kinds: Array = []
	for k in 6:
		kinds.append(Boards.leaning(track.def.theme, 870 + k))
	for ends: Array in track.def.canopy:
		var run := track._stretch(ends)
		if run.y < run.x:
			run.y += track.length
		var s := run.x
		var side := 1.0
		while s < run.y:
			var i := track.index_at(s)
			var room: float = track.extra[0 if side > 0.0 else 1][i]
			if room > 1.8:      # too far back there to reach the road
				side = -side
				room = track.extra[0 if side > 0.0 else 1][i]
			var p: Vector2 = track.pts[i] + track.nrm[i] * side * (Track.WIDTH * 0.5 + room + 2.3)
			var up := track.ground(p) - track.elev[i]
			if room < 1.8 and up > -6.5 and up < 3.2 and _from_road(track, p) > Track.WIDTH * 0.5 + 1.0 and not _in_gorge(p) and not track.in_gap(s) and not _keep_clear.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) * 0.8):
				var face := -track.nrm[i] * side
				_place({"mesh": kinds[rng.randi() % 6]}, mat, p, atan2(face.x, face.y), rng.randf_range(0.95, 1.2), 0.8)
				(_pieces[-1].node as Node3D).position.y = maxf(track.ground(p) - 0.1, track.elev[i] - 1.2)      # their trunks go down a long way
				_pieces[-1].y = (_pieces[-1].node as Node3D).position.y
				_pieces[-1]["over"] = face * 4.7      # where its crown is
				_keep_clear.append([p, 2.2])
			side = -side
			s += rng.randf_range(apart.x, apart.y)


## The docks: warehouses with their neon signs, containers stacked wherever there is room, boats and cranes.
func _quayside(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	for k in track.def.sheds.size():
		var d: Array = track.def.sheds[k]
		var at := Vector2(d[0], d[1])
		var turn := deg_to_rad(d[3])
		var hall := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = Harbour.shed(400 + k, d[2])
		body.material_override = mat
		hall.add_child(body)
		if int(d[4]) >= 0:      # its sign stands on the roof, turned to meet the cars and leaning back to face the camera
			var i := track.nearest(at)
			var meet := (-track.tang[i] * 1.3 + (track.pts[i] - at).normalized()).normalized()
			var board := Harbour.sign_board(d[4], 9.0, 4.5)
			board.rotation_order = EULER_ORDER_YXZ
			board.rotation = Vector3(-0.75, atan2(meet.x, meet.y) - turn, 0)
			board.position = Vector3(0, 9.4, 0)
			hall.add_child(board)
		_stand(hall, at, turn, -0.2, 0.8)
		_keep_clear.append([at, float(d[2]) * 0.5 + 0.5])
	for side: float in [-12.5, 12.5]:
		_keep_clear.append([Vector2(track.def.gantry[0], side), 8.0])
	for c: Array in track.def.cranes:
		var at := Vector2(c[0], c[1])
		_stand(Works.jib(still if still else mat, int(at.x) & 63, at.y), at, c[2], -0.2, 0.9)
		_keep_clear.append([at, 3.2])
	for at: Vector2 in Harbour.masts(track):
		_keep_clear.append([at, 1.2])
	# Forklifts at work, each with a lane of its own; the rest are parked.
	var parked: Array = []
	for f: Array in [[92, -12.5, 0.4], [30, 13.5, 2.6], [172, 27, 1.2], [168, 98, -0.7], [30, 159.5, 2.0], [-20, 13, 0.6], [150, 100, 2.2], [66, 30, 0.0], [120, 60, 1.57], [60, 130, 0.0]]:
		var at := Vector2(f[0], f[1])
		var loop := PackedVector2Array()
		for k in 8:
			loop.append(at + (Vector2(cos(TAU * k / 8.0) * 7.5, sin(TAU * k / 8.0) * 2.6)).rotated(-float(f[2])))
		if Array(loop).all(func(p: Vector2) -> bool: return track.clearance(p, true) > Track.WIDTH * 0.5 + 2.6 and track.terrain.at(p) > -0.6 and not _keep_clear.any(func(q): return p.distance_to(q[0]) < float(q[1]) + 0.6)):
			add_child(Works.forklift(still if still else mat, loop, 2.6, func(_p: Vector2) -> float: return -0.2, at.x))
			for p: Vector2 in loop:
				_keep_clear.append([p, 2.4])
		elif parked.size() < 5:
			parked.append(f)
	var taken := _keep_clear.duplicate()
	# Containers in rows with alleys between, end to end along x, as high as they can be without hiding a car.
	var heaps: Array = []
	var tags := Chalk.run("harbour", 5)
	for high in 3:
		for k in 4:
			var heap := {"mesh": Harbour.stack(430 + high * 10 + k, high + 1)}
			if k != 1:      # somebody has been over the wire at night
				var ink := Chalk.new()
				ink.skin = PaperKit.TIN
				for n in high + 1:
					var x := -3.4 + 2.3 * ((k * 2 + n * 3) % 4)
					if (n + k) % 2 == 0 or high == 0:
						var y := Harbour.BOX.y * n
						for way: float in [-1.0, 1.0]:
							var z := way * (Harbour.BOX.z * 0.5 + 0.14)
							ink.quad([Vector3(way * (x - 1.4), y + 0.05, z), Vector3(way * (x + 1.4), y + 0.05, z), Vector3(way * (x + 1.4), y + 2.75, z), Vector3(way * (x - 1.4), y + 2.75, z)], tags[high * 5 + k + n], Vector3(0, 0, way))
				heap.ink = ink.mesh()
			heaps.append(heap)
	for y: Array in track.def.yards:
		var row := 0
		var z: float = y[1] + 1.4
		while z < y[3] - 1.2:
			var x: float = y[0] + 6.4 + (row % 2) * 1.5
			while x < y[2] - 6.2:
				var at := Vector2(x, z)
				x += Harbour.BOX.x + 0.7
				var room := 99.0
				for k in 5:
					room = minf(room, track.clearance(at + Vector2((k - 2) * 3.1, 0)))
				var inside: bool = track.terrain.at(at + Vector2(6.2, 0)) > -1.0 and track.terrain.at(at - Vector2(6.2, 0)) > -1.0
				if room < 8.9 or not inside or rng.randf() < 0.14 or taken.any(func(c): return absf(at.x - c[0].x) < float(c[1]) + 6.2 and absf(at.y - c[0].y) < float(c[1]) + 1.3):
					continue
				var high := mini(rng.randi_range(1, 3), int(((room - 3.3) * 1.35) / Harbour.BOX.y))
				_place(heaps[(maxi(high, 1) - 1) * 4 + rng.randi() % 4], mat, at, 0.0 if rng.randf() < 0.5 else PI, 1.0, 0.7)
				_keep_clear.append([at - Vector2(3.6, 0), 3.2])
				_keep_clear.append([at + Vector2(3.6, 0), 3.2])
			z += 3.0 if row % 3 != 2 else 7.0
			row += 1
	# On the ship: the bridge at the stern, and cargo down both sides of the road.
	var deck := track.terrain.ship
	var mid := deck.get_center().y
	var tower := MeshInstance3D.new()
	tower.mesh = Harbour.bridge()
	tower.material_override = Boards.skin(tower.mesh, mat)
	_stand(tower, Vector2(deck.end.x - 6.0, mid + 11.0), 0.0, track.terrain.ship_y, 0.8)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var x := deck.end.x - 21.0 - k * 13.0 + (13.0 if side < 0.0 else 0.0)
			for line in 2:
				var at := Vector2(x, mid + side * (8.9 + line * 2.7))
				var pile := MeshInstance3D.new()
				pile.mesh = heaps[(line if rng.randf() < 0.7 else 0) * 4 + rng.randi() % 4].mesh
				pile.material_override = Boards.skin(pile.mesh, mat)
				_stand(pile, at, 0.0, track.terrain.ship_y, 0.7)
	for d: Array in track.def.boats:
		var at := Vector2(d[1], d[2])
		if track.terrain.at(at) > -1.0:
			push_warning("boat aground: %s" % at)
			continue
		var berth := Node3D.new()
		var boat := Models.make(d[0], d[4], 0.7)
		berth.add_child(boat)
		_stand(berth, at, d[3], Terrain.SEA, 0.6)
		_afloat.append([boat, 0.0, at.x])
	for f: Array in parked:
		var at := Vector2(f[0], f[1])
		if track.clearance(at) > Track.WIDTH * 0.5 + 2.2:
			_stand(Models.make("forklift", 3.9), at, f[2], -0.2, 0.5)
			_keep_clear.append([at, 2.4])
	var spots: Array = []
	for k in 6:
		spots.append(["flag", Vector2(8 + k * 9.0, -8.2), 0.0])
	for k in 9:
		spots.append(["spectators", Vector2(6 + k * 4.0, -9.4), 0.0])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var at := track.index_at(jump.lip - 13.0 + k * (jump.gap + 26.0) / 3.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[at] + track.nrm[at] * side * 7.4, 0.0 if side > 0.0 else PI])
	for spot: Array in spots:
		if not _in_gorge(spot[1]) and track.clearance(spot[1]) > Track.WIDTH * 0.5 + 1.1:
			_place(_variant(spot[0], pal, rng.randi() % 1000), mat, spot[1], spot[2], 1.0, 0.5)
	_chevrons(track, mat)


## A ready-made landmark at a height of its own.
static func place_mesh(mesh: Mesh, mat: Material, at: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Boards.skin(mesh, mat)
	m.transform = at
	return m


func _stand(node: Node3D, at: Vector2, turn: float, y: float, flap: float) -> void:
	node.position = Vector3(at.x, y, at.y)
	node.rotation.y = turn
	node.visible = false
	add_child(node)
	_add_piece({"node": node, "up": false, "pos": at, "y": y, "size": flap})


## The desert circuit: stands and pits by the start, chevrons round the bends, flags at the jumps, and the arch.
func _desert(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var put := func(mesh: Mesh, p: Vector2, yaw: float, flap: float, clear: float) -> void:
		_place({"mesh": mesh}, mat, p, yaw, 1.0, flap)
		_keep_clear.append([p, clear])
	for g: Array in [[800, 13.0, Vector2(20, -9.8), 8.0], [801, 13.0, Vector2(36.5, -9.8), 8.0], [802, 13.0, Vector2(53, -9.8), 8.0], [806, 10.0, Vector2(34, 82), 7.0]]:
		var made := Canyon.grandstand(g[0], g[1])
		var stand := MeshInstance3D.new()
		stand.mesh = made[0]
		stand.material_override = Boards.skin(made[0], still if still else mat)
		stand.add_child(Crowd.node(made[1]))
		_stand(stand, g[2], 0.0, _floor(g[2], 2.2), 0.75)
		_keep_clear.append([g[2], g[3]])
	put.call(Canyon.pits(810), Vector2(30, 12.4), PI, 0.7, 9.5)
	var over: Array = track.def.arch
	var i := track.nearest(Vector2(over[0], over[1]))
	var gate := MeshInstance3D.new()
	gate.mesh = Canyon.arch(Track.WIDTH + 5.0)
	gate.material_override = mat
	gate.position = Vector3(track.pts[i].x, track.elev[i] - 0.3, track.pts[i].y)
	gate.rotation.y = atan2(-track.tang[i].x, -track.tang[i].y)    # faces the cars, and folds up from the road beyond
	gate.visible = false
	add_child(gate)
	_add_piece({"node": gate, "up": false, "pos": track.pts[i], "y": gate.position.y, "size": 0.9})
	_keep_clear.append([track.pts[i], 14.0])
	var spots := [["tent", Vector2(47, 13), PI], ["tent", Vector2(54, 13.5), PI + 0.3], ["crates", Vector2(42, 10.5), 0.6], ["crates", Vector2(12, 11), 1.6], ["net_shed", Vector2(64, 14), PI],
		["board", Vector2(72, -10.5), 0.0], ["board", Vector2(100, -10.5), 0.0], ["board", Vector2(-40, -10.5), 0.0], ["board", Vector2(130, 101), PI], ["warn", Vector2(100, 101.5), PI * 0.5], ["warn", Vector2(-92, 146), PI]]
	for k in 9:
		spots.append(["flag", Vector2(8 + k * 8.0, -8.0), 0.0])
	for k in 5:
		spots.append(["spectators", Vector2(72 + k * 4.0, -9.0), 0.0])
		spots.append(["spectators", Vector2(140 + k * 4.0, -10.5), 0.0])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var at := track.index_at(jump.lip - 13.0 + k * (jump.gap + 26.0) / 3.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[at] + track.nrm[at] * side * 9.2, 0.0 if side > 0.0 else PI])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or _in_gorge(p):
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)
	_chevrons(track, mat)


## The seaside: shops and hotels behind the road, the funfair on the pier, a lighthouse, and sails out at sea.
## Every level's animals, each herd in a clearing of its own near enough to the road to be seen from it.
func _animals(track: Track) -> void:
	if quality == "low" and track.def.theme in ["forest"]:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track.id) + 5
	var fences := _keep_clear.duplicate()
	var free := func(p: Vector2) -> bool:
		return track.clearance(p, true) > Track.WIDTH * 0.5 + 4.6 and not track.over_water(p) and (track.terrain == null or track.terrain.normal(p).y > 0.80 and not _in_gorge(p)) \
			and _lake.field(p) < -1.0 and not (city and (City.urban(p) or city.built(p))) and not (beach and Beach.paved(p)) and not fences.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) * 0.85 + 0.7)
	var homes: Array = []
	for life: Array in Herd.LIVES.get(track.def.theme, []):
		var way: Array = Herd.WAYS[life[0]]
		var run: bool = life[2] == "run"
		var room: float = (way[0] * Herd.big(life[0]) * sqrt(float(life[1])) * 1.7 + (3.0 if life[2] == "roam" else 1.0)) if not run else 10.0
		var best := Vector2.INF
		var most := -1.0
		for go in 260:
			var i := rng.randi() % track.pts.size()
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var p := track.pts[i] + track.nrm[i] * side * (Track.WIDTH * 0.5 + 6.0 + room * rng.randf_range(0.7, 1.5) + rng.randf() * 6.0)
			var good := 0
			for k in 8:
				var a := TAU * k / 8.0
				good += 1 if free.call(p + Vector2(cos(a), sin(a)) * room * (0.85 if not run else 1.0)) else 0
			if good < (8 if run else 6) or not free.call(p) or absf(track.ground(p) - track.elev[i]) > 4.5:
				continue
			var apart := 1e9
			for h: Vector2 in homes:
				apart = minf(apart, h.distance_to(p))
			var score := minf(apart, 90.0) + good * 4.0 - (track.ground(p) * 40.0 if life[0] == "flamingo" else 0.0)
			if apart > room + 8.0 and score > most:
				most = score
				best = p
		if best == Vector2.INF:
			if OS.has_environment("WHERE"):
				print("%s: no pasture for %s" % [track.id, life[0]])
			continue
		homes.append(best)
		var herd := Herd.new(life[0], life[1] if quality != "low" else ceili(life[1] * 0.6), life[2], life[3] if life.size() > 3 else "", best, room, func(p: Vector2) -> float: return track.ground(p), free, Herd.skin(life[0], materials))
		if run:
			var loop := PackedVector2Array()
			for k in 10:
				loop.append(best + Vector2(cos(TAU * k / 10.0), sin(TAU * k / 10.0)) * room)
			herd.round(loop)
		add_child(herd)
		_keep_clear.append([best, room * 0.95])
		if OS.has_environment("WHERE"):
			print("%s: %d %s at %s" % [track.id, life[1], life[0], best.round()])


## Walls put up for the painters on the far side of the road, where there is room behind it: bay after bay, so they
## unfold one behind the other as the cars come by.
func _graffiti_walls(track: Track) -> void:
	if not Chalk.WALLS.has(track.def.theme):
		return
	var how: Array = Chalk.WALLS[track.def.theme]
	var pictures := Chalk.run(track.def.theme, 7)
	var used: Array = []
	var next := 0
	var card: Material = still if still else _track_mat
	var pitch := Chalk.BAY + 0.1
	for bays: int in [2, 1]:      # one or two pictures together, no more
		var s := 24.0
		while s < track.length - 20.0 and used.size() < how[2]:
			s += 6.0
			if used.any(func(u: float) -> bool: return absf(wrapf(s - u, -track.length * 0.5, track.length * 0.5)) < track.length / (how[2] + 1.0)):
				continue
			for side in 2:
				var row: Array = []
				for k in bays:
					var i := track.index_at(s + k * pitch)
					var out := track.nrm[i] * (1.0 if side == 0 else -1.0)
					# Each bay is turned toward the cars coming to it: square on round the outside of a bend, a saw-tooth down a straight.
					var far: float = Track.WIDTH * 0.5 + track.extra[side][i] + track.soft[side][i] + 2.0
					var p := track.pts[i] + out * far
					var face := (-out * 0.62 + (track.pos_at(s + k * pitch - 24.0) - p).normalized()).normalized()
					var turned := absf(face.dot(track.tang[i]))
					far += 2.4 * turned
					p = track.pts[i] + out * far
					if track.in_gap(s + k * pitch) or track.over_water(p) or track.over_water(p + out * 3.0) \
							or absf(track.ground(p) - track.elev[i]) > 0.7 or absf(track.ground(p + out * 2.0) - track.ground(p)) > 0.9 or track.clearance(p + out * 1.6, true) < far + 0.9 or track.clearance(p - face * 5.0, true) < 9.0 or track.clearance(p + out * 6.0, true) < 8.5 \
							or _keep_clear.any(func(c: Array) -> bool: return (p + out * 0.8).distance_to(c[0]) < float(c[1]) * 0.8 + 2.4):
						break
					row.append([p, face])
				if row.size() < bays:
					continue
				for q: Array in row:
					var p: Vector2 = q[0]
					_stand(Chalk.bay(track.def.theme, next, pictures[next % pictures.size()], card), p, atan2(q[1].x, q[1].y), _floor(p, 1.5), 0.7)
					_keep_clear.append([p - q[1] * 1.0, 3.4])
					next += 1
				used.append(s + bays * pitch * 0.5)
				break
	if OS.has_environment("WHERE"):
		print("%s: painted walls at %s" % [track.id, used.map(func(u: float) -> String: return "%d %s" % [u, track.pos_at(u).round()])])


## Something that drives round and round an oval of its own, at the first of these spots with room for it.
## `make` is given the loop and a function for the height of the ground, and gives the vehicle back.
func rounds(spots: Array, rx: float, rz: float, make: Callable, slope := 0.22) -> bool:
	for spot: Array in spots:       # [centre, turn]
		var loop := PackedVector2Array()
		for k in 12:
			loop.append(spot[0] + Vector2(cos(TAU * k / 12.0) * rx, sin(TAU * k / 12.0) * rz).rotated(-float(spot[1])))
		var ok := true
		for k in 12:
			var p := loop[k]
			var q := loop[(k + 1) % 12]
			if _track.clearance(p, true) < Track.WIDTH * 0.5 + 2.4 or _track.over_water(p) or absf(_track.ground(p) - _track.ground(q)) > slope * p.distance_to(q) \
					or _keep_clear.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) * 0.7 + 1.2):
				ok = false
				break
		if not ok:
			continue
		var card: Material = still if still else _track_mat
		if OS.has_environment("WHERE"):
			print("%s: rounds at %s" % [_track.id, spot[0]])
		add_child(make.call(loop, func(p: Vector2) -> float: return _track.ground(p), card))
		for k in 12:
			_keep_clear.append([loop[k], 2.6])
			_keep_clear.append([(loop[k] + loop[(k + 1) % 12]) * 0.5, 2.6])
		return true
	if OS.has_feature("editor"):
		print("%s: nowhere for it to drive" % _track.id)
	return false


func _balloons(track: Track, gap: float) -> void:
	var all := Balloons.new()
	add_child(all)
	all.along(track, gap, Balloons.COLS, func(p: Vector2) -> bool: return _keep_clear.any(func(k): return p.distance_to(k[0]) < float(k[1]) * 0.8 + 0.4))
	all.raise_all(materials, still)


func _seafront(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	var shops: Array = []
	for k in 6:
		shops.append(Seaside.shop(k))
	var hotels: Array = []
	for k in 4:
		hotels.append(Seaside.hotel(k))
	for row: Array in [[-92, 60, -11.6, 9.3, shops, 5.4, 0.6], [74, 226, -31.6, 9.3, shops, 5.4, 0.6], [-88, 54, -27.0, 15.5, hotels, 8.4, 0.85], [66, 232, -47.0, 15.5, hotels, 8.4, 0.85]]:
		var x: float = row[0]
		var n := 0
		while x < row[1]:
			var at := Vector2(x, row[2] + 0.6 * sin(x * 0.7))
			var kinds: Array = row[4]
			if track.clearance(at + Vector2(-3.6, 0)) > Track.WIDTH * 0.5 + 2.4 and track.clearance(at + Vector2(3.6, 0)) > Track.WIDTH * 0.5 + 2.4 and rng.randf() < 0.9:
				_place({"mesh": kinds[n % kinds.size()]}, mat, at, 0.0, 1.0, row[6])
				for side: float in [-0.25, 0.25]:
					_keep_clear.append([at + Vector2(side * float(row[3]), -3.0), row[5]])
			n += 1
			x += row[3]
	for f: Array in Beach.FAIR:
		var ride: Node3D
		match f[0]:
			"wheel": ride = beach.fair.big_wheel()
			"carousel": ride = beach.fair.carousel()
			"swings": ride = beach.fair.swings()
			_:
				var tower := MeshInstance3D.new()
				tower.mesh = Funfair.helter_skelter()
				tower.material_override = mat
				ride = tower
		_stand(ride, f[1], 0.0, Beach.DECK, 0.95)
	var gate := MeshInstance3D.new()
	gate.mesh = Funfair.gateway()
	gate.material_override = mat
	_stand(gate, Vector2(128, 98), PI, 0.6, 0.9)
	var kiosks: Array = []
	for k in 4:
		kiosks.append(Seaside.trinket("kiosk", k + 1))
	for k: Array in [[139, 118, -PI * 0.5], [139, 126, -PI * 0.5], [139, 138, -PI * 0.5], [139, 160, -PI * 0.5], [139, 169, -PI * 0.5], [117, 117, PI * 0.5], [117, 124, PI * 0.5], [117, 152, PI * 0.5], [117, 160, PI * 0.5], [150, 184, PI], [160, 184, PI], [94, 120, 0.4]]:
		var stall := MeshInstance3D.new()
		stall.mesh = kiosks[int(k[1]) % 4]
		stall.material_override = mat
		_stand(stall, Vector2(k[0], k[1]), k[2], Beach.DECK, 0.5)
	for k in 12:      # people at the rail
		_stand(Crowd.group(40 + k, still if still else mat), Vector2(137.0 if k % 2 == 0 else 119.0, 116.0 + k * 5.0), PI * 0.5 * (-1.0 if k % 2 == 0 else 1.0), Beach.DECK, 0.4)
	_stand(Models.make("lighthouse", 7.0), Beach.LIGHTHOUSE, 0.6, 0.5, 1.0)
	for k in 9:
		var at: Vector2 = [Vector2(40, 150), Vector2(62, 126), Vector2(-46, 150), Vector2(-70, 128), Vector2(20, 226), Vector2(110, 224), Vector2(170, 214), Vector2(222, 150), Vector2(-40, 196)][k]
		var berth := Node3D.new()
		var boat := MeshInstance3D.new()
		boat.mesh = Seaside.yacht(k)
		boat.material_override = mat
		berth.add_child(boat)
		_stand(berth, at, k * 1.3, Terrain.SEA + 0.1, 0.6)
		_afloat.append([boat, 0.0, at.x])
	for d: Array in [["lookout", Vector2(150, 74), PI], ["lookout", Vector2(-50, 78), PI], ["lookout", Vector2(34, 74), PI], ["boards", Vector2(196, 74), PI], ["boards", Vector2(-24, 72), 0.4], ["boards", Vector2(70, 60), 2.6], ["kiosk", Vector2(176, 34), 0.0], ["kiosk", Vector2(20, 40), 0.0], ["kiosk", Vector2(-60, 36), 0.3], ["boards", Vector2(84, 80), 0.8]]:
		if track.clearance(d[1]) > Track.WIDTH * 0.5 + 3.0 and not _in_gorge(d[1]):
			_place({"mesh": Seaside.trinket(d[0], int(d[1].x) & 7)}, mat, d[1], d[2], 1.0, 0.5)
			_keep_clear.append([d[1], 3.0])
	# An old ship the tide has left on the sand, what it carried, and turtles on their way back to the sea.
	var wreck := Node3D.new()
	wreck.add_child(place_mesh(preload("res://assets/models/statues/wreck.res"), mat, Transform3D(Basis(Vector3.RIGHT, 0.06) * Basis(Vector3.BACK, -0.2), Vector3(0, -0.5, 0))))
	_stand(wreck, Vector2(27, 86), 0.9, _floor(Vector2(27, 86), 3.0), 0.8)
	_keep_clear.append([Vector2(27, 86), 8.5])
	for q: Array in [["chest", Vector2(38.5, 88), -0.4, 1.0, 2.6], ["turtle", Vector2(108, 88), 0.3, 1.0, 1.4], ["turtle", Vector2(111, 91), -0.2, 0.7, 1.0], ["turtle", Vector2(104.5, 91), 0.1, 0.85, 1.2], ["turtle", Vector2(62, 89), 0.5, 1.0, 1.4]]:
		_place({"mesh": load("res://assets/models/statues/%s.res" % q[0])}, mat, q[1], q[2], q[3], 0.4)
		_keep_clear.append([q[1], q[4]])
	var spots := [["board", Vector2(-20, 15.5), PI], ["board", Vector2(150, -4.5), PI]]
	for k in 6:
		spots.append(["flag", Vector2(6 + k * 8.0, -7.4), 0.0])
		spots.append(["spectators", Vector2(-40 + k * 6.0, 16.6), PI])
		spots.append(["spectators", Vector2(110 + k * 7.0, -3.4), PI])
		spots.append(["spectators", Vector2(160 + k * 6.0, 71.0), PI])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) > Track.WIDTH * 0.5 + 1.4 and not _in_gorge(p):
			_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)
			_keep_clear.append([p, 1.8])
	_chevrons(track, mat)


## The arena: seats, floodlights and screens round the track, the cars under the big jump, and the pits in the middle.
func _arena(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	for q: Array in stadium.barrels:
		_keep_clear.append(q)
	for bay: Dictionary in stadium.bays:
		var seats := stadium.bay(bay.rows, bay.seed, bay.tint, bay.high)
		if bay.has("fan"):
			seats.add_child(bay.fan)
		_stand(seats, bay.at, bay.yaw, bay.y, 0.7)
		var out := Vector2(-sin(bay.yaw), -cos(bay.yaw))
		for k in 3:
			_keep_clear.append([bay.at + out * 4.0 + out.orthogonal() * (k - 1) * 4.0, 5.2])
	for m: Array in stadium.masts:
		if track.clearance(m[0]) > Track.WIDTH * 0.5 + 2.0:
			_stand(stadium.mast(), m[0], m[1], -0.2, 1.0)
			_keep_clear.append([m[0], 2.0])
	for m: Array in stadium.screens:
		_stand(stadium.screen(), m[0], m[1], -0.2, 1.0)
		_keep_clear.append([m[0], 7.5])
	_place(ArenaKit.make("gantry", 0), mat, Vector2(27, 0), -PI * 0.5, 1.0, 0.8)
	var last := track.nearest(Vector2(88, 0))        # a blow-up arch at the way into the bowl
	_place(ArenaKit.make("arch", 0), mat, track.pts[last], atan2(-track.tang[last].x, -track.tang[last].y), 1.0, 0.8)
	var kinds := {}
	for v: Array in stadium.parked():
		var key := "%s%d" % [v[0], int(v[3]) % 6]
		if not kinds.has(key):
			kinds[key] = ArenaKit.make(v[0], v[3])
		_place(kinds[key], mat, v[1], v[2], 1.0, 0.45)
	for v: Array in [["monster", Vector2(126, 36), 0.6, 0], ["monster", Vector2(134, 58), 2.4, 2], ["lorry", Vector2(56, 22), PI * 0.5, 2], ["lorry", Vector2(70, 19), PI * 0.5 + 0.1, 1], ["monster", Vector2(12, 58), 0.9, 4], ["wreck", Vector2(20, 76), 2.0, 3], ["wreck", Vector2(100, 70), 0.5, 1], ["bus", Vector2(104, 57), 1.2, 3], ["podium", Vector2(56, 38), PI, 0], ["van", Vector2(6, 38), 0.4, 1], ["van", Vector2(118, 74), 2.6, 2], ["camera", Vector2(80, 24), 2.4, 0],
			["camera", Vector2(124, 30), 1.2, 1], ["camera", Vector2(20, 112), 1.8, 2], ["camera", Vector2(-38, 26), 0.9, 3], ["van", Vector2(-24, 40), 2.2, 4], ["wreck", Vector2(-36, 58), 1.0, 5], ["monster", Vector2(-30, 74), 2.0, 3]]:
		if track.clearance(v[1], true) < Track.WIDTH * 0.5 + 3.5:
			continue
		if v[0] in ["monster", "lorry", "van", "camera"]:
			var room: bool = v[0] == "monster" and track.clearance(v[1], true) > 17.0
			_stand(Works.arena(v[0], v[3], still if still else mat, prints, room), v[1], v[2], _floor(v[1], 1.5), 0.5)
			_keep_clear.append([v[1], 8.5 if room else 5.2])
			continue
		_place(ArenaKit.make(v[0], v[3]), mat, v[1], v[2], 1.0, 0.5)
		_keep_clear.append([v[1], 5.2])
	_place({"mesh": Canyon.pits(810)}, mat, Vector2(30, 21.5), PI, 1.0, 0.7)
	_keep_clear.append([Vector2(30, 21.5), 9.5])
	var spots := [["tent", Vector2(12, 20), PI], ["tent", Vector2(44, 21), PI + 0.3], ["crates", Vector2(41, 17), 0.6], ["crates", Vector2(18, 25), 1.6], ["tent", Vector2(116, 62), 1.0], ["tent", Vector2(28, 58), 2.0]]
	for k in 7:
		spots.append(["flag", Vector2(-2 + k * 9.0, -7.9), 0.0])
	for k in 6:
		spots.append(["spectators", Vector2(120 + k * 2.0, 46 + (k % 3) * 3.0), k * 1.1])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var at := track.index_at(jump.lip - 13.0 + k * (jump.gap + 26.0) / 3.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[at] + track.nrm[at] * side * 9.4, 0.0 if side > 0.0 else PI])
	for k in 12:
		var at := track.index_at(track.length * k / 12.0 + 20.0)
		spots.append(["board", track.pts[at] - track.nrm[at] * (Track.WIDTH * 0.5 + track.extra[1][at] + 3.4), atan2(-track.tang[at].x, -track.tang[at].y) + 0.5])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p, true) < Track.WIDTH * 0.5 + 1.4 or _keep_clear.any(func(c): return p.distance_to(c[0]) < float(c[1]) * 0.6):
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)
		_keep_clear.append([p, 1.6])
	_chevrons(track, mat)


## The city: houses and gardens first, then every tower on its lot, and a crowd at the start and the corners.
func _town(track: Track, mat: Material, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	for lot: Dictionary in city.lots:
		if lot.house:
			_place({"mesh": City.home(int(lot.seed))}, mat, lot.at, lot.yaw, 1.05, 0.7)
			_keep_clear.append([lot.at, 5.2])
		else:
			_stand(city.raise(lot), lot.at, lot.yaw, -0.2, clampf(0.35 + float(lot.floors) * 0.09, 0.45, 1.0))
	var d: Array = track.def.police
	_keep_clear.append_array([[Vector2(d[0], 26), 8.0], [Vector2(d[0], 12), 7.0], [Vector2(d[0], -2), 7.0], [Vector2(184, 84), 11.0], [Vector2(184, 100), 7.0], [Vector2(184, 70), 7.0]])
	for k in 8:
		_keep_clear.append([Vector2(148 + k * 8.0, 130), 14.5])
	for k in 60:      # the railway's legs
		_keep_clear.append([Vector2(-132 + k * 8.0, float(track.def.metro)), 2.6])
	var spots := [["barn", Vector2(-20, 62), 0.4, 1.4], ["house", Vector2(2, 58), -0.3, 1.05], ["barn", Vector2(-84, 40), 1.3, 1.4], ["house", Vector2(-82, 74), 1.7, 1.05], ["net_shed", Vector2(20, 26), 0.2, 1.2], ["house", Vector2(24, -26), 0.0, 1.05],
		["board", Vector2(38, -10.5), 0.0, 1.0], ["board", Vector2(-20, -10.5), 0.0, 1.0], ["warn", Vector2(48, -9.6), PI * 0.5, 1.2], ["board", Vector2(4, 117.5), PI, 1.0]]
	for k in 7:
		spots.append(["flag", Vector2(6 + k * 7.0, -9.4), 0.0, 1.0])
	for k in 5:
		spots.append(["spectators", Vector2(6 + k * 5.0, 10.6), PI, 1.0])
		spots.append(["spectators", Vector2(176 + k * 4.4, 49.0), PI, 1.0])
		spots.append(["spectators", Vector2(224 + k * 4.0, 139.6), PI, 1.0])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or _in_gorge(p) or city.built(p):
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], spot[3], 0.5)
		_keep_clear.append([p, 2.0 * float(spot[3])])
	_chevrons(track, mat)


## Chevron boards round the outside of the tight bends, square to the cars coming at them.
func _chevrons(track: Track, mat: Material) -> void:
	var boards := {1.0: Pieces.chevron(1.0), -1.0: Pieces.chevron(-1.0)}
	var last := -99
	for at in track.pts.size():
		var bend := track.curvature(at)
		if absf(bend) < 0.035 or at - last < 17 or track.on_card(at * track.length / track.pts.size()):
			continue
		var out := -1.0 if bend > 0.0 else 1.0       # the outside, as a sign of lat
		var p: Vector2 = track.pts[at] + track.nrm[at] * out * (Track.WIDTH * 0.5 + track.extra[0 if out > 0.0 else 1][at] + 2.6)
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.6 or _in_gorge(p):
			continue
		var face := (-track.tang[at] - track.nrm[at] * out * 0.8).normalized()
		_place({"mesh": boards[out]}, mat, p, atan2(face.x, face.y), 1.15, 0.45)
		_keep_clear.append([p, 2.4])
		last = at


## Unfold what has come onto the screen, fold what has been left, and move the paper.
func update(cam: Camera3D, delta: float) -> void:
	_swell += delta
	hearths.step(delta)
	for boat: Array in _afloat:
		if boat[0].get_parent().visible:
			var t: float = _swell * 1.1 + boat[2]
			boat[0].rotation = Vector3(0.035 * sin(t * 0.8), 0, 0.06 * sin(t))
			boat[0].position.y = 0.12 * sin(t * 1.3)
	_since += delta
	if _since >= LOOK_EVERY:
		_since = 0.0
		_look(cam)
	for k in range(_moving.size() - 1, -1, -1):
		var piece: Dictionary = _moving[k]
		if piece.delay > 0.0:
			piece.delay -= delta
			continue
		var spring: FlapSpring = piece.spring
		spring.step(delta)
		_pose(piece, spring.p)
		if spring.at_rest:
			_pose(piece, spring.target)
			if spring.target == 0.0:
				_hide(piece)
			piece.moving = false
			_moving.remove_at(k)


## For photo mode, which stops the clock: whatever this camera sees stands at once.
func survey(cam: Camera3D) -> void:
	for piece: Dictionary in _moving:
		var spring: FlapSpring = piece.spring
		spring.p = spring.target
		_pose(piece, spring.p)
		if spring.target == 0.0:
			_hide(piece)
		piece.moving = false
	_moving.clear()
	var unfold := popups
	popups = false
	_look(cam)
	popups = unfold


func _look(cam: Camera3D) -> void:
	_level = (cam as RaceCamera).ground if cam is RaceCamera else 0.0
	var loose := 24.0 if _track.terrain else 14.0   # heights shift where a piece is seen, and the broad ones reach in from outside
	var up := _ground_shape(cam, UP if popups else AHEAD)
	var keep := _ground_shape(cam, KEEP)
	for k in range(_up.size() - 1, -1, -1):
		if not _shows(keep, _up[k], 1.0) or _in_way(cam, _up[k], 0.0):
			_fold(_up[k], false, 0.0)
			_up.remove_at(k)
	var lo := Vector2i(((up.lo - Vector2.ONE * loose) / CHUNK).floor())
	var hi := Vector2i(((up.hi + Vector2.ONE * loose) / CHUNK).floor())
	for cx in range(lo.x, hi.x + 1):
		for cz in range(lo.y, hi.y + 1):
			for piece: Dictionary in _cells.get(Vector2i(cx, cz), []):
				if piece.up:
					continue
				if _shows(up, piece, 0.4 if popups else 1.0) and not _in_way(cam, piece, 1.5):
					_fold(piece, true, randf() * 0.1)
					_up.append(piece)


## Where on the flat a piece seems to stand: one uphill of the road looks further off than it is.
func _seen(piece: Dictionary, shape: Dictionary) -> Vector2:
	return piece.pos + shape.ahead * (piece.y - _level) * shape.lean if _track.terrain else piece.pos


## The stretch of ground seen in a part of the screen: a trapezium, described along the camera's heading.
func _ground_shape(cam: Camera3D, part: Rect2) -> Dictionary:
	var screen := cam.get_viewport().get_visible_rect().size
	var wide: float = (cam as RaceCamera).closer if cam is RaceCamera else 1.0     # nothing folds because the lens closed in
	var at: Array = []
	for corner: Vector2 in [Vector2(part.position.x, part.end.y), part.end, part.position, Vector2(part.end.x, part.position.y)]:
		var spot := (Vector2(0.5, 0.5) + (corner - Vector2(0.5, 0.5)) * wide) * screen
		var from := cam.project_ray_origin(spot)
		var dir := cam.project_ray_normal(spot)
		var hit := from + dir * minf((from.y - _level) / maxf(-dir.y, 0.05), 150.0)
		at.append(Vector2(hit.x, hit.z))
	var near: Vector2 = (at[0] + at[1]) * 0.5
	var far: Vector2 = (at[2] + at[3]) * 0.5
	var ahead := (far - near).normalized()
	var lo: Vector2 = at[0]
	var hi: Vector2 = at[0]
	for p: Vector2 in at:
		lo = lo.min(p)
		hi = hi.max(p)
	var middle := cam.project_ray_normal(screen * 0.5)       # how far along the ground a metre of height looks, there and at the foot of the screen
	var foot := cam.project_ray_normal(Vector2(screen.x * 0.5, screen.y))
	return {"lean": Vector2(middle.x, middle.z).length() / maxf(-middle.y, 0.05), "foot": Vector2(foot.x, foot.z).length() / maxf(-foot.y, 0.05), "from": near, "ahead": ahead, "side": ahead.orthogonal(), "depth": near.distance_to(far),
		"near": (at[0] as Vector2).distance_to(at[1]) * 0.5, "far": (at[2] as Vector2).distance_to(at[3]) * 0.5, "lo": lo, "hi": hi}


## Is any of the piece in the shape? `share` is how much of its own reach counts.
func _shows(shape: Dictionary, piece: Dictionary, share: float) -> bool:
	var rel: Vector2 = _seen(piece, shape) - shape.from
	var reach: float = piece.wide * share
	var along: float = rel.dot(shape.ahead)
	if along < -reach - piece.tall * shape.foot * share or along > shape.depth + reach:
		return false
	return absf(rel.dot(shape.side)) <= lerpf(shape.near, shape.far, clampf(along / shape.depth, 0.0, 1.0)) + reach


## From the low cameras, whatever stands between the lens and the car lies down until it is past. `spare` metres around
## that keep things from getting up and down again.
func _in_way(cam: Camera3D, piece: Dictionary, spare: float) -> bool:
	var chase := cam as RaceCamera
	if chase == null or not chase.low():
		return false
	var eye := Vector2(cam.position.x, cam.position.z)
	var way: Vector2 = chase.seen - eye
	var foot: Vector2 = piece.pos + piece.get("over", Vector2.ZERO)
	var round_it := 5.0 if piece.has("over") else float(piece.wide) * 0.8
	var along: float = clampf((foot - eye).dot(way) / maxf(way.length_squared(), 1.0), 0.0, 1.0)
	if along > 0.96 or (eye + way * along).distance_to(foot) > round_it + 1.6 + spare:
		return false
	return lerpf(cam.position.y, chase.seen_y, along) < float(piece.y) + float(piece.tall) + spare + (2.0 if piece.has("over") else 0.0)


func _fold(piece: Dictionary, stand: bool, delay: float) -> void:
	piece.up = stand
	if stand:
		_wake(piece, true)
	for k: int in piece.get("fires", []):
		hearths.light(k, stand)
	if not piece.has("spring"):
		piece["spring"] = FlapSpring.new(piece.size, randf_range(-1, 1))
		piece["moving"] = false
	var spring: FlapSpring = piece.spring
	spring.set_target(1.0 if stand else 0.0)
	piece["delay"] = delay
	if not popups:
		spring.p = spring.target
		if piece.has("node"):
			piece.node.visible = true
		_pose(piece, spring.p)
		if not stand:
			_hide(piece)
		return
	if stand and piece.has("node"):
		piece.node.visible = true
		_pose(piece, spring.p)
	if not piece.moving:
		piece.moving = true
		_moving.append(piece)


## A bed of plants is only drawn while something in it stands: folded flat they are still work for the phone.
func _wake(piece: Dictionary, on: bool) -> void:
	if piece.get("awake", false) == on:
		return
	piece["awake"] = on
	for mm: MultiMesh in [piece.get("batch"), piece.shadow[0] if piece.has("shadow") else null]:
		if mm and _beds.has(mm):
			var bed: Array = _beds[mm]
			bed[1] += 1 if on else -1
			bed[0].visible = bed[1] > 0


func _hide(piece: Dictionary) -> void:
	_wake(piece, false)
	if piece.has("node"):
		piece.node.visible = false
	else:
		piece.batch.set_instance_transform(piece.index, Transform3D(Basis().scaled(Vector3.ZERO), piece.xf.origin))
	if piece.has("shadow"):
		var sh: Array = piece.shadow
		(sh[0] as MultiMesh).set_instance_transform(sh[1], Transform3D(Basis().scaled(Vector3.ZERO), sh[2].origin))


## Fold everything flat again, ready for a new race.
func reset() -> void:
	if shows:
		shows.new_race()
	hearths.dark()
	_moving.clear()
	_up.clear()
	_since = LOOK_EVERY
	for piece: Dictionary in _pieces:
		if piece.has("spring"):
			piece.erase("spring")
			piece.up = false
			piece.moving = false
			_hide(piece)


func _pose(piece: Dictionary, p: float) -> void:
	var tip := (1.0 - p) * -PI * 0.5
	if piece.has("node"):
		var node := piece.node as Node3D
		node.rotation.x = tip
	else:
		var xf: Transform3D = piece.xf
		piece.batch.set_instance_transform(piece.index, Transform3D(xf.basis * Basis(Vector3.RIGHT, tip), xf.origin))
	if piece.has("shadow"):
		var sh: Array = piece.shadow
		var full: Transform3D = sh[2]
		(sh[0] as MultiMesh).set_instance_transform(sh[1], Transform3D(full.basis.scaled(Vector3.ONE * clampf(p, 0.01, 1.0)), full.origin))
