class_name Flanks
extends RefCounted
## What a raised road stands on, as seen from the side: courses of stone, sleepers, rock or steel piling that follow the bends,
## with a coping along the top and buttresses where it is tall. Built with the road and drawn in squares like the barriers.

const WIDE := 72.0
## What each theme builds with, unless its look says otherwise ("masonry").
const MADE := {"lake": PaperKit.STONE, "mountain": PaperKit.STONE, "forest": PaperKit.STONE, "canyon": PaperKit.ROCK,
	"harbour": PaperKit.BLOCKS, "city": PaperKit.CARD, "stadium": PaperKit.PLANKS, "beach": PaperKit.BLOCKS, "jungle": PaperKit.BLOCKS, "lakes": PaperKit.BLOCKS,
	"mud": PaperKit.PLANKS, "volcano": PaperKit.ROCK, "quarry": PaperKit.TIN, "airfield": PaperKit.CARD,
	"fair": PaperKit.PLANKS, "desk": PaperKit.TIN, "west": PaperKit.PLANKS, "safari": PaperKit.ROCK, "polar": PaperKit.CARD, "pyramid": PaperKit.STONE, "venice": PaperKit.BLOCKS, "turbine": PaperKit.BRICK}
const DRY := ["canyon", "desk", "stadium", "city", "fair", "volcano", "quarry", "west", "polar", "pyramid", "turbine"]      # nothing green at the foot of these

var skin := 1.0
var coping := true
var mat := ShaderMaterial.new()
var _tools := {}      # square -> SurfaceTool


func _init(theme: String, look: Dictionary) -> void:
	skin = look.get("masonry", MADE.get(theme, PaperKit.STONE))
	coping = theme not in ["quarry", "desk"]
	mat.shader = preload("res://shaders/flank.gdshader")
	mat.set_shader_parameter("skins", preload("res://assets/textures/skins.png"))
	if theme in DRY:
		mat.set_shader_parameter("moss", Color("#4a3a2c"))


## One piece of wall. `t0`-`t1` along its top, `f0`-`f1` along its foot, `n0` and `n1` facing out at either end, `s` metres along at the
## start; `down` metres of the same wall are above it, and `made` overrides what it is built of.
func face(t0: Vector3, t1: Vector3, f0: Vector3, f1: Vector3, n0: Vector3, n1: Vector3, s: float, col: Color, made := -1.0, down := 0.0) -> void:
	var cell := Vector2i(floori(t0.x / WIDE), floori(t0.z / WIDE))
	if not _tools.has(cell):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[cell] = fresh
	var st: SurfaceTool = _tools[cell]
	var ink := PaperKit.lin(col)
	ink.a = made if made >= 0.0 else skin
	var long := Vector2(t1.x - t0.x, t1.z - t0.z).length()
	var turn := (t1 - t0).cross(f0 - t0).dot(n0) > 0.0      # front faces run clockwise
	var way := 1.0 if Vector3(n0.z, 0, -n0.x).dot(t1 - t0) > 0.0 else -1.0
	var at := [t0, t1, f1, f0]
	var normals := [n0, n1, n1, n0]
	var uvs := [Vector2(s, down), Vector2(s + long, down), Vector2(s + long, down + t1.y - f1.y), Vector2(s, down + t0.y - f0.y)]
	var ups := [t0.y - f0.y, t1.y - f1.y, 0.0, 0.0]
	for k: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
		st.set_normal(normals[k])
		st.set_color(ink)
		st.set_uv(uvs[k])
		st.set_uv2(Vector2(ups[k], way))
		st.add_vertex(at[k])


## A stretch of retaining wall with all its trimmings. `i` counts the stretches, half a metre each.
func wall(i: int, t0: Vector3, t1: Vector3, f0: Vector3, f1: Vector3, n0: Vector3, n1: Vector3, s: float, col: Color) -> void:
	face(t0, t1, f0, f1, n0, n1, s, col)
	var tall := t0.y - f0.y
	if not coping or tall < 1.3:
		return
	var cap := col.lightened(0.22)
	var lip0 := n0 * 0.12
	var lip1 := n1 * 0.12
	var drop := Vector3(0, 0.30, 0)
	face(t0 + lip0, t1 + lip1, t0 + lip0 - drop, t1 + lip1 - drop, n0, n1, s, cap, PaperKit.CARD)
	# Its underside, dark, which is what makes it stand out from the wall.
	face(t0 - drop + lip0, t1 - drop + lip1, t0 - drop - Vector3(0, 0.12, 0) + n0 * 0.02, t1 - drop - Vector3(0, 0.12, 0) + n1 * 0.02, n0, n1, s, col.darkened(0.5), PaperKit.CARD)
	if i % 18 != 0 or tall < 2.4:
		return
	# A buttress, leaning into the wall as it goes up.
	var along := Vector3(t1.x - t0.x, 0, t1.z - t0.z).normalized()
	var top := t0 - drop
	var a := along * 0.42
	face(top - a + n0 * 0.10, top + a + n0 * 0.10, f0 - a + n0 * 0.42, f0 + a + n0 * 0.42, n0, n0, s, col.lightened(0.05))
	for way: float in [-1.0, 1.0]:
		face(top + a * way, top + a * way + n0 * 0.10, f0 + a * way, f0 + a * way + n0 * 0.42, along * way, along * way, s, col.darkened(0.12))


func finish(root: Node3D) -> void:
	for cell: Vector2i in _tools:
		var node := MeshInstance3D.new()
		node.mesh = (_tools[cell] as SurfaceTool).commit()
		node.material_override = mat
		root.add_child(node)
	_tools.clear()
