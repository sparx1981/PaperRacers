class_name Lake
extends RefCounted
## Where the water is on the autumn lake circuit: a few ragged-edged lakes, and a river through the jump gap.
## field(p) is positive in water, and about -1..0 across the shore.

## [centre x, centre z, radius x, radius z]
const POOLS := [[41.0, 41.0, 27.0, 25.0], [150.0, 38.0, 17.0, 34.0], [62.0, 156.0, 34.0, 15.0], [-52.0, 78.0, 9.0, 20.0], [90.0, -30.0, 24.0, 17.0]]
const SHORE := 3.4          # metres of dry ground kept between the road's edge and a lake

var _track: Track
var _noise := FastNoiseLite.new()
var _river_x0 := 0.0
var _river_x1 := 0.0
var _river_z := 0.0


func _init(track: Track) -> void:
	_track = track
	_noise.seed = 31
	_noise.frequency = 0.075
	var a := track.pos_at(Track.JUMP_LIP - 0.2)
	var b := track.pos_at(Track.JUMP_LIP + Track.JUMP_GAP + 0.4)
	_river_x0 = minf(a.x, b.x)
	_river_x1 = maxf(a.x, b.x)
	_river_z = a.y


func field(p: Vector2) -> float:
	var wob := _noise.get_noise_2d(p.x, p.y)
	var best := -9.0
	for l: Array in POOLS:
		var d := Vector2((p.x - l[0]) / l[2], (p.y - l[1]) / l[3]).length()
		if d < 1.6:
			best = maxf(best, (1.0 - d + wob * 0.28) * minf(l[2], l[3]) * 0.3)
	if best > -1.5:
		best = minf(best, (_track.clearance(p) - (Track.WIDTH * 0.5 + SHORE + wob * 1.5)) * 0.6)
	# The river under the jump: straight where it passes the road, ragged further out.
	var away := absf(p.y - _river_z)
	var rag := wob * 3.0 * smoothstep(7.0, 14.0, away)
	var river := minf(minf(p.x - _river_x0 + rag, _river_x1 - p.x + rag), 17.0 - (p.y - _river_z))
	return maxf(best, river)
