class_name Flood
extends RefCounted
## Shallow water standing over the road. The sheet is laid close over whatever is under it for a little way up the shore, so that
## the shader can let the water's edge wander over road and bank alike, as it does on any real puddle or ford.

const CELL := 1.0
const FADE := 6.0        # towards the sides of the fine part the edge goes back to where the land says

var mat: ShaderMaterial
var level: float
var rect: Rect2          # where the fine part lies
var _nx: int
var _nz: int
var _bed := PackedFloat32Array()
var _road := PackedByteArray()


func _init(world: World, high: float, area: Rect2) -> void:
	level = high
	rect = area
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/flood.gdshader")
	var from := world.sea(level)
	for k: String in ["relief", "bed", "bed_rect"]:
		mat.set_shader_parameter(k, from.get_shader_parameter(k))
	mat.set_shader_parameter("level", level)
	world.materials.append(mat)
	var track := world.track
	_nx = int(ceilf(area.size.x / CELL)) + 1
	_nz = int(ceilf(area.size.y / CELL)) + 1
	_bed.resize(_nx * _nz)
	_road.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			_bed[j * _nx + i] = track.terrain.at(area.position + Vector2(i, j) * CELL)
	var half := Track.WIDTH * 0.5
	for i in track.pts.size():
		var s := i * track.length / track.pts.size()
		if not area.grow(20.0).has_point(track.pts[i]) or track.in_gap(s):
			continue
		var y := track.height(s) + 0.02
		var lat: float = -half - track.extra[1][i]
		while lat <= half + track.extra[0][i]:
			var q := ((track.pts[i] + track.nrm[i] * lat - area.position) / CELL).round()
			if q.x >= 0 and q.y >= 0 and q.x < _nx and q.y < _nz:
				var at := int(q.y) * _nx + int(q.x)
				_bed[at] = y
				_road[at] = 1
			lat += CELL * 0.5
	var im := Image.create_from_data(_nx, _nz, false, Image.FORMAT_RF, _bed.to_byte_array())
	im.convert(Image.FORMAT_RH)
	var corner := area.position - Vector2.ONE * CELL * 0.5      # texel centres lie on the grid's corners
	mat.set_shader_parameter("near_bed", ImageTexture.create_from_image(im))
	mat.set_shader_parameter("near_rect", Vector4(corner.x, corner.y, 1.0 / (_nx * CELL), 1.0 / (_nz * CELL)))
	mat.set_shader_parameter("near_from", rect.position)
	mat.set_shader_parameter("near_to", rect.end)
	mat.set_shader_parameter("fade", FADE)


## The fine part. `tone` gives the water's colour at a point.
func sheet(b: PaperKit.Builder, tone: Callable) -> void:
	for j in _nz - 1:
		for i in _nx - 1:
			var ids := [j * _nx + i, j * _nx + i + 1, (j + 1) * _nx + i + 1, (j + 1) * _nx + i]
			if ids.all(func(k): return _bed[k] > level + 0.5):
				continue
			var v := ids.map(_corner)
			var c := v.map(func(p: Vector3): return tone.call(Vector2(p.x, p.z)))
			b.quad4(v[0], v[1], v[2], v[3], Vector3.UP, c[0], c[1], c[2], c[3])


func _corner(k: int) -> Vector3:
	var p := rect.position + Vector2(k % _nx, k / _nx) * CELL
	var inside := minf(minf(p.x - rect.position.x, rect.end.x - p.x), minf(p.y - rect.position.y, rect.end.y - p.y))
	var over := clampf(_bed[k] + (0.035 if _road[k] else 0.07) - level, 0.0, 0.7)
	return Vector3(p.x, level + over * smoothstep(0.0, FADE, inside), p.y)
