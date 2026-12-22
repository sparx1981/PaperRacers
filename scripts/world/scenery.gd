class_name Scenery
extends Node3D
## Trees, bushes and rocks that lie flat until the view reaches them, then spring up and stay up.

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
var quality := ""
var total := 0

const CHUNK := 40.0

var _pieces: Array = []      # landmarks: {node, up, pos, size}; batched plants: {batch, index, xf, up, pos, size}
var _cells := {}             # Vector2i -> the pieces standing in that square
var _moving: Array = []
var _focus := Vector2.INF
var _keep_clear: Array = []  # [centre, radius] around the landmarks
var _shade := {}             # Vector2i -> PaperKit builder of soft shadow blobs


func build(track: Track, mat: Material, quality_id: String, lake: Lake) -> void:
	quality = quality_id
	var spacing: float = SPACING[quality]
	PaperKit.lean = true
	var lib := _library()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	_set_pieces(track, mat, lake, _palette(3), rng)
	PaperKit.lean = false
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.035
	var region := FastNoiseLite.new()
	region.seed = 77
	region.frequency = 0.013
	var batches := {}        # [chunk, variant name] -> Array of transforms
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
			# Each square of ground has its own character, so the lap passes through different places.
			var chunk := Vector2i((p / CHUNK).floor())
			var centre := (Vector2(chunk) + Vector2(0.5, 0.5)) * CHUNK
			var biome: Dictionary = BIOMES[int(clampf((region.get_noise_2d(centre.x, centre.y) + 0.55) / 1.1, 0.0, 0.999) * BIOMES.size())]
			var name := ""
			var big := false
			if wet > -1.8:   # the water's edge: reeds and boulders
				if rng.randf() > 0.6 or road < Track.WIDTH * 0.5 + 1.8:
					continue
				name = ["bulrush", "bulrush", "reedgrass", "rock1"][rng.randi() % 4]
			else:
				var wood := noise.get_noise_2d(p.x, p.y)
				if wood > biome.open and rng.randf() < 0.68:
					big = true
					name = biome.tall[rng.randi() % biome.tall.size()]
				else:
					name = biome.low[rng.randi() % biome.low.size()]
				# Tall pieces stand further back so they never hide the car; near the road they give way to small ones.
				if big and road < Track.WIDTH * 0.5 + 4.6:
					big = false
					name = biome.low[rng.randi() % biome.low.size()]
				if road < Track.WIDTH * 0.5 + 1.8:
					continue
			var size := rng.randf_range(0.75, 1.2)
			if big and road < Track.WIDTH * 0.5 + 8.0:
				size *= 0.78
			var key := [chunk, name]
			if not batches.has(key):
				batches[key] = []
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, -0.04, p.y))
			batches[key].append(xf)
			if name not in ["flowers", "heather", "reedgrass", "tuft0", "tuft1"]:
				_blob(chunk, p, (2.0 if big else 0.8) * size)
		x += spacing
	for key: Array in batches:
		var list: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lib[key[1]]
		mm.instance_count = list.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var corner: Vector2 = Vector2(key[0]) * CHUNK
		node.custom_aabb = AABB(Vector3(corner.x - 5.0, -1.0, corner.y - 5.0), Vector3(CHUNK + 10.0, 14.0, CHUNK + 10.0))
		add_child(node)
		for i in list.size():
			var xf: Transform3D = list[i]
			_add_piece({"batch": mm, "index": i, "xf": xf, "up": false, "pos": Vector2(xf.origin.x, xf.origin.z), "size": 0.4})
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), xf.origin))
	# Soft printed shadows under the plants: far cheaper than casting real ones.
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.2, 0.12, 0.04, 0.28)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	for chunk in _shade:
		var node := MeshInstance3D.new()
		node.mesh = _shade[chunk].mesh()
		node.material_override = dark
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _blob(chunk: Vector2i, p: Vector2, r: float) -> void:
	if not _shade.has(chunk):
		_shade[chunk] = PaperKit.Builder.new(8)
	var b: PaperKit.Builder = _shade[chunk]
	var at := Vector3(p.x + r * 0.55, 0.0, p.y + r * 0.75)
	for k in 7:
		var a := at + Vector3(cos(TAU * k / 7.0), 0, sin(TAU * k / 7.0)) * r
		var c := at + Vector3(cos(TAU * (k + 1) / 7.0), 0, sin(TAU * (k + 1) / 7.0)) * r
		b.quad(at, a, c, c, Vector3.UP, Color.WHITE)


func _library() -> Dictionary:
	var lib := {}
	var seed_v := 40
	for li in LEAVES.size():
		for kind: String in ["tree", "birch", "bush"]:
			seed_v += 7
			lib["%s%d" % [kind, li]] = Pieces.make(kind, _palette(li), seed_v)["mesh"]
	var green := _palette(3)
	for spec: Array in [["pine0", "pine", 3, 91], ["pine1", "pine", 3, 97], ["rock0", "rock", 3, 92], ["rock1", "rock", 3, 93], ["rock2", "rock", 3, 95],
			["bulrush", "bulrush", 3, 61], ["reedgrass", "tuft", 1, 62], ["tuft0", "tuft", 3, 63], ["tuft1", "tuft", 1, 64], ["fern0", "fern", 3, 65], ["fern1", "fern", 4, 66],
			["heather", "heather", 2, 67], ["flowers", "flowers", 4, 73], ["logs", "logs", 3, 71], ["moss", "moss", 3, 72], ["bale", "bale", 1, 74]]:
		lib[spec[0]] = Pieces.make(spec[1], _palette(spec[2]), spec[3])["mesh"]
	return lib


func _add_piece(piece: Dictionary) -> void:
	var key := Vector2i((piece.pos / CHUNK).floor())
	if not _cells.has(key):
		_cells[key] = []
	_cells[key].append(piece)
	_pieces.append(piece)
	total = _pieces.size()


func _palette(li: int) -> Dictionary:
	var pal := {}
	for k in PAL:
		pal[k] = Color(PAL[k])
	pal["f_dark"] = Color(LEAVES[li][0])
	pal["f_mid"] = Color(LEAVES[li][1])
	pal["f_light"] = Color(LEAVES[li][2])
	return pal


func _variant(kind: String, pal: Dictionary, seed_v: int) -> Dictionary:
	return {"kind": kind, "mesh": Pieces.make(kind, pal, seed_v)["mesh"]}


func _place(v: Dictionary, mat: Material, p: Vector2, yaw: float, size: float, flap: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = v.mesh
	node.material_override = mat
	node.position = Vector3(p.x, -0.04, p.y)
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	node.visible = false
	add_child(node)
	_add_piece({"node": node, "up": false, "pos": p, "size": flap})


## Hand-placed landmarks: cabins by the water, tents and a crowd by the start, flags on the jump.
func _set_pieces(track: Track, mat: Material, lake: Lake, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	# Generated landmarks: [kind, place, turn, length in metres, how far it is sunk]
	for m: Array in [["cabin", Vector2(20, 66), 2.4, 8.5, 0.0], ["cabin", Vector2(12, -18), 0.2, 8.0, 0.0], ["cabin", Vector2(-64, 112), 1.0, 9.0, 0.0], ["cabin", Vector2(162, 140), -2.2, 8.0, 0.0],
			["rocks", Vector2(66, 24), 0.4, 6.5, 0.3], ["rocks", Vector2(20, 26), 2.1, 4.5, 0.3], ["rocks", Vector2(30, 68), 4.0, 5.0, 0.3], ["rocks", Vector2(-26, 14), 1.0, 6.0, 0.3],
			["rocks", Vector2(108, -16), 5.0, 5.5, 0.3], ["rocks", Vector2(45, 160), 0.0, 6.0, 0.3], ["rocks", Vector2(-20, -20), 1.7, 8.0, 0.3], ["rocks", Vector2(172, 70), 0.9, 8.0, 0.3], ["rocks", Vector2(120, 140), 2.2, 9.0, 0.3], ["rocks", Vector2(-58, 60), 4.4, 7.0, 0.3], ["rocks", Vector2(110, 40), 3.3, 4.5, 0.3],
			["jetty", Vector2(38, 20), PI * 0.5, 10.0, 0.25], ["jetty", Vector2(184, 6), PI * 0.5, 11.0, 0.25]]:
		var at: Vector2 = m[1]
		if track.clearance(at) < Track.WIDTH * 0.5 + float(m[3]) * 0.55:
			push_warning("landmark too near the road: %s %s" % [m[0], at])
			continue
		var node := Models.make(m[0], m[3], m[4])
		node.position = Vector3(at.x, -0.04, at.y)
		node.rotation.y = m[2]
		node.visible = false
		add_child(node)
		_add_piece({"node": node, "up": false, "pos": at, "size": 0.6})
		_keep_clear.append([at, float(m[3]) * 0.6])
	var spots := [["logs", Vector2(26, 62), 0.4], ["net_shed", Vector2(66, 62), -2.2], ["wood_store", Vector2(-20, 158), 0.5],
		["barn", Vector2(176, 100), -1.2], ["house", Vector2(170, 122), 2.0], ["house", Vector2(188, 112), 0.6], ["bale", Vector2(172, 112), 0.2], ["bale", Vector2(176, 116), 1.4], ["gate_fence", Vector2(166, 92), 0.0],
		["house", Vector2(-66, 140), 1.6], ["barn", Vector2(-72, 160), 0.4], ["tent", Vector2(30, 176), 0.3], ["tent", Vector2(40, 180), -0.4], ["tent", Vector2(21, 182), 0.9],
		["board", Vector2(46, -11), 0.0], ["board", Vector2(128, -11), 0.0], ["board", Vector2(156, 44), -PI * 0.5], ["board", Vector2(96, 126), PI], ["lamp", Vector2(8, -9), 0.0], ["lamp", Vector2(34, -9), 0.0]]
	for k in 8:
		spots.append(["spectators", Vector2(16 + k * 3.4, -8.6), PI])
	for jump: Dictionary in track.jumps:
		for k in 4:
			var i := track.index_at(jump.lip - 9.0 + k * 11.0)
			for side: float in [-1.0, 1.0]:
				spots.append(["flag", track.pts[i] + track.nrm[i] * side * 8.6, 0.0 if side > 0.0 else PI])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or lake.field(p) > -0.5:
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)


## Unfold everything within `radius` of the view centre.
func update(focus: Vector2, radius: float, delta: float) -> void:
	if focus.distance_squared_to(_focus) > 9.0:
		_focus = focus
		var lo := Vector2i(((focus - Vector2(radius, radius)) / CHUNK).floor())
		var hi := Vector2i(((focus + Vector2(radius, radius)) / CHUNK).floor())
		for cx in range(lo.x, hi.x + 1):
			for cz in range(lo.y, hi.y + 1):
				for piece: Dictionary in _cells.get(Vector2i(cx, cz), []):
					if not piece.up and piece.pos.distance_squared_to(focus) < radius * radius:
						piece.up = true
						var spring := FlapSpring.new(piece.size, randf_range(-1, 1))
						spring.target = 1.0
						spring.at_rest = false
						_moving.append({"piece": piece, "spring": spring, "delay": randf() * 0.25})
						if piece.has("node"):
							piece.node.visible = true
							_pose(piece, 0.0)
	for k in range(_moving.size() - 1, -1, -1):
		var m: Dictionary = _moving[k]
		if m.delay > 0.0:
			m.delay -= delta
			continue
		var spring: FlapSpring = m.spring
		spring.step(delta)
		_pose(m.piece, spring.p)
		if spring.at_rest:
			_pose(m.piece, 1.0)
			_moving.remove_at(k)


## Fold everything flat again, ready for a new race.
func reset() -> void:
	_moving.clear()
	_focus = Vector2.INF
	for piece: Dictionary in _pieces:
		if not piece.up:
			continue
		piece.up = false
		if piece.has("node"):
			piece.node.visible = false
		else:
			piece.batch.set_instance_transform(piece.index, Transform3D(Basis().scaled(Vector3.ZERO), piece.xf.origin))


func _pose(piece: Dictionary, p: float) -> void:
	var tip := (1.0 - p) * -PI * 0.5
	if piece.has("node"):
		(piece.node as Node3D).rotation.x = tip
	else:
		var xf: Transform3D = piece.xf
		piece.batch.set_instance_transform(piece.index, Transform3D(xf.basis * Basis(Vector3.RIGHT, tip), xf.origin))
