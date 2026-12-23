class_name Terrain
extends RefCounted
## Folded-paper hills round a circuit that climbs. A grid of heights that rises toward the far side of the
## map, but is kept just under every stretch of road and never rises from one so steeply that it would come
## between the car and the camera. Gorges are cut through it at the jumps.

const CELL := 3.0
const EDGE := 105.0        # land beyond the road on every side
const UP := 0.85           # steepest climb away from a road (the camera looks down at 56 degrees)
const DOWN := 0.75
const LOW := 0.38          # how far below the road's surface the land lies

var area := Rect2()
var nx := 0
var nz := 0
var heights := PackedFloat32Array()
var _track: Track
var _noise := FastNoiseLite.new()
var _ridges := FastNoiseLite.new()
var _desert := false
var _forest := false
var _city := false
var _stadium := false
var _beach := false
var _place: GDScript               # the level's own land, where it has a script of its own
var _bank := DOWN
var _sea := -INF
var _low := LOW
var quays: Array[Rect2] = []     # in the harbour the land is these and nothing else
var ship := Rect2()              # and the deck of a ship
var ship_y := 0.0

const QUAY := -0.2
const SEA := -3.0


func _init(track: Track) -> void:
	_track = track
	_desert = track.def.theme == "canyon"
	_forest = track.def.theme == "forest"
	_city = track.def.theme == "city"
	_stadium = track.def.theme == "stadium"
	_beach = track.def.theme == "beach"
	if _desert or _forest or _city or _stadium or _beach:
		_low = 0.2
	_place = Places.script_of(track.def.theme)
	if _place:
		_low = track.look.get("low", 0.2)
		_bank = track.look.get("bank", DOWN)
		_sea = track.look.get("sea", -INF)
		_desert = track.look.get("ledges", false)
	if track.def.has("quays"):
		area = track.bounds.grow(EDGE)
		for q: Array in track.def.quays:
			quays.append(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
		var d: Array = track.def.ship
		ship = Rect2(d[0], d[1], d[2] - d[0], d[3] - d[1])
		ship_y = d[4]
		return
	_noise.seed = 14
	_noise.frequency = 0.021
	_ridges.seed = 5
	_ridges.frequency = 0.045
	area = track.bounds.grow(EDGE)
	area.position = (area.position / CELL).floor() * CELL
	nx = int(area.size.x / CELL) + 1
	nz = int(area.size.y / CELL) + 1
	area.size = Vector2(nx, nz) * CELL
	heights.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			heights[j * (nx + 1) + i] = _shape(area.position + Vector2(i, j) * CELL)


## The land before the road was built: a village floor in front, the mountain behind.
func _wild(p: Vector2) -> float:
	if _place:
		return _place.land(p, self)
	if _desert:
		return _mesas(p)
	if _forest:
		return _knolls(p)
	if _city:
		return _plain(p)
	if _stadium:
		return _arena(p)
	if _beach:
		return _shore(p)
	var k := smoothstep(4.0, 170.0, p.y)
	var front := smoothstep(-35.0, -120.0, p.y) * 13.0
	var sides := smoothstep(200.0, 290.0, p.x) * 12.0 + smoothstep(-85.0, -165.0, p.x) * 12.0
	var peaks := maxf(_noise.get_noise_2d(p.x, p.y), -0.1) * lerpf(5.0, 34.0, smoothstep(120.0, 230.0, p.y))
	return k * 18.0 + front + sides * (0.4 + 0.6 * k) + peaks + _ridges.get_noise_2d(p.x, p.y) * (0.5 + 3.0 * k)


## Sand with flat-topped rocks standing on it, and cliffs all round the edge of the map.
func _mesas(p: Vector2) -> float:
	var h := 0.35 + _noise.get_noise_2d(p.x * 1.6, p.y * 1.6) * 1.1
	var rag := _ridges.get_noise_2d(p.x, p.y)
	for m: Array in _track.def.mesas:
		var away := p.distance_to(Vector2(m[0], m[1])) - float(m[2]) * (1.0 + rag * 0.55)
		if away < 9.0:
			h = maxf(h, float(m[3]) * (1.0 - smoothstep(0.0, 8.0, away)))
	var out := maxf(maxf(_track.bounds.position.x - p.x, p.x - _track.bounds.end.x), maxf(_track.bounds.position.y - p.y, p.y - _track.bounds.end.y))
	h = maxf(h, smoothstep(16.0, 42.0, out + rag * 22.0) * (20.0 + rag * 12.0))
	for f: Array in _track.def.flats:
		h = lerpf(0.2, h, smoothstep(float(f[2]), float(f[2]) + 7.0, p.distance_to(Vector2(f[0], f[1]))))
	return h


## Flat enough to build on, but for the fields and low hills on the far side of the river.
func _plain(p: Vector2) -> float:
	var fields := smoothstep(52.0, 20.0, p.x)
	var out := maxf(_track.bounds.position.x - p.x, maxf(_track.bounds.position.y - p.y, p.y - _track.bounds.end.y + 40.0))
	var roll := _noise.get_noise_2d(p.x, p.y)
	return -0.2 + fields * (0.5 + roll * 2.4 + smoothstep(8.0, 70.0, out + roll * 18.0) * (9.0 + roll * 14.0))


## Flat, with low hills beyond the car parks.
func _arena(p: Vector2) -> float:
	var out := maxf(maxf(_track.bounds.position.x - p.x, p.x - _track.bounds.end.x), maxf(_track.bounds.position.y - p.y, p.y - _track.bounds.end.y))
	return -0.2 + smoothstep(62.0, 100.0, out + _noise.get_noise_2d(p.x, p.y) * 14.0) * (7.0 + _noise.get_noise_2d(p.x, p.y) * 8.0)


## Green hills behind the town, the promenade, then sand sloping down into the sea.
func _shore(p: Vector2) -> float:
	var roll := _noise.get_noise_2d(p.x, p.y)
	var h := lerpf(-0.2, -3.4, smoothstep(58.0, 108.0 + roll * 14.0, p.y))
	h -= smoothstep(112.0, 150.0, p.y) * 2.4
	h += smoothstep(22.0, 34.0, p.y) * smoothstep(84.0, 62.0, p.y) * maxf(roll + 0.12, 0.0) * 3.4      # dunes
	return h + smoothstep(-48.0, -96.0, p.y + roll * 14.0) * (11.0 + roll * 14.0)


## How far p is from the river's edge; less than nothing in the water. Far away where there is no river.
func river(p: Vector2) -> float:
	if not _track.def.has("river"):
		return 9999.0
	var r: Array = _track.def.river
	return absf(p.x - lerpf(r[0], r[1], smoothstep(20.0, 80.0, p.y))) - float(r[2])


## Noise for the places' own land: broad swells and small wrinkles, each about -0.6 to 0.6.
func roll(p: Vector2) -> float:
	return _noise.get_noise_2d(p.x, p.y)


func fine(p: Vector2) -> float:
	return _ridges.get_noise_2d(p.x, p.y)


## How far p lies outside the circuit's own rectangle; less than nothing within it.
func out(p: Vector2) -> float:
	return maxf(maxf(_track.bounds.position.x - p.x, p.x - _track.bounds.end.x), maxf(_track.bounds.position.y - p.y, p.y - _track.bounds.end.y))


## Rolling woodland that climbs away from the start, to a high ridge on the left, with hills all round.
func _knolls(p: Vector2) -> float:
	var roll := _noise.get_noise_2d(p.x, p.y)
	var fine := _ridges.get_noise_2d(p.x, p.y)
	var h := 0.5 + smoothstep(25.0, 140.0, p.y) * 9.0
	h += smoothstep(-20.0, -95.0, p.x) * smoothstep(34.0, 84.0, p.y) * 5.5 + smoothstep(-112.0, -124.0, p.x) * smoothstep(30.0, 56.0, p.y) * 4.0
	h += roll * lerpf(3.0, 6.0, smoothstep(10.0, 70.0, p.y)) + fine * 0.9
	var out := maxf(maxf(_track.bounds.position.x - p.x, p.x - _track.bounds.end.x), maxf(_track.bounds.position.y - p.y, p.y - _track.bounds.end.y))
	h += smoothstep(14.0, 75.0, out + roll * 20.0) * (13.0 + roll * 14.0)
	for f: Array in _track.def.flats:
		h = lerpf(0.2, h, smoothstep(float(f[2]), float(f[2]) + 9.0, p.distance_to(Vector2(f[0], f[1]))))
	return h


## Rock wears into ledges.
func _ledges(h: float) -> float:
	var k := maxf(h, 0.0) / 3.3
	return h if h < 1.0 else (floorf(k) + smoothstep(0.5, 1.0, k - floorf(k))) * 3.3


func _shape(p: Vector2) -> float:
	var hi := INF
	var wild := _wild(p)
	var lo := -INF
	var key := Vector2i((p / Track.CELL).floor())
	var step := _track.length / _track.pts.size()
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for i: int in _track._grid.get(key + Vector2i(dx, dz), PackedInt32Array()):
				if _track.kind[0][i] == Track.RAIL or _track.in_gap(i * step):
					continue
				var off := p - _track.pts[i]
				var side := 0 if off.dot(_track.nrm[i]) >= 0.0 else 1
				var deep := _track.in_tunnel(i * step, -2.0)
				var wide: float = Track.WIDTH * 0.5 + _track.extra[side][i] + (1.2 if deep else 3.6)
				var away := maxf(off.length() - wide, 0.0)
				var card := _track.on_card(i * step)
				var h: float = (_track.elev[i] if not card else 0.0) - _low
				var sheer := side == (1 if _track.back else 0) and _track.cliff.x >= 0.0 and i * step > _track.cliff.x and i * step < _track.cliff.y
				hi = minf(hi, h + (away * (2.4 if deep else UP) if not sheer else away * 9.0))
				if absf(off.dot(_track.tang[i])) > 3.0:   # only the road directly alongside holds the land up
					continue
				# Where the edge is open the land falls away below it.
				var kind: int = _track.kind[side][i]
				if kind == Track.DROP and off.length() > Track.WIDTH * 0.5 + 0.5:
					lo = maxf(lo, h - 11.0 - away * 1.1)
					wild = minf(wild, h - 8.0 + maxf(away - 9.0, 0.0) * 0.7)
				else:
					lo = maxf(lo, h - away * (_bank if _place else 1.1 if _track.elev[i] > 6.0 else DOWN))
	var h := minf(maxf(wild, lo), hi)
	if _desert and h > lo + 0.3:
		h = maxf(_ledges(h), minf(lo, h))
	if _city:
		h = minf(h, -4.2 + maxf(river(p) + 0.6, 0.0) * 5.0)
	for j: Dictionary in _track.jumps:
		if j.get("gorge", false):
			h = minf(h, _gorge(p, j))
	if _track.def.has("rails"):      # nothing drifts over a railway line
		h = minf(h, lerpf(-0.03, h, smoothstep(3.8, 8.0, RoadTrain.off(p, _track.def.rails))))
	return h


## A canyon running away from the camera side, under the jump and ending in a bowl short of the road below.
func _gorge(p: Vector2, j: Dictionary) -> float:
	var a := _track.pos_at(j.lip)
	var b := _track.pos_at(j.lip + j.gap)
	var along := (b - a).normalized() * _track.hand
	var mid := (a + b) * 0.5
	var rel := p - mid
	var x := absf(rel.dot(along))
	var z := rel.dot(Vector2(-along.y, along.x) * (1.0 if along.x > 0.0 else -1.0))
	var rag := _ridges.get_noise_2d(p.y * 1.7, 9.0) * 5.0 * smoothstep(8.0, 18.0, absf(z))
	var half: float = j.gap * 0.5 - 0.6 + rag
	var out := maxf(x - half, 0.0)
	var reach: Array = j.get("reach", [17, 9999])
	out = maxf(out, maxf(-float(reach[0]) - z, z - float(reach[1])))    # the closed ends
	if out <= 0.0:
		return _bed(j) - 0.05
	return _bed(j) + (out * 5.0 if not _desert else _ledges(out * lerpf(5.0, 2.0, smoothstep(9.0, 24.0, absf(z)))))


## The bottom of a gorge: under the water, where there is any.
func _bed(j: Dictionary) -> float:
	return float(j.get("bed", j.floor))


## Below the road, and no place for scenery to stand.
func in_gorge(p: Vector2, margin := 1.5) -> bool:
	if not quays.is_empty():
		return at(p) < -1.5
	if _city:
		return at(p) < -0.9
	if _beach:
		return at(p) < -2.5
	if _sea > -100.0 and at(p) < _sea + 0.4:
		return true
	return _track.jumps.any(func(j): return j.get("gorge", false) and _gorge(p, j) < _bed(j) + 0.5 + margin * 5.0)


var tones := {}      # the colour the land was painted, corner by corner

const CORNER := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]


## Draws the land in batches. `paint` is given a place and the way the ground faces there, and returns its colour. With
## `only`, just the folds whose middle it picks.
## The land as one smooth skin. Every corner carries the colour of the turf and that of the bare rock; the shader
## (surface.gdshaderinc) cuts one from the other where it gets steep, so the edge of a cliff is torn and not stepped.
## Paved squares, where `soft` says no, stay flat facets.
func build_mesh(parent: Node3D, mat: Material, paint: Callable, only := Callable(), soft: Variant = true) -> void:
	const CHUNK := 16
	const ROCKY := Vector3(0.66, 0.36, 0.66)
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("land", 1.0)
	var lie := {}
	var stone := {}
	for cj in range(0, nz, CHUNK):
		for ci in range(0, nx, CHUNK):
			var b := PaperKit.Builder.new(1)
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var r := PackedVector2Array()      # the rock's colour, in the two texture coordinates
			var r2 := PackedVector2Array()
			var index := PackedInt32Array()
			var at_corner := {}
			for j in range(cj, mini(cj + CHUNK, nz)):
				for i in range(ci, mini(ci + CHUNK, nx)):
					var q: Array = []
					for o: Vector2i in CORNER:
						var p := area.position + Vector2(i + o.x, j + o.y) * CELL
						q.append(Vector3(p.x, heights[(j + o.y) * (nx + 1) + i + o.x], p.y))
					for f: Array in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
						var mid: Vector3 = (q[f[0]] + q[f[1]] + q[f[2]]) / 3.0
						if only.is_valid() and not only.call(Vector2(mid.x, mid.z)):
							continue
						if not (soft.call(Vector2(mid.x, mid.z)) if soft is Callable else soft):
							var m: Vector3 = (q[f[1]] - q[f[0]]).cross(q[f[2]] - q[f[0]]).normalized()
							m = -m if m.y < 0.0 else m
							var col: Color = paint.call(mid, m)
							b.tri3(q[f[0]], q[f[1]], q[f[2]], m, col, col, col)
							continue
						for k: int in f:
							var key := Vector2i(i + CORNER[k].x, j + CORNER[k].y)
							if not at_corner.has(key):
								if not lie.has(key):
									lie[key] = normal(Vector2(q[k].x, q[k].z))
									var turf: Color = paint.call(q[k], lie[key] if lie[key].y > 0.86 else Vector3(0.36, 0.9, 0.25).normalized())
									if lie[key].y > 0.80:
										tones[key] = turf
									stone[key] = [turf, paint.call(q[k], ROCKY)]
								at_corner[key] = v.size()
								v.append(q[k])
								n.append(lie[key])
								c.append(stone[key][0])
								var bare: Color = stone[key][1]
								r.append(Vector2(bare.r, bare.g))
								r2.append(Vector2(bare.b, 1.0))
							index.append(at_corner[key])
			var mesh := ArrayMesh.new() if b.v.is_empty() else b.mesh()
			if not index.is_empty():
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = v
				arr[Mesh.ARRAY_NORMAL] = n
				arr[Mesh.ARRAY_COLOR] = c
				arr[Mesh.ARRAY_TEX_UV] = r
				arr[Mesh.ARRAY_TEX_UV2] = r2
				arr[Mesh.ARRAY_INDEX] = index
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			if mesh.get_surface_count() == 0:
				continue
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = mat
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)


## The colour the land was painted at p, clear where it is steep or was not painted smoothly.
func tone(p: Vector2) -> Color:
	var q := (p - area.position) / CELL
	var o := Vector2i(q.floor())
	var f := q - q.floor()
	var c := Color(0, 0, 0, 0)
	for k in 4:
		var got: Variant = tones.get(o + CORNER[k])
		if got == null:
			return Color(0, 0, 0, 0)
		c += (got as Color) * ((f.x if CORNER[k].x else 1.0 - f.x) * (f.y if CORNER[k].y else 1.0 - f.y))
	return c


## Height at p, on the same two triangles per square that are drawn.
func at(p: Vector2) -> float:
	if not quays.is_empty():
		if ship.has_point(p):
			return ship_y
		for q in quays:
			if q.has_point(p):
				return QUAY
		return SEA
	var q := (p - area.position) / CELL
	var i := clampi(int(q.x), 0, nx - 1)
	var j := clampi(int(q.y), 0, nz - 1)
	var f := Vector2(clampf(q.x - i, 0.0, 1.0), clampf(q.y - j, 0.0, 1.0))
	var o := j * (nx + 1) + i
	var a := heights[o]
	var b := heights[o + 1]
	var c := heights[o + nx + 2]
	var d := heights[o + nx + 1]
	if (i + j) % 2 == 0:   # split from corner a to c
		return a + (b - a) * f.x + (c - b) * f.y if f.x >= f.y else a + (d - a) * f.y + (c - d) * f.x
	return a + (b - a) * f.x + (d - a) * f.y if f.x + f.y <= 1.0 else c + (d - c) * (1.0 - f.x) + (b - c) * (1.0 - f.y)


func normal(p: Vector2) -> Vector3:
	if not quays.is_empty():
		return Vector3.UP
	var e := 1.2
	return Vector3(at(p - Vector2(e, 0)) - at(p + Vector2(e, 0)), 2.0 * e, at(p - Vector2(0, e)) - at(p + Vector2(0, e))).normalized()
