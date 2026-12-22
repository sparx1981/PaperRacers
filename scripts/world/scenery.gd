class_name Scenery
extends Node3D
## Trees, bushes and rocks that lie flat until the view reaches them, then spring up and stay up.

const PAL := {"f_dark": "#a8331f", "f_mid": "#d9662a", "f_light": "#eda23a", "trunk": "#6e4630", "accent": "#c8553d",
	"accent2": "#e8b04a", "wall": "#efe3c8", "roof": "#b5523b", "wood": "#8a5a3b", "stone": "#9d958a", "flower": "#f0cf4a"}
const LEAVES := [["#a8331f", "#d9662a", "#eda23a"], ["#b98a12", "#e3b824", "#f4d85a"], ["#8e1630", "#c4243c", "#e0546a"], ["#355f27", "#5c8f33", "#8fb848"]]

var _pieces: Array = []      # {node, spring (FlapSpring or null), up, pos}
var _moving: Array = []
var _focus := Vector2.INF
var total := 0


func build(track: Track, mat: Material, spacing: float) -> void:
	var variants: Array = []
	for li in LEAVES.size():
		var pal := {}
		for k in PAL:
			pal[k] = Color(PAL[k])
		pal["f_dark"] = Color(LEAVES[li][0])
		pal["f_mid"] = Color(LEAVES[li][1])
		pal["f_light"] = Color(LEAVES[li][2])
		for kind: String in ["tree", "birch", "bush", "tuft"]:
			variants.append({"kind": kind, "mesh": Pieces.make(kind, pal, 40 + li * 9 + variants.size())["mesh"]})
		if li == 3:
			variants.append({"kind": "pine", "mesh": Pieces.make("pine", pal, 91)["mesh"]})
			variants.append({"kind": "rock", "mesh": Pieces.make("rock", pal, 92)["mesh"]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.035
	var x := -75.0
	while x < 170.0:
		var z := -40.0
		while z < 175.0:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * spacing
			z += spacing
			var v: Dictionary = variants[rng.randi() % variants.size()]
			var big: bool = v.kind in ["tree", "birch", "pine"]
			# Tall pieces stand further back so they never hide the car.
			var need := Track.WIDTH * 0.5 + (4.2 if big else 1.8)
			if track.clearance(p) < need or (big and noise.get_noise_2d(p.x, p.y) < -0.05):
				continue
			var node := MeshInstance3D.new()
			node.mesh = v.mesh
			node.material_override = mat
			node.position = Vector3(p.x, -0.04, p.y)
			node.rotation.y = rng.randf() * TAU
			node.scale = Vector3.ONE * rng.randf_range(0.8, 1.15)
			node.visible = false
			add_child(node)
			_pieces.append({"node": node, "up": false, "pos": p, "size": 0.6 if big else 0.25, "scale": node.scale})
		x += spacing
	total = _pieces.size()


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
	var node: MeshInstance3D = piece.node
	node.rotation.x = (1.0 - p) * -PI * 0.5
