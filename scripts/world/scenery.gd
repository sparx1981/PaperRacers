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

var _pieces: Array = []      # {node, spring (FlapSpring or null), up, pos}
var _moving: Array = []
var _focus := Vector2.INF
var total := 0
var _keep_clear: Array = []   # [centre, radius] around the landmarks


func build(track: Track, mat: Material, quality: String, lake: Lake) -> void:
	var spacing: float = SPACING[quality]
	var trees: Array = []
	var small: Array = []
	for li in LEAVES.size():
		var pal := _palette(li)
		var seed_v := 40 + li * 17
		for kind: String in ["tree", "birch"]:
			trees.append(_variant(kind, pal, seed_v + trees.size()))
		for kind: String in ["bush", "tuft", "fern"]:
			small.append(_variant(kind, pal, seed_v + small.size() + 5))
	var green := _palette(3)
	var pines := [_variant("pine", green, 91), _variant("pine", green, 97)]
	var rocks := [_variant("rock", green, 92), _variant("rock", green, 93), _variant("rock", green, 95)]
	var reeds := [_variant("bulrush", green, 61), _variant("tuft", _palette(1), 62)]
	var extras := [_variant("logs", green, 71), _variant("moss", green, 72), _variant("flowers", _palette(4), 73)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	_set_pieces(track, mat, lake, green, rng)
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.035
	var x := -70.0
	while x < 172.0:
		var z := -50.0
		while z < 176.0:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42)) * spacing
			z += spacing
			var wet := lake.field(p)
			var road := track.clearance(p)
			var v: Dictionary
			var big := false
			if wet > -0.2 or _keep_clear.any(func(c): return p.distance_to(c[0]) < c[1]):
				continue
			elif wet > -1.8:   # the water's edge: reeds and boulders
				if rng.randf() > 0.6 or road < Track.WIDTH * 0.5 + 1.8:
					continue
				var from: Array = reeds if rng.randf() < 0.6 else rocks
				v = from[rng.randi() % from.size()]
			else:
				var wood := noise.get_noise_2d(p.x, p.y)
				var roll := rng.randf()
				if wood > -0.1 and roll < 0.62:
					big = true
					v = pines[rng.randi() % pines.size()] if noise.get_noise_2d(p.x + 500.0, p.y) > 0.12 else trees[rng.randi() % trees.size()]
				elif roll < 0.9:
					v = small[rng.randi() % small.size()]
				elif roll < 0.95:
					v = rocks[rng.randi() % rocks.size()]
				else:
					v = extras[rng.randi() % extras.size()]
				# Tall pieces stand further back so they never hide the car; near the road they give way to small ones.
				if big and road < Track.WIDTH * 0.5 + 4.6:
					big = false
					v = small[rng.randi() % small.size()]
				if road < Track.WIDTH * 0.5 + 2.0:
					continue
			var size := rng.randf_range(0.8, 1.15)
			if big and road < Track.WIDTH * 0.5 + 8.0:
				size *= 0.78
			_place(v, mat, p, rng.randf() * TAU, size, 0.6 if big else 0.25)
		x += spacing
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
	_pieces.append({"node": node, "up": false, "pos": p, "size": flap})


## Hand-placed landmarks: cabins by the water, tents and a crowd by the start, flags on the jump.
func _set_pieces(track: Track, mat: Material, lake: Lake, pal: Dictionary, rng: RandomNumberGenerator) -> void:
	# Generated landmarks: [kind, place, turn, length in metres, how far it is sunk]
	for m: Array in [["cabin", Vector2(20, 66), 2.4, 8.5, 0.0], ["cabin", Vector2(12, -18), 0.2, 8.0, 0.0],
			["rocks", Vector2(66, 24), 0.4, 6.5, 0.3], ["rocks", Vector2(20, 26), 2.1, 4.5, 0.3], ["rocks", Vector2(52, 68), 4.0, 5.0, 0.3], ["rocks", Vector2(-26, 14), 1.0, 6.0, 0.3],
			["rocks", Vector2(140, 60), 3.0, 7.0, 0.3], ["rocks", Vector2(108, -16), 5.0, 5.5, 0.3], ["rocks", Vector2(45, 140), 0.0, 6.0, 0.3],
			["jetty", Vector2(41, 20), PI * 0.5, 10.0, 0.25]]:
		var at: Vector2 = m[1]
		if track.clearance(at) < Track.WIDTH * 0.5 + float(m[3]) * 0.55:
			push_warning("landmark too near the road: %s %s" % [m[0], at])
			continue
		var node := Models.make(m[0], m[3], m[4])
		node.position = Vector3(at.x, -0.04, at.y)
		node.rotation.y = m[2]
		node.visible = false
		add_child(node)
		_pieces.append({"node": node, "up": false, "pos": at, "size": 0.6})
		_keep_clear.append([at, float(m[3]) * 0.6])
	var spots := [["logs", Vector2(26, 62), 0.4], ["net_shed", Vector2(66, 62), -2.2], ["wood_store", Vector2(-20, 114), 0.5]]
	for k in 8:
		spots.append(["spectators", Vector2(16 + k * 3.4, -8.6), PI])
	for k in 4:
		var lip := track.pos_at(Track.JUMP_LIP - 8.0 + k * 9.0)
		spots.append(["flag", lip + Vector2(0, -8.2), 0.0])
		spots.append(["flag", lip + Vector2(0, 8.2), PI])
	for spot: Array in spots:
		var p: Vector2 = spot[1]
		if track.clearance(p) < Track.WIDTH * 0.5 + 1.4 or lake.field(p) > -0.5:
			continue
		_place(_variant(spot[0], pal, rng.randi() % 1000), mat, p, spot[2], 1.0, 0.5)


## Unfold everything within `radius` of the view centre, a little further out first.
func update(focus: Vector2, radius: float, delta: float) -> void:
	if focus.distance_squared_to(_focus) > 9.0:
		_focus = focus
		for piece: Dictionary in _pieces:
			if not piece.up and piece.pos.distance_squared_to(focus) < radius * radius:
				piece.up = true
				var spring := FlapSpring.new(piece.size, randf_range(-1, 1))
				spring.target = 1.0
				spring.at_rest = false
				_moving.append({"piece": piece, "spring": spring, "delay": randf() * 0.25})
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


func _pose(piece: Dictionary, p: float) -> void:
	var node: Node3D = piece.node
	node.rotation.x = (1.0 - p) * -PI * 0.5
