class_name Track
extends RefCounted
## A closed circuit built from corner points with a fillet radius at every corner, sampled every STEP
## metres. Coordinates are Vector2(x, z). `s` is distance round the lap, `lat` is offset along nrm (left +).

const STEP := 0.5
const WIDTH := 12.0

## Test circuit: [x, z, corner radius]. Corners come every 20 to 60 m, as in the reference videos.
const VERTS := [
	[0, 0, 10], [120, 0, 10], [120, 60, 10], [100, 60, 10], [100, 25, 10], [80, 25, 10], [80, 80, 10],
	[130, 80, 12], [130, 112, 12], [52, 112, 11], [52, 84, 11], [30, 84, 11], [30, 132, 14],
	[-30, 132, 20], [-30, 96, 14], [0, 80, 9], [0, 60, 9], [-40, 44, 12], [-40, 0, 16],
]
## Height keys [fraction of lap, metres].
const ELEV := [[0.0, 0.0], [0.40, 0.0], [0.50, 3.0], [0.58, 3.0], [0.68, 0.0], [1.0, 0.0]]

const START_S := 18.0
const JUMP_LIP := 72.0      # metres round the lap
const JUMP_GAP := 12.0
const RAMP_LEN := 9.0
const RAMP_H := 1.6
const WATER_Y := 0.03

var pts := PackedVector2Array()
var tang := PackedVector2Array()
var nrm := PackedVector2Array()
var elev := PackedFloat32Array()
var length := 0.0


func _init() -> void:
	var poly := PackedVector2Array()
	var radii := PackedFloat32Array()
	for v: Array in VERTS:
		poly.append(Vector2(v[0], v[1]))
		radii.append(v[2])
	var raw := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var p := poly[i]
		var din := (p - poly[(i + n - 1) % n]).normalized()
		var dout := (poly[(i + 1) % n] - p).normalized()
		var turn := din.angle_to(dout)
		var t: float = radii[i] * tan(absf(turn) * 0.5)
		var a := p - din * t
		var centre := a + din.orthogonal() * radii[i] * (-signf(turn))
		var from := a - centre
		var steps := maxi(int(absf(turn) * radii[i] / STEP), 2)
		for k in steps + 1:
			raw.append(centre + from.rotated(turn * float(k) / steps))
	# Resample at even spacing, starting on the first straight.
	raw.append(raw[0])
	var total := 0.0
	for i in raw.size() - 1:
		total += raw[i].distance_to(raw[i + 1])
	var count := int(total / STEP)
	var spacing := total / count
	var seg := 0
	var seg_start := 0.0
	var dense := PackedVector2Array()
	for k in count:
		var want := k * spacing
		while seg < raw.size() - 2 and seg_start + raw[seg].distance_to(raw[seg + 1]) < want:
			seg_start += raw[seg].distance_to(raw[seg + 1])
			seg += 1
		var l := raw[seg].distance_to(raw[seg + 1])
		dense.append(raw[seg].lerp(raw[seg + 1], clampf((want - seg_start) / maxf(l, 0.001), 0.0, 1.0)))
	# Lap distance 0 is at x = 0 on the first (bottom) straight.
	var first := 0
	var best := INF
	for i in dense.size():
		var d := dense[i].distance_to(Vector2(12, 0))
		if d < best:
			best = d
			first = i
	for i in dense.size():
		pts.append(dense[(first + i) % dense.size()])
	length = pts.size() * spacing
	for i in pts.size():
		var t := (pts[(i + 1) % pts.size()] - pts[(i + pts.size() - 1) % pts.size()]).normalized()
		tang.append(t)
		nrm.append(Vector2(t.y, -t.x))   # left of the direction of travel
		elev.append(_key(float(i) / pts.size()))


func _key(f: float) -> float:
	for i in ELEV.size() - 1:
		if f <= ELEV[i + 1][0]:
			var k := inverse_lerp(ELEV[i][0], ELEV[i + 1][0], f)
			return lerpf(ELEV[i][1], ELEV[i + 1][1], smoothstep(0.0, 1.0, k))
	return ELEV[-1][1]


func index_at(s: float) -> int:
	return int(floor(fposmod(s, length) / length * pts.size())) % pts.size()


func in_gap(s: float) -> bool:
	var v := fposmod(s, length)
	return v > JUMP_LIP and v < JUMP_LIP + JUMP_GAP


## Height of the driving surface at lap distance s (water level inside the jump gap).
func height(s: float) -> float:
	var v := fposmod(s, length)
	if in_gap(v):
		return WATER_Y
	var x := v / length * pts.size()
	var i := int(x) % pts.size()
	var h := lerpf(elev[i], elev[(i + 1) % pts.size()], x - floorf(x))
	if v > JUMP_LIP - RAMP_LEN and v <= JUMP_LIP:
		var k := (v - (JUMP_LIP - RAMP_LEN)) / RAMP_LEN
		h += RAMP_H * pow(k, 1.25)
	return h


## Nearest point on the lap, searched near `hint` so neighbouring sections never steal the car.
## Returns [index, s, lat].
func project(p: Vector2, hint: int) -> Array:
	var best := hint
	var best_d := INF
	for k in range(-24, 25):
		var i := posmod(hint + k, pts.size())
		var d := p.distance_squared_to(pts[i])
		if d < best_d:
			best_d = d
			best = i
	var off := p - pts[best]
	var s := fposmod((best * length / pts.size()) + off.dot(tang[best]), length)
	return [best, s, off.dot(nrm[best])]


func pos_at(s: float, lat := 0.0) -> Vector2:
	var i := index_at(s)
	return pts[i] + nrm[i] * lat


## Signed turn per metre around index i (+ = turning left).
func curvature(i: int) -> float:
	var a := tang[posmod(i - 4, pts.size())]
	var b := tang[posmod(i + 4, pts.size())]
	return -a.angle_to(b) / (8.0 * length / pts.size())


## Distance from p to the nearest road centre (used to keep scenery off the road).
func clearance(p: Vector2) -> float:
	var best := INF
	for i in range(0, pts.size(), 3):
		best = minf(best, p.distance_squared_to(pts[i]))
	return sqrt(best)
