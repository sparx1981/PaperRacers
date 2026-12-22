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


func _init(track: Track) -> void:
	_track = track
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
	var k := smoothstep(4.0, 170.0, p.y)
	var front := smoothstep(-35.0, -120.0, p.y) * 13.0
	var sides := smoothstep(200.0, 290.0, p.x) * 12.0 + smoothstep(-85.0, -165.0, p.x) * 12.0
	var peaks := maxf(_noise.get_noise_2d(p.x, p.y), -0.1) * lerpf(5.0, 34.0, smoothstep(120.0, 230.0, p.y))
	return k * 18.0 + front + sides * (0.4 + 0.6 * k) + peaks + _ridges.get_noise_2d(p.x, p.y) * (0.5 + 3.0 * k)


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
				var h: float = _track.elev[i] - LOW
				hi = minf(hi, h + away * (2.4 if deep else UP))
				if absf(off.dot(_track.tang[i])) > 3.0:   # only the road directly alongside holds the land up
					continue
				# Where the edge is open the land falls away below it.
				var kind: int = _track.kind[side][i]
				if kind == Track.DROP and off.length() > Track.WIDTH * 0.5 + 0.5:
					lo = maxf(lo, h - 11.0 - away * 1.1)
					wild = minf(wild, h - 8.0 + maxf(away - 9.0, 0.0) * 0.7)
				else:
					lo = maxf(lo, h - away * (1.1 if _track.elev[i] > 6.0 else DOWN))
	var h := minf(maxf(wild, lo), hi)
	for j: Dictionary in _track.jumps:
		if j.get("gorge", false):
			h = minf(h, _gorge(p, j))
	return h


## A canyon running away from the camera side, under the jump and ending in a bowl short of the road below.
func _gorge(p: Vector2, j: Dictionary) -> float:
	var a := _track.pos_at(j.lip)
	var b := _track.pos_at(j.lip + j.gap)
	var along := (b - a).normalized()
	var mid := (a + b) * 0.5
	var rel := p - mid
	var x := absf(rel.dot(along))
	var z := rel.dot(Vector2(-along.y, along.x) * (1.0 if along.x > 0.0 else -1.0))
	var rag := _ridges.get_noise_2d(p.y * 1.7, 9.0) * 5.0 * smoothstep(8.0, 18.0, absf(z))
	var half: float = j.gap * 0.5 - 0.6 + rag
	var out := maxf(x - half, 0.0)
	if z < -17.0:       # the closed end
		out = maxf(out, -17.0 - z)
	return float(j.floor) + out * 5.0 if out > 0.0 else float(j.floor) - 0.05


## Height at p, on the same two triangles per square that are drawn.
func at(p: Vector2) -> float:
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
	var e := 1.2
	return Vector3(at(p - Vector2(e, 0)) - at(p + Vector2(e, 0)), 2.0 * e, at(p - Vector2(0, e)) - at(p + Vector2(0, e))).normalized()
