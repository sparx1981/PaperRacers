class_name Lake
extends RefCounted
## Where the water is on the autumn lake circuit: a few ragged-edged lakes, and a river through the jump gap.
## field(p) is positive in water, and about -1..0 across the shore.

## [centre x, centre z, radius x, radius z]
const POOLS := [[38.0, 41.0, 27.0, 25.0], [184.0, 40.0, 20.0, 36.0], [86.0, 170.0, 34.0, 15.0], [-66.0, 84.0, 14.0, 24.0], [-40.0, 26.0, 20.0, 17.0],
	[90.0, -34.0, 26.0, 18.0], [-80.0, -40.0, 24.0, 20.0], [208.0, 140.0, 26.0, 22.0], [-50.0, 196.0, 30.0, 18.0]]
const SHORE := 3.4          # metres of dry ground kept between the road's edge and a lake

var _track: Track
var _any := true            # the mountain has no open water
var _noise := FastNoiseLite.new()
var _rivers: Array = []     # [x0, x1, z]


func _init(track: Track) -> void:
	_track = track
	_any = track.def.theme == "lake"
	_noise.seed = 31
	_noise.frequency = 0.075
	for j: Dictionary in track.jumps:
		if j.water:
			var a := track.pos_at(j.lip - 0.2)
			var b := track.pos_at(j.lip + j.gap + 0.4)
			_rivers.append([minf(a.x, b.x), maxf(a.x, b.x), a.y])


func field(p: Vector2) -> float:
	if not _any:
		return -9.0
	var wob := _noise.get_noise_2d(p.x, p.y)
	var best := -9.0
	for l: Array in POOLS:
		var d := Vector2((p.x - l[0]) / l[2], (p.y - l[1]) / l[3]).length()
		if d < 1.6:
			best = maxf(best, (1.0 - d + wob * 0.28) * minf(l[2], l[3]) * 0.3)
	if best > -1.5:
		best = minf(best, (_track.clearance(p, true) - (Track.WIDTH * 0.5 + SHORE + wob * 1.5)) * 0.6)
	# The river under a jump: straight where it passes the road, ragged further out.
	for r: Array in _rivers:
		var away := absf(p.y - r[2])
		var rag := wob * 3.0 * smoothstep(7.0, 14.0, away)
		best = maxf(best, minf(minf(p.x - r[0] + rag, r[1] - p.x + rag), 17.0 - (p.y - r[2])))
	return best
