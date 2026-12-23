extends Place
## The desert by the great river: an avenue of sphinxes, a dig to leap over, a stone ball that races the cars down a hill, a
## road straight through the great pyramid, the Sphinx itself beside the longest jump, and a sandstorm on the way home.

const SAND := [Color("#bdb39e"), Color("#b3a892"), Color("#c7beab")]
const STONE := [Color("#b5aa97"), Color("#a99e8b"), Color("#bfb5a3"), Color("#9f9482")]
const CASING := [Color("#d6cfc2"), Color("#cbc4b6"), Color("#ddd7cb")]
const GOLD := Color("#e6b23c")
const PALE := Color("#efe6d2")
const LAPIS := Color("#2f5f94")
const TEAL := Color("#3f958e")
const RED := Color("#a5482f")
const OCHRE := Color("#d2a75c")
const INK := Color("#4a3a30")
const GLYPHS := [LAPIS, RED, TEAL, INK]
const TOMB := Vector2(130, 168)
const BASE := 36.0            # from the middle of the great pyramid to its edge
const HIGH := 46.0
const FOOT := 5.8             # as far up as it stands still; everything above opens
const HALL := 9.4             # from the middle of the road to the wall of the passage
const SPHINX := Vector2(-46, 113)
const OASIS := Vector2(150, 80)
const FALLEN := Vector2(-168, 84)
const LEVEL := -1.3
const RIVER := 214.0
const STALLS := [[72, 34, 0.2], [82, 30, -0.1], [92, 33, 0.15], [102, 30, -0.2], [78, 46, 2.9], [90, 48, 3.2], [101, 46, 3.4]]

var _hall: Burrow
var _shell: Burrow
var _lids: Array = []         # [node, its closed basis, where, how far open, which way]
var _nose: Node3D
var _nose_t := -1.0
var _nose_home := Vector3.ZERO
var _ball: Node3D
var _stone: Node3D
var _run := Vector2.ZERO      # lap distances the ball rolls between, as the lap is drawn
var _roll := {"d": 0.0, "v": 0.0, "go": false, "done": false}
var _posts: Array = []        # [node, its basis, metres along, how far it has fallen, its speed]
var _dust: CPUParticles3D
var _puff: CPUParticles3D
var _storm := Vector2.ZERO
var _veil: ColorRect
var _thick := 0.0
var _caravan: MultiMeshInstance3D
var _boats: Array = []
var _room: Array = []         # [where, how far round it to leave clear]


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 2.0, "sea": LEVEL, "strata": 0.12, "patchy": 0.06, "road": Color("#a89d8a"), "loam": Color("#b0a590"), "under": [Color("#a3947a"), Color("#96876e")], "ends": Color("#a3947a"),
		"wall": [STONE[0], STONE[3], STONE[2]], "kerb": [LAPIS, PALE], "rail": "stone", "rail_cols": [STONE[0], STONE[3], STONE[2]], "legs": "stone", "leg_col": STONE[3],
		"rut": Color("#8f7a5c"), "dust": Color("#dccba6"), "line": PALE, "props": "pot", "cliff": ["strata", 0.7], "lamp_col": INK, "lamp_glow": Color("#ffc878"), "masonry": true,
		"sky": {"clear": [Color("#ffe8c8"), 0.90, Color("#dde4f0"), 0.46, Color("#94c4dc"), Color("#84707c")]}, "heaven": [Color("#5b9fcb"), Color("#ecdcbc"), Color("#d6c6a6"), Color("#fff2dc")],
		"paving": {
			"slabs": {"cols": [Color("#aea596"), Color("#a59b8b"), Color("#b7afa0")], "long": 1.5, "side": STONE[3], "joint": Color("#8f826c"), "grip": 1.0},
			"tomb": {"cols": [Color("#a5977f"), Color("#9c8d75"), Color("#ada089")], "long": 1.8, "side": STONE[3], "joint": Color("#7f715c"), "grip": 1.0},
			"drift": {"cols": [Color("#bcb29d"), Color("#b3a994"), Color("#c5bca9")], "long": 3.4, "side": STONE[3], "grip": 0.9, "loose": true}}}


## How far from the river's edge, or the pool's; less than nothing in the water.
static func shore(p: Vector2, t: Terrain) -> float:
	var d := RIVER - p.y + t.roll(p * 0.7) * 6.0
	var pool := ((p - OASIS) / Vector2(19, 11)).length()
	return minf(d, (pool - 1.0) * 11.0) + t.fine(p) * 2.0


## Dunes: a long gentle back and a short steep face, one behind the other, across the wind.
static func dune(p: Vector2, t: Terrain) -> float:
	var u := (p.x * 0.82 + p.y * 0.57 + t.roll(p * 0.6) * 26.0) / 46.0
	var f := u - floorf(u)
	return (smoothstep(0.0, 0.74, f) * (1.0 - smoothstep(0.76, 1.0, f))) * (0.75 + 0.5 * t.roll(p * 0.35 + Vector2(70, 20)))


static func land(p: Vector2, t: Terrain) -> float:
	var h := 0.35 + dune(p, t) * lerpf(2.6, 13.0, smoothstep(14.0, 70.0, t.out(p))) + t.fine(p) * 0.15
	h += smoothstep(40.0, 100.0, t.out(p)) * 5.0
	var flat := func(at: Vector2, r: Vector2, y: float) -> void:
		h = lerpf(y, h, smoothstep(1.0, 1.35, ((p - at) / r).length()))
	flat.call(TOMB, Vector2(62, 58), -0.05)
	flat.call(Vector2(-70, -66), Vector2(46, 46), 0.3)
	flat.call(Vector2(66, -58), Vector2(42, 40), 0.3)
	flat.call(Vector2(86, 40), Vector2(28, 17), 0.25)
	flat.call(OASIS, Vector2(40, 28), 0.35)
	flat.call(Vector2(-34, 44), Vector2(56, 17), 0.3)
	flat.call(Vector2(2, 136), Vector2(24, 24), 0.2)
	flat.call(Vector2(-52, 112), Vector2(42, 15), -1.5)
	if t._track.def.has("ball") and p.x > 230.0 and p.x < 246.0 and p.y > 20.0 and p.y < 156.0:      # room for the ball to roll
		h = minf(h, t._track.elev[t._track.nearest(p)] - 0.9)
	h = lerpf(1.0, h, smoothstep(6.0, 58.0, RIVER - p.y))
	return lerpf(-3.0, h, smoothstep(-5.0, 3.0, shore(p, t)))


func make() -> void:
	ground(_world.sand(), func(p: Vector2, _h: float, n: Vector3) -> Color:
		var c: Color = SAND[_rng.randi() % 3]
		var d := shore(p, _track.terrain)
		if d < 14.0:      # green along the water
			c = c.lerp(Color("#8a9a5c"), 0.85 * smoothstep(14.0, 7.0, d))
			c = c.lerp(Color("#8f7f62"), smoothstep(3.5, 1.0, d))
		return c.darkened(0.10 * smoothstep(0.93, 0.80, n.y)))
	var blue := func(p: Vector2) -> Color: return Color("#6fa796").lerp(Color("#3f7f8c"), smoothstep(0.0, -12.0, shore(p, _track.terrain)))
	var area := _track.terrain.area
	water(LEVEL, blue, "water", Rect2(area.position.x, RIVER - 18.0, area.size.x, area.end.y - RIVER + 18.0))
	water(LEVEL, blue, "water", Rect2(OASIS - Vector2(24, 18), Vector2(48, 36)))
	_great()
	var b := PaperKit.Builder.new(3)
	b.wear = 0.25
	_whole(b, Vector2(-70, -66), 31.0, 40.0, 26, 0.72)
	_steps(b, Vector2(66, -58), 27.0, 6, 4.0)
	for q: Array in [[-74, 45, 9.5, 12.0], [-48, 43, 10.5, 13.5], [-20, 45, 9.0, 11.0]]:
		_whole(b, Vector2(q[0], q[1]), q[2], q[3], 9, 9.0)
	add(b)
	_sphinx()
	_trough()
	_wall_of_sand()
	for q: Array in [[4, 9.4], [30, -9.4], [48, 9.4], [70, -9.4], [-40, 9.4], [-54, -9.6]]:
		smash.append([["pot", "jars", "crates"][absi(int(q[0])) % 3] if int(q[0]) % 4 else "jars", edge(s_near(q[0], 0), 0.0) + Vector3(0, 0, q[1]), q[0]])
	for q: Array in [[54, 158], [36, 150], [54, 112], [34, 78], [-108, 98], [-130, 142]]:
		var p := Vector2(q[0], q[1])
		if _track.clearance(p) > Track.WIDTH * 0.5 + 0.8:
			smash.append(["jars", Vector3(p.x, _track.ground(p), p.y), p.x])


# --- drawing on stone --------------------------------------------------------------------------------------------

## A flat shape on a wall: corners in the wall's own plane, seen from +z of xf.
func _flat(b: PaperKit.Builder, xf: Transform3D, pts: Array, col: Color) -> void:
	var n := (xf.basis.z).normalized()
	var ink := PaperKit.lin(col)
	for k in range(1, pts.size() - 1):
		b.tri3(xf * Vector3(pts[0].x, pts[0].y, 0), xf * Vector3(pts[k].x, pts[k].y, 0), xf * Vector3(pts[k + 1].x, pts[k + 1].y, 0), n, ink, ink, ink)


func _bar(b: PaperKit.Builder, xf: Transform3D, x: float, y: float, w: float, h: float, col: Color) -> void:
	_flat(b, xf, [Vector2(x - w * 0.5, y - h * 0.5), Vector2(x + w * 0.5, y - h * 0.5), Vector2(x + w * 0.5, y + h * 0.5), Vector2(x - w * 0.5, y + h * 0.5)], col)


## One picture-letter, s high, its middle at the origin of xf.
func _mark(b: PaperKit.Builder, xf: Transform3D, kind: int, s: float, col: Color) -> void:
	var at := xf * Transform3D(Basis().scaled(Vector3(s, s, 1.0)), Vector3.ZERO)
	match posmod(kind, 8):
		0:      # the sun
			var ring: Array = []
			for k in 8:
				ring.append(Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0)) * 0.36)
			_flat(b, at, ring, col)
		1:      # water
			for r in 2:
				for k in 4:
					var y := 0.18 - r * 0.36
					var d := 0.09 if k % 2 else -0.09
					_flat(b, at, [Vector2(-0.48 + k * 0.24, y - d), Vector2(-0.24 + k * 0.24, y + d), Vector2(-0.24 + k * 0.24, y + d + 0.13), Vector2(-0.48 + k * 0.24, y - d + 0.13)], col)
		2:      # the eye
			_flat(b, at, [Vector2(-0.5, 0.06), Vector2(-0.1, -0.12), Vector2(0.4, 0.04), Vector2(-0.05, 0.24)], col)
			_flat(b, at, [Vector2(-0.5, 0.36), Vector2(0.0, 0.42), Vector2(0.46, 0.26), Vector2(0.0, 0.34)], col)
			_flat(b, at, [Vector2(-0.12, -0.1), Vector2(0.0, -0.1), Vector2(-0.06, -0.46)], col)
			_flat(b, at, [Vector2(0.04, -0.08), Vector2(0.4, -0.4), Vector2(0.14, -0.08)], col)
		3:      # the key of life
			_bar(b, at, 0.0, -0.26, 0.14, 0.48, col)
			_bar(b, at, 0.0, 0.0, 0.56, 0.13, col)
			_flat(b, at, [Vector2(-0.07, 0.04), Vector2(0.0, 0.04), Vector2(-0.12, 0.28), Vector2(-0.24, 0.32)], col)
			_flat(b, at, [Vector2(0.0, 0.04), Vector2(0.07, 0.04), Vector2(0.24, 0.32), Vector2(0.12, 0.28)], col)
			_flat(b, at, [Vector2(-0.24, 0.32), Vector2(-0.12, 0.28), Vector2(0.12, 0.28), Vector2(0.24, 0.32), Vector2(0.0, 0.5)], col)
		4:      # a bird
			_flat(b, at, [Vector2(-0.5, -0.2), Vector2(0.12, -0.12), Vector2(0.26, 0.18), Vector2(0.0, 0.16)], col)
			_flat(b, at, [Vector2(0.06, 0.12), Vector2(0.26, 0.12), Vector2(0.3, 0.42), Vector2(0.1, 0.42)], col)
			_flat(b, at, [Vector2(0.28, 0.28), Vector2(0.46, 0.22), Vector2(0.28, 0.38)], col)
			_bar(b, at, 0.02, -0.32, 0.06, 0.3, col)
			_bar(b, at, 0.08, -0.46, 0.22, 0.06, col)
		5:      # a reed
			_flat(b, at, [Vector2(-0.05, -0.5), Vector2(0.05, -0.5), Vector2(0.2, 0.16), Vector2(0.06, 0.5), Vector2(-0.12, 0.3)], col)
		6:      # the beetle
			_flat(b, at, [Vector2(-0.2, -0.34), Vector2(0.2, -0.34), Vector2(0.28, 0.0), Vector2(0.16, 0.26), Vector2(-0.16, 0.26), Vector2(-0.28, 0.0)], col)
			_flat(b, at, [Vector2(-0.12, 0.28), Vector2(0.12, 0.28), Vector2(0.0, 0.46)], col)
			for e: float in [-1.0, 1.0]:
				for y: float in [-0.24, 0.0, 0.2]:
					_flat(b, at, [Vector2(e * 0.22, y), Vector2(e * 0.46, y + 0.12), Vector2(e * 0.22, y + 0.07)], col)
		_:      # a loaf on a mat
			_bar(b, at, 0.0, -0.28, 0.8, 0.12, col)
			_flat(b, at, [Vector2(-0.3, -0.16), Vector2(0.3, -0.16), Vector2(0.22, 0.14), Vector2(0.0, 0.24), Vector2(-0.22, 0.14)], col)


func _writing(b: PaperKit.Builder, xf: Transform3D, cols: int, rows: int, size: float, seed_v: int, inks: Array = GLYPHS) -> void:
	for r in rows:
		for c in cols:
			var k := absi(hash([seed_v, r, c]))
			_mark(b, xf * Folds.at((c - (cols - 1) * 0.5) * size * 1.3, ((rows - 1) * 0.5 - r) * size * 1.3, 0.0), k, size, inks[(k / 8) % inks.size()])


## One of the figures from the walls of tombs: shoulders to the front, everything else from the side. h high, feet at the origin.
func _painted(b: PaperKit.Builder, xf: Transform3D, who: int, h: float, flip := 1.0) -> void:
	var at := xf * Transform3D(Basis().scaled(Vector3(h * flip, h, 1.0)), Vector3.ZERO)
	var over := xf * Transform3D(Basis().scaled(Vector3(h * flip, h, 1.0)), Vector3(0, 0, 0.02))
	var skin: Color = [Color("#9a5c40"), Color("#a3684a"), Color("#c99a68"), Color("#8f5238")][posmod(who, 4)]
	var robe: Color = [PALE, PALE, TEAL, PALE, LAPIS, RED][posmod(who, 6)]
	_flat(b, at, [Vector2(-0.15, 0.0), Vector2(-0.02, 0.0), Vector2(0.03, 0.44), Vector2(-0.07, 0.44)], skin.darkened(0.12))      # legs, in stride
	_flat(b, at, [Vector2(0.08, 0.0), Vector2(0.22, 0.0), Vector2(0.09, 0.44), Vector2(-0.02, 0.44)], skin)
	_flat(b, over, [Vector2(-0.10, 0.22 if who % 3 else 0.06), Vector2(0.19, 0.24 if who % 3 else 0.06), Vector2(0.07, 0.5), Vector2(-0.07, 0.5)], robe)
	_bar(b, over, 0.0, 0.5, 0.15, 0.03, GOLD)
	_flat(b, at, [Vector2(-0.06, 0.5), Vector2(0.06, 0.5), Vector2(0.155, 0.76), Vector2(-0.155, 0.76)], skin)
	_flat(b, over, [Vector2(-0.10, 0.76), Vector2(-0.05, 0.70), Vector2(0.05, 0.70), Vector2(0.10, 0.76)], [LAPIS, TEAL, RED][posmod(who, 3)])      # collar
	_flat(b, at, [Vector2(0.11, 0.76), Vector2(0.155, 0.74), Vector2(0.27, 0.60), Vector2(0.24, 0.57)], skin.darkened(0.08))      # one arm out with a staff
	_flat(b, at, [Vector2(0.24, 0.57), Vector2(0.27, 0.60), Vector2(0.35, 0.66), Vector2(0.35, 0.62)], skin.darkened(0.08))
	_bar(b, over, 0.35, 0.44, 0.018, 0.88, GOLD)
	_flat(b, over, [Vector2(0.33, 0.88), Vector2(0.42, 0.86), Vector2(0.36, 0.94)], GOLD)
	_flat(b, at, [Vector2(-0.155, 0.75), Vector2(-0.11, 0.76), Vector2(-0.16, 0.48), Vector2(-0.20, 0.49)], skin.darkened(0.08))
	_mark(b, over * Transform3D(Basis().scaled(Vector3(0.12, 0.12, 1.0)), Vector3(-0.19, 0.42, 0.0)), 3, 1.0, GOLD)
	match posmod(who, 4):
		0:      # the jackal
			_flat(b, over, [Vector2(-0.05, 0.76), Vector2(0.05, 0.76), Vector2(0.06, 0.90), Vector2(-0.05, 0.90)], INK)
			_flat(b, over, [Vector2(0.04, 0.82), Vector2(0.16, 0.835), Vector2(0.04, 0.89)], INK)
			_flat(b, over, [Vector2(-0.05, 0.89), Vector2(-0.01, 0.89), Vector2(-0.035, 1.02)], INK)
			_flat(b, over, [Vector2(0.01, 0.89), Vector2(0.05, 0.89), Vector2(0.03, 1.02)], INK)
		1:      # the falcon, with the sun on his head
			_flat(b, over, [Vector2(-0.07, 0.76), Vector2(0.05, 0.76), Vector2(0.065, 0.88), Vector2(-0.02, 0.92), Vector2(-0.06, 0.87)], TEAL)
			_flat(b, over, [Vector2(0.055, 0.83), Vector2(0.11, 0.82), Vector2(0.06, 0.88)], GOLD)
			_mark(b, over * Transform3D(Basis().scaled(Vector3(0.17, 0.17, 1.0)), Vector3(0.0, 0.98, 0.0)), 0, 1.0, RED)
		2:      # a queen under a tall blue crown
			_flat(b, over, [Vector2(-0.06, 0.70), Vector2(0.01, 0.74), Vector2(0.0, 0.9), Vector2(-0.05, 0.9)], INK)
			_flat(b, over, [Vector2(-0.01, 0.77), Vector2(0.06, 0.79), Vector2(0.075, 0.83), Vector2(0.055, 0.89), Vector2(-0.01, 0.89)], skin)
			_flat(b, over, [Vector2(-0.05, 0.88), Vector2(0.06, 0.88), Vector2(0.04, 1.03), Vector2(-0.12, 1.05)], LAPIS)
		_:      # the king, in the red crown and the white
			_flat(b, over, [Vector2(-0.03, 0.76), Vector2(0.05, 0.77), Vector2(0.075, 0.82), Vector2(0.055, 0.88), Vector2(-0.03, 0.88)], skin)
			_flat(b, over, [Vector2(-0.06, 0.86), Vector2(0.065, 0.87), Vector2(0.06, 0.93), Vector2(-0.09, 0.98)], RED)
			_flat(b, over, [Vector2(-0.04, 0.93), Vector2(0.05, 0.93), Vector2(0.03, 1.03), Vector2(-0.02, 1.06)], PALE)


# --- pyramids ----------------------------------------------------------------------------------------------------

## One course of stone. `sides`: [turn, from, to], how much of each side is there as a share of its half width, -1 to 1. The step
## stands back under the slope; where the smooth casing is left it lies over it. `kept`: how much of it is.
func _course(b: PaperKit.Builder, xf: Transform3D, sides: Array, w0: float, w1: float, w2: float, y0: float, y1: float, row: int, kept: float) -> void:
	for f: Array in sides:
		var turn := xf * Transform3D(Basis(Vector3.UP, f[0]), Vector3.ZERO)
		var n := maxi(int(round((float(f[2]) - float(f[1])) * w0 / 3.1)), 1)
		for k in n:
			var u0 := lerpf(f[1], f[2], maxf(k - (0.5 if row % 2 and k > 0 else 0.0), 0.0) / n)
			var u1 := lerpf(f[1], f[2], (k + 1 - (0.5 if row % 2 and k + 1 < n else 0.0)) / n)
			var dice := fposmod(sin(row * 12.9 + k * 78.2 + float(f[0]) * 37.7) * 437.5, 1.0)
			if dice < kept:
				var tone := PaperKit.lin((CASING[int(dice * 97.0) % 3] as Color))
				b.skin = PaperKit.CARD
				b.quad(turn * Vector3(u0 * w0, y0, w0), turn * Vector3(u1 * w0, y0, w0), turn * Vector3(u1 * w1, y1, w1), turn * Vector3(u0 * w1, y1, w1), (turn.basis * Vector3(0, w0 - w1, y1 - y0)).normalized(), tone)
				continue
			b.skin = PaperKit.STONE
			var tone := (STONE[int(dice * 89.0) % 4] as Color).lerp(STONE[row % 4], 0.45)
			b.quad(turn * Vector3(u0 * w1, y0, w1), turn * Vector3(u1 * w1, y0, w1), turn * Vector3(u1 * w1, y1, w1), turn * Vector3(u0 * w1, y1, w1), turn.basis * Vector3(0, 0, 1), PaperKit.lin(tone))
			b.quad(turn * Vector3(u0 * w1, y1, w1), turn * Vector3(u1 * w1, y1, w1), turn * Vector3(u1 * w2, y1, w2), turn * Vector3(u0 * w2, y1, w2), turn.basis * Vector3(0, 1, 0), PaperKit.lin(tone.lightened(0.14)))
	b.skin = PaperKit.CARD


const ALL := [[0.0, -1.0, 1.0], [PI * 0.5, -1.0, 1.0], [PI, -1.0, 1.0], [-PI * 0.5, -1.0, 1.0]]

## A pyramid in one piece. `smooth`: how far up the casing begins, as a share of its height.
func _whole(b: PaperKit.Builder, at: Vector2, half: float, high: float, rows: int, smooth: float) -> void:
	var xf := Folds.at(at.x, _track.ground(at) - 0.3, at.y)
	var w := func(y: float) -> float: return half * maxf(1.0 - y / high, 0.0)
	var each := high * 0.93 / rows
	for r in rows:
		var y := r * each
		_course(b, xf, ALL, w.call(y), w.call(y + each), w.call(y + each * 2.0), y, y + each, r, clampf((y / high - smooth) * 5.0 + 0.4, 0.0, 1.0) if y / high > smooth - 0.08 else 0.0)
	_tip(b, xf, w.call(rows * each) + 0.15, rows * each, high + 0.6, GOLD if smooth < 1.0 else CASING[0], ALL)
	_room.append([at, half * 1.2])


func _tip(b: PaperKit.Builder, xf: Transform3D, w: float, y0: float, y1: float, col: Color, sides: Array) -> void:
	for f: Array in sides:
		var turn := xf * Transform3D(Basis(Vector3.UP, f[0]), Vector3.ZERO)
		var tone := PaperKit.lin(col.darkened(0.08 * absf(sin(float(f[0]) + 0.6))))
		b.tri3(turn * Vector3(float(f[1]) * w, y0, w), turn * Vector3(float(f[2]) * w, y0, w), turn * Vector3(0, y1, 0), (turn.basis * Vector3(0, w, y1 - y0)).normalized(), tone, tone, tone)


## The oldest kind: a few great steps with leaning sides.
func _steps(b: PaperKit.Builder, at: Vector2, half: float, tiers: int, each: float) -> void:
	var xf := Folds.at(at.x, _track.ground(at) - 0.3, at.y)
	for t in tiers:
		var wide := half * (1.0 - t / (tiers + 0.7))
		var next := half * (1.0 - (t + 1) / (tiers + 0.7)) if t < tiers - 1 else 0.0
		for r in 3:
			var y0 := (t + r / 3.0) * each
			for f: Array in ALL:
				var turn := xf * Transform3D(Basis(Vector3.UP, f[0]), Vector3.ZERO)
				var w0 := wide - r * 0.42
				var w1 := wide - (r + 1) * 0.42
				var n := maxi(int(wide / 1.9), 2)
				for k in n:
					var u0 := -1.0 + 2.0 * k / n
					var u1 := -1.0 + 2.0 * (k + 1) / n
					var dice := fposmod(sin((t * 3 + r) * 12.9 + k * 78.2 + float(f[0]) * 37.7) * 437.5, 1.0)
					b.skin = PaperKit.STONE
					b.quad(turn * Vector3(u0 * w0, y0, w0), turn * Vector3(u1 * w0, y0, w0), turn * Vector3(u1 * w1, y0 + each / 3.0, w1), turn * Vector3(u0 * w1, y0 + each / 3.0, w1), (turn.basis * Vector3(0, 0.42, each / 3.0)).normalized(), PaperKit.lin((STONE[int(dice * 89.0) % 4] as Color).lerp(STONE[r], 0.5)))
					if r == 2:
						b.quad(turn * Vector3(u0 * w1, y0 + each / 3.0, w1), turn * Vector3(u1 * w1, y0 + each / 3.0, w1), turn * Vector3(u1 * next, y0 + each / 3.0, next), turn * Vector3(u0 * next, y0 + each / 3.0, next), Vector3.UP, PaperKit.lin((SAND[k % 3] as Color).lightened(0.05)))
	b.skin = PaperKit.CARD
	_room.append([at, half * 1.2])


## The great pyramid. Its foot stands still with the passage cut through it; the rest is in two halves that open like the pages
## of a pop-up book, with everything that is buried inside drawn on them.
func _great() -> void:
	var ends: Array = _track.def.tunnel
	_hall = Burrow.new()
	add_child(_hall)
	_hall.dig(self, ends, {"left": HALL, "right": HALL, "tall": FOOT, "each": 5.15, "wall": _tomb_wall, "floor": _tomb_floor})
	_shell = Burrow.new()
	add_child(_shell)
	_shell.split(self, ends, _page(1.0), _page(-1.0), Vector2(HALL, FOOT), 1.2)
	_room.append([TOMB, BASE * 1.25])
	var b := PaperKit.Builder.new(21)
	b.wear = 0.25
	var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(TOMB.x, _track.deck(s_near(TOMB.x, TOMB.y)), TOMB.y))      # +z along the road
	var w := func(y: float) -> float: return BASE * (1.0 - y / HIGH)
	for r in 4:
		var y := r * FOOT / 4.0
		var each := FOOT / 4.0
		var gap: float = (HALL + 0.25) / w.call(y + each)
		_course(b, xf, [[PI * 0.5, -1.0, 1.0], [-PI * 0.5, -1.0, 1.0], [0.0, -1.0, -gap], [0.0, gap, 1.0], [PI, -1.0, -gap], [PI, gap, 1.0]], w.call(y), w.call(y + each), w.call(y + each * 2.0), y, y + each, r, 0.0)
	for which in 2:      # a jackal on a plinth and an obelisk to either side of each mouth
		var at := _hall.mouth(which, 0.0)
		for s: float in [-1.0, 1.0]:
			b.skin = PaperKit.STONE
			b.box(Vector3(s * 10.6, 2.9, 0.2), Vector3(2.4, 6.6, 1.6), at, STONE[2])
			b.skin = PaperKit.CARD
			b.box(Vector3(s * 10.6, 6.3, 0.2), Vector3(3.0, 0.5, 2.2), at, GOLD)
			_writing(b, at * Folds.at(s * 10.6, 3.2, 1.03), 2, 5, 0.72, which * 2 + int(s))
			_jackal(b, at * Folds.at(s * 13.6, 0.0, 4.6, -s * 0.25))
	add(b)
	_coffins()


## Half of what stands above the passage. s is 1 for the half toward +x; +z is along the road, and x = 0 is where the halves meet.
func _page(s: float) -> Node3D:
	var b := PaperKit.Builder.new(24)
	b.wear = 0.25
	var w := func(y: float) -> float: return BASE * maxf(1.0 - y / HIGH, 0.0)
	var arch := func(y: float) -> float: return maxf(HALL - floorf((y - FOOT + 0.01) / 0.85) * 1.175, 0.0)      # the passage narrows upward, course by course
	var each := 1.4
	var rows := 25
	for r in rows:
		var y := FOOT + r * each
		var mid: float = w.call(y + each)
		var from: float = arch.call(y + 0.3) / mid
		var ends := [[PI * 0.5 * s, -1.0, 1.0], [0.0, from, 1.0] if s > 0.0 else [0.0, -1.0, -from], [PI, -1.0, -from] if s > 0.0 else [PI, from, 1.0]]
		_course(b, Folds.I, ends, w.call(y), mid, w.call(y + each * 2.0), y, y + each, r, clampf((y - 27.0) * 0.12, 0.0, 1.0))
	_tip(b, Folds.I, w.call(FOOT + rows * each) + 0.2, FOOT + rows * each - 0.05, HIGH + 1.2, GOLD, [[PI * 0.5 * s, -1.0, 1.0], [0.0, 0.0, 1.0] if s > 0.0 else [0.0, -1.0, 0.0], [PI, -1.0, 0.0] if s > 0.0 else [PI, 0.0, 1.0]])
	# The roof of the passage, painted as the night sky.
	for q in 8:
		var y0 := FOOT + q * 0.85
		var x0 := HALL - q * 1.175
		var x1 := HALL - (q + 1) * 1.175
		for k in 12:
			var z0 := lerpf(-1.0, 1.0, k / 12.0)
			var z1 := lerpf(-1.0, 1.0, (k + 1) / 12.0)
			var a: float = w.call(y0)
			b.quad(Vector3(s * x0, y0, z0 * a), Vector3(s * x0, y0, z1 * a), Vector3(s * x0, y0 + 0.85, z1 * a), Vector3(s * x0, y0 + 0.85, z0 * a), Vector3(-s, 0, 0), PaperKit.lin(Color("#39648f") if q % 2 else Color("#345b85")))
			b.quad(Vector3(s * x0, y0 + 0.85, z0 * a), Vector3(s * x0, y0 + 0.85, z1 * a), Vector3(s * x1, y0 + 0.85, z1 * a), Vector3(s * x1, y0 + 0.85, z0 * a), Vector3(0, -1, 0), PaperKit.lin(Color("#2c4f77")))
			if (k + q) % 2 == 0:
				var star := Transform3D(Basis(Vector3.UP, -PI * 0.5 * s), Vector3(s * (x0 - 0.03), y0 + 0.42, (z0 + z1) * 0.5 * a))
				for t in 2:
					_flat(b, star * Transform3D(Basis(Vector3.BACK, t * PI * 0.25), Vector3.ZERO), [Vector2(0, 0.3), Vector2(-0.08, 0), Vector2(0, -0.3), Vector2(0.08, 0)], GOLD)
	_wings(b, s)
	_inside(b, s, w)
	var node := Node3D.new()
	node.add_child(node_of(b.mesh()))
	return node


## The winged sun over both mouths of the passage: one wing and half the disc on each page.
func _wings(b: PaperKit.Builder, s: float) -> void:
	for f: float in [1.0, -1.0]:
		var y := 14.6
		var z := BASE * (1.0 - (y - 1.6) / HIGH)
		var xf := Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI) * Basis(Vector3.RIGHT, -0.62), Vector3(0, y, f * (z + 0.25)))
		var e := s * f
		var half: Array = [Vector2(0, -1.5)]
		for k in 7:
			var a := -PI * 0.5 + PI * k / 6.0
			half.append(Vector2(e * cos(a) * 1.5, sin(a) * 1.5))
		_flat(b, xf * Folds.at(0, 0, 0.1), half, Color("#c4502f"))
		for row in 3:
			for k in 9:
				var x0 := 1.3 + k * (0.95 - row * 0.12)
				var x1 := x0 + 0.88 - row * 0.12
				var top := 0.9 - row * 0.62 + 0.012 * x0 * x0
				var long := 0.7 + (0.55 if row == 2 else 0.0)
				_flat(b, xf * Folds.at(0, 0, 0.06 - row * 0.02), [Vector2(e * x0, top), Vector2(e * x1, top + 0.05), Vector2(e * (x1 + 0.25), top - long), Vector2(e * (x0 + 0.3), top - long - 0.1)], [GOLD, TEAL, LAPIS][row].darkened(0.10 * (k % 2)))


## What is buried in it. Rooms are cut into the open face: [from z, to z, from y, to y, what is there].
func _inside(b: PaperKit.Builder, s: float, w: Callable) -> void:
	const DEEP := 2.6
	var top := FOOT + 8 * 0.85
	var each := 1.6
	var rooms := [[-6.0, 6.0, 3, 7, "king"], [10.0, 18.0, 1, 4, "gold"], [-18.0, -10.0, 1, 4, "cats"], [-4.0, 4.0, 10, 13, "eye"]] if s > 0.0 else [[-8.0, 4.0, 2, 6, "car"], [8.0, 16.0, 1, 5, "mummies"], [-20.0, -12.0, 2, 5, "gold"], [-2.0, 6.0, 9, 12, "cats"]]
	var face := Transform3D(Basis(Vector3.UP, -PI * 0.5 * s), Vector3.ZERO)      # +z out of the page; its x runs along the road
	var along := -s                                                                # which way its x runs, against the road's z
	for r in 20:
		var y0 := top + r * each
		var y1 := y0 + each
		var a: float = w.call(y1)
		if a < 0.6:
			break
		var z := -ceilf(a / 2.0) * 2.0
		while z < a:
			var held := rooms.any(func(q: Array) -> bool: return z >= float(q[0]) - 0.01 and z < float(q[1]) - 0.01 and r >= int(q[2]) and r < int(q[3]))
			if not held:
				var lo := clampf(z, -a, a)
				var hi := clampf(z + 2.0, -a, a)
				if hi - lo > 0.05:
					var dice := fposmod(sin(r * 12.9 + z * 41.3) * 437.5, 1.0)
					b.skin = PaperKit.STONE
					b.quad(Vector3(0, y0, lo), Vector3(0, y0, hi), Vector3(0, y1, hi), Vector3(0, y1, lo), Vector3(-s, 0, 0), PaperKit.lin((STONE[int(dice * 89.0) % 4] as Color).lerp(STONE[r % 4], 0.5).darkened(0.05)))
			z += 2.0
	b.skin = PaperKit.CARD
	for q: Array in rooms:
		var y0 := top + int(q[2]) * each
		var y1 := top + int(q[3]) * each
		var wide: float = float(q[1]) - float(q[0])
		var tall := y1 - y0
		var xf := face * Folds.at(along * (float(q[0]) + float(q[1])) * 0.5, y0, -DEEP)
		b.quad(xf * Vector3(-wide * 0.5, 0, 0), xf * Vector3(wide * 0.5, 0, 0), xf * Vector3(wide * 0.5, tall, 0), xf * Vector3(-wide * 0.5, tall, 0), xf.basis.z, PaperKit.lin(Color("#d9bf8c")))
		b.quad(xf * Vector3(-wide * 0.5, 0, 0), xf * Vector3(wide * 0.5, 0, 0), xf * Vector3(wide * 0.5, 0, DEEP), xf * Vector3(-wide * 0.5, 0, DEEP), Vector3.UP, PaperKit.lin(Color("#a8876a")))
		b.quad(xf * Vector3(-wide * 0.5, tall, 0), xf * Vector3(wide * 0.5, tall, 0), xf * Vector3(wide * 0.5, tall, DEEP), xf * Vector3(-wide * 0.5, tall, DEEP), Vector3.DOWN, PaperKit.lin(LAPIS))
		for e: float in [-1.0, 1.0]:
			b.quad(xf * Vector3(e * wide * 0.5, 0, 0), xf * Vector3(e * wide * 0.5, 0, DEEP), xf * Vector3(e * wide * 0.5, tall, DEEP), xf * Vector3(e * wide * 0.5, tall, 0), -xf.basis.x * e, PaperKit.lin(Color("#b99a6c")))
			b.box(Vector3(e * (wide * 0.5 + 0.15), tall * 0.5, DEEP), Vector3(0.4, tall + 0.8, 0.3), xf, GOLD)
		b.box(Vector3(0, tall + 0.2, DEEP), Vector3(wide + 0.7, 0.4, 0.3), xf, GOLD)
		b.box(Vector3(0, -0.2, DEEP), Vector3(wide + 0.7, 0.4, 0.3), xf, GOLD)
		_bar(b, xf * Folds.at(0, 0, 0.04), 0.0, tall - 0.35, wide, 0.4, RED)
		_bar(b, xf * Folds.at(0, 0, 0.05), 0.0, 0.4, wide, 0.8, Color("#9a5c40"))
		_furnish(b, xf * Folds.at(0, 0, DEEP * 0.55), q[4], wide, tall)
	# A flight of steps from the passage up to the king's room.
	for k in 9:
		b.box(Vector3(along * (-7.0 + k * 0.62) if s > 0.0 else along * (6.4 - k * 0.5), top + 0.35 + k * 0.52, 0.06), Vector3(0.7, 0.5, 0.3), face, PALE if k % 2 else Color("#d8c8a8"))


func _furnish(b: PaperKit.Builder, xf: Transform3D, what: String, wide: float, tall: float) -> void:
	var back := xf * Folds.at(0, 0.8, -1.36)
	match what:
		"king":
			_coffin(b, xf * Folds.at(0, 0.9, 0.0) * Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI * 0.5), Vector3(0, 1.9, 0)), 1.25, true)
			b.box(Vector3(0, 0.45, 0), Vector3(5.4, 0.9, 1.7), xf, LAPIS, PALE)
			for e: float in [-1.0, 1.0]:
				_painted(b, back * Folds.at(e * 4.4, 0, 0), 0 if e < 0.0 else 1, tall * 0.78, -e)
				_hoard(b, xf * Folds.at(e * 4.6, 0, 0.1), 0.9, 3)
			_mark(b, back * Folds.at(0, tall * 0.66, 0), 0, 1.7, RED)
			_mark(b, back * Folds.at(0, tall * 0.5, 0.01), 6, 1.1, LAPIS)
		"car":      # what every pharaoh wants to be buried with
			var at := xf * Folds.at(0, 0.55, 0.1)
			b.box(Vector3(0, -0.25, 0), Vector3(6.6, 0.6, 2.2), xf * Folds.at(0, 0.3, 0.1), LAPIS, PALE)
			b.box(Vector3(0, 0.72, 0), Vector3(4.6, 0.66, 1.7), at, GOLD, GOLD.lightened(0.15))
			b.prism(PackedVector2Array([Vector2(-1.3, 1.02), Vector2(1.1, 1.02), Vector2(0.6, 1.72), Vector2(-1.0, 1.72)]), -0.72, 0.72, at, GOLD.darkened(0.08))
			b.box(Vector3(-2.2, 1.4, 0), Vector3(0.5, 0.1, 1.9), at, GOLD)
			for e: float in [-1.0, 1.0]:
				b.box(Vector3(-2.2, 1.2, e * 0.6), Vector3(0.12, 0.4, 0.12), at, GOLD)
				_bar(b, at * Folds.at(0, 0, 0.73), -0.2, 1.36, 1.6, 0.44, Color("#5fa0b8"))
				for x: float in [-1.45, 1.45]:
					Folds.lathe(b, at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.42, e * 0.8)), [[0.0, 0.14], [0.26, 0.14], [0.44, 0.12], [0.44, -0.12], [0.0, -0.14]], [GOLD, INK, INK, INK], 12, 0.05)
			for e: float in [-1.0, 1.0]:
				_painted(b, back * Folds.at(e * 4.6, 0, 0), 2 if e < 0.0 else 3, tall * 0.8, -e)
			_writing(b, back * Folds.at(0, tall * 0.55, 0), 5, 2, 0.72, 9)
		"gold":
			for k in 3:
				_hoard(b, xf * Folds.at((k - 1) * wide * 0.3, 0, 0.1 * (k % 2)), 1.0 + 0.3 * (k % 2), k)
			_writing(b, back * Folds.at(0, tall * 0.46, 0), 6, 2, 0.7, 4)
		"cats":
			for k in 3:
				_cat(b, xf * Folds.at((k - 1) * wide * 0.3, 0, 0), 1.35 if k == 1 else 1.0)
			_writing(b, back * Folds.at(0, tall * 0.52, 0), 6, 1, 0.8, 7)
		"mummies":
			for k in 4:
				_coffin(b, xf * Folds.at((k - 1.5) * wide * 0.24, 0.1, 0.0), 1.15, k % 2 == 0)
			_bar(b, back * Folds.at(0, tall * 0.7, 0), 0.0, 0.0, wide * 0.9, 0.12, GOLD)
			_writing(b, back * Folds.at(0, tall * 0.62, 0.01), 7, 1, 0.62, 12)
		"eye":
			_mark(b, back * Folds.at(0, tall * 0.42, 0), 2, 3.2, INK)
			b.box(Vector3(0, tall * 0.42 + 0.2 + 0.8, -1.3), Vector3(0.8, 0.8, 0.12), xf, Color("#ffd98a"), Color(-1, 0, 0), true)
			for e: float in [-1.0, 1.0]:
				_hoard(b, xf * Folds.at(e * wide * 0.32, 0, 0), 0.7, 5)


# --- things from tombs -------------------------------------------------------------------------------------------

## A coffin in the shape of whoever is in it, standing on its foot, face to +z. 2.6 m high.
func _coffin(b: PaperKit.Builder, xf: Transform3D, k: float, golden: bool) -> void:
	var c := GOLD if golden else Color("#b98a4c")
	var at := xf * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	var shape := PackedVector2Array([Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0.58, 1.75), Vector2(0.36, 1.98), Vector2(0.34, 2.45), Vector2(0.16, 2.66), Vector2(-0.16, 2.66), Vector2(-0.34, 2.45), Vector2(-0.36, 1.98), Vector2(-0.58, 1.75)])
	b.prism(shape, -0.3, 0.3, at, c)
	var on := at * Folds.at(0, 0, 0.32)
	for q in 6:
		var y := 0.2 + q * 0.2
		var w := lerpf(0.33, 0.5, q / 6.0)
		_flat(b, on, [Vector2(-w, y), Vector2(w, y), Vector2(w + 0.02, y + 0.1), Vector2(-w - 0.02, y + 0.1)], [LAPIS, RED, TEAL][q % 3])
	_flat(b, on * Folds.at(0, 0, 0.01), [Vector2(-0.5, 1.75), Vector2(-0.2, 1.42), Vector2(0.2, 1.42), Vector2(0.5, 1.75), Vector2(0.3, 1.95), Vector2(-0.3, 1.95)], TEAL)
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 0.16, 1.62, 0.36), Vector3(0.56, 0.13, 0.12), at * Transform3D(Basis(Vector3.BACK, e * 0.45), Vector3(0, 0.05 * e, 0)), c.lightened(0.1))
		_flat(b, on * Folds.at(0, 0, 0.012), [Vector2(e * 0.34, 1.9), Vector2(e * 0.2, 1.9), Vector2(e * 0.18, 2.5), Vector2(e * 0.3, 2.46)], LAPIS)
		_bar(b, on * Folds.at(0, 0, 0.14), e * 0.085, 2.3, 0.1, 0.05, INK)
	b.box(Vector3(0, 2.24, 0.34), Vector3(0.36, 0.44, 0.2), at, Color("#d8a878") if not golden else GOLD.lightened(0.18))
	b.box(Vector3(0, 1.98, 0.42), Vector3(0.09, 0.24, 0.1), at, LAPIS)
	b.box(Vector3(0, 2.52, 0.36), Vector3(0.44, 0.1, 0.16), at, RED)


## A heap of gold with whatever sticks out of it.
func _hoard(b: PaperKit.Builder, xf: Transform3D, k: float, seed_v: int) -> void:
	Folds.lathe(b, xf * Folds.at(0, -0.1, 0, seed_v), [[1.15 * k, 0.0], [0.86 * k, 0.42 * k], [0.45 * k, 0.86 * k], [0.0, 1.05 * k]], [GOLD.darkened(0.08), GOLD, GOLD.lightened(0.16)], 9, 0.14)
	for q in 14:
		var a := q * 2.4 + seed_v
		var r := (0.3 + 0.75 * fposmod(q * 0.618, 1.0)) * k
		var y := maxf(1.0 - r / (1.15 * k), 0.0) * 0.95 * k
		Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, 0.5 * sin(q * 1.7)) * Basis(Vector3.BACK, 0.5 * cos(q * 2.3)), Vector3(cos(a) * r, y, sin(a) * r)), [[0.13, 0.0], [0.13, 0.05], [0.0, 0.05]], [Color("#c98f24"), Color("#ffdc7a")], 7, 0.0)
	match posmod(seed_v, 3):
		0:      # a cup
			Folds.lathe(b, xf * Folds.at(0.3 * k, 0.7 * k, 0.4 * k), [[0.2, 0.0], [0.05, 0.12], [0.06, 0.3], [0.24, 0.44], [0.26, 0.7]], [Color("#ffdc7a"), GOLD], 9, 0.05)
			b.box(Vector3(-0.4 * k, 0.5 * k, 0.6 * k), Vector3(0.24, 0.24, 0.24), xf * Transform3D(Basis(Vector3.UP, 0.6), Vector3.ZERO), RED.lightened(0.2))
		1:      # a chest with its lid up
			b.box(Vector3(0, 0.55 * k, 0.5 * k), Vector3(0.95, 0.5, 0.6), xf, Color("#8a5632"), GOLD)
			b.box(Vector3(0, 1.0 * k, 0.2 * k), Vector3(0.95, 0.56, 0.1), xf * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3.ZERO), Color("#9c6840"))
			b.box(Vector3(0, 0.56 * k, 0.5 * k + 0.31), Vector3(0.2, 0.2, 0.05), xf, GOLD)
		_:      # a jar painted in stripes
			Folds.lathe(b, xf * Folds.at(-0.35 * k, 0.35 * k, 0.45 * k), [[0.16, 0.0], [0.34, 0.35], [0.36, 0.6], [0.18, 0.86], [0.24, 1.0]], [RED, PALE, LAPIS, Color("#c48a5a")], 10, 0.05)


func _cat(b: PaperKit.Builder, xf: Transform3D, k: float) -> void:
	var at := xf * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	var c := Color("#3d3a40")
	b.box(Vector3(0, 0.15, 0), Vector3(1.0, 0.3, 1.2), at, GOLD)
	Folds.lathe(b, at * Folds.at(0, 0.3, -0.1), [[0.42, 0.0], [0.44, 0.35], [0.3, 0.9], [0.2, 1.25]], [c, c.lightened(0.05)], 9, 0.06)
	b.box(Vector3(0, 0.75, 0.28), Vector3(0.36, 0.9, 0.24), at, c)
	Folds.lathe(b, at * Folds.at(0, 1.45, 0.06), [[0.18, 0.0], [0.27, 0.12], [0.25, 0.34], [0.0, 0.44]], [c, c.lightened(0.06)], 8, 0.04)
	for e: float in [-1.0, 1.0]:
		b.tri3(at * Vector3(e * 0.06, 1.8, 0.1), at * Vector3(e * 0.26, 1.76, 0.1), at * Vector3(e * 0.2, 2.14, 0.06), at.basis.z.normalized(), PaperKit.lin(c), PaperKit.lin(c), PaperKit.lin(c))
		b.box(Vector3(e * 0.1, 1.64, 0.3), Vector3(0.1, 0.07, 0.06), at, Color("#ffd05a"), Color(-1, 0, 0), true)
	Folds.lathe(b, at * Folds.at(0, 1.24, 0.0), [[0.24, 0.0], [0.27, 0.16]], [GOLD], 9, 0.0)


## Lying on a plinth with its ears up, black and gold.
func _jackal(b: PaperKit.Builder, xf: Transform3D) -> void:
	var c := Color("#3a3840")
	b.skin = PaperKit.STONE
	b.box(Vector3(0, 0.9, 0), Vector3(3.0, 2.2, 6.2), xf, STONE[1], STONE[2])
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 2.05, 0), Vector3(3.3, 0.3, 6.5), xf, GOLD)
	for e: float in [-1.0, 1.0]:
		_writing(b, xf * Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(e * 1.52, 1.1, 0)), 6, 1, 0.72, 3 + int(e))
		b.box(Vector3(e * 0.55, 2.45, 2.0), Vector3(0.42, 0.42, 2.2), xf, c)
		Folds.lathe(b, xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(e * 0.62, 2.85, -1.9)), [[0.0, -0.3], [0.8, -0.22], [0.8, 0.22], [0.0, 0.3]], [c, c.lightened(0.06)], 10, 0.05)
		b.box(Vector3(e * 0.55, 2.4, -0.9), Vector3(0.4, 0.36, 1.8), xf, c)
	b.prism(PackedVector2Array([Vector2(-2.6, 2.3), Vector2(1.3, 2.3), Vector2(1.5, 3.5), Vector2(0.9, 3.9), Vector2(-1.6, 3.2), Vector2(-2.6, 3.0)]), -0.62, 0.62, xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), c)
	b.prism(PackedVector2Array([Vector2(0.9, 3.4), Vector2(1.55, 3.2), Vector2(1.5, 4.7), Vector2(0.95, 4.7)]), -0.4, 0.4, xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), c.lightened(0.04))
	b.prism(PackedVector2Array([Vector2(0.8, 4.4), Vector2(2.9, 4.45), Vector2(2.9, 4.75), Vector2(1.8, 5.15), Vector2(0.8, 5.2)]), -0.34, 0.34, xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), c)
	for e: float in [-1.0, 1.0]:
		b.prism(PackedVector2Array([Vector2(0.8, 5.1), Vector2(1.3, 5.1), Vector2(0.95, 6.4)]), e * 0.3 - 0.08, e * 0.3 + 0.08, xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), c)
		b.box(Vector3(e * 0.35, 4.86, 1.6), Vector3(0.05, 0.12, 0.3), xf, Color("#ffd05a"), Color(-1, 0, 0), true)
	b.box(Vector3(0, 3.7, 1.2), Vector3(0.96, 0.4, 1.0), xf * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.2, -0.75)), GOLD)
	Folds.strut(b, xf * Vector3(0, 2.6, -2.7), xf * Vector3(0.5, 0.4, -3.4), 0.24, c)


# --- the passage -------------------------------------------------------------------------------------------------

func _tomb_wall(b: PaperKit.Builder, xf: Transform3D, long: float, k: int, side: float) -> void:
	var on := xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0, 0))      # the face of the wall, seen from the road
	b.skin = PaperKit.CARD
	b.quad(on * Vector3(-long * 0.5, -0.4, 0), on * Vector3(long * 0.5, -0.4, 0), on * Vector3(long * 0.5, FOOT, 0), on * Vector3(-long * 0.5, FOOT, 0), xf.basis.x, PaperKit.lin(Color("#dcc494")))
	var ink := on * Folds.at(0, 0, 0.03)
	_bar(b, ink, 0.0, 0.35, long, 1.3, Color("#8f5640"))
	_bar(b, ink, 0.0, 1.06, long, 0.14, GOLD)
	_bar(b, ink, 0.0, 5.2, long, 0.7, LAPIS)
	_bar(b, ink, 0.0, 4.78, long, 0.14, GOLD)
	_bar(b, ink, 0.0, 5.62, long, 0.14, RED)
	for q in 6:
		_mark(b, on * Folds.at(-long * 0.5 + (q + 0.5) * long / 6.0, 5.2, 0.06), q * 3 + k, 0.44, GOLD)
	match k % 3:
		0:
			_painted(b, ink * Folds.at(-0.9, 1.2, 0), k + (0 if side > 0.0 else 1), 3.3, side)
			_writing(b, ink * Folds.at(1.5, 2.9, 0), 2, 4, 0.56, k)
		1:
			_painted(b, ink * Folds.at(-1.3, 1.2, 0), k + 2, 3.3, side)
			_painted(b, ink * Folds.at(1.2, 1.2, 0), k + 3, 3.0, side)
		_:
			_writing(b, ink * Folds.at(0.0, 2.95, 0), 5, 4, 0.62, k * 7 + int(side))
	# A half column at every joint, with a torch on every other one.
	var at := xf * Folds.at(0.12, 0, long * 0.5)
	Folds.lathe(b, at, [[0.62, -0.3], [0.62, 0.3], [0.44, 0.5], [0.40, 1.6], [0.42, 1.9], [0.38, 3.9], [0.42, 4.1], [0.66, 5.1], [0.7, 5.4]], [STONE[2], GOLD, RED, PALE, OCHRE, PALE, TEAL, LAPIS], 8, 0.05)
	if (k + (1 if side > 0.0 else 0)) % 2 == 0:
		var hand := at * Vector3(0.85, 3.0, 0)
		Folds.strut(b, at * Vector3(0.36, 2.4, 0), hand, 0.12, INK)
		Folds.lathe(b, Transform3D(Basis(), hand), [[0.08, -0.3], [0.2, 0.1], [0.3, 0.2], [0.0, 0.2]], [GOLD, INK], 8, 0.05)
		_fires.append([hand + Vector3(0, 0.15, 0), 0.6, 1.25])
		glow(hand + Vector3(0, 0.5, 0), 1.5, Color("#ffb060"), 2.2)
		lantern(hand + Vector3(0, 0.6, 0), 3.0, Color("#ff9a3c"))
	# What the king took with him.
	match (k * 2 + (1 if side > 0.0 else 0)) % 5:
		0: _hoard(b, xf * Folds.at(1.5, 0, 0.3), 1.35, k)
		1: _cat(b, xf * Folds.at(1.5, 0, -0.4, PI * 0.5), 1.3)
		2: _hoard(b, xf * Folds.at(1.4, 0, -0.6), 1.1, k + 1)
		3:
			for q in 3:
				Folds.lathe(b, xf * Folds.at(1.2 + 0.4 * (q % 2), 0, -1.3 + q * 1.1), [[0.24, 0.0], [0.5, 0.6], [0.52, 1.0], [0.24, 1.45], [0.34, 1.62]], [[RED, PALE, LAPIS, Color("#c48a5a")], [TEAL, GOLD, RED, Color("#c48a5a")], [LAPIS, PALE, TEAL, GOLD]][q], 10, 0.05)


var _fires: Array = []

func _tomb_floor(b: PaperKit.Builder, xf: Transform3D, long: float, k: int) -> void:
	for s: float in [-1.0, 1.0]:
		b.skin = PaperKit.STONE
		b.quad(xf * Vector3(s * 6.0, -0.04, -long * 0.5), xf * Vector3(s * (HALL + 0.1), -0.04, -long * 0.5), xf * Vector3(s * (HALL + 0.1), -0.04, long * 0.5), xf * Vector3(s * 6.0, -0.04, long * 0.5), Vector3.UP, PaperKit.lin((STONE[1 + k % 2] as Color).darkened(0.1)))
	b.skin = PaperKit.CARD
	if k == 0:
		blaze.call_deferred(_fires)


## Four coffins against the walls whose lids swing open as a car comes by, and whoever is in them leans out to look.
func _coffins() -> void:
	for q in 4:
		var s := lerpf(_hall.from, _hall.to, 0.2 + 0.2 * q)
		var side := 1.0 if q % 2 else -1.0
		var xf := along(s, side * (HALL - 0.75)) * Transform3D(Basis(Vector3.UP, -PI * 0.5 * side), Vector3.ZERO)
		var b := PaperKit.Builder.new(60 + q)
		b.box(Vector3(0, 1.75, -0.2), Vector3(1.9, 3.5, 0.5), Folds.I, Color("#7a4f32"))
		b.box(Vector3(0, 1.75, 0.08), Vector3(1.5, 3.1, 0.1), Folds.I, Color("#33261f"))
		var body := node_of(b.mesh())
		body.transform = xf
		add_child(body)
		var m := PaperKit.Builder.new(64)
		_mummy(m)
		var who := node_of(m.mesh())
		body.add_child(who)
		var l := PaperKit.Builder.new(68)
		_coffin(l, Folds.at(0.85, 0.1, 0.0), 1.25, q % 2 == 0)
		var lid := node_of(l.mesh())
		lid.position = Vector3(-0.85, 0, 0.5)
		body.add_child(lid)
		_lids.append([lid, who, s, 0.0])


func _mummy(b: PaperKit.Builder) -> void:
	var c := Color("#e3dac4")
	for q in 9:      # bandages, each turn a little off the last
		var y := 0.2 + q * 0.25
		var w: float = [0.4, 0.44, 0.46, 0.5, 0.56, 0.66, 0.7, 0.62, 0.3][q]
		b.box(Vector3(0.03 * sin(q * 2.0), y, 0.1), Vector3(w * 1.25, 0.23, 0.42), Folds.at(0, 0, 0, 0.12 * sin(q * 1.7)), c.darkened(0.07 * (q % 2)))
	for q in 3:
		b.box(Vector3(0, 2.42 + q * 0.17, 0.12), Vector3(0.48 - 0.04 * absi(q - 1), 0.16, 0.46), Folds.at(0, 0, 0, 0.15 * (q - 1)), c.darkened(0.06 * (q % 2)))
	for e: float in [-1.0, 1.0]:
		Folds.strut(b, Vector3(e * 0.4, 2.0, 0.15), Vector3(e * 0.34, 2.05, 1.15), 0.24, c.darkened(0.04))
		b.box(Vector3(e * 0.34, 2.05, 1.2), Vector3(0.22, 0.12, 0.26), Folds.I, c)
		b.box(Vector3(e * 0.11, 2.62, 0.36), Vector3(0.12, 0.1, 0.05), Folds.I, Color("#ffd05a"), Color(-1, 0, 0), true)
	Folds.strut(b, Vector3(0.3, 1.0, 0.3), Vector3(0.6, 0.35, 0.7), 0.1, c)


# --- the Sphinx --------------------------------------------------------------------------------------------------

## Skin stretched over rings of points, tinted by how high it is, as wind has worn the soft and the hard beds of the rock.
func _loft(b: PaperKit.Builder, xf: Transform3D, rings: Array, tint: Callable, caps := true) -> void:
	for r in rings.size() - 1:
		for k in (rings[r] as Array).size() - 1:
			var p: Array = [rings[r][k], rings[r][k + 1], rings[r + 1][k + 1], rings[r + 1][k]]
			var n: Vector3 = ((p[1] - p[0]) as Vector3).cross(p[3] - p[0])
			if n.length() < 0.0001:
				n = ((p[2] - p[1]) as Vector3).cross(p[3] - p[2])
			n = n.normalized()
			var mid: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25
			var heart := Vector3.ZERO
			for v: Vector3 in rings[r]:
				heart += v / rings[r].size()
			if n.dot(mid - heart) < 0.0:
				n = -n
			b.quad(xf * p[0], xf * p[1], xf * p[2], xf * p[3], (xf.basis * n).normalized(), PaperKit.lin(tint.call(mid)))
	if caps:
		for e: int in [0, rings.size() - 1]:
			var ring: Array = rings[e]
			var way: Vector3 = ((ring[0] as Vector3) - rings[1 if e == 0 else e - 1][0]).normalized()
			for k in range(1, ring.size() - 1):
				var c := PaperKit.lin(tint.call((ring[0] + ring[k] + ring[k + 1]) / 3.0))
				b.tri3(xf * ring[0], xf * ring[k], xf * ring[k + 1], (xf.basis * way).normalized(), c, c, c)


func _bed(p: Vector3) -> Color:
	var k := posmod(int(floorf(p.y / 0.95 + 0.35 * sin(p.z * 0.4))), 4)
	return [Color("#bfa884"), Color("#ac9472"), Color("#c9b491"), Color("#b39c7a")][k]


## An arch of points across z: half as wide as w, h high.
func _rib(z: float, w: float, h: float, x := 0.0, y := 0.0, n := 12) -> Array:
	var ring: Array = []
	for k in n + 1:
		var a := PI * k / n
		ring.append(Vector3(x + signf(cos(a)) * pow(absf(cos(a)), 0.72) * w, y + pow(sin(a), 0.82) * h, z))
	return ring


func _sphinx() -> void:
	var b := PaperKit.Builder.new(80)
	b.skin = PaperKit.ROCK
	var body: Array = []
	for q: Array in [[-31.0, 2.6, 5.0], [-29.6, 5.0, 8.4], [-26.5, 6.0, 10.2], [-21.0, 6.3, 10.8], [-14.0, 5.5, 10.0], [-7.0, 5.6, 10.4], [-2.0, 5.8, 11.4], [1.0, 5.2, 11.0], [3.2, 4.0, 9.2]]:
		body.append(_rib(q[0], q[1], q[2]))
	_loft(b, Folds.I, body, _bed)
	for e: float in [-1.0, 1.0]:
		var leg: Array = []      # the great paws, stretched out in front
		for q: Array in [[-3.0, 2.1, 5.0], [2.0, 1.9, 3.6], [8.0, 1.75, 2.9], [14.0, 1.8, 2.8], [16.4, 2.05, 2.9], [17.6, 1.9, 2.2]]:
			leg.append(_rib(q[0], q[1], q[2], e * 4.4, 0.0, 8))
		_loft(b, Folds.I, leg, _bed)
		for t in 4:
			_loft(b, Folds.I, [_rib(16.6, 0.48, 1.9, e * 4.4 - 1.42 + t * 0.95, 0.0, 6), _rib(18.4, 0.44, 1.5, e * 4.4 - 1.42 + t * 0.95, 0.0, 6), _rib(19.0, 0.26, 0.8, e * 4.4 - 1.42 + t * 0.95, 0.0, 6)], _bed)
		var ham: Array = []      # haunch, and the hind foot beside it
		for q: Array in [[-29.0, 0.8, 3.0], [-27.5, 2.0, 6.4], [-23.5, 2.7, 8.0], [-19.5, 2.2, 6.6], [-17.0, 1.0, 3.4]]:
			ham.append(_rib(q[0], q[1], q[2], e * 5.4, 0.0, 9))
		_loft(b, Folds.I, ham, _bed)
		_loft(b, Folds.I, [_rib(-24.0, 1.2, 2.4, e * 7.6, 0.0, 7), _rib(-15.0, 1.15, 2.0, e * 7.6, 0.0, 7), _rib(-13.2, 0.8, 1.3, e * 7.6, 0.0, 7)], _bed)
	Folds.bar(b, Vector3(5.0, 1.0, -31.0), Vector3(8.8, 0.9, -25.0), 0.6, 0.5, [_bed(Vector3(0, 1, 0)), _bed(Vector3(0, 2, 0))])
	b.skin = PaperKit.STONE
	b.box(Vector3(0, 2.0, 4.6), Vector3(3.0, 4.4, 0.6), Folds.I, STONE[2])      # the king's tablet between the paws
	b.skin = PaperKit.CARD
	_writing(b, Folds.at(0, 2.2, 4.93), 4, 5, 0.52, 31)
	_face(b, Folds.at(0, 10.2, 1.6), 1.0, false)
	var node := Node3D.new()
	node.add_child(node_of(b.mesh()))
	node.transform = Folds.at(SPHINX.x, _track.terrain.at(SPHINX) - 0.2, SPHINX.y, PI * 0.5 + 0.30)
	add_child(node)
	for k in 7:
		_room.append([SPHINX + Vector2(14.0 - k * 8.0, 0), 9.0])
	var n := PaperKit.Builder.new(82)
	n.skin = PaperKit.ROCK
	var c := Color("#cfb08a")
	var tip := Vector3(0, -0.55, 1.0)
	for e: float in [-1.0, 1.0]:
		var ink := PaperKit.lin(c.darkened(0.08 if e > 0.0 else 0.0))
		n.tri3(Vector3(0, 0.95, 0.12), Vector3(e * 0.62, -0.6, 0.0), tip, Vector3(e * 0.8, 0.2, 0.5).normalized(), ink, ink, ink)
	var ink := PaperKit.lin(c.darkened(0.25))
	n.tri3(Vector3(-0.62, -0.6, 0), Vector3(0.62, -0.6, 0), tip, Vector3.DOWN, ink, ink, ink)
	n.tri3(Vector3(-0.62, -0.6, 0), Vector3(0.62, -0.6, 0), Vector3(0, 0.95, 0.12), Vector3.BACK * -1.0, ink, ink, ink)
	_nose = node_of(n.mesh())
	node.add_child(_nose)
	_nose_home = Vector3(0, 14.05, 6.42)
	_nose.position = _nose_home
	_puff = _world.puffs(26, 2.2, 1.6)
	_puff.one_shot = true
	_puff.emitting = false
	_puff.explosiveness = 0.9
	_puff.color = Color("#e6d8b8")
	_puff.direction = Vector3.UP
	_puff.spread = 70.0
	_puff.initial_velocity_min = 1.5
	_puff.initial_velocity_max = 5.0


## A king's head in its striped cloth, chin at about the origin, looking along +z: 9.6 m high at a scale of 1.
func _face(b: PaperKit.Builder, xf: Transform3D, k: float, nose := true, golden := false) -> void:
	var at := xf * Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	var skin := Color("#cfb08a") if not golden else GOLD.lightened(0.12)
	var cloth := [Color("#d6bd86"), Color("#6d8a9c")] if not golden else [GOLD, LAPIS]
	var was := b.skin
	b.skin = PaperKit.CARD
	var rows := 15
	var wide := func(t: float) -> Vector2:      # the cloth seen from above, at t from the shoulders to the crown
		var w := lerpf(3.5, 4.9, smoothstep(0.0, 0.42, t)) if t < 0.42 else 4.9 * sqrt(maxf(1.0 - pow((t - 0.42) / 0.60, 2.2), 0.0))
		return Vector2(w, w * 0.72)
	for r in rows:
		var t0 := float(r) / rows
		var t1 := float(r + 1) / rows
		var a: Vector2 = wide.call(t0)
		var c: Vector2 = wide.call(t1)
		for q in 14:
			var u := TAU * q / 14.0
			var v := TAU * (q + 1) / 14.0
			var p0 := Vector3(cos(u) * a.x, t0 * 9.4, sin(u) * a.y)
			var p1 := Vector3(cos(v) * a.x, t0 * 9.4, sin(v) * a.y)
			var p2 := Vector3(cos(v) * c.x, t1 * 9.4, sin(v) * c.y)
			var p3 := Vector3(cos(u) * c.x, t1 * 9.4, sin(u) * c.y)
			b.quad(at * p0, at * p1, at * p2, at * p3, (at.basis * Vector3(cos((u + v) * 0.5), (a.x - c.x) * 0.8, sin((u + v) * 0.5))).normalized(), PaperKit.lin((cloth[r % 2] as Color).darkened(0.05 * (q % 2))))
	for e: float in [-1.0, 1.0]:      # its two ends, down over the shoulders
		for r in 9:
			b.box(Vector3(e * (3.35 - r * 0.05), 1.9 - r * 0.62, 2.7 + 0.05 * r), Vector3(1.9, 0.62, 0.9), at, cloth[r % 2])
		b.box(Vector3(e * 2.85, 4.4, 2.6), Vector3(0.5, 1.5, 0.8), at, skin.darkened(0.06))      # ears
		b.box(Vector3(e * 2.95, 4.4, 2.95), Vector3(0.22, 0.9, 0.3), at, skin.darkened(0.25))
	b.skin = PaperKit.ROCK if not golden else PaperKit.CARD
	var rings: Array = []
	for q: Array in [[0.5, 1.0, 1.1], [0.95, 1.75, 1.7], [1.9, 2.3, 2.1], [3.4, 2.55, 2.25], [4.8, 2.6, 2.3], [6.2, 2.5, 2.2]]:
		var ring: Array = []
		for s in 9:
			var a := lerpf(-0.15, PI + 0.15, s / 8.0)
			ring.append(Vector3(cos(a) * q[1], q[0], 2.3 + sin(a) * q[2]))
		rings.append(ring)
	_loft(b, at, rings, func(p: Vector3) -> Color: return skin.darkened(0.04 * (int(p.x * 1.7 + 9.0) % 2)), true)
	b.skin = PaperKit.CARD
	Folds.lathe(b, at * Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.86)), Vector3(0, 6.0, 1.75)), [[3.0, 0.0], [3.02, 0.62], [2.8, 0.7]], [GOLD, GOLD.darkened(0.1)], 14, 0.03)      # the band
	for e: float in [-1.0, 1.0]:
		var eye := at * Transform3D(Basis(Vector3.UP, e * 0.36), Vector3(e * 1.08, 4.55, 4.42))
		_flat(b, eye * Folds.at(0, 0, 0.06), [Vector2(-0.72, 0.0), Vector2(-0.1, -0.3), Vector2(0.72, -0.04), Vector2(0.1, 0.32)], PaperKit.CREAM)
		b.box(Vector3(0, 0.0, 0.08), Vector3(0.4, 0.44, 0.1), eye, Color("#33291f"))
		b.box(Vector3(0.09, 0.09, 0.14), Vector3(0.1, 0.1, 0.04), eye, Color("#ffe6a8"), Color(-1, 0, 0), true)
		b.box(Vector3(e * 0.25, 0.36, 0.03), Vector3(1.75, 0.13, 0.16), eye, INK)
		b.box(Vector3(e * 0.95, -0.02, 0.0), Vector3(0.62, 0.12, 0.14), eye, INK)
		b.box(Vector3(e * 0.1, 0.82, 0.0), Vector3(1.7, 0.18, 0.3), eye * Transform3D(Basis(Vector3.BACK, -e * 0.08), Vector3.ZERO), LAPIS if golden else skin.darkened(0.28))
	if nose:
		b.tri3(at * Vector3(0, 4.9, 4.55), at * Vector3(-0.55, 3.3, 4.45), at * Vector3(0, 3.35, 5.4), (at.basis * Vector3(-0.8, 0.2, 0.5)).normalized(), PaperKit.lin(skin), PaperKit.lin(skin), PaperKit.lin(skin))
		b.tri3(at * Vector3(0, 4.9, 4.55), at * Vector3(0.55, 3.3, 4.45), at * Vector3(0, 3.35, 5.4), (at.basis * Vector3(0.8, 0.2, 0.5)).normalized(), PaperKit.lin(skin.darkened(0.08)), PaperKit.lin(skin.darkened(0.08)), PaperKit.lin(skin.darkened(0.08)))
	else:
		_flat(b, at * Folds.at(0, 4.0, 4.62), [Vector2(-0.6, -0.65), Vector2(0.55, -0.7), Vector2(0.4, 0.3), Vector2(0.05, 0.85), Vector2(-0.35, 0.2)], skin.lightened(0.16))
	b.box(Vector3(0, 2.55, 4.42), Vector3(1.7, 0.24, 0.4), at, skin.darkened(0.22))
	b.box(Vector3(0, 2.3, 4.36), Vector3(1.3, 0.28, 0.46), at, skin.darkened(0.12))
	for r in 5:
		b.box(Vector3(0, 0.55 - r * 0.42, 3.75 + r * 0.1), Vector3(0.75 - r * 0.02, 0.42, 0.75), at, [GOLD, LAPIS][r % 2] if golden else [skin.darkened(0.1), skin.darkened(0.2)][r % 2])
	Folds.lathe(b, at * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 6.5, 4.35)), [[0.26, 0.0], [0.3, 0.5], [0.62, 1.0], [0.5, 1.5], [0.0, 1.7]], [GOLD, TEAL, GOLD], 8, 0.05)      # the cobra
	b.skin = was


# --- the ball ----------------------------------------------------------------------------------------------------

## A trough of cut stone down the hill beside the road, columns along its far side, and the ball that knocks them over.
func _trough() -> void:
	var run := _track._stretch(_track.def.ball)
	_run = run if run.x < run.y else Vector2(run.x, run.y + _track.length)
	var b := PaperKit.Builder.new(90)
	b.wear = 0.3
	var hand := _track.hand
	var long := _run.y - _run.x
	var n := int(long / 4.0)
	for k in n:
		var s0 := _run.x + long * k / n
		var s1 := _run.x + long * (k + 1) / n
		var spot := func(s: float, lat: float, y: float) -> Vector3: return edge(s, lat * hand, y)
		var tone: Color = (STONE[k % 4] as Color).lerp(STONE[2], 0.5)
		b.skin = PaperKit.STONE
		b.quad(spot.call(s0, 6.6, 0.1), spot.call(s1, 6.6, 0.1), spot.call(s1, 14.4, 0.1), spot.call(s0, 14.4, 0.1), Vector3.UP, PaperKit.lin(tone.darkened(0.06)))
		var out := Vector3(_track.nrm[_track.index_at(s0)].x, 0, _track.nrm[_track.index_at(s0)].y) * hand
		b.quad(spot.call(s0, 14.4, 0.1), spot.call(s1, 14.4, 0.1), spot.call(s1, 14.4, 1.7), spot.call(s0, 14.4, 1.7), -out, PaperKit.lin(tone))
		b.quad(spot.call(s0, 15.4, 1.7), spot.call(s1, 15.4, 1.7), spot.call(s1, 15.8, -3.0), spot.call(s0, 15.8, -3.0), out, PaperKit.lin(tone.darkened(0.1)))
		b.quad(spot.call(s0, 14.4, 1.7), spot.call(s1, 14.4, 1.7), spot.call(s1, 15.4, 1.7), spot.call(s0, 15.4, 1.7), Vector3.UP, PaperKit.lin(tone.lightened(0.14)))
		b.skin = PaperKit.CARD
		var mid: Vector3 = spot.call((s0 + s1) * 0.5, 14.36, 0.92)
		_writing(b, Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), mid), 3, 1, 0.9, k)
		if k % 3 == 1 and k < n - 2:
			var c := PaperKit.Builder.new(91)
			c.wear = 0.3
			_pillar(c, Folds.I, 6.4, 0.7, k)
			var post := node_of(c.mesh())
			post.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), spot.call((s0 + s1) * 0.5, 13.6, 0.1))
			add_child(post)
			_posts.append([post, post.basis, (s0 + s1) * 0.5 - _run.x, 0.0, 0.0])
	# The shrine it comes out of, and the bank of sand that stops it.
	var first := _track.back      # the top of the hill is where the drawn lap begins
	var top := _run.y if first else _run.x
	var xf := along(top, 10.5 * hand) * (Transform3D() if not first else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	b.skin = PaperKit.STONE
	for e: float in [-1.0, 1.0]:
		b.prism(PackedVector2Array([Vector2(-1.2, -3.0), Vector2(1.2, -3.0), Vector2(0.8, 8.4), Vector2(-0.8, 8.4)]), -2.4, 2.4, xf * Folds.at(e * 5.1, 0, -3.4), STONE[2])
	b.box(Vector3(0, 9.0, -3.4), Vector3(13.0, 1.6, 5.4), xf, STONE[1])
	b.box(Vector3(0, 4.0, -6.2), Vector3(11.0, 11.0, 0.6), xf, STONE[3])
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 9.9, -3.4), Vector3(13.8, 0.5, 6.2), xf, GOLD)
	_mark(b, xf * Folds.at(0, 9.0, -0.66), 0, 1.6, RED)
	for e: float in [-1.0, 1.0]:
		_writing(b, xf * Folds.at(e * 3.6, 9.0, -0.66), 4, 1, 0.9, 40 + int(e))
		_writing(b, xf * Folds.at(e * 5.1, 3.8, -0.96), 1, 6, 0.95, 44 + int(e))
	add(b)
	var foot := _run.x if first else _run.y
	var heap := Folds.heap(95, 7.4, 4.6, [SAND[0], SAND[1], SAND[2]])
	var bank := node_of(heap)
	bank.transform = along(foot, 10.6 * hand, -0.4) * Folds.at(0, 0, 4.4 if not first else -4.4)
	add_child(bank)
	var s := _run.x
	while s < _run.y + 8.0:
		_room.append([_track.pos_at(s, 11.0 * hand), 8.0])
		s += 6.0
	_ball = Node3D.new()
	add_child(_ball)
	_stone = node_of(_boulder())
	_ball.add_child(_stone)
	_dust = _world.puffs(22, 2.4, 1.2)
	_dust.color = Color("#e6d8b8")
	_dust.direction = Vector3.UP
	_dust.spread = 60.0
	_dust.initial_velocity_min = 1.0
	_dust.initial_velocity_max = 3.4
	_dust.emitting = false
	_set_ball(0.0)


const BALL := 3.1

func _boulder() -> Mesh:
	var b := PaperKit.Builder.new(97)
	var axle := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	b.skin = PaperKit.STONE
	var rings: Array = []
	for k in 11:
		var a := PI * k / 10.0
		rings.append([BALL * sin(a), -cos(a) * BALL] if k in range(1, 10) else [0.0, -cos(a) * BALL])
	Folds.lathe(b, axle, rings, [STONE[1], STONE[0], STONE[3], STONE[2], STONE[1], STONE[1], STONE[2], STONE[3], STONE[0], STONE[1]], 20, 0.05)
	b.skin = PaperKit.CARD
	for k in 20:      # a belt of writing round the middle between two gold bands
		var turn := Transform3D(Basis(Vector3.RIGHT, TAU * (k + 0.5) / 20.0), Vector3.ZERO)
		_mark(b, turn * Folds.at(0, 0, BALL * 1.012), k * 5 + 2, 0.66, INK)
		for e: float in [-1.0, 1.0]:
			b.box(Vector3(e * 0.72, 0, BALL * 0.965), Vector3(0.2, 1.0, 0.14), turn, GOLD)
	for e: float in [-1.0, 1.0]:      # and a golden beetle on either end
		var cap := Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(e * BALL * 0.985, 0, 0))
		_mark(b, cap, 6, 2.2, GOLD)
		for k in 10:
			var a := TAU * k / 10.0
			_mark(b, Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3.ZERO) * Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -0.62), Vector3.ZERO) * Folds.at(0, 0, BALL * 1.01), k, 0.7, RED if k % 2 else LAPIS)
	return b.mesh()


func _set_ball(d: float) -> void:
	var s := _run.x + d if not _track.back else _run.y - d
	var at := edge(s, 10.5 * _track.hand, 0.1 + BALL)
	var t := _track.tang[_track.index_at(s)] * (1.0 if not _track.back else -1.0)
	_ball.position = at
	_ball.rotation.y = atan2(t.x, t.y)
	_dust.position = at - Vector3(0, BALL - 0.4, 0)


func _push_ball(delta: float, car: Car, quiet: bool) -> void:
	var long := _run.y - _run.x
	var s: float = _run.x + _roll.d if not _track.back else _run.y - float(_roll.d)
	var ahead := wrapf(s - car.s, -_track.length * 0.5, _track.length * 0.5)
	if not _roll.go:
		_dust.emitting = false
		var ready := ahead < 16.0 and ahead > -12.0 if not _track.back else ahead < 150.0 and ahead > 60.0
		if _roll.done:
			if absf(ahead) > 150.0 or _track.back and absf(ahead) > 90.0 and car.s > _run.y + 60.0:
				_reset_ball()
		elif ready and car.speed() > 5.0:
			_roll.go = true
			if not quiet and _sfx:
				_sfx.play("rockfall", -4.0, 0.7)
	else:
		# Downhill with the cars it keeps just ahead of the player; when the lap goes the other way it comes down to meet them.
		var left: float = long - _roll.d
		var want := clampf(car.vel.length() + (8.0 - ahead) * 0.8, 9.0, 46.0) if not _track.back else 27.0
		want = minf(want, sqrt(maxf(left, 0.0) * 2.0 * 16.0) + 0.5)
		_roll.v = move_toward(_roll.v, want, delta * (24.0 if want > _roll.v else 60.0))
		_roll.d = minf(_roll.d + _roll.v * delta, long)
		_set_ball(_roll.d)
		_ball.position.y += absf(sin(float(_roll.d) * 0.3)) * 0.22
		_stone.rotation.x += _roll.v * delta / BALL
		_dust.emitting = _roll.v > 5.0
		if left < 0.3:
			_roll.go = false
			_roll.done = true
			_poof(_ball.position - Vector3(0, 1.0, 0))
			if not quiet and _sfx:
				_sfx.play("rockfall", -8.0 - absf(ahead) * 0.1, 0.55)
	for p: Array in _posts:      # over they go, away from the road
		var along_: float = p[2] if not _track.back else long - float(p[2])
		if _roll.d > along_ - 1.0 and (_roll.go or _roll.done) and p[3] < 1.0:
			p[4] += delta * (1.2 + 5.0 * float(p[3]))
			p[3] = minf(float(p[3]) + float(p[4]) * delta, 1.0)
			(p[0] as Node3D).basis = (p[1] as Basis) * Basis(Vector3.RIGHT, float(p[3]) * 1.42)
			if p[3] >= 1.0 and not quiet and _sfx:
				_sfx.play_at("rockfall", Vector2(p[0].position.x, p[0].position.z), car.pos, 70.0, -8.0, 1.3)


func _reset_ball() -> void:
	_roll = {"d": 0.0, "v": 0.0, "go": false, "done": false}
	_set_ball(0.0)
	for p: Array in _posts:
		p[3] = 0.0
		p[4] = 0.0
		(p[0] as Node3D).basis = p[1]


func _poof(at: Vector3) -> void:
	_puff.position = at
	_puff.restart()
	_puff.emitting = true


# --- the storm ---------------------------------------------------------------------------------------------------

## A cliff of rolling sand along the outside of the last bends, made of card like everything else, and a veil across the view.
func _wall_of_sand() -> void:
	_storm = _track._stretch(_track.def.storm)
	if _storm.y < _storm.x:
		_storm.y += _track.length
	var line: Array = []      # a smooth way round, well clear of the road
	for q: Array in [[-112, 184], [-150, 187], [-186, 185], [-216, 176], [-238, 154], [-247, 124], [-246, 86], [-243, 48], [-240, 14], [-228, -14], [-206, -32], [-176, -40]]:
		line.append(Vector2(q[0], q[1]))
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 9
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/storm.gdshader")
	_world.materials.append(mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in line.size() - 1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k + 1]
		var way := (c - a).normalized()
		var inward := Vector2(way.y, -way.x)
		if inward.dot(Vector2(-170, 80) - a) < 0.0:
			inward = -inward
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = mesh
		many.instance_count = int(a.distance_to(c) * 1.6)
		for q in many.instance_count:
			var lane := q % 3
			var p := a.lerp(c, (q + rng.randf()) / many.instance_count) - inward * lane * 4.6
			many.set_instance_transform(q, Transform3D(Basis(Vector3.UP, atan2(inward.x, inward.y) - PI * 0.5), Vector3(p.x, _track.ground(p) - 1.5, p.y)))
			many.set_instance_color(q, Color.WHITE.darkened(rng.randf() * 0.14))
			many.set_instance_custom_data(q, Color(rng.randf(), rng.randf_range(3.4, 5.6) + lane * 0.9, lane * 0.5, rng.randf()))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(minf(a.x, c.x) - 22, -6, minf(a.y, c.y) - 22), Vector3(absf(a.x - c.x) + 44, 46, absf(a.y - c.y) + 44))
		add_child(node)
	var spots: Array = []      # sand streaming over the road
	for q: Array in [[-150, 152], [-190, 150], [-212, 128], [-214, 100], [-210, 74], [-204, 44], [-194, 18], [-172, 2]]:
		var i := _track.nearest(Vector2(q[0], q[1]))
		spots.append([Vector3(q[0] - 12.0, _track.elev[i] + 1.4, q[1]), 1.5, 9, 0.52])
	plume(spots, [Color("#fff0d0"), Color("#f6e4c0")], {"life": 2.2, "way": Vector3(26, 1.8, -7), "scatter": 3.6, "grow": 2.4, "shade": Vector3(0.93, 0.88, 0.82), "squash": 0.4})
	var over := CanvasLayer.new()
	over.layer = 0
	add_child(over)
	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/veil.gdshader")
	m.set_shader_parameter("sheet", preload("res://assets/textures/relief_drift.png"))
	_veil.material = m
	_veil.visible = false
	over.add_child(_veil)


# --- buildings and statues ---------------------------------------------------------------------------------------

## A column like a bundle of reeds, painted in bands, with an opening flower at the top.
func _pillar(b: PaperKit.Builder, xf: Transform3D, h: float, r: float, k: int, broken := false) -> void:
	var was := b.skin
	b.skin = PaperKit.STONE
	Folds.lathe(b, xf, [[r * 1.45, -0.6], [r * 1.45, 0.35], [r * 1.05, 0.45]], [STONE[3], STONE[2]], 12, 0.03)
	var rings: Array = [[r * 0.9, 0.4]]
	var cols: Array = []
	var n := 7
	for q in n:
		var y := 0.4 + (h - 0.8) * (q + 1) / n
		rings.append([r * lerpf(1.02, 0.84, (q + 1.0) / n), y])
		cols.append((STONE[(q + k) % 4] as Color) if q % 2 == 0 else [Color("#b98a68"), Color("#8fa098"), Color("#c4a878"), Color("#93a0ae")][(q / 2 + k) % 4])
	Folds.lathe(b, xf, rings, cols, 12, 0.07)
	if broken:
		Folds.lathe(b, xf, [[r * 0.84, h - 0.4], [r * 0.5, h + 0.2], [0.0, h - 0.1]], [STONE[2]], 12, 0.12)
	else:
		b.skin = PaperKit.CARD
		Folds.lathe(b, xf, [[r * 0.86, h - 0.4], [r * 0.95, h - 0.1], [r * 1.75, h + 1.1], [r * 1.65, h + 1.2], [0.0, h + 1.2]], [Color("#c9a04c"), Color("#7f9c8c"), Color("#b5654a"), STONE[2]], 12, 0.08)
		b.box(Vector3(0, h + 1.45, 0), Vector3(r * 2.0, 0.6, r * 2.0), xf, STONE[2])
	b.skin = was


## The gateway over the road: two leaning towers carved with kings, poles with streamers, and no lintel, which fell long ago.
func _pylon() -> Node3D:
	var b := PaperKit.Builder.new(110)
	b.wear = 0.3
	for e: float in [-1.0, 1.0]:
		var at := Folds.at(e * 15.4, 0, 0)
		var rows := 9
		for r in rows:
			var y0 := -0.6 + r * 1.8
			var y1 := y0 + 1.8
			var w := func(y: float) -> Vector2: return Vector2(7.2 - y * 0.075, 2.9 - y * 0.06)
			for f: Array in ALL:
				var turn := at * Transform3D(Basis(Vector3.UP, f[0]), Vector3.ZERO)
				var wide_first := absf(sin(f[0])) < 0.5
				var a: Vector2 = w.call(y0)
				var c: Vector2 = w.call(y1)
				var u0 := a.x if wide_first else a.y
				var u1 := c.x if wide_first else c.y
				var o0 := a.y if wide_first else a.x
				var o1 := c.y if wide_first else c.x
				var n := 5 if wide_first else 2
				b.skin = PaperKit.STONE
				for q in n:
					var s0 := -1.0 + 2.0 * q / n
					var s1 := -1.0 + 2.0 * (q + 1) / n
					var dice := fposmod(sin(r * 12.9 + q * 78.2 + float(f[0]) * 37.7 + e) * 437.5, 1.0)
					b.quad(turn * Vector3(s0 * u0, y0, o0), turn * Vector3(s1 * u0, y0, o0), turn * Vector3(s1 * u1, y1, o1), turn * Vector3(s0 * u1, y1, o1), turn.basis.z, PaperKit.lin((STONE[int(dice * 89.0) % 4] as Color).lerp(STONE[r % 4], 0.5)))
		b.skin = PaperKit.CARD
		b.box(Vector3(0, 15.9, 0), Vector3(13.4, 0.5, 4.9), at, PALE)
		b.prism(PackedVector2Array([Vector2(-2.1, 16.1), Vector2(2.1, 16.1), Vector2(2.9, 17.4), Vector2(-2.9, 17.4)]), -6.4, 6.4, at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), LAPIS)
		b.box(Vector3(0, 17.55, 0), Vector3(14.2, 0.35, 6.2), at, GOLD)
		for f: float in [1.0, -1.0]:
			var face := at * Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI) * Basis(Vector3.RIGHT, -0.06), Vector3(0, 0, f * 2.98))
			_painted(b, face * Folds.at(-1.6 * e * f, 5.6, 0.05), 3 if e > 0.0 else 1, 8.6, -e * f)
			_writing(b, face * Folds.at(3.4 * e * f, 9.6, 0.0), 2, 6, 1.0, 50 + int(e * 2 + f))
			_bar(b, face * Folds.at(0, 0, 0.04), 0.0, 5.1, 12.8, 0.3, RED)
			for x: float in [-4.6, 4.6]:
				Folds.bar(b, at * Vector3(x, 0, f * 3.5), at * Vector3(x, 21.0, f * 3.0), 0.2, 0.12, [Color("#8a5a3a"), Color("#7a4d30")], 6)
				for q in 3:
					b.quad(at * Vector3(x, 20.8 - q * 0.9, f * 3.0), at * Vector3(x, 20.0 - q * 0.9, f * 3.0), at * Vector3(x + 3.4, 19.7 - q * 0.9 + 0.3 * sin(q), f * 3.1), at * Vector3(x + 3.4, 20.3 - q * 0.9, f * 3.1), Vector3(0, 0, f), PaperKit.lin([RED, PALE, LAPIS][q]))
	Folds.bunting(b, Vector3(-8.4, 13.0, 0), Vector3(8.4, 13.0, 0), 1.6, 20, [RED, PALE, LAPIS, GOLD])
	return node_of(b.mesh())


## A king on his throne, 12 m of him.
func _colossus(seed_v: int) -> Node3D:
	var b := PaperKit.Builder.new(120 + seed_v)
	b.wear = 0.35
	b.skin = PaperKit.ROCK
	var c := Color("#bfa27c")
	b.box(Vector3(0, 0.5, 0.4), Vector3(6.0, 1.8, 8.0), Folds.I, STONE[3], STONE[2])
	b.box(Vector3(0, 3.0, -1.4), Vector3(5.0, 3.6, 4.2), Folds.I, c.darkened(0.12))
	b.box(Vector3(0, 6.2, -3.1), Vector3(4.2, 4.6, 0.9), Folds.I, c.darkened(0.12))
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 1.05, 3.1, 2.1), Vector3(1.5, 3.7, 1.5), Folds.I, c)
		b.box(Vector3(e * 1.05, 1.7, 3.1), Vector3(1.5, 0.7, 2.2), Folds.I, c.lightened(0.05))
		b.box(Vector3(e * 1.05, 5.1, 0.9), Vector3(1.6, 1.2, 4.0), Folds.I, c.lightened(0.05))
		b.box(Vector3(e * 2.35, 7.2, -1.4), Vector3(1.1, 2.9, 1.3), Folds.I, c)
		b.box(Vector3(e * 2.0, 6.0, 0.5), Vector3(1.0, 0.8, 3.2), Folds.I, c.darkened(0.04))
		_writing(b, Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(e * 2.53, 3.0, -1.4)), 3, 3, 0.8, 70 + seed_v)
	b.prism(PackedVector2Array([Vector2(-1.5, 5.4), Vector2(1.5, 5.4), Vector2(2.3, 8.6), Vector2(-2.3, 8.6)]), -2.4, -0.7, Folds.I, c)
	b.box(Vector3(0, 5.8, 0.4), Vector3(3.3, 0.3, 3.2), Folds.I, PALE.darkened(0.08))
	b.skin = PaperKit.CARD
	_face(b, Folds.at(0, 8.5, -2.0), 0.42)
	Folds.lathe(b, Folds.at(0, 12.0, -1.5), [[0.9, 0.0], [1.15, 0.9], [0.8, 1.0], [0.62, 1.9], [0.28, 2.5], [0.0, 2.6]], [RED.lightened(0.1), RED.lightened(0.1), PALE, PALE], 10, 0.05)
	return node_of(b.mesh())


## The little ones either side of the avenue: a lion with a ram's head on a block.
func _ram() -> Mesh:
	var b := PaperKit.Builder.new(130)
	b.wear = 0.25
	var c := Color("#c2ad8c")
	b.skin = PaperKit.STONE
	b.box(Vector3(0, 0.45, 0), Vector3(1.7, 1.5, 4.0), Folds.I, STONE[3], STONE[2])
	b.skin = PaperKit.ROCK
	_loft(b, Folds.at(0, 1.2, 0), [_rib(-1.8, 0.4, 0.7, 0, 0, 7), _rib(-1.3, 0.66, 1.1, 0, 0, 7), _rib(-0.2, 0.55, 0.95, 0, 0, 7), _rib(0.7, 0.58, 1.25, 0, 0, 7), _rib(1.0, 0.4, 1.0, 0, 0, 7)], func(_p: Vector3) -> Color: return c)
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 0.45, 1.36, 1.2), Vector3(0.36, 0.34, 1.4), Folds.I, c.lightened(0.05))
		for k in 7:      # horns
			var a0 := 0.6 - k * 0.75
			var a1 := a0 - 0.75
			var r0 := 0.44 - k * 0.035
			Folds.strut(b, Vector3(e * (0.34 + k * 0.03), 2.45 + sin(a0) * r0, 0.8 + cos(a0) * r0 * -1.0), Vector3(e * (0.37 + k * 0.03), 2.45 + sin(a1) * (r0 - 0.035), 0.8 - cos(a1) * (r0 - 0.035)), 0.2 - k * 0.012, STONE[k % 2])
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 2.5, 0.85), Vector3(0.6, 0.72, 0.7), Folds.I, c.lightened(0.04))
	b.prism(PackedVector2Array([Vector2(1.1, 2.15), Vector2(1.75, 2.1), Vector2(1.75, 2.4), Vector2(1.1, 2.8)]), -0.24, 0.24, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), c)
	return b.mesh()


func _obelisk(k: int, h: float) -> Mesh:
	var b := PaperKit.Builder.new(140 + k)
	b.wear = 0.2
	b.skin = PaperKit.STONE
	b.box(Vector3(0, 0.3, 0), Vector3(3.0, 1.5, 3.0), Folds.I, STONE[3], STONE[2])
	var c := Color("#c49a80")
	for f: Array in ALL:
		var turn := Transform3D(Basis(Vector3.UP, f[0]), Vector3.ZERO)
		b.quad(turn * Vector3(-0.95, 1.0, 0.95), turn * Vector3(0.95, 1.0, 0.95), turn * Vector3(0.62, h, 0.62), turn * Vector3(-0.62, h, 0.62), turn.basis.z, PaperKit.lin(c.darkened(0.06 * absf(sin(float(f[0]))))))
		b.skin = PaperKit.CARD
		_writing(b, turn * Transform3D(Basis(Vector3.RIGHT, -0.33 / h), Vector3(0, h * 0.52, 0.83)), 1, int((h - 3.0) / 1.25), 0.95, k * 4 + int(float(f[0]) * 3.0), [Color("#7a5444")])
		b.skin = PaperKit.STONE
	b.skin = PaperKit.CARD
	_tip(b, Folds.I, 0.66, h, h + 1.3, GOLD, ALL)
	return b.mesh()


## Rows of great columns with their beams, open to the sky where the roof has gone.
func _temple() -> Node3D:
	var b := PaperKit.Builder.new(150)
	b.wear = 0.3
	b.skin = PaperKit.STONE
	b.box(Vector3(0, -0.3, 0), Vector3(24.0, 1.4, 20.0), Folds.I, STONE[3], STONE[2])
	for x in 5:
		for z in 4:
			var at := Folds.at(-9.6 + x * 4.8, 0.4, -7.2 + z * 4.8)
			var gone := (x * 3 + z * 5) % 7 == 0
			_pillar(b, at, 7.4 if not gone else 3.0 + (x % 3), 0.86, x + z, gone)
	b.skin = PaperKit.STONE
	for q: Array in [[1, 3, 0], [2, 4, 1], [0, 2, 2], [2, 4, 3]]:
		b.box(Vector3(-9.6 + (q[0] + q[1]) * 2.4, 9.9, -7.2 + q[2] * 4.8), Vector3((q[1] - q[0]) * 4.8 + 1.8, 1.0, 1.9), Folds.I, STONE[q[2]], STONE[2])
	for q in 5:
		b.box(Vector3(-0.6 + q * 1.95, 10.6, -4.8), Vector3(1.85, 0.5, 6.6), Folds.I, (STONE[q % 4] as Color), (SAND[q % 3] as Color))
	b.skin = PaperKit.CARD
	for q: Array in [[-7.0, 7.6, 0.4], [6.8, 6.0, 1.9], [11.0, 11.0, 0.8]]:
		Folds.block(b, Folds.at(q[0], 0.9, q[1], q[2]), Vector3(1.9, 1.3, 2.6), STONE[1], int(q[0]))
	return node_of(b.mesh())


## Two vast and trunkless legs of stone, and near them, half sunk, a shattered visage.
func _ruin_of_a_king() -> Node3D:
	var b := PaperKit.Builder.new(160)
	b.wear = 0.4
	var c := Color("#bfa27c")
	b.skin = PaperKit.STONE
	b.box(Vector3(0, 0.6, 0), Vector3(8.6, 2.4, 6.0), Folds.I, STONE[3], STONE[2])
	b.skin = PaperKit.ROCK
	for e: float in [-1.0, 1.0]:
		Folds.lathe(b, Folds.at(e * 1.9, 1.6, -0.4), [[1.2, 0.0], [1.05, 1.0], [1.3, 3.0], [1.15, 4.8 + e * 0.8], [1.4, 6.0 + e * 1.4], [0.7, 6.5 + e * 1.4], [0.0, 6.1 + e * 1.4]], [c, c.darkened(0.06), c.lightened(0.04), c, c.lightened(0.12)], 9, 0.06)
		b.box(Vector3(e * 1.9, 2.1, 1.3), Vector3(1.9, 0.9, 3.0), Folds.I, c)
	b.skin = PaperKit.CARD
	Folds.letters(b, Folds.at(0, 0.95, 3.04), "LOOK ON MY WORKS", 0.5, INK, 0.05)
	_face(b, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.5) * Basis(Vector3.RIGHT, -0.35), Vector3(9.5, -0.8, 3.4)), 0.72)
	b.skin = PaperKit.ROCK
	for q: Array in [[4.6, 5.4, 1.4], [13.0, -1.6, 1.8], [-6.4, 4.0, 1.2], [6.6, -3.4, 1.0]]:
		Folds.hewn(b, int(q[0] * 7.0) + 90, Vector3.ONE * float(q[2]), [-0.4, 0.1, 0.55, 1.0, PI * 0.5], [SAND[2]], [c, c.darkened(0.08)])
	return node_of(b.mesh())


## Sellers under striped cloth: carpets, spices in heaps, lamps and jars.
func _stall(k: int) -> Mesh:
	var b := PaperKit.Builder.new(170 + k)
	var stripe: Array = [[RED, PALE], [LAPIS, PALE], [TEAL, OCHRE], [Color("#c97a3a"), PALE], [Color("#7a4a78"), OCHRE]][k % 5]
	for x: float in [-2.4, 2.4]:
		for z: float in [-1.6, 1.8]:
			Folds.strut(b, Vector3(x, 0, z), Vector3(x, 2.9 if z < 0.0 else 2.4, z), 0.13, Color("#7f5f42"))
	for q in 9:
		var x0 := -2.9 + q * 0.644
		var sag := func(x: float) -> float: return 0.22 * cos(x * 1.1)
		b.quad(Vector3(x0, 3.0 - sag.call(x0), -1.9), Vector3(x0 + 0.644, 3.0 - sag.call(x0 + 0.644), -1.9), Vector3(x0 + 0.644, 2.45 - sag.call(x0 + 0.644), 2.3), Vector3(x0, 2.45 - sag.call(x0), 2.3), Vector3(0, 0.99, 0.12), PaperKit.lin(stripe[q % 2]))
		b.quad(Vector3(x0, 2.45 - sag.call(x0), 2.3), Vector3(x0 + 0.644, 2.45 - sag.call(x0 + 0.644), 2.3), Vector3(x0 + 0.6, 2.0 - sag.call(x0), 2.34), Vector3(x0 + 0.04, 2.0 - sag.call(x0), 2.34), Vector3(0, 0, 1), PaperKit.lin((stripe[(q + 1) % 2] as Color)))
	b.box(Vector3(0, 0.55, 1.1), Vector3(4.6, 1.1, 1.1), Folds.I, Color("#8a6a4a"), Color("#a5825c"))
	b.box(Vector3(0, 0.56, 1.67), Vector3(4.4, 0.86, 0.05), Folds.I, stripe[0].darkened(0.1))
	match k % 3:
		0:
			for q in 6:
				Folds.lathe(b, Folds.at(-1.9 + q * 0.76, 1.1, 1.1), [[0.34, 0.0], [0.3, 0.12], [0.0, 0.46]], [Color("#8a6a4a"), [Color("#c4502f"), Color("#e0a62e"), Color("#7f8a3a"), Color("#8f4a2c"), Color("#d8c07a"), Color("#b5402f")][q]], 9, 0.05)
		1:
			for q in 5:
				Folds.bar(b, Vector3(-1.9 + q * 0.9, 1.3, 0.75), Vector3(-1.9 + q * 0.9, 1.3, 1.5), 0.2, 0.2, [[RED, OCHRE], [LAPIS, PALE], [TEAL, RED], [OCHRE, INK], [RED, PALE]][q], 8)
			for x: float in [-1.5, 0.2, 1.7]:      # carpets hung up behind
				b.box(Vector3(x, 1.6, -1.55), Vector3(1.4, 2.0, 0.06), Folds.I, [RED, LAPIS, TEAL][int(x + 2.0) % 3])
				_bar(b, Folds.at(x, 1.6, -1.5), 0.0, 0.0, 1.0, 1.5, OCHRE)
				_flat(b, Folds.at(x, 1.6, -1.49), [Vector2(0, -0.6), Vector2(0.4, 0), Vector2(0, 0.6), Vector2(-0.4, 0)], [LAPIS, RED, RED][int(x + 2.0) % 3])
		_:
			for q in 5:
				Folds.lathe(b, Folds.at(-1.8 + q * 0.9, 1.1, 1.1), [[0.14, 0.0], [0.28, 0.2], [0.26, 0.42], [0.1, 0.56], [0.17, 0.66]], [[OCHRE, RED, OCHRE], [TEAL, PALE, TEAL], [LAPIS, PALE, LAPIS]][q % 3], 9, 0.05)
			for q in 4:
				Folds.lathe(b, Folds.at(-1.6 + q * 1.05, 1.85, 1.9), [[0.0, 0.0], [0.13, 0.1], [0.16, 0.24], [0.05, 0.36], [0.02, 0.5]], [GOLD, Color("#ffdf9a"), GOLD], 7, 0.0)
	_seller(b, Folds.at(-0.6, 0, -0.1, 0.2), k, "wave")
	_seller(b, Folds.at(1.4, 0, -0.4, -0.3), k + 3, "hips")
	_seller(b, Folds.at(0.9, 0, 3.2, PI - 0.4), k + 5, "point")
	return b.mesh()


static func _seller(b: PaperKit.Builder, xf: Transform3D, k: int, pose := "wave") -> void:
	var robe: Color = [Color("#e6dcc4"), Color("#7f9aa8"), Color("#c98f5a"), Color("#8f9a78"), Color("#b5654a"), Color("#d8c08a")][posmod(k, 6)]
	Folds.person(b, xf, robe, robe.darkened(0.08), Folk.SKINS[posmod(k * 2 + 1, 5)], [PALE, RED, Color("#5f7f95"), OCHRE][posmod(k, 4)], {"pose": pose, "hat": "wrap"})


## A length of painted wall that the roof has gone from, its top crumbled away in steps, with two of the old kings still on it.
func _relief(k: int) -> Mesh:
	var b := PaperKit.Builder.new(250 + k)
	b.wear = 0.3
	var tops := [[2, 4, 5, 5, 4, 5, 3, 1], [1, 3, 5, 4, 5, 5, 5, 3], [4, 5, 5, 3, 4, 5, 4, 2]][k % 3] as Array
	b.skin = PaperKit.STONE
	for c in 8:
		for r in int(tops[c]):
			var tone: Color = (STONE[(c * 3 + r * 5 + k) % 4] as Color).lerp(STONE[r % 4], 0.5)
			b.box(Vector3(-5.25 + c * 1.5 + (0.0 if r % 2 else 0.03), 0.55 + r * 1.1, 0), Vector3(1.49, 1.1, 1.3), Folds.at(0, 0, 0), tone, tone.lightened(0.1))
	for q in 3:
		Folds.block(b, Folds.at(-4.0 + q * 4.2, 0.3, 1.9 + 0.6 * (q % 2), q * 0.8 + k), Vector3(1.3, 0.9, 1.0), STONE[(q + k) % 4], q)
	b.skin = PaperKit.CARD
	for f: float in [1.0, -1.0]:
		var face := Transform3D(Basis(Vector3.UP, 0.0 if f > 0.0 else PI), Vector3(0, 0, f * 0.69))
		_painted(b, face * Folds.at(-0.75 * f, 0.5, 0), k + 1, 3.6, f)
		_painted(b, face * Folds.at(2.0 * f, 0.5, 0), k + 2, 3.4, -f)
		_writing(b, face * Folds.at(-2.9 * f, 1.9, 0), 2, 3, 0.62, k * 3)
		_bar(b, face, 0.0, 0.32, 11.6, 0.24, RED)
	return b.mesh()


## A tent of the people who mind the camels: dark cloth low over poles, rugs before it and a fire with a kettle.
func _tent(k: int) -> Mesh:
	var b := PaperKit.Builder.new(260 + k)
	var cloth: Array = [[Color("#5a463c"), Color("#7f6350")], [Color("#8a4636"), Color("#c9a878")], [Color("#3f5f78"), Color("#d0c0a0")]][k % 3]
	var high := func(x: float, z: float) -> float: return 0.7 + 2.1 * maxf(1.0 - absf(z) / 3.0, 0.0) * (0.78 + 0.22 * absf(cos(x * 0.9)))
	for q in 10:
		var x0 := -4.0 + q * 0.8
		var x1 := x0 + 0.8
		for z: float in [-3.0, -1.5, 0.0, 1.5]:
			var ink := PaperKit.lin(cloth[1 if q % 3 == 1 else 0])
			var p := [Vector3(x0, high.call(x0, z), z), Vector3(x1, high.call(x1, z), z), Vector3(x1, high.call(x1, z + 1.5), z + 1.5), Vector3(x0, high.call(x0, z + 1.5), z + 1.5)]
			b.quad(p[0], p[1], p[2], p[3], Vector3(0, 1.0, 0.7 if z >= 0.0 else -0.7).normalized(), ink)
		b.quad(Vector3(x0, 0, -3.05), Vector3(x1, 0, -3.05), Vector3(x1, 0.72, -3.0), Vector3(x0, 0.72, -3.0), Vector3.FORWARD, PaperKit.lin((cloth[0] as Color).darkened(0.1)))
	for x: float in [-4.0, -1.3, 1.3, 4.0]:
		Folds.strut(b, Vector3(x, 0, 3.0), Vector3(x, 1.0, 3.0), 0.12, Color("#7f5f42"))
		Folds.strut(b, Vector3(x, 0, 0), Vector3(x, 3.0, 0), 0.14, Color("#7f5f42"))
		Folds.strut(b, Vector3(x, 0.9, 3.0), Vector3(x * 1.05, 0, 4.6), 0.05, PALE)
	for q in 3:
		b.box(Vector3(-2.4 + q * 2.4, 0.05, 1.6 + 0.6 * (q % 2)), Vector3(1.7, 0.08, 2.6), Folds.at(0, 0, 0, 0.1 * (q - 1)), [RED, LAPIS, OCHRE][(q + k) % 3], [RED, LAPIS, OCHRE][(q + k) % 3])
		b.box(Vector3(-2.4 + q * 2.4, 0.10, 1.6 + 0.6 * (q % 2)), Vector3(0.9, 0.04, 1.8), Folds.at(0, 0, 0, 0.1 * (q - 1)), PALE)
	for q in 5:
		Folds.bar(b, Vector3(0, 0.1, 6.0), Vector3(cos(q * 1.25) * 0.7, 0.12, 6.0 + sin(q * 1.25) * 0.7), 0.12, 0.09, [Color("#5a4030")], 5)
	Folds.lathe(b, Folds.at(0, 0.35, 6.0), [[0.2, 0.0], [0.34, 0.2], [0.24, 0.45], [0.1, 0.5]], [INK, GOLD, INK], 8, 0.05)
	_seller(b, Folds.at(-1.9, 0, 5.4, 1.2), k, "hold")
	_seller(b, Folds.at(1.8, 0, 6.3, -1.4), k + 2, "wave")
	return b.mesh()


## The people of the dig: a crane, ladders, a sieve, tapes, and what they have found so far.
func _dig(side: float) -> Node3D:
	var b := PaperKit.Builder.new(180)
	b.wear = 0.2
	if side > 0.0:      # a golden face as big as a lorry, coming up out of the sand
		_face(b, Transform3D(Basis(Vector3.RIGHT, -PI * 0.36), Vector3(0, -0.6, 2.0)), 0.72, true, true)
		for q in 5:
			Folds.person(b, Folds.at(-4.6 + q * 2.3, 0.0, 4.2 + 0.5 * (q % 2), PI + 0.3 * sin(q)), [Color("#c9b88a"), Color("#a8b08a"), Color("#d8cba8")][q % 3], Color("#8f7c5a"), Folk.SKINS[q % 5], Color("#d8c89a"), {"pose": ["hold", "point", "phone", "hold", "cheer"][q], "hat": "pith"})
	else:      # a chariot wheel, bones and jars laid out on cloths
		for q in 6:
			var at := Folds.at(-4.5 + (q % 3) * 4.2, 0.02, -2.2 + (q / 3) * 3.6)
			b.box(Vector3(0, 0.02, 0), Vector3(3.4, 0.06, 2.6), at, PALE.darkened(0.04))
			if q % 3 == 0:
				Folds.lathe(b, at * Folds.at(0, 0.05, 0), [[1.05, 0.0], [1.05, 0.14], [0.86, 0.14], [0.86, 0.0]], [GOLD, GOLD, GOLD], 14, 0.05)
				for s in 3:
					b.box(Vector3(0, 0.1, 0), Vector3(1.8, 0.1, 0.12), at * Transform3D(Basis(Vector3.UP, s * PI / 3.0), Vector3.ZERO), GOLD.darkened(0.12))
			elif q % 3 == 1:
				for s in 4:
					Folds.lathe(b, at * Folds.at(-1.2 + s * 0.8, 0.04, 0.3 * (s % 2)), [[0.14, 0.0], [0.3, 0.35], [0.28, 0.6], [0.12, 0.8], [0.2, 0.94]], [Color("#c08a5a"), RED, Color("#c08a5a"), Color("#d2a070")], 9, 0.06)
			else:
				for s in 5:
					Folds.bar(b, at * Vector3(-1.0 + s * 0.45, 0.1, -0.8), at * Vector3(-0.8 + s * 0.42, 0.1, 0.7), 0.08, 0.08, [PALE, PALE.darkened(0.08)], 6)
		for q in 4:
			Folds.person(b, Folds.at(-3.0 + q * 2.4, 0.0, 0.6 - 0.8 * (q % 2), q * 1.4), [Color("#d8cba8"), Color("#c9b88a")][q % 2], Color("#8f7c5a"), Folk.SKINS[(q * 2 + 1) % 5], Color("#d8c89a"), {"pose": ["point", "hold", "wave", "hips"][q], "hat": "pith"})
	b.skin = PaperKit.PLANKS
	for e: float in [-1.0, 1.0]:      # sheerlegs over the pit
		Folds.strut(b, Vector3(e * 2.4 - 6.0, 0, -2.6), Vector3(-6.0, 7.2, 0), 0.22, Color("#8a6a4a"))
		Folds.strut(b, Vector3(e * 2.4 - 6.0, 0, 2.6), Vector3(-6.0, 7.2, 0), 0.22, Color("#7f5f42"))
	Folds.strut(b, Vector3(-6.0, 7.1, 0), Vector3(-6.0, 3.2, 0), 0.06, INK)
	b.box(Vector3(-6.0, 2.6, 0), Vector3(1.3, 1.0, 1.3), Folds.I, STONE[2])
	b.skin = PaperKit.CARD
	return node_of(b.mesh())


## A river boat with one tall slanting sail.
func _felucca(k: int) -> Node3D:
	var b := PaperKit.Builder.new(190 + k)
	b.skin = PaperKit.PLANKS
	var hull: Array = []
	for q: Array in [[-5.4, 0.5, 1.5], [-4.0, 1.2, 1.0], [0.0, 1.6, 0.8], [3.8, 1.1, 1.1], [6.0, 0.15, 2.0]]:
		hull.append([Vector3(-q[1], q[2], q[0]), Vector3(-q[1] * 0.7, -0.3, q[0]), Vector3(q[1] * 0.7, -0.3, q[0]), Vector3(q[1], q[2], q[0])])
	_loft(b, Folds.I, hull, func(p: Vector3) -> Color: return [Color("#5f8a94"), Color("#b5654a"), Color("#7f9a6a")][k % 3] if absf(p.x) > 0.5 else Color("#6b4d38"))
	b.box(Vector3(0, 0.7, 0), Vector3(2.0, 0.14, 7.0), Folds.I, Color("#b99a70"))
	b.skin = PaperKit.CARD
	Folds.strut(b, Vector3(0, 0.4, 1.2), Vector3(0, 6.0, 1.2), 0.2, Color("#7a5438"))
	Folds.strut(b, Vector3(0.1, 1.6, 5.2), Vector3(0.1, 12.6, -2.2), 0.16, Color("#8a6040"))
	for q in 5:
		var t0 := q / 5.0
		var t1 := (q + 1) / 5.0
		var up := func(t: float) -> Vector3: return Vector3(0.12, lerpf(1.8, 12.3, t), lerpf(5.0, -2.0, t))
		var sheet := func(t: float) -> Vector3: return Vector3(0.12 + 1.5 * sin(t * PI), lerpf(1.7, 12.3, t), lerpf(-4.6, -2.0, t))
		b.quad(up.call(t0), sheet.call(t0), sheet.call(t1), up.call(t1), Vector3(1, 0, 0), PaperKit.lin((CASING[q % 3] as Color)))
	_seller(b, Folds.at(0, 0.75, -3.4), k, "hold")
	return node_of(b.mesh())


# --- setting out -------------------------------------------------------------------------------------------------

func grass() -> Variant:
	return {"gap": 1.1, "tall": 1.0, "tone": func(p: Vector2) -> Color:
		var d := shore(p, _track.terrain)
		if d < 0.8 or d > 11.0:
			return Color(0.5, 0.5, 0.3, 0)
		var c := PaperKit.lin([Color("#94a35c"), Color("#86984f"), Color("#a3ae6a")][int(absf(p.x * 7.1 + p.y * 3.7)) % 3])
		c.a = smoothstep(11.0, 6.0, d)
		return c}


func biome_at(p: Vector2) -> Variant:
	var d := shore(p, _track.terrain)
	if d < 0.8:
		return {}
	if d < 11.0:
		return {"tall": ["palm0", "palm1", "palm2"], "low": ["reed0", "reed1", "bush0", "palm1"], "open": 0.12, "share": 0.7}
	return null


func biomes() -> Array:
	return [
		{"tall": ["palm0", "stub0", "palm2", "stub1"], "low": ["bush1", "tuft", "block0", "tuft", "boulder0", "jar"], "open": 0.26, "share": 0.42},
		{"tall": ["crag0", "stub1", "palm1"], "low": ["tuft", "bush1", "bones", "tuft", "boulder1", "block1"], "open": 0.3, "share": 0.4},
		{"tall": ["stub0", "crag1", "palm2"], "low": ["block0", "tuft", "bush1", "block1", "tuft", "jar"], "open": 0.3, "share": 0.4}]


func library(lib: Dictionary) -> void:
	for k in 3:
		lib["palm%d" % k] = Boards.palm(200 + k, [Color("#7f9a48"), Color("#6f8a3f"), Color("#93a858")], Color("#94806a"))
	for k in 2:
		lib["reed%d" % k] = _reeds(210 + k)
		lib["bush%d" % k] = Folds.clump(212 + k, 1.0, 0.8, [Color("#8f9a5a"), Color("#a3a86a")] if k == 0 else [Color("#b5a578"), Color("#a5946a"), Color("#c4b48a")], 7)
		lib["boulder%d" % k] = Folds.rock(214 + k, 0.8 + 0.4 * k, 0.7 + 0.3 * k, [SAND[2], SAND[0]], STONE)
		var c := PaperKit.Builder.new(216 + k)
		Folds.crag(c, Folds.I, Vector3(3.4 + k, 3.0 + 1.6 * k, 3.0 + k), [Color("#aa9f8c"), Color("#9b907d"), Color("#b8ad9a")], SAND[2], 216 + k)
		lib["crag%d" % k] = c.mesh()
		var s := PaperKit.Builder.new(218 + k)
		s.wear = 0.35
		_pillar(s, Folds.at(0, 0, 0) * Transform3D(Basis(Vector3.BACK, 0.10 * (k * 2 - 1)), Vector3.ZERO), 2.6 + 1.6 * k, 0.72, k, true)
		if k == 1:      # and a length of it that has rolled away
			_pillar(s, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.8, 0.45, 0.4)), 2.4, 0.66, 2, true)
		lib["stub%d" % k] = s.mesh()
		var q := PaperKit.Builder.new(220 + k)
		Folds.block(q, Folds.at(0, 0.4, 0, 0.3), Vector3(1.5, 1.1, 1.2), STONE[k], k)
		if k == 1:
			Folds.block(q, Folds.at(0.3, 1.3, 0.1, 0.8), Vector3(1.1, 0.8, 1.0), STONE[2], 5)
		_mark(q, Folds.at(0, 0.45, 0.62, 0.3), 2 + k * 4, 0.7, Color("#7a6450"))
		lib["block%d" % k] = q.mesh()
	lib["tuft"] = _reeds(224, [Color("#b5a26c"), Color("#a5925c"), Color("#c4b480")], 0.8)
	var j := PaperKit.Builder.new(226)
	Folds.lathe(j, Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.3, 0)), [[0.2, 0.0], [0.5, 0.5], [0.46, 0.9], [0.18, 1.3], [0.28, 1.45]], [Color("#a88c72"), Color("#8f5f4a"), Color("#a88c72"), Color("#b59c84")], 10, 0.06)
	lib["jar"] = j.mesh()
	var o := PaperKit.Builder.new(228)      # what is left of a camel
	for k in 6:
		for e: float in [-1.0, 1.0]:
			Folds.strut(o, Vector3(0, 0.75, -0.9 + k * 0.32), Vector3(e * 0.6, 0.5, -0.9 + k * 0.32), 0.08, PALE)
			Folds.strut(o, Vector3(e * 0.6, 0.5, -0.9 + k * 0.32), Vector3(e * 0.42, -0.1, -0.9 + k * 0.32), 0.07, PALE)
	Folds.strut(o, Vector3(0, 0.75, -1.2), Vector3(0, 0.75, 1.0), 0.14, PALE)
	Folds.strut(o, Vector3(0, 0.75, 1.0), Vector3(0.1, 0.35, 1.7), 0.13, PALE)
	o.box(Vector3(0.12, 0.34, 2.0), Vector3(0.34, 0.34, 0.7), Folds.at(0, 0, 0, 0.1), PALE)
	lib["bones"] = o.mesh()


func _reeds(seed_v: int, cols: Array = [Color("#8fa050"), Color("#a3b060"), Color("#7f9048")], size := 1.0) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	Folds.fronds(b, Folds.I, seed_v, 11, 1.5 * size, 1.9 * size, 0.12, cols, 0.5)
	return b.mesh()


func dress() -> void:
	for r: Array in _room:
		keep(r[0], r[1])
	var gate := 62.0
	across(_pylon(), gate, 0.0, 0.8, 0.2)
	for e: float in [-1.0, 1.0]:
		put(_obelisk(0 if e < 0.0 else 1, 15.0), Vector2(gate - 9.0, e * 12.4), 0.0, 2.6, 1.0)
		put(_colossus(0 if e < 0.0 else 1), Vector2(gate - 8.0, e * 21.0), -PI * 0.5, 5.0, 1.0)
	var ram := _ram()
	for k in 7:
		for e: float in [-1.0, 1.0]:
			put(ram, Vector2(-14.0 + k * 9.0, e * 11.6), 0.0 if e < 0.0 else PI, 1.8, 0.8, 1.25)
	put(_temple(), Vector2(2, 138), 0.15, 14.0, 0.9)
	put(_ruin_of_a_king(), FALLEN, 1.2, 12.0, 0.9)
	for k in 7:
		put(_stall(k), Vector2(STALLS[k][0], STALLS[k][1]), STALLS[k][2] + (PI if k < 4 else 0.0), 3.2, 0.8)
	for q: Array in [[-6, 74.6, 9.0], [-16, 74.6, 7.0], [-60, 74.4, 8.0], [-70, 74.2, 5.0], [-14, 101.6, 6.0], [8, 101.4, 8.4]]:      # what is left of the hall the jump goes through
		var b := PaperKit.Builder.new(230 + int(q[0]))
		b.wear = 0.35
		_pillar(b, Folds.I, q[2], 0.95, int(absf(q[0])), int(q[2]) % 2 == 1 or q[2] < 7.0)
		put(b.mesh(), Vector2(q[0], q[1]), 0.0, 1.8, 0.8)
	for q: Array in [[176, 40, 0], [204, 96, 1], [70, 132, 2], [-140, 60, 3], [-152, 120, 4], [250, 176, 5]]:
		put(_obelisk(2 + q[2], 9.0 + q[2] % 3 * 2.5), Vector2(q[0], q[1]), 0.3 * q[2], 2.4, 1.0)
	for k in 9:      # palms round the pool
		var a := TAU * k / 9.0 + 0.3
		put(Boards.palm(240 + k % 3, [Color("#7f9a48"), Color("#6f8a3f"), Color("#93a858")], Color("#94806a")), OASIS + Vector2(cos(a) * 24.0, sin(a) * 15.0), a, 1.6, 1.0, 1.5 + 0.2 * (k % 3))
	var hole: Dictionary = _track.jumps[0] if not _track.back else _track.jumps[-1]
	for e: float in [-1.0, 1.0]:
		var i := _track.index_at(hole.lip + hole.gap * 0.5)
		var p := _track.pts[i] + _track.nrm[i] * _track.hand * e * 13.0
		stand(_dig(e), p, 0.0 if e < 0.0 else PI, 6.0, 0.7, _track.terrain.at(p))
	if _caravan == null:
		_caravan = Herd.still("camel", 8, "", Herd.skin("camel", _world.materials), 60.0)
		_caravan.position = Vector3(OASIS.x, 0, OASIS.y)
		add_child(_caravan)
		for k in 3:
			var boat := _felucca(k)
			add_child(boat)
			_boats.append(boat)
	for q: Array in [[-104, 16, 0], [-138, -17, 1], [168, 17, 2], [196, -18, 0], [208, 108, 1], [58, 112, 2], [26, 128, 0], [30, 74, 1], [-102, 106, 2], [-138, 116, 0], [-178, 134, 1], [-196, 90, 2], [-186, 48, 0], [-150, 170, 1], [-96, 70, 2], [174, 146, 0], [70, 188, 1]]:
		var s := s_near(q[0], q[1])
		var i := _track.index_at(s)
		beside(_relief(q[2]), s, (Vector2(q[0], q[1]) - _track.pts[i]).dot(_track.nrm[i]) > 0.0, 4.5, 5.0, 0.7)
	for q: Array in [[-150, 52, 0, 0.6], [-134, 38, 1, -0.5], [-160, 32, 2, 1.6], [186, 62, 1, -1.2], [190, 84, 0, -1.8], [128, 46, 2, 0.2]]:
		put(_tent(q[2]), Vector2(q[0], q[1]), q[3], 5.0, 0.7)
	trackside([[-60, -9.8, 0.0], [213, 6, -0.8], [40, 176, 2.4]], [[-6, 15.4, PI, 4, 3.4, 0.0], [152, -10.6, 0.0, 3, 3.2, 0.0], [70, 181, PI, 3, 3.4, 0.0], [28, 104, PI, 3, 3.2, 0.0], [-108, 72.5, 0.0, 3, 3.2, 0.0]])


func loops(_kit: Sfx) -> Array:
	return [["wind", Sfx.loop("wind")]]


func new_race() -> void:
	if _ball:
		_reset_ball()
	_nose_t = -1.0
	if _nose:
		_nose.position = _nose_home
		_nose.rotation = Vector3.ZERO
	_thick = 0.0


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	_hall.chased = chased
	_shell.chased = chased
	_shell.update(delta, car)
	_push_ball(delta, car, quiet)
	_drop_nose(delta, car, quiet)
	for l: Array in _lids:
		var ahead := wrapf(float(l[2]) - car.s, -_track.length * 0.5, _track.length * 0.5)
		if absf(ahead) > 60.0 and l[3] == 0.0:
			continue
		var want := 1.0 if ahead < 30.0 and ahead > -14.0 else 0.0
		l[3] = move_toward(l[3], want, delta * 2.6)
		(l[0] as Node3D).rotation.y = -float(l[3]) * 2.1
		(l[1] as Node3D).position = Vector3(0, 0.1, 0.75 * smoothstep(0.4, 1.0, l[3]))
		(l[1] as Node3D).rotation = Vector3(0.12 * float(l[3]) * (1.0 + sin(_clock * 5.0 + float(l[2]))), 0.25 * sin(_clock * 2.6 + float(l[2])) * float(l[3]), 0)
	_blow(delta, car, quiet)
	if _caravan and car.pos.distance_to(OASIS) < 170.0:
		for k in 8:      # nose to tail round the water
			var a := _clock * 0.05 + k * 0.17
			var p := Vector2(cos(a) * 33.0, sin(a) * 22.0)
			var on := Vector2(-sin(a) * 33.0, cos(a) * 22.0).normalized()
			Herd.pose(_caravan, k, Transform3D(Basis(Vector3.UP, atan2(on.x, on.y)).scaled(Vector3.ONE * (1.25 if k % 4 else 1.4)), Vector3(p.x, _track.ground(OASIS + p), p.y)), _clock * 2.6 + k, 1.0, 0.0)
	for k in _boats.size():
		var t := fposmod(_clock * (0.010 + 0.003 * k) + k * 0.37, 1.0)
		var boat: Node3D = _boats[k]
		var way := 1.0 if k % 2 else -1.0
		boat.transform = Transform3D(Basis(Vector3.UP, way * PI * 0.5) * Basis(Vector3.BACK, 0.05 * sin(_clock * 0.9 + k)), Vector3(lerpf(-190.0, 250.0, t if way > 0.0 else 1.0 - t), LEVEL + 0.1 * sin(_clock * 1.1 + k), RIVER + 17.0 + k * 9.0))


## Sooner or later it had to happen: as the player leaps past, the nose falls off.
func _drop_nose(delta: float, car: Car, quiet: bool) -> void:
	var ahead := wrapf(s_near(-36, 88) - car.s, -_track.length * 0.5, _track.length * 0.5)
	if _nose_t < 0.0:
		if absf(ahead) < 26.0 and car.speed() > 5.0:
			_nose_t = 0.0
			if not quiet and _sfx:
				_sfx.play("rockfall", -10.0, 1.5)
		return
	if absf(ahead) > 150.0:
		_nose_t = -1.0
		_nose.position = _nose_home
		_nose.rotation = Vector3.ZERO
		return
	var was := _nose_t
	_nose_t += delta
	var t := maxf(_nose_t - 0.35, 0.0)      # it wobbles first
	const DOWN := 1.42
	if _nose_t < 0.35:
		_nose.rotation.z = 0.12 * sin(_nose_t * 60.0)
	elif t < DOWN:
		_nose.position = _nose_home + Vector3(0, -0.5 * 13.0 * t * t, 3.2 * t)
		_nose.rotation = Vector3(t * 4.4, 0, t * 1.2)
	else:
		var u := minf((t - DOWN) / 0.6, 1.0)
		_nose.position = Vector3(0, 0.75 + 2.6 * u * (1.0 - u), _nose_home.z + 3.2 * DOWN + u * 1.6)
		_nose.rotation = Vector3(DOWN * 4.4 + u * 1.6, 0, 1.7)
		if was - 0.35 < DOWN:
			_poof(_nose.global_position)
			if not quiet and _sfx:
				_sfx.play_at("rockfall", SPHINX, car.pos, 90.0, -4.0, 1.1)


## In the storm the far end of the road goes, then most of the rest.
func _blow(delta: float, car: Car, quiet: bool) -> void:
	var s := car.s if car.s > _storm.x - 60.0 else car.s + _track.length
	var deep := smoothstep(_storm.x, _storm.x + 45.0, s) * (1.0 - smoothstep(_storm.y - 40.0, _storm.y, s))
	_thick = move_toward(_thick, 0.0 if quiet else deep, delta * 0.9)
	_veil.visible = _thick > 0.02
	if _veil.visible:
		(_veil.material as ShaderMaterial).set_shader_parameter("amount", _thick * (0.82 + 0.18 * sin(_clock * 0.9) * sin(_clock * 1.7)))
		(_veil.material as ShaderMaterial).set_shader_parameter("ink", _world.env.ambient_light_color.lerp(_world.sun.light_color, 0.6) * Color("#d8c39a") * clampf(0.35 + _world.sun.light_energy, 0.35, 1.0))
	near_sound("wind", car, car.pos + Vector2((1.0 - deep) * 60.0, 0), 60.0, -4.0, quiet, delta)
