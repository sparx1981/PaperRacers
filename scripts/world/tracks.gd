class_name Tracks
extends RefCounted
## The circuits, as data. scripts/world/track.gd turns one of these into a drivable lap.
##   verts     [x, z, corner radius]; the first straight runs along z = 0 toward +x
##   elev      [x, z, metres] height keys in lap order
##   jumps     take-off point, gap, ramp height and length, water below, and how far down the bottom is
##   barriers  [x, z, left side, right side]: each holds until the next one
##   ice       [x, z, side offset, half length, half width]: slippery patches on the road
##   snowmen   [x, z, side offset]: knocked to pieces by any car that touches one
##   igloos    [x, z, radius]
##   card      [[x, z], [x, z]]: from and to, where the road stands on a structure of folded card
##   mesas     [x, z, radius, height]: flat-topped rocks
##   flats     [x, z, radius]: level sand, kept clear of rocks
##   walls     [[x, z], [x, z]]: from and to, where a high card wall stands on the left of the road, for graffiti
##   mud       [[from], [to]]: stretches where the tarmac gives way to mud
##   hollows   [x, z, radius]: where fog collects
##   cliff     [[from], [to]]: a rock wall on the left of the road, with drawings on it
##   trunk     [[from], [to]]: a fallen tree the road runs through
##   canopy    [[from], [to]]: stretches where trees hang over the road
##   chalk     [x, z, picture, size]: graffiti on the road, by its place on the graffiti sheet
##   surface   "dirt" for a road that slides, throws up dust and takes ruts

const W := Track.WALL
const A := Track.ARMCO
const T := Track.TYRES
const O := Track.OPEN
const R := Track.RAIL
const S := Track.BANK
const D := Track.DROP
const F := Track.FENCE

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
			[162, 32, 1.2, 9.0, 3.0], [100, 57, -1.6, 10.0, 2.9], [168, 84, 1.8, 9.0, 2.9], [20, 108, -2.0, 12.0, 2.7], [-60, 134, -1.4, 10.0, 3.0],
			[34, 47, 1.6, 12.0, 3.0], [-36, 38, -1.2, 10.0, 3.2], [90, 0, 2.2, 11.0, 2.7],
		],
		"snowmen": [
			[58, 0, 6.3], [104, 0, -6.4], [132, 0, 6.2], [126, 40, -6.3], [108, 74, -6.3], [70, 108, 6.2], [2, 108, 6.3], [-40, 152, -6.4], [44, 152, 6.3],
			[78, 98, 6.2], [2, 48, -6.4], [-30, 32, 6.2],
			[46, 0, -9.6], [48.5, 0, -11.2], [61, 0, -10.4], [98, 0, -10.0], [101, 0, -11.6],
		],
		"igloos": [[53, 14, 2.9], [112, 16, 2.4], [-28, 130, 3.1]],
		"tunnel": [[146, 108], [98, 108]],
		"cabins": [[27, -17], [66, -17], [84, -18], [96, -16.5], [118, -17], [18, 17], [34, 18], [68, 17], [82, 18], [30, -30], [72, -32], [102, -31], [4, -19]],
	},
	# A figure of eight in the desert: under the card ramps, round behind the mesas, over them, up on to the
	# plateau, across the canyon and down through the rock arch.
	"canyon": {
		"name": "Red Canyon", "blurb": "Dusty bends, a jump over the track, a leap over the canyon and a rock arch.", "weather": "clear", "theme": "canyon", "surface": "dirt",
		"verts": [
			[160, 0, 17], [160, 46, 17], [62, 46, 15], [62, 137, 18], [118, 154, 40], [192, 132, 20], [190, 92, 19],
			[-10, 92, 17], [-10, 180, 19], [-88, 180, 19], [-72, 68, 34], [-94, 22, 20], [-84, 0, 15],
		],
		"elev": [
			[14, 0, 0.0], [138, 46, 0.0], [128, 46, 1.9], [118, 46, 0.2], [108, 46, 1.9], [97, 46, 0.0], [62, 112, 0.0], [84, 144, 1.8], [118, 152, 3.0], [152, 144, 1.6], [188, 124, 0.0], [160, 92, 0.0], [118, 92, 3.7], [78, 92, 3.7], [48, 92, 3.2],
			[36, 92, 3.0], [6, 92, 0.0], [-10, 114, 0.5], [-10, 121, 1.3], [-10, 145, 7.0], [-10, 158, 7.2], [-46, 180, 7.4], [-85, 158, 7.6], [-81, 128, 7.6], [-76, 98, 7.0], [-73, 78, 6.0], [-86, 40, 1.2], [-92, 14, 0.0],
		],
		"jumps": [
			{"at": [75, 92], "gap": 26.0, "ramp_h": 3.7, "ramp_len": 17.0, "water": false, "floor": 0.03},
			{"at": [-80.6, 128], "gap": 26.0, "ramp_h": 3.4, "ramp_len": 17.0, "water": false, "floor": -5.0, "gorge": true, "reach": [200, 44]},
		],
		"barriers": [
			[-66, 0, F, O], [2, 0, A, A], [82, 0, F, O], [122, 0, T, O], [150, 0, T, O], [160, 34, F, O], [146, 46, F, O], [128, 46, O, O], [84, 46, O, F], [70, 46, O, T],
			[62, 64, F, F], [62, 112, O, F], [62, 126, O, T], [86, 145, F, O], [112, 152, O, F], [150, 145, O, O], [172, 138, O, T], [186, 92, O, F], [150, 92, F, F],
			[4, 92, O, F], [0, 92, O, T], [-10, 116, F, O], [-10, 148, F, F], [-10, 166, T, F], [-30, 180, F, O], [-64, 180, T, O], [-87, 164, T, F],
			[-78, 104, D, F], [-74, 82, F, D], [-76, 62, F, O], [-88, 36, O, F], [-93, 18, O, T], [-80, 0, T, O],
		],
		"ice": [],
		"card": [[148, 92], [8, 92]],
		"mesas": [[-108, 58, 15, 14], [-50, 44, 13, 12], [110, 72, 11, 7], [126, 122, 12, 10], [20, 128, 17, 13], [-44, 130, 13, 12], [20, 58, 13, 9], [-28, 46, 14, 11], [214, 60, 20, 16], [214, 150, 22, 18], [90, 190, 26, 15], [30, 168, 14, 10]],
		"flats": [[20, -14, 13], [37, -14, 13], [53, -14, 13], [30, 14, 12], [34, 82, 10]],
		"arch": [-80, 52],
		"walls": [[[152, 0], [160, 34]], [[-10, 118], [-10, 158]]],
		"chalk": [[60, 0, 0, 9], [135, 92, 0, 9], [109, 92, 2, 8], [88, 46, 3, 8], [-10, 104, 11, 8], [-82, 152, 0, 9], [-86, 38, 1, 8]],
		"cabins": [[24, -16], [44, -16], [30, 15]],
	},
	# Deep woods: three humps off the line, a climb through the mud, a log ramp over the river, a hollow tree,
	# two more humps along the ridge and a plunge beside a rock wall back to the start.
	"forest": {
		"name": "Foggy Forest", "blurb": "Mud, a log ramp, a hollow tree and a plunge down the rock wall.", "weather": "fog", "theme": "forest",
		"verts": [
			[172, 0, 18], [172, 54, 17], [92, 50, 15], [92, 100, 16], [182, 106, 18], [182, 154, 18],
			[-30, 154, 20], [-22, 104, 18], [-114, 110, 20], [-114, 0, 20],
		],
		"elev": [
			[14, 0, 0.0], [58, 0, 0.0], [68, 0, 1.8], [78, 0, 0.1], [88, 0, 2.0], [98, 0, 0.1], [108, 0, 1.9], [119, 0, 0.0], [160, 1, 0.0],
			[172, 28, 0.6], [140, 53, 2.2], [92, 75, 4.2], [112, 101, 4.8], [146, 103, 10.0], [182, 130, 10.0], [92, 154, 9.6], [20, 154, 9.2],
			[-27, 130, 10.4], [-41, 105, 12.0], [-51, 106, 14.2], [-61, 106, 12.5], [-71, 107, 14.5], [-82, 108, 12.8], [-96, 109, 13.8],
			[-114, 90, 14.6], [-114, 84, 14.4], [-114, 52, 0.8], [-114, 40, 0.0], [-94, 0, 0.0],
		],
		"jumps": [
			{"at": [118, 154], "gap": 25.0, "ramp_h": 3.7, "ramp_len": 17.0, "water": true, "floor": 0.0, "gorge": true, "reach": [19, 9999], "logs": true},
		],
		"barriers": [
			[14, 0, A, A], [56, 0, F, O], [126, 0, T, F], [150, 0, T, O], [172, 30, T, O], [146, 53, F, O], [116, 51, O, T], [92, 64, O, T], [92, 78, O, F],
			[96, 97, O, T], [113, 101, F, F], [142, 103, O, F], [164, 105, T, O], [180, 142, T, O], [160, 154, F, F], [134, 154, A, A], [94, 154, O, F], [64, 154, F, F],
			[28, 154, O, F], [6, 154, T, O], [-28, 128, F, O], [-24, 116, O, T], [-44, 106, F, O], [-92, 109, T, F], [-114, 94, A, F], [-114, 46, T, O], [-108, 6, T, O], [-84, 0, F, O], [-30, 0, A, A],
		],
		"ice": [],
		"mud": [[[150, 54], [92, 84]], [[24, 154], [-25, 116]], [[-112, 14], [-50, 0]]],
		"hollows": [[105, 154, 30], [100, 60, 30], [-12, 142, 30], [-98, 12, 32], [172, 40, 22]],
		"cliff": [[-114, 91], [-114, 47]],
		"trunk": [[58, 154], [32, 154]],
		"canopy": [[[-44, 0], [-6, 0]], [[128, 0], [170, 20]], [[92, 66], [94, 92]], [[176, 112], [172, 152]], [[82, 154], [64, 154]], [[16, 154], [-20, 150]], [[-28, 124], [-36, 105]], [[-92, 108], [-110, 100]], [[-114, 38], [-114, 22]]],
		"flats": [[24, -17, 17], [54, -17, 14], [36, 16, 13]],
		"chalk": [[42, 0, 0, 9], [150, 0, 11, 8], [148, 103, 2, 8], [92, 90, 3, 8], [-114, 72, 0, 9], [-60, 0, 1, 8]],
		"cabins": [[24, -17], [52, -18], [36, 17], [-24, -17], [76, 134]],
	},
}


static func by_id(id: String) -> Dictionary:
	return LIST.get(id, LIST["lake"])
