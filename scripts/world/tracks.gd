class_name Tracks
extends RefCounted
## The circuits, as data. scripts/world/track.gd turns one of these into a drivable lap.
##   verts     [x, z, corner radius]; the first straight runs along z = 0 toward +x
##   elev      [x, z, metres] height keys in lap order
##   jumps     take-off point, gap, ramp height and length, water below, and how far down the bottom is
##   barriers  [x, z, left side, right side]: each holds until the next one
##   ice       [x, z, side offset, half length, half width]: slippery patches on the road

const W := Track.WALL
const A := Track.ARMCO
const T := Track.TYRES
const O := Track.OPEN
const R := Track.RAIL
const S := Track.BANK
const D := Track.DROP

const LIST := {
	"lake": {
		"name": "Autumn Lake", "blurb": "Golden woods, two big jumps and a bridge by the water.", "weather": "clear", "theme": "lake",
		"verts": [
			[0, 0, 10], [145, 0, 10], [145, 60, 10], [100, 60, 10], [100, 25, 10], [80, 25, 10], [80, 80, 10],
			[130, 80, 12], [130, 112, 12], [-36, 112, 12], [-36, 142, 12], [52, 142, 12], [52, 84, 11], [20, 84, 11],
			[0, 80, 9], [0, 60, 9], [-40, 44, 12], [-40, 0, 16],
		],
		"elev": [
			[14, 0, 0.0], [80, 50, 0.0], [118, 80, 0.5], [130, 104, 3.2], [100, 112, 4.0], [66, 112, 4.0], [38, 112, 2.2],
			[10, 112, 1.6], [-36, 128, 0.0], [-18, 142, 0.0], [12, 142, 3.4], [32, 142, 3.4], [52, 132, 0.0],
			[4, 68, 0.0], [-14, 55, 0.2], [-40, 34, 2.4], [-40, 16, 2.4], [-24, 0, 0.0],
		],
		"jumps": [
			{"at": [82, 0], "gap": 25.0, "ramp_h": 4.6, "ramp_len": 19.0, "water": true, "floor": 0.03},
			{"at": [65, 112], "gap": 26.0, "ramp_h": 3.0, "ramp_len": 16.0, "water": false, "floor": 0.03},
		],
		"barriers": [
			[14, 0, A, O], [118, 0, T, O], [145, 20, O, O], [135, 60, O, O], [100, 48, T, T],
			[80, 40, O, O], [92, 80, O, O], [130, 96, A, A], [40, 112, A, O], [-36, 124, O, O],
			[0, 142, A, A], [52, 130, A, A], [52, 100, O, O], [34, 84, O, O], [0, 72, O, O],
			[-26, 50, R, R], [-40, 12, O, O], [-24, 0, T, O],
		],
		"ice": [],
		"cabins": [[22, 61], [12, -18], [-64, 112], [162, 140]],
	},
	# Up the hairpins from the ski village, through the tunnel and under the timber bridge, round the top,
	# over the gorge, across the bridge and down in long sweeps.
	"pass": {
		"name": "Snowy Pass", "blurb": "Icy hairpins, a tunnel, a leap over the gorge and a long way down.", "weather": "snow", "theme": "mountain",
		"verts": [
			[0, 0, 14], [170, 0, 15], [170, 40, 15], [100, 40, 15], [100, 74, 15], [170, 74, 15], [170, 108, 15],
			[-62, 108, 17], [-62, 152, 17], [75, 152, 17], [75, 72, 26], [34, 44, 26], [-12, 50, 26], [-52, 30, 18], [-52, 0, 15],
		],
		"elev": [
			[14, 0, 0.0], [146, 0, 0.0], [170, 20, 0.8], [146, 40, 2.0], [100, 57, 4.4], [146, 74, 6.4], [170, 91, 8.0],
			[146, 108, 9.2], [96, 108, 10.2], [55, 108, 10.8], [0, 108, 12.0], [-44, 108, 13.0], [-62, 130, 14.6], [-40, 152, 16.0], [-6, 152, 16.6],
			[42, 152, 16.4], [75, 134, 17.6], [75, 92, 16.6], [66, 65, 13.6], [34, 47, 10.4], [-8, 49, 6.6], [-48, 28, 2.6], [-50, 8, 0.6], [-34, 0, 0.0],
		],
		"jumps": [
			{"at": [-2, 152], "gap": 25.0, "ramp_h": 3.6, "ramp_len": 17.0, "water": false, "floor": 2.0, "gorge": true},
		],
		"barriers": [
			[-20, 0, A, A], [60, 0, S, S], [140, 0, T, S], [170, 20, T, S], [150, 40, S, S], [112, 40, S, S], [100, 57, S, A], [116, 74, S, S],
			[140, 74, D, S], [156, 74, T, S], [170, 95, T, S], [150, 108, W, W], [92, 108, S, S], [58, 108, S, D], [22, 108, S, A], [-10, 108, S, D], [-40, 108, S, S],
			[-62, 126, A, S], [-46, 152, S, S], [32, 152, S, S], [75, 138, R, R], [75, 88, S, S], [68, 67, S, D], [48, 54, A, S], [10, 46, D, S], [-14, 50, S, S], [-48, 28, A, S], [-44, 0, S, A],
		],
		"ice": [
			[162, 32, 1.5, 6.0, 2.4], [100, 57, -2.0, 7.0, 2.2], [168, 84, 2.2, 6.0, 2.2], [20, 108, -2.4, 8.0, 2.0], [-60, 134, -1.8, 7.0, 2.4],
			[34, 47, 2.0, 8.0, 2.4], [-36, 38, -1.6, 7.0, 2.6], [90, 0, 2.6, 7.0, 2.0],
		],
		"tunnel": [[146, 108], [98, 108]],
		"cabins": [[27, -17], [66, -17], [84, -18], [96, -16.5], [118, -17], [18, 17], [34, 18], [68, 17], [82, 18], [30, -30], [72, -32], [102, -31], [4, -19]],
	},
}


static func by_id(id: String) -> Dictionary:
	return LIST.get(id, LIST["lake"])
