class_name Tracks
extends RefCounted
## The circuits, as data. scripts/world/track.gd turns one of these into a drivable lap.
##   verts     [x, z, corner radius]; the first straight runs along z = 0 toward +x
##   elev      [x, z, metres] height keys in lap order
##   jumps     take-off point, gap, ramp height and length, water below, and how far down the bottom is; "ease" (under 1)
##             where the bend before it keeps every car slow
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
##   night     true where the level is usually raced after dark
##   quays     [x0, z0, x1, z1]: the land, with open sea everywhere else
##   ship      [x0, z0, x1, z1, height]: the deck of the cargo ship the road runs along
##   paving    [what, [from], [to]]: "cobbles", "boards", "steel" or "boxes" (over the tops of containers)
##   sheds     [x, z, length, turn, sign]: warehouses, with a neon sign off the sign sheet or -1
##   yards     [x0, z0, x1, z1]: where containers are stacked, wherever there is room
##   boats     [model, x, z, turn, length]
##   cranes    [x, z, turn]: tall ones that stand still. `gantry` is [x, z] of the one that moves over the road
##   glows     [x, z, radius, colour]: light on the ground with no lamp post
##   dusk      true where the race starts at sunset and ends in the dark
##   river     [x, x further on, half width]: where a river crosses the map, from the first straight to the far side
##   metro     z of the railway on stilts. `police` is [x, z, x, z]: from and to, the side street they come down
##   surface   "dirt" for a road that slides, throws up dust and takes ruts
##   banked    [[from], [to], slope] each: a bend tilted like a bowl, its outside this many metres higher for every metre across.
##             Less than 0 where the road bends left. Paving "tar" is tarmac on a dirt track, "wash" sand under the sea's edge
##   bed       in a jump over water, how far down the land is cut below it (floor is the water itself)
##   mud_grip  how much grip is left on the "mud" stretches, which are sand at the beach

const W := Track.WALL
const A := Track.ARMCO
const T := Track.TYRES
const O := Track.OPEN
const R := Track.RAIL
const S := Track.BANK
const D := Track.DROP
const F := Track.FENCE

## The pages of the track book, five circuits on each.
const GROUPS := [
	["Countryside", ["lake", "forest", "lakes", "blossom", "mud"]],
	["Mountains", ["pass", "hill", "volcano", "quarry", "aurora"]],
	["Far shores", ["canyon", "beach", "greek", "jungle", "harbour"]],
	["Town and show", ["city", "stadium", "fair", "airfield", "desk"]],
]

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
			{"at": [82, 0], "gap": 29.0, "ramp_h": 4.6, "ramp_len": 19.0, "water": true, "floor": 0.03},
			{"at": [65, 112], "gap": 27.0, "ramp_h": 3.0, "ramp_len": 16.0, "water": false, "floor": 0.03},
		],
		"barriers": [
			[14, 0, A, O], [118, 0, T, O], [145, 20, O, O], [135, 60, O, O], [100, 48, T, T],
			[80, 40, O, O], [92, 80, O, O], [130, 96, A, A], [40, 112, A, O], [-36, 124, O, O],
			[0, 142, A, A], [52, 130, A, A], [52, 100, O, O], [34, 84, O, O], [0, 72, O, O],
			[-26, 50, R, R], [-40, 12, O, O], [-24, 0, T, O],
		],
		"heaps": [[128, 2.5, 1.9], [150, -3.0, 2.2], [188, 1.5, 1.7], [222, 3.5, 2.0], [262, -2.5, 2.3], [300, 2.0, 1.8], [338, -3.5, 2.1], [352, 0.5, 1.5], [394, 3.0, 2.2], [520, -2.0, 2.2], [556, 2.8, 1.9], [598, -3.0, 2.0], [612, 1.0, 1.6], [655, 2.2, 2.3], [700, -2.8, 2.0], [748, 3.0, 1.8], [790, -1.5, 2.3], [836, 2.5, 2.0], [872, -3.0, 1.8]],      # raked-up leaves: distance round, how far left, how wide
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
			{"at": [-2, 152], "gap": 26.0, "ramp_h": 3.6, "ramp_len": 17.0, "water": false, "floor": 2.0, "gorge": true},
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
			{"at": [75, 92], "gap": 28.0, "ramp_h": 3.7, "ramp_len": 17.0, "water": false, "floor": 0.03},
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
			[160, 0, 44], [236, 14, 23], [230, 58, 22], [108, 62, 18], [108, 100, 18], [246, 122, 19], [240, 166, 20], [188, 154, 40], [-16, 154, 40], [-58, 200, 30], [-114, 196, 30], [-114, 0, 24],
		],
		"elev": [
			[14, 0, 0.0], [58, 0, 0.0], [68, 0, 1.8], [78, 0, 0.1], [88, 0, 2.0], [98, 0, 0.1], [108, 0, 1.9], [119, 0, 0.0], [156, 0, 0.0],
			[210, 9, 1.6], [200, 59, 1.4], [188, 59, 3.4], [176, 60, 1.8], [150, 61, 3.8], [108, 80, 5.2], [146, 106, 5.2], [184, 112, 10.4], [226, 118, 11.0], [236, 160, 10.6], [188, 154, 10.0], [150, 154, 9.8], [92, 154, 9.6], [20, 154, 9.2],
			[-20, 158, 10.0], [-54, 188, 12.4], [-88, 196, 13.4], [-114, 173, 12.6], [-114, 163, 15.0], [-114, 152, 12.8], [-114, 141, 15.2], [-114, 129, 13.0], [-114, 112, 14.2],
			[-114, 90, 14.6], [-114, 84, 14.4], [-114, 52, 0.8], [-114, 40, 0.0], [-90, 0, 0.0],
		],
		"jumps": [
			{"at": [118, 154], "gap": 27.0, "ramp_h": 3.7, "ramp_len": 17.0, "water": true, "floor": 0.0, "gorge": true, "reach": [19, 9999], "logs": true},
		],
		"barriers": [
			[14, 0, A, A], [56, 0, F, O], [126, 0, O, F], [176, 3, O, O], [216, 10, T, O], [214, 58, F, O], [150, 60, O, F], [124, 62, O, T], [120, 101, O, F], [160, 109, F, F], [196, 114, O, F], [230, 120, T, O], [214, 160, F, F], [134, 154, A, A], [94, 154, O, F], [64, 154, F, F],
			[28, 154, O, F], [2, 154, O, T], [-34, 174, F, O], [-62, 196, T, F], [-104, 190, T, O], [-114, 162, F, O], [-114, 118, O, F], [-114, 94, A, F], [-114, 46, T, O], [-108, 6, T, O], [-84, 0, F, O], [-30, 0, A, A],
		],
		"ice": [],
		"mud": [[[176, 60], [140, 105]], [[20, 154], [-52, 188]], [[-112, 14], [-50, 0]]],
		"hollows": [[105, 154, 30], [130, 80, 34], [-46, 180, 32], [-98, 12, 32], [236, 130, 26]],
		"cliff": [[-114, 91], [-114, 47]],
		"trunk": [[58, 154], [32, 154]],
		"canopy": [[[-44, 0], [-6, 0]], [[128, 0], [200, 7]], [[136, 61], [128, 103]], [[228, 119], [226, 162]], [[82, 154], [64, 154]], [[16, 154], [-30, 170]], [[-46, 184], [-92, 196]], [[-114, 38], [-114, 22]]],
		"flats": [[24, -17, 17], [54, -17, 14], [36, 16, 13]],
		"chalk": [[42, 0, 0, 9], [150, 0, 11, 8], [180, 112, 2, 8], [160, 60, 3, 8], [-114, 72, 0, 9], [-60, 0, 1, 8]],
		"cabins": [[24, -17], [52, -18], [36, 17], [-24, -17], [168, 84]],
	},
	# Along the quay under the crane, up the cobbled street, over the containers and through the yard, along the
	# deck of a ship and off its bow, round the pier and over the harbour mouth.
	"harbour": {
		"name": "Rainy Harbour", "blurb": "Wet cobbles, a pier, a crane overhead and a leap off a cargo ship.", "weather": "rain", "night": true, "theme": "harbour",
		"verts": [
			[190, 0, 17], [190, 50, 16], [60, 50, 15], [60, 84, 13], [104, 84, 13], [104, 114, 13], [190, 114, 17], [190, 172, 18],
			[-30, 172, 18], [-30, 132, 17], [-110, 132, 18], [-110, 0, 19],
		],
		"elev": [
			[14, 0, 0.0], [152, 50, 0.0], [133, 50, 5.2], [114, 50, 5.2], [105, 50, 2.6], [96, 50, 2.6], [84, 50, 0.0],
			[122, 114, 0.0], [134, 114, 2.6], [145, 114, 2.6], [158, 114, 0.0], [171, 172, 0.0], [150, 172, 4.6], [73, 172, 4.6], [50, 172, 0.0],
			[-60, 132, 0.0], [-100, 0, 0.0],
		],
		"jumps": [
			{"at": [74, 172], "gap": 29.0, "ramp_h": 2.2, "ramp_len": 14.0, "water": true, "floor": -3.0},
			{"at": [-110, 84], "ease": 0.95, "gap": 26.0, "ramp_h": 3.2, "ramp_len": 16.0, "water": true, "floor": -3.0},
		],
		"barriers": [
			[14, 0, A, A], [62, 0, A, O], [96, 0, W, W], [130, 0, T, W], [186, 4, T, W], [190, 30, W, W], [152, 50, A, A], [82, 50, T, T],
			[60, 62, W, O], [74, 84, W, T], [100, 86, T, W], [118, 114, A, A], [160, 114, T, O], [190, 136, D, A], [190, 152, T, A], [172, 172, A, A],
			[44, 172, A, O], [-8, 172, T, T], [-30, 153, D, T], [-30, 148, D, F], [-34, 138, F, F], [-54, 132, F, D], [-76, 132, D, F], [-90, 132, A, T],
			[-110, 113, A, A], [-110, 46, A, D], [-110, 28, T, T], [-88, 0, A, O], [-34, 0, A, A],
		],
		"ice": [],
		"cabins": [],
		"quays": [[-140, -26, 214, 22], [40, 22, 214, 134], [158, 134, 196.9, 198], [-36.9, 150, 47.5, 198], [-140, 83.5, -92, 152], [-140, 22, -103.1, 58.5]],
		"ship": [74, 157, 152, 187, 4.4],
		"paving": [["cobbles", [186, 4], [152, 50]], ["boxes", [152, 50], [84, 50]], ["boxes", [122, 114], [158, 114]], ["steel", [171, 172], [74, 172]], ["boards", [-30, 150], [-92, 132]]],
		"sheds": [[16, -18, 20, 0, 0], [42, -18, 18, 0, -1], [68, -18, 20, 0, 1], [146, -18, 22, 0, 4], [174, -18, 18, 0, -1], [207, 12, 20, -90, 2], [207, 38, 20, -90, 7], [156, 27, 24, 180, 5],
			[-20, -18, 18, 0, 3], [-52, -18, 20, 0, -1], [-130, 40, 18, 90, -1], [-126, 14, 16, 90, -1], [20, 190, 20, 180, 1], [-130, 122, 18, 90, 0], [184, 190, 18, 180, -1]],
		"yards": [[41, 24, 182, 133], [2, 151, 46, 164], [159, 136, 182, 164], [-138, 84, -118, 110]],
		"boats": [["trawler", 14, 26.5, 0.05, 11], ["trawler", -34, 27, 3.1, 10], ["tug", 104, 149, 0.12, 14], ["trawler", -64, 143.5, 0.1, 11], ["tug", -88, 71, 0.6, 13], ["trawler", 24, 144, 0.2, 10], ["tug", 60, 148, 2.8, 11], ["trawler", 150, -31.5, 0.04, 11], ["tug", 40, -32, 3.1, 13], ["trawler", 35.5, 60, 1.6, 10], ["trawler", 35.5, 96, 1.5, 11]],
		"cranes": [[168, 142, -0.95], [-6, 154, 2.9], [-128, 92, -1.6], [-86, 18, 0.2], [207, 74, 1.5]],
		"gantry": [113, 0],
		"lighthouse": [-70, 107],
		"glows": [[140, 50, 16, "#ffcf8a"], [116, 50, 16, "#ffcf8a"], [94, 50, 13, "#ffcf8a"], [140, 114, 17, "#ffcf8a"], [113, 0, 14, "#8a7a5a"],
			[146, 172, 15, "#bfe0ff"], [124, 172, 17, "#ffd9a0"], [100, 172, 17, "#bfe0ff"], [80, 172, 13, "#ffb060"], [38, 172, 15, "#ffcf8a"],
			[-31, 146, 12, "#ffbe72"], [-46, 134, 12, "#ffbe72"], [-66, 132, 12, "#ffbe72"], [-86, 132, 12, "#ffbe72"], [-110, 52, 15, "#ffcf8a"]],
		"chalk": [],
	},
	# Out of the country over the opening bridge, through the suburbs and the avenue, up over the rooftops, down the
	# neon street into the underpass, then back over it all on the raised motorway and out of town again.
	"city": {
		"name": "City Run", "blurb": "Chase the sunset over an opening bridge and into the neon.", "weather": "clear", "dusk": true, "theme": "city",
		"verts": [
			[170, 0, 16], [170, 40, 13], [250, 40, 15], [250, 84, 14], [118, 84, 14], [118, 130, 14], [262, 130, 17], [262, 176, 17],
			[212, 176, 16], [212, 107, 15], [-50, 107, 18], [-50, 0, 18],
		],
		"elev": [
			[14, 0, 0.0], [235, 84, 0.0], [212, 84, 6.5], [152, 84, 6.5], [128, 84, 0.0], [134, 130, 0.0], [158, 130, -4.2], [194, 130, -4.2],
			[222, 130, 0.0], [262, 152, 0.0], [212, 160, 6.5], [52, 107, 6.5], [35, 107, 3.4], [25, 107, 3.4], [8, 107, 0.0], [-50, 60, 0.0],
		],
		"jumps": [
			{"at": [78, 0], "gap": 27.0, "ramp_h": 3.6, "ramp_len": 17.0, "water": true, "floor": -3.0},
			{"at": [195, 84], "ease": 0.85, "gap": 22.0, "ramp_h": 2.4, "ramp_len": 13.0, "water": false, "floor": 0.03},
		],
		"barriers": [
			[14, 0, F, O], [58, 0, A, A], [106, 0, O, A], [146, 0, T, W], [170, 22, W, T], [186, 40, A, O], [230, 40, T, W], [250, 56, A, A],
			[250, 72, T, W], [235, 84, A, A], [130, 84, W, T], [118, 100, A, A], [118, 114, W, T], [134, 130, A, A], [152, 130, W, W], [198, 130, A, A],
			[224, 130, O, A], [244, 130, T, W], [262, 150, R, R], [16, 107, F, O], [-28, 107, T, O], [-50, 86, O, F], [-50, 26, T, O], [-30, 0, A, F],
		],
		"ice": [],
		"cabins": [],
		"tunnel": [[158, 130], [194, 130]],
		"card": [[235, 84], [128, 84]],
		"paving": [["roof", [235, 84], [128, 84]], ["deck", [262, 150], [16, 107]]],
		"river": [91, 73, 13],
		"metro": 62,
		"police": [214, -44, 214, 27],
		"chalk": [],
	},
	# Past the main stand, flat out round the bowl, under the flyover and over a row of parked cars, up the card ramp to
	# leap the track itself with the big screen dead ahead, then the back straight and the whoops.
	"stadium": {
		"name": "Thunder Stadium", "blurb": "A banked bowl, a leap over parked cars and another over the track.", "weather": "clear", "night": true, "theme": "stadium", "surface": "dirt",
		"verts": [
			[172, 0, 50], [172, 100, 50], [-40, 100, 30], [-40, 36, 30], [70, 36, 14], [70, 158, 15],
			[20, 158, 13], [20, 132, 13], [-28, 132, 13], [-28, 158, 13], [-74, 158, 17], [-74, 0, 17],
		],
		"elev": [
			[14, 0, 0.0], [6, 36, 0.0], [48, 36, 3.4], [70, 54, 3.4], [70, 116, 3.4], [70, 140, 0.0],
			[-74, 138, 0.0], [-74, 128, 1.8], [-74, 118, 0.1], [-74, 108, 1.9], [-74, 98, 0.1], [-74, 88, 1.8], [-74, 77, 0.0], [-60, 0, 0.0],
		],
		"jumps": [
			{"at": [36, 100], "gap": 24.0, "ramp_h": 3.2, "ramp_len": 16.0, "water": false, "floor": 0.03},
			{"at": [70, 87], "ease": 0.96, "gap": 28.0, "ramp_h": 3.6, "ramp_len": 15.0, "water": false, "floor": 0.03},
		],
		"barriers": [
			[-60, 0, W, O], [2, 0, W, A], [60, 0, W, O], [118, 0, W, F], [172, 50, W, F], [128, 100, F, O], [84, 100, F, F], [60, 100, A, A], [8, 100, O, O], [-12, 100, T, O],
			[-12, 36, O, O], [8, 36, F, F], [70, 138, T, F], [50, 158, O, O], [30, 158, T, T], [4, 132, F, O], [-26, 138, T, T], [-46, 158, W, O],
			[-62, 158, T, O], [-74, 138, F, F], [-74, 58, O, O], [-74, 20, T, O],
		],
		"ice": [],
		"cabins": [],
		"card": [[8, 36], [70, 140]],
		"banked": [[[116, 0], [116, 100], 0.42]],
		"paving": [["tar", [-56, 0], [11.6, 0]], ["tar", [12, 0], [118, 0]]],
		"mud": [[[-14, 100], [-14, 36]], [[-20, 132], [-46, 158]]],
		"mud_grip": 0.80,
		"glows": [],
		"chalk": [[58, 0, 0, 9], [96, 100, 2, 8], [-74, 40, 11, 8], [44, 158, 3, 8]],
	},
	# Along the promenade, down to the sand and over the dunes, out along the fairground pier and off the end of it to
	# the breakwater, then back through the edge of the waves.
	"beach": {
		"name": "Beach Side", "blurb": "Dunes, a funfair on the pier, a leap over the sea and a splash through the waves.", "weather": "clear", "theme": "beach",
		"verts": [
			[64, 0, 26], [88, -20, 26], [234, -20, 18], [234, 54, 18], [128, 54, 16], [128, 192, 15], [0, 192, 17], [0, 98, 16], [-104, 98, 18], [-104, 0, 18],
		],
		"elev": [
			[14, 0, 0.0], [234, 20, 0.0], [214, 54, 0.0], [204, 54, 1.9], [194, 54, 0.1], [184, 54, 2.0], [174, 54, 0.1], [164, 54, 1.9], [153, 54, 0.0], [128, 74, 0.0],
			[128, 90, 0.7], [0, 170, 0.7], [0, 118, -2.9], [-90, 98, -2.92], [-104, 84, -2.6], [-104, 40, 0.0],
		],
		"jumps": [
			{"at": [71, 192], "gap": 26.0, "ramp_h": 3.2, "ramp_len": 16.0, "water": true, "floor": -3.0},
		],
		"barriers": [
			[-84, 0, A, O], [-6, 0, A, A], [52, 0, A, O], [92, -20, A, O], [206, -20, T, O], [234, 4, T, O], [222, 54, O, O], [150, 54, O, T], [128, 72, F, O],
			[128, 84, R, R], [44, 192, A, A], [22, 192, T, A], [0, 170, A, D], [0, 152, A, A], [0, 118, O, T], [-18, 98, O, O], [-82, 98, T, O], [-104, 78, O, O], [-104, 22, T, O],
		],
		"ice": [],
		"cabins": [],
		"paving": [["wash", [-12, 98], [-92, 98]]],
		"mud": [[[234, 26], [128, 80]], [[-104, 84], [-104, 34]]],
		"mud_grip": 0.82,
		"chalk": [[70, -4, 2, 8], [150, -20, 0, 9], [128, 116, 11, 8]],
	},
	# Hairpins up the moor into the cloud, round the summit tower, then one long way down with two great leaps.
	"hill": {
		"name": "Hill Climb", "blurb": "Hairpins up into the cloud, a summit tower and one long, flying way down.", "weather": "fog", "theme": "hill",
		"verts": [
			[-62, 0, 18], [140, 0, 14], [140, 28, 13.9], [30, 28, 13.9], [30, 56, 13.9], [130, 56, 13.9], [130, 84, 13.9], [30, 84, 13.9],
			[30, 112, 13.9], [134, 112, 17], [134, 154, 19], [-18, 154, 24], [-62, 118, 24],
		],
		"elev": [
			[14, 0, 0.0], [100, 0, 0.6], [140, 14, 3.0], [104, 28, 6.2], [50, 28, 8.4], [30, 42, 10.6], [56, 56, 13.6], [108, 56, 16.0], [130, 70, 18.2],
			[104, 84, 21.0], [50, 84, 23.4], [30, 98, 25.4], [60, 112, 28.4], [112, 112, 30.6], [134, 132, 32.6], [104, 154, 33.6], [62, 154, 33.6], [30, 154, 30.0],
			[-10, 154, 27.4], [-52, 126, 23.6], [-62, 88, 21.2], [-62, 60, 16.4], [-62, 40, 11.4], [-62, 30, 10.8], [-62, 12, 6.0], [-40, 0, 1.0], [-20, 0, 0.0],
		],
		"jumps": [
			{"at": [60, 154], "gap": 26.0, "ramp_h": 2.4, "ramp_len": 15.0, "water": false, "floor": 24.0, "gorge": true, "reach": [40, 26]},
			{"at": [-62, 86], "gap": 23.0, "ramp_h": 2.6, "ramp_len": 15.0, "water": false, "floor": 11.0, "gorge": true, "reach": [30, 60]},
		],
		"barriers": [
			[-40, 0, W, O], [2, 0, W, W], [66, 0, O, O], [118, 0, T, W], [138, 24, W, O], [112, 28, O, W], [54, 28, W, T], [34, 34, O, T], [54, 56, W, D], [108, 56, O, W],
			[130, 66, T, W], [112, 84, D, W], [56, 84, O, W], [34, 90, W, T], [50, 112, W, D], [110, 112, W, O], [134, 124, T, W], [116, 154, O, W], [84, 154, F, F],
			[34, 154, O, D], [-6, 154, A, D], [-50, 128, W, D], [-62, 108, F, F], [-62, 66, D, O], [-62, 30, O, W], [-56, 4, T, W],
		],
		"ice": [],
		"cabins": [[10, -15], [96, -14]],
		"hollows": [[80, 98, 46], [110, 150, 44], [0, 152, 40], [-60, 110, 34], [60, 70, 30]],
		"chalk": [[66, 0, 0, 9], [90, 28, 2, 8], [80, 56, 11, 8], [76, 84, 3, 8], [84, 112, 8, 8], [-62, 58, 1, 8]],
	},
	# Along the harbour wall, up through the white village, round the cliff edge and over the cove.
	"greek": {
		"name": "Greek Cliffs", "blurb": "White lanes, blue domes, sheer cliffs and a leap over the cove.", "weather": "clear", "theme": "greek",
		"verts": [
			[-62, 0, 16], [128, 0, 18], [170, 38, 22], [170, 112, 22], [122, 154, 24], [-46, 154, 19], [-46, 114, 14], [62, 114, 14], [62, 78, 13], [-10, 78, 13], [-10, 42, 14], [-62, 42, 15],
		],
		"elev": [
			[14, 0, 0.0], [104, 0, 0.2], [164, 34, 6.0], [170, 62, 9.0], [170, 80, 12.6], [160, 122, 15.0], [126, 150, 17.0], [88, 154, 18.0], [62, 154, 16.0], [34, 154, 14.8], [16, 154, 17.0], [-2, 154, 14.8], [-30, 154, 16.0],
			[-46, 134, 15.0], [-24, 114, 13.4], [6, 114, 13.4], [32, 114, 11.0], [62, 96, 9.4], [40, 78, 8.6], [14, 78, 6.6], [-10, 60, 5.0], [-34, 42, 3.4], [-62, 24, 1.0], [-50, 0, 0.0],
		],
		"jumps": [
			{"at": [86, 154], "gap": 26.0, "ramp_h": 3.1, "ramp_len": 16.0, "water": true, "floor": -2.4, "bed": -5.0, "gorge": true, "reach": [30, 200]},
			{"at": [2, 114], "gap": 25.0, "ramp_h": 2.6, "ramp_len": 14.0, "water": false, "floor": 8.4, "gorge": true, "reach": [11, 12]},
		],
		"barriers": [
			[-40, 0, D, A], [-6, 0, W, W], [70, 0, D, O], [110, 0, W, W], [160, 28, W, W], [170, 56, D, W], [170, 104, W, O], [150, 132, D, O], [104, 154, W, F],
			[56, 154, W, F], [34, 154, W, O], [-24, 154, T, W], [-46, 140, W, W], [-34, 114, W, W], [46, 114, W, T], [62, 104, O, W], [50, 78, W, O], [0, 78, W, W],
			[-10, 66, T, W], [-24, 42, O, W], [-56, 36, W, T], [-62, 20, W, D], [-54, 0, D, W],
		],
		"ice": [],
		"cabins": [],
		"paving": [["cobbles", [-44, 126], [62, 92]], ["cobbles", [-12, 0], [40, 0]]],
		"chalk": [[80, 0, 0, 9], [170, 92, 2, 8], [30, 154, 11, 8], [24, 78, 3, 8]],
	},
	# Past the poplars and over the top by the vineyards, round the lake and back across the old stone bridge.
	"lakes": {
		"name": "French Lakes", "blurb": "Poplar avenues, vineyards, a chateau and a broken stone bridge over the lake.", "weather": "clear", "theme": "lakes",
		"verts": [
			[-62, 0, 29], [128, 0, 60], [236, 44, 52], [206, 128, 70], [232, 204, 38], [130, 222, 60], [20, 196, 56], [-48, 166, 30], [-30, 118, 24], [136, 118, 30], [136, 60, 24], [-62, 60, 29],
		],
		"elev": [
			[14, 0, 0.0], [110, 0, 0.0], [190, 26, 1.8], [222, 66, 3.6], [214, 88, 6.8], [211, 104, 4.2], [212, 120, 7.6], [216, 142, 4.8], [226, 180, 7.4], [190, 212, 8.8], [130, 220, 6.4], [70, 208, 3.2], [0, 188, 3.0], [-40, 160, 1.8], [-34, 134, 1.0],
			[6, 118, 0.8], [40, 118, 3.4], [74, 118, 3.4], [106, 118, 1.2], [136, 100, 1.2], [130, 64, 2.0], [96, 60, 2.4], [70, 60, 1.6], [40, 60, 0.8], [10, 60, 2.6], [-10, 60, 1.0], [-60, 40, 0.4], [-34, 0, 0.0],
		],
		"jumps": [
			{"at": [46, 118], "gap": 24.0, "ramp_h": 3.0, "ramp_len": 15.0, "water": true, "floor": -1.0},
			{"at": [84, 60], "gap": 23.0, "ramp_h": 2.8, "ramp_len": 14.0, "water": true, "floor": -1.0, "bed": -3.0, "gorge": true, "reach": [15, 200]},
		],
		"barriers": [
			[-30, 0, W, O], [0, 0, A, A], [62, 0, O, O], [130, 6, O, W], [196, 30, T, O], [222, 62, O, O], [212, 98, F, F], [214, 136, O, O], [228, 184, T, F], [200, 208, T, O], [140, 218, O, O], [70, 208, A, O], [10, 192, O, A], [-36, 166, T, O], [-38, 138, F, O],
			[-16, 118, W, W], [12, 118, R, R], [106, 118, W, W], [134, 104, O, T], [136, 76, F, T], [108, 60, W, W], [54, 60, O, O], [-20, 60, F, O], [-50, 54, O, T], [-56, 14, O, T],
		],
		"ice": [],
		"cabins": [],
		"paving": [["cobbles", [-34, 130], [10, 118]], ["pont", [12, 118], [106, 118]], ["cobbles", [-4, 0], [34, 0]]],
		"chalk": [[70, 0, 0, 9], [220, 66, 2, 8], [100, 214, 11, 8], [-30, 60, 3, 8]],
	},
	# Whoops, table-tops, a flyover and two mud holes, all inside a bank of shouting people.
	"mud": {
		"name": "Mud Bowl", "blurb": "Whoops, table-tops and deep, deep mud under the floodlights.", "weather": "rain", "theme": "mud", "surface": "dirt",
		"verts": [
			[-46, 0, 16], [172, 0, 17], [172, 37, 16], [72, 37, 14], [72, 108, 15], [172, 108, 16], [172, 73, 15], [0, 73, 14], [0, 108, 15], [-46, 108, 18],
		],
		"elev": [
			[14, 0, 0.0], [62, 0, 0.0], [70, 0, 1.5], [78, 0, 0.0], [86, 0, 1.6], [94, 0, 0.0], [102, 0, 1.7], [110, 0, 0.0], [172, 20, 0.0], [150, 37, 0.0], [138, 37, 3.0], [126, 37, 3.0], [112, 37, 0.0],
			[72, 50, 0.0], [72, 92, 0.0], [92, 108, 0.0], [104, 108, 3.4], [126, 108, 3.4], [140, 108, 0.0], [172, 90, 0.0], [150, 73, 0.0], [118, 73, 3.4], [86, 73, 3.8], [60, 73, 3.4], [50, 73, 3.0], [20, 73, 0.0],
			[-46, 92, 0.0], [-46, 78, 1.6], [-46, 68, 0.1], [-46, 56, 1.8], [-46, 44, 0.0], [-46, 14, 0.0],
		],
		"jumps": [
			{"at": [86, 73], "gap": 28.0, "ramp_h": 3.6, "ramp_len": 17.0, "water": false, "floor": 0.03},
		],
		"barriers": [
			[-28, 0, W, O], [2, 0, W, A], [60, 0, W, O], [152, 0, W, T], [172, 26, W, O], [146, 37, F, O], [100, 37, O, F], [76, 40, T, O], [72, 54, F, F], [72, 94, O, T], [90, 108, F, W], [148, 108, O, W],
			[172, 98, O, T], [150, 73, O, F], [120, 73, F, F], [44, 73, O, O], [8, 76, O, T], [0, 94, T, F], [-24, 108, O, W], [-46, 96, O, W], [-46, 40, O, W], [-46, 12, T, W],
		],
		"ice": [],
		"cabins": [],
		"card": [[126, 73], [46, 73]],
		"mud": [[[172, 14], [150, 37]], [[34, 73], [0, 98]], [[-46, 40], [-46, 12]]],
		"mud_grip": 0.78,
		"chalk": [],
	},
	# Along the river, up the temple steps, across the rope bridge, over the gorge and behind the falling water.
	"jungle": {
		"name": "Jungle Temple", "blurb": "A rope bridge, a gorge, lost ruins and a road behind the waterfall.", "weather": "rain", "theme": "jungle",
		"verts": [
			[134, 0, 30], [178, -40, 30], [238, -24, 32], [250, 46, 34], [196, 84, 28], [232, 140, 28], [190, 176, 30], [150, 154, 24],
			[20, 154, 44], [-30, 188, 30], [-84, 160, 32], [-58, 108, 26], [133, 108, 26], [133, 54, 26], [-36, 54, 40], [-78, 84, 28], [-112, 26, 30], [-88, 0, 20],
		],
		"elev": [
			[14, 0, 0.0], [112, 0, 0.6], [160, -24, 3.0], [206, -34, 5.8], [240, -10, 4.2], [248, 40, 6.4], [214, 72, 9.8], [206, 96, 8.4], [226, 130, 11.0], [206, 164, 12.4], [160, 158, 11.6], [130, 154, 11.0], [96, 154, 10.0], [76, 154, 9.2], [56, 154, 10.0], [10, 158, 11.6], [-30, 182, 14.0], [-70, 168, 12.6], [-72, 134, 10.6], [-44, 108, 9.8],
			[4, 108, 9.6], [48, 108, 9.6], [80, 108, 7.0], [126, 102, 5.4], [133, 80, 4.2], [112, 54, 3.0], [50, 54, 2.6], [30, 54, 1.0], [10, 54, 3.2], [-10, 54, 1.0], [-44, 60, 2.2], [-76, 78, 2.8], [-104, 40, 1.0], [-84, 0, 0.0],
		],
		"jumps": [
			{"at": [52, 108], "gap": 26.0, "ramp_h": 2.9, "ramp_len": 15.0, "water": true, "floor": -1.6, "bed": -4.0, "gorge": true, "reach": [44, 60]},
		],
		"barriers": [
			[-70, 0, F, O], [0, 0, W, A], [60, 0, O, F], [130, 0, O, T], [168, -30, T, O], [226, -26, T, O], [246, 30, O, W], [218, 70, W, T], [204, 98, O, T], [228, 136, T, O], [194, 168, O, F], [150, 154, F, F], [98, 154, R, R], [54, 154, W, W], [14, 156, O, F],
			[-20, 178, T, O], [-70, 166, T, O], [-68, 124, F, O], [4, 108, W, W], [80, 108, F, F], [124, 104, O, T], [133, 82, O, W], [114, 54, F, W], [92, 54, D, W], [54, 54, F, W], [36, 54, O, O], [-30, 54, F, O], [-62, 72, O, T], [-92, 60, T, O], [-108, 24, T, F], [-84, 0, F, F],
		],
		"ice": [],
		"cabins": [],
		"paving": [["flags", [240, 56], [222, 152]], ["flags", [-60, 112], [46, 108]]],
		"mud": [[[146, -10], [200, -34]], [[34, 54], [-72, 80]]],
		"chalk": [],
	},
	# Up the black flank of the volcano, over three rivers of fire and back down through the ash.
	"volcano": {
		"name": "Volcano", "blurb": "Black rock, falling ash and three leaps over rivers of fire.", "weather": "clear", "theme": "volcano", "surface": "dirt", "dusk": true,
		"verts": [
			[-52, 0, 18], [150, 0, 20], [188, 38, 24], [188, 142, 24], [142, 184, 24], [-22, 184, 24], [-64, 150, 22], [-64, 104, 15], [-12, 104, 15], [-12, 54, 15], [-52, 54, 15],
		],
		"elev": [
			[14, 0, 0.0], [84, 0, 0.6], [108, 0, 0.6], [150, 4, 1.4], [186, 40, 4.0], [188, 72, 8.0], [188, 96, 8.4], [188, 122, 10.0], [172, 160, 13.4], [138, 184, 16.0], [106, 184, 17.4], [94, 184, 17.6], [66, 184, 15.0], [44, 184, 13.0], [32, 184, 15.0], [18, 184, 12.6],
			[-22, 180, 11.4], [-60, 152, 9.4], [-64, 122, 8.0], [-40, 104, 7.0], [-12, 92, 6.0], [-12, 66, 4.0], [-34, 54, 2.6], [-52, 36, 1.0], [-42, 0, 0.0],
		],
		"jumps": [
			{"at": [84, 0], "gap": 26.0, "ramp_h": 3.4, "ramp_len": 16.0, "water": true, "floor": -1.4, "bed": -3.0, "gorge": true, "reach": [44, 60]},
			{"at": [188, 72], "gap": 24.0, "ramp_h": 3.0, "ramp_len": 15.0, "water": true, "floor": 3.0, "bed": 1.6, "gorge": true, "reach": [60, 70]},
			{"at": [94, 184], "gap": 27.0, "ramp_h": 2.6, "ramp_len": 15.0, "water": true, "floor": 10.0, "bed": 8.6, "gorge": true, "reach": [70, 40]},
		],
		"barriers": [
			[-36, 0, O, O], [2, 0, A, A], [58, 0, W, W], [116, 0, O, O], [166, 14, T, O], [188, 48, W, W], [188, 104, O, W], [178, 154, T, O], [146, 184, O, W], [120, 184, W, W], [58, 184, D, O], [4, 184, O, O], [-40, 172, T, O], [-64, 134, D, F],
			[-58, 108, O, T], [-30, 104, F, O], [-12, 96, T, O], [-12, 80, O, W], [-20, 54, O, T], [-46, 54, O, T], [-52, 34, O, W], [-46, 2, T, W],
		],
		"ice": [],
		"cabins": [],
		"glows": [],
		"chalk": [],
	},
	# In and out of the terraces under cherry blossom, by red gates and arched bridges.
	"blossom": {
		"name": "Blossom Valley", "blurb": "Cherry trees, red gates, paper lanterns and arched bridges.", "weather": "clear", "theme": "blossom",
		"verts": [
			[-60, 0, 32], [130, 0, 40], [178, -26, 34], [238, -2, 26], [226, 56, 28], [96, 56, 38], [96, 132, 38], [196, 132, 30], [240, 162, 25], [206, 199, 25], [150, 166, 34],
			[-50, 166, 22.5], [-50, 120, 22.5], [58, 120, 26], [58, 66, 26], [-60, 66, 32],
		],
		"elev": [
			[14, 0, 0.0], [110, 0, 0.0], [176, -22, 2.8], [226, 0, 3.4], [224, 44, 2.6], [192, 56, 2.0], [174, 56, 4.4], [156, 56, 2.4], [112, 62, 3.4], [96, 94, 4.6], [128, 132, 5.8], [180, 132, 7.0], [230, 158, 9.6], [208, 190, 10.8], [170, 176, 9.8], [146, 166, 9.0], [128, 166, 7.0], [106, 166, 7.0], [94, 166, 6.8], [64, 166, 5.4], [30, 166, 4.0], [14, 166, 3.4], [2, 166, 5.6], [-10, 166, 3.4], [-30, 166, 4.0],
			[-50, 142, 3.6], [-20, 120, 2.6], [-8, 120, 2.4], [4, 120, 4.8], [16, 120, 2.4], [32, 120, 2.4], [58, 92, 1.8], [32, 66, 1.4], [16, 66, 1.2], [4, 66, 3.6], [-8, 66, 1.0], [-60, 40, 0.4], [-28, 0, 0.0],
		],
		"jumps": [
			{"at": [94, 166], "gap": 26.0, "ramp_h": 3.0, "ramp_len": 16.0, "water": true, "floor": -1.2, "bed": -3.4, "gorge": true, "reach": [90, 60]},
		],
		"barriers": [
			[-26, 0, F, O], [0, 0, F, F], [60, 0, O, O], [130, -2, O, T], [172, -20, T, O], [214, -8, T, F], [230, 30, T, O], [200, 56, F, F], [150, 56, F, O], [116, 60, O, T], [96, 94, O, T], [118, 130, F, T], [140, 132, W, O], [196, 134, T, O], [232, 154, T, O], [206, 190, O, F], [172, 178, O, T], [140, 166, F, F], [56, 166, F, O], [16, 166, R, R], [-13, 166, O, F],
			[-44, 160, T, O], [-48, 126, F, T], [-24, 120, F, F], [18, 120, F, F], [36, 120, O, T], [58, 94, F, O], [44, 68, O, T], [30, 66, F, O], [18, 66, R, R], [-11, 66, O, O], [-44, 62, O, T], [-58, 20, F, T],
		],
		"ice": [],
		"cabins": [],
		"paving": [["cobbles", [-6, 0], [44, 0]]],
		"chalk": [[70, 0, 0, 9]],
	},
	# In at the clown's mouth, up on the coaster and round the lights, over the dodgems and under the big wheel.
	"fair": {
		"name": "Night Funfair", "blurb": "Race the roller coaster over itself, past the big wheel and a million lights.", "weather": "clear", "theme": "fair", "night": true,
		"verts": [
			[-46, 0, 17], [162, 0, 18], [162, 58, 17], [40, 58, 15], [40, 134, 17], [172, 134, 18], [172, 96, 15], [-46, 96, 18],
		],
		"elev": [
			[14, 0, 0.0], [140, 0, 0.0], [162, 30, 0.0], [140, 58, 0.2], [124, 58, 2.0], [112, 58, 0.4], [98, 58, 2.4], [84, 58, 0.6], [64, 58, 1.4], [40, 76, 5.6], [40, 98, 6.8], [40, 116, 6.8], [62, 134, 8.6], [78, 134, 5.6], [94, 134, 8.4], [110, 134, 5.0], [126, 134, 6.6], [150, 134, 4.0], [172, 116, 1.6], [150, 96, 0.0],
			[14, 96, 0.0], [-46, 70, 0.0], [-46, 58, 1.7], [-46, 48, 0.1], [-46, 36, 1.7], [-46, 26, 0.0], [-46, 14, 0.0],
		],
		"jumps": [
			{"at": [112, 96], "gap": 28.0, "ramp_h": 4.2, "ramp_len": 17.0, "water": false, "floor": -0.05},
		],
		"barriers": [
			[-28, 0, A, O], [0, 0, A, A], [70, 0, O, O], [142, 0, T, A], [162, 22, A, O], [148, 58, O, F], [74, 58, F, T], [46, 62, R, R], [172, 108, R, R], [160, 97, T, T], [140, 96, A, A], [76, 96, O, O], [54, 96, A, A], [22, 96, O, O], [-26, 96, T, A], [-46, 76, O, T], [-46, 40, O, O], [-46, 14, T, O],
		],
		"ice": [],
		"cabins": [],
		"paving": [["coaster", [50, 58], [166, 98]], ["boards", [-2, 0], [44, 0]]],
		"chalk": [[80, 0, 0, 9], [8, 96, 2, 8]],
	},
	# Up the haul road from terrace to terrace, off the top, under the belts and over the back of a truck.
	"quarry": {
		"name": "Quarry", "blurb": "Up the terraces in the dust, over a giant truck and mind the blasting.", "weather": "fog", "theme": "quarry", "surface": "dirt",
		"verts": [
			[-44, 0, 17], [146, 0, 20], [184, 36, 22], [184, 168, 22], [-14, 168, 19], [-14, 130, 15], [132, 130, 15], [132, 92, 15], [-44, 92, 18],
		],
		"elev": [
			[14, 0, 0.0], [130, 0, 0.0], [182, 36, 3.4], [184, 66, 6.8], [184, 78, 8.6], [184, 90, 7.4], [184, 104, 10.4], [184, 142, 14.0], [146, 168, 16.4], [96, 168, 16.8], [66, 168, 13.2], [30, 168, 11.8], [-14, 150, 10.0],
			[10, 130, 9.0], [40, 130, 9.0], [50, 130, 10.8], [60, 130, 8.6], [72, 130, 10.6], [84, 130, 8.2], [132, 112, 6.2], [110, 92, 5.0], [76, 92, 4.6], [48, 92, 3.0], [0, 92, 1.4], [-44, 70, 0.6], [-44, 40, 0.0],
		],
		"jumps": [
			{"at": [96, 168], "gap": 29.0, "ramp_h": 2.6, "ramp_len": 15.0, "water": false, "floor": 8.0, "gorge": true, "reach": [16, 50]},
			{"at": [74, 92], "gap": 27.0, "ramp_h": 3.4, "ramp_len": 16.0, "water": false, "floor": -1.0, "gorge": true, "reach": [14, 11]},
		],
		"barriers": [
			[-30, 0, O, O], [0, 0, A, A], [54, 0, O, O], [140, 0, T, O], [176, 24, T, O], [184, 54, W, W], [184, 108, T, D], [184, 146, T, O], [150, 168, W, D], [60, 168, D, O], [20, 168, W, D], [-10, 156, T, O], [-10, 134, O, W], [24, 130, W, D], [96, 130, W, O], [128, 126, O, T],
			[132, 104, O, W], [112, 92, D, W], [40, 92, O, W], [-20, 92, O, T], [-44, 78, O, T], [-44, 40, O, O], [-44, 14, T, O],
		],
		"ice": [],
		"cabins": [],
		"hollows": [[60, 60, 40], [30, 158, 36], [178, 120, 32], [-40, 60, 26]],
		"chalk": [],
	},
	# Flat out down the wet runway, over a parked plane, through the old hangar and over a bomber.
	"airfield": {
		"name": "Old Airfield", "blurb": "Flat out in the rain, through a hangar and over two parked planes.", "weather": "rain", "theme": "airfield",
		"verts": [
			[-92, 0, 28], [222, 0, 32], [222, 98, 32], [118, 98, 24], [118, 172, 28], [-40, 172, 28], [-40, 92, 24], [-92, 58, 26],
		],
		"elev": [
			[14, 0, 0.0], [204, 0, 0.0], [222, 34, 0.0], [222, 50, 3.2], [222, 66, 0.0], [190, 98, 0.0], [172, 98, 2.0], [160, 98, 0.1], [148, 98, 2.0], [136, 98, 0.0], [118, 122, 0.0], [118, 135, 3.0], [118, 148, 0.0], [90, 172, 0.0], [-40, 146, 0.0], [-40, 132, 1.8], [-40, 118, 0.0], [-80, 64, 0.0], [-86, 6, 0.0],
		],
		"jumps": [
			{"at": [116, 0], "gap": 29.0, "ramp_h": 4.4, "ramp_len": 19.0, "water": false, "floor": -0.05},
			{"at": [48, 172], "gap": 28.0, "ramp_h": 4.4, "ramp_len": 19.0, "water": false, "floor": -0.05},
		],
		"barriers": [
			[-64, 0, O, O], [-20, 0, A, O], [44, 0, O, O], [94, 0, A, A], [146, 0, O, O], [206, 6, T, O], [222, 32, O, O], [204, 96, T, O], [180, 98, O, O], [122, 104, O, T], [118, 130, O, O], [112, 168, T, O], [92, 172, A, A], [12, 172, O, O], [-32, 168, T, O], [-40, 140, O, O], [-44, 88, O, T], [-60, 74, O, O], [-90, 50, T, O], [-88, 6, T, O],
		],
		"ice": [],
		"cabins": [],
		"paving": [["slabs", [-88, 14], [200, 0]], ["slabs", [116, 160], [-38, 160]]],
		"chalk": [[176, 98, 2, 8]],
	},
	# From the lit cabins over the fell, off the edge on to the frozen lake, twice across the ice and home.
	"aurora": {
		"name": "Northern Lights", "blurb": "A frozen lake under green fire. Ice nearly everywhere.", "weather": "clear", "theme": "aurora", "night": true,
		"verts": [
			[-46, 0, 17], [132, 0, 20], [176, 36, 22], [176, 128, 22], [130, 164, 24], [4, 164, 22], [4, 106, 17], [118, 106, 17], [118, 54, 16], [-46, 54, 18],
		],
		"elev": [
			[14, 0, 0.0], [116, 0, 0.6], [170, 34, 5.0], [176, 60, 7.6], [176, 72, 8.2], [176, 98, 4.6], [164, 130, 1.8], [128, 156, 0.0], [116, 100, 0.0], [118, 84, 1.8], [116, 60, 4.0], [94, 54, 4.6], [84, 54, 4.6], [56, 54, 3.0], [36, 54, 1.8], [26, 54, 3.2], [16, 54, 1.4], [-46, 34, 0.2], [-40, 0, 0.0],
		],
		"jumps": [
			{"at": [176, 70], "gap": 27.0, "ramp_h": 3.0, "ramp_len": 15.0, "water": false, "floor": 0.0, "gorge": true, "reach": [14, 60]},
			{"at": [82, 54], "ease": 0.84, "gap": 18.0, "ramp_h": 2.8, "ramp_len": 15.0, "water": true, "floor": -1.6, "bed": -3.0, "gorge": true, "reach": [16, 14]},
		],
		"barriers": [
			[-30, 0, S, O], [0, 0, W, W], [60, 0, S, S], [130, 0, T, S], [172, 28, T, S], [176, 58, W, W], [176, 108, S, S], [160, 134, T, O], [126, 156, O, O], [16, 156, S, O], [4, 140, S, O], [10, 110, O, S], [30, 106, O, O], [104, 106, O, S], [118, 98, S, S], [118, 66, S, T], [100, 54, W, W], [44, 54, S, O], [-34, 54, S, T], [-46, 40, S, S], [-42, 2, S, T],
		],
		"ice": [
			[100, 156, 0.0, 26.0, 5.2], [44, 156, 0.0, 27.0, 5.2], [4, 130, 0.8, 11.0, 4.6], [44, 106, 0.0, 24.0, 5.2], [92, 106, 0.0, 14.0, 5.0], [146, 6, -1.4, 10.0, 3.0], [-44, 32, 1.4, 10.0, 3.2], [84, 0, 2.4, 12.0, 2.6],
		],
		"snowmen": [[56, 0, 9.4], [112, 0, -9.6], [170, 26, 9.0], [66, 156, 9.6], [30, 106, -9.6], [-12, 54, -8.0], [118, 84, -9.0]],
		"igloos": [[70, 131, 3.0], [58, 128, 2.4], [30, 26, 2.8]],
		"cabins": [[20, -17], [40, -18], [92, -17], [64, 18], [-8, 18], [14, 22], [-26, 24], [96, 26]],
	},
	# All over a craft table: rulers, books, pencils, scissors, a cutting mat and a puddle of glue.
	"desk": {
		"name": "The Desk", "blurb": "The grand final, all over a giant craft table. Mind the scissors.", "weather": "clear", "theme": "desk",
		"verts": [
			[-46, 0, 16], [156, 0, 18], [156, 58, 17], [62, 58, 15], [62, 114, 16], [156, 114, 16], [156, 166, 18], [-46, 166, 18], [-46, 106, 16], [14, 106, 15], [14, 52, 15], [-46, 52, 16],
		],
		"elev": [
			[14, 0, 0.0], [138, 0, 0.0], [156, 30, 0.0], [132, 58, 0.0], [118, 58, 2.4], [106, 58, 2.4], [94, 58, 0.0], [62, 78, 0.6], [62, 98, 3.4], [84, 114, 5.0], [102, 114, 6.0], [118, 114, 6.0], [156, 128, 6.4], [150, 160, 7.4], [120, 166, 7.8], [104, 166, 7.8], [72, 166, 4.6], [44, 166, 2.6], [30, 166, 4.0], [16, 166, 1.4], [-10, 166, 0.0],
			[-46, 140, 0.0], [-46, 126, 0.0], [-20, 106, 0.2], [14, 90, 0.4], [14, 66, 0.2], [-10, 52, 0.0], [-46, 30, 0.0], [-40, 0, 0.0],
		],
		"jumps": [
			{"at": [82, 0], "gap": 29.0, "ramp_h": 4.4, "ramp_len": 19.0, "water": false, "floor": -0.05},
			{"at": [104, 166], "gap": 27.0, "ramp_h": 2.8, "ramp_len": 16.0, "water": false, "floor": -0.05, "gorge": true, "reach": [20, 60]},
		],
		"barriers": [
			[-28, 0, A, O], [0, 0, A, A], [58, 0, O, O], [140, 0, T, O], [156, 20, O, O], [140, 58, O, T], [90, 58, O, O], [66, 60, T, O], [62, 82, W, W], [80, 114, W, W], [150, 116, O, T], [156, 150, W, T], [132, 166, W, W], [66, 166, W, O], [0, 166, O, O], [-34, 164, T, O], [-46, 136, O, O], [-38, 108, O, T], [-14, 106, O, O], [12, 98, O, T], [14, 74, F, F], [0, 52, O, T], [-40, 50, O, T], [-46, 20, A, O],
		],
		"ice": [],
		"cabins": [],
		"paving": [["ruler", [62, 0], [81.6, 0]], ["ruler", [108, 0], [126, 0]], ["book", [66, 102], [156, 132]], ["mat", [-46, 130], [14, 60]]],
		"chalk": [[30, 166, 2, 8], [-46, 80, 0, 9]],
	},
}


static func by_id(id: String) -> Dictionary:
	return LIST.get(id, LIST["lake"])


## Which page of the track book a circuit is on.
static func group_of(id: String) -> int:
	for k in GROUPS.size():
		if id in GROUPS[k][1]:
			return k
	return 0
