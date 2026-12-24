class_name Spills
extends RefCounted
## Where one surface meets another the looser one is dragged over the harder: ragged tongues of mud on tarmac, gravel
## thinning out into grass. Collected while the road is built and drawn as one mesh for each material.

var _tools := {}      # material -> SurfaceTool


## One piece, from `a`-`b` where it is thick `u0` to `d`-`e` where it is thick `u1` (1 solid, 0 none).
func piece(mat: Material, a: Vector3, b: Vector3, d: Vector3, e: Vector3, u0: float, u1: float, col: Color) -> void:
	if not _tools.has(mat):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[mat] = fresh
	var st: SurfaceTool = _tools[mat]
	var nn := (b - a).cross(e - a).normalized()
	var turn := nn.y > 0.0      # front faces run clockwise
	if nn.y < 0.0:
		nn = -nn
	st.set_normal(nn)
	st.set_color(PaperKit.lin(col))
	var at := [a, b, d, e]
	var us := [u0, u0, u1, u1]
	for k: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
		st.set_uv(Vector2(us[k], 0.0))
		st.add_vertex(at[k])


func finish(root: Node3D) -> void:
	for mat: Material in _tools:
		var node := MeshInstance3D.new()
		node.mesh = (_tools[mat] as SurfaceTool).commit()
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
