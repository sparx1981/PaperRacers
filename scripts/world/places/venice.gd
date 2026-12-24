extends Place
## Venice: a town that stands in the sea. The lagoon and its gondolas along the start, the Grand Canal between its palaces, St
## Mark's Square with the bell tower and the cafes, lanes of tall painted houses over small canals, and a street at high tide.

const WHITE := Color("#efe6d4")
const PALE := Color("#ddd2bd")
const WALLS := [Color("#d3a874"), Color("#bb7460"), Color("#d6a096"), Color("#e4d6b4"), Color("#a5665a"), Color("#dcc088"), Color("#c48d78"), Color("#c3a29c")]
const TILES := [Color("#b06a50"), Color("#bd7a5e"), Color("#a45f48"), Color("#b87258")]
const SHUT := [Color("#3f6b52"), Color("#6b4a33"), Color("#4b6f86"), Color("#7a3a34")]
const SEA := -1.5
const TIDE := -0.17          # how high the water stands in the drowned street
const SQUARE := Rect2(100, 112, 104, 98)
const TOWER := Vector2(140, 141)
const CUTS := [84.0, 54.0, 24.0]      # the small canals run away from the lagoon at these x
const FLOOD := Rect2(-126, 126, 84, 33)

var _boats: Array = []       # [node, x along the canal, metres a second, metres off the middle, bob]
var _racers: Array = []      # the regatta on the lagoon: [node, x, z, pace]
var _skiffs: Array = []


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 7.0, "sea": SEA, "open_sea": true, "patchy": 0.0, "road": Color("#7a7470"), "loam": Color("#a8a096"), "under": [Color("#b9ae9c"), Color("#aca08e")], "ends": Color("#c7b79b"),
		"wall": [WHITE, PALE, Color("#f6efe0")], "rail": "stone", "rail_cols": [WHITE, PALE, Color("#f6efe0")], "legs": "stone", "leg_col": Color("#d8ccb4"), "edge": Color("#f6efe0"), "line": Color("#f6efe0"),
		"kerb": [Color("#b5302a"), Color("#f4ead6")], "lamps": true, "lamp_col": Color("#6a4a5a"), "lamp_glow": Color("#ffc9d8"), "props": "table", "dust": Color("#d8ccb4"), "plain_ends": true,
		"paving": {
			"riva": {"cols": [Color("#8d8680"), Color("#857e78"), Color("#938c85")], "long": 3.0, "joint": Color("#d9cfbb"), "side": Color("#cfc2a8"), "grip": 1.0},
			"square": {"cols": [Color("#8f8984"), Color("#96908a"), Color("#88827d"), Color("#918b85")], "long": 5.0, "joint": Color("#f0e8d8"), "side": Color("#cfc2a8"), "grip": 0.97},
			"ponte": {"cols": [Color("#a59a8b"), Color("#9b9081")], "long": 1.0, "side": Color("#e2d7c0"), "grip": 0.96, "card": true},
			"flood": {"cols": [Color("#6f7b7a"), Color("#687473"), Color("#75807e")], "long": 3.0, "joint": Color("#96a3a0"), "side": Color("#cfc2a8"), "grip": 0.84, "water": true}}}


## The middle of the Grand Canal, which winds through the town from side to side.
static func canal(x: float) -> float:
	return 64.5 + 14.0 * sin(TAU * (x + 118.0) / 332.0) * smoothstep(-118.0, -88.0, x) * smoothstep(216.0, 186.0, x)


## How far inland p is; less than nothing in the water.
static func shore(p: Vector2, t: Terrain) -> float:
	var d := minf(absf(p.y - canal(p.x)) - 13.0, p.y + 10.5)
	for x: float in CUTS:
		if x > 60.0 or p.y > canal(p.x):
			d = minf(d, absf(p.x - x) - 4.5)
	# The town's own edge, and islands out in the lagoon.
	d = minf(d, 46.0 - t.out(p) + t.roll(p) * 14.0)
	for s: Array in [[112, -78, 27], [-60, -84, 20], [20, -108, 24]]:
		d = maxf(d, float(s[2]) - p.distance_to(Vector2(s[0], s[1])) + t.fine(p) * 6.0)
	return d


static func land(p: Vector2, t: Terrain) -> float:
	var dry := -0.2
	var q := (p - FLOOD.get_center()).abs() - FLOOD.size * 0.5
	var out := maxf(q.x, q.y) if q.x < 0.0 or q.y < 0.0 else Vector2(q.x, q.y).length()
	if out < 11.0:      # a hollow with an uneven rim, just higher than the tide: the water runs out on it as it does on a beach
		out += t.fine(p * 1.7) * 2.6 + t.roll(p * 2.3) * 1.6
		dry = lerpf(-0.5, -0.1, smoothstep(-5.0, 0.6, out)) if out < 5.6 else lerpf(-0.1, -0.2, smoothstep(5.6, 9.0, out))
	return lerpf(-3.6, dry, clampf(shore(p, t) / 1.4 + 0.5, 0.0, 1.0))


func make() -> void:
	var flags := [Color("#a8a198"), Color("#a09990"), Color("#b0a99f")]
	ground(_world.concrete(), func(p: Vector2, h: float, _n: Vector3) -> Color:
		if h < -0.8:
			return Color("#8d8a78").lerp(Color("#5f7a72"), smoothstep(-0.8, -2.2, h))
		if SQUARE.has_point(p):      # white bands across the grey, as in the real one
			return Color("#d2ccc0") if posmod(int(floorf(p.x / 3.0)), 4) == 0 or posmod(int(floorf(p.y / 3.0)), 6) == 0 else Color("#928d88")
		if shore(p, _track.terrain) > 0.0 and p.y < -30.0:
			return [Color("#8f9a58"), Color("#7d8f4a"), Color("#9aa362")][_rng.randi() % 3]
		return flags[posmod(int(floorf(p.x / 3.0)) + int(floorf(p.y / 3.0)) * 2, 3)], func(p: Vector2) -> bool: return p.y < -30.0)
	water(SEA, func(p: Vector2) -> Color:
		return Color("#4fb0a6").lerp(Color("#3f94b8"), smoothstep(-14.0, -50.0, p.y)).lerp(Color("#3f94b8"), smoothstep(20.0, 60.0, _track.terrain.out(p))))
	var b := PaperKit.Builder.new(9)
	_quays(b)
	_rialto(b)
	_poles(b)
	add(b)
	_tide()
	_furniture()


## Stone edges to everything the water touches.
func _quays(b: PaperKit.Builder) -> void:
	var was := b.skin
	b.skin = PaperKit.BLOCKS
	var r := _track.terrain.area
	var x := r.position.x
	while x < r.end.x:      # both banks of the Grand Canal
		for s: float in [-1.0, 1.0]:
			var p := Vector2(x, canal(x) + s * 13.0)
			var q := Vector2(x + 3.0, canal(x + 3.0) + s * 13.0)
			if CUTS.any(func(c: float) -> bool: return absf((p.x + q.x) * 0.5 - c) < 4.6 and (c > 60.0 or s > 0.0)):
				continue
			if _track.terrain.out((p + q) * 0.5) < 44.0:
				_edge_stone(b, p, q, Vector2(0, -s), 3.4)
		x += 3.0
	for c: float in CUTS:      # the small canals, between what is under their bridges
		for s: float in [-1.0, 1.0]:
			var z := -9.0 if c > 60.0 else canal(c) + 13.0
			while z < r.end.y and _track.terrain.out(Vector2(c, z)) < 44.0:
				if absf(z + 1.5 - canal(c)) > 13.0:
					_edge_stone(b, Vector2(c + s * 4.0, z), Vector2(c + s * 4.0, z + 3.0), Vector2(-s, 0), 2.4)
				z += 3.0
	x = -150.0
	while x < 256.0:      # the lagoon side, but for where the road itself is the edge
		var i := _track.nearest(Vector2(x + 1.5, 0))
		if (i < 0 or _track.kind[1 if _track.back else 0][i] not in [Track.DROP, Track.RAIL] or _track.pts[i].y > 4.0) and absf(x + 1.5 - CUTS[0]) > 4.6:
			_edge_stone(b, Vector2(x, -10.4), Vector2(x + 3.0, -10.4), Vector2(0, -1), 2.6)
			if int(x / 3.0) % 3 == 0:
				Folds.lathe(b, Folds.at(x + 1.0, 0.0, -9.4), [[0.24, 0.0], [0.18, 0.5], [0.3, 0.62], [0.0, 0.7]], [Color("#4a4d52")], 8)
		x += 3.0
	b.skin = was


## Three metres of quay: a white lip, a wall stained green where the water has been, and flags behind it. `out` points to the water.
func _edge_stone(b: PaperKit.Builder, p: Vector2, q: Vector2, out: Vector2, deep: float) -> void:
	var i := _track.nearest((p + q) * 0.5)
	if i >= 0 and _track.clearance((p + q) * 0.5, true) < Track.WIDTH * 0.5 + 0.6:
		return
	var o := Vector3(out.x, 0, out.y)
	var a := Vector3(p.x, 0, p.y)
	var c := Vector3(q.x, 0, q.y)
	var up := Vector3(0, -0.04, 0)
	var lip := up + Vector3(0, 0.12, 0)
	b.quad(a + o * 0.3 - Vector3(0, 1.15, 0), c + o * 0.3 - Vector3(0, 1.15, 0), c + o * 0.3 + lip, a + o * 0.3 + lip, o, PaperKit.lin(Color("#cdbfa5") if int(p.x + p.y) % 2 else Color("#c2b398")))
	b.quad(a + o * 0.32 - Vector3(0, 3.6, 0), c + o * 0.32 - Vector3(0, 3.6, 0), c + o * 0.32 - Vector3(0, 1.1, 0), a + o * 0.32 - Vector3(0, 1.1, 0), o, PaperKit.lin(Color("#5f7f62")))
	b.quad(a + o * 0.3 + lip, c + o * 0.3 + lip, c - o * 0.35 + lip, a - o * 0.35 + lip, Vector3.UP, PaperKit.lin(Color("#f1e9d8")))
	b.quad(a - o * 0.35 + lip, c - o * 0.35 + lip, c - o * 0.35 + up, a - o * 0.35 + up, -o, PaperKit.lin(Color("#d8ccb4")))
	b.quad(a - o * 0.35 + up, c - o * 0.35 + up, c - o * deep + up, a - o * deep + up, Vector3.UP, PaperKit.lin(Color("#b7ab97") if int((p.x + p.y) / 3.0) % 2 else Color("#ada18d")))


## The Rialto: two arcades of white arches climbing with the road, a higher one on the crown, and a balustrade along the water side.
func _rialto(b: PaperKit.Builder) -> void:
	var mid := s_near(-132, 65)
	for side: float in [-1.0, 1.0]:
		for k in 7:
			var s := mid + (k - 3) * 6.2
			var big := k == 3
			var h := 5.0 if big else 3.5
			var xf := along(s, side * 8.4, -0.3) * Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3.ZERO)      # facing the road
			var w := 6.0
			for x: float in [-1.0, 1.0]:
				b.skin = PaperKit.BLOCKS
				b.box(Vector3(x * (w * 0.5 - 0.4), h * 0.36 - 0.5, 0), Vector3(0.8, h * 0.72 + 1.0, 1.7), xf, WHITE, PALE)
			b.skin = PaperKit.GRANITE
			_arch(b, xf * Folds.at(0, h * 0.62, 0), w - 1.6, 1.3, 1.7, WHITE)
			b.box(Vector3(0, h * 0.62 + 1.75, 0), Vector3(w, 0.9, 1.9), xf, Color("#f6efe0"), PALE)
			b.skin = PaperKit.CARD
			b.box(Vector3(0, 0.7, -0.5), Vector3(w - 1.8, 1.4, 0.4), xf, [Color("#7a3a34"), Color("#3f6b52"), Color("#4b6f86")][k % 3])      # a shop inside
			b.box(Vector3(0, 1.75, -0.2), Vector3(w - 1.8, 0.7, 0.1), xf, Color("#ffe2a0"), Color(-1, 0, 0), true)
			Seaside.cloth(b, xf * Vector3(-w * 0.5 + 0.7, h * 0.6, 0.7), xf * Vector3(w * 0.5 - 0.7, h * 0.6, 0.7), xf * Vector3(w * 0.5 - 0.7, h * 0.6 - 0.7, 1.9), xf * Vector3(-w * 0.5 + 0.7, h * 0.6 - 0.7, 1.9), 9, [Color("#c4302b"), Color("#2f7f6a"), Color("#e2a83a")][(k + int(side)) % 3])
			Folds.gable(b, xf * Folds.at(0, h * 0.62 + 2.2, 0), w - 0.2, 1.9, 1.0, TILES, 0.25, 3, WHITE)


## Half a ring of voussoirs over an opening `w` wide, its springing at the origin.
func _arch(b: PaperKit.Builder, xf: Transform3D, w: float, rise: float, deep: float, col: Color, thick := 0.42, pointed := 0.0) -> void:
	var n := 8
	for k in n:
		var a := PI * k / n
		var c := PI * (k + 1) / n
		var spot := func(t: float, out: float) -> Vector3:
			return Vector3(cos(t) * (w * 0.5 + out), sin(t) * (rise + out) + pointed * pow(sin(t), 6.0), 0)
		var i0: Vector3 = spot.call(a, 0.0)
		var i1: Vector3 = spot.call(c, 0.0)
		var o0: Vector3 = spot.call(a, thick)
		var o1: Vector3 = spot.call(c, thick)
		var ink := PaperKit.lin(col.darkened(0.05 * (k % 2)))
		for z: float in [-0.5, 0.5]:
			var f := Vector3(0, 0, z * deep)
			b.quad(xf * (i0 + f), xf * (i1 + f), xf * (o1 + f), xf * (o0 + f), (xf.basis * Vector3(0, 0, signf(z))).normalized(), ink)
		var h := Vector3(0, 0, deep * 0.5)
		b.quad(xf * (i0 - h), xf * (i0 + h), xf * (i1 + h), xf * (i1 - h), (xf.basis * -(i0 + i1)).normalized(), PaperKit.lin(col.darkened(0.2)))
		b.quad(xf * (o0 - h), xf * (o0 + h), xf * (o1 + h), xf * (o1 - h), (xf.basis * (o0 + o1)).normalized(), ink)


## Striped mooring poles, in threes along the water.
func _poles(b: PaperKit.Builder) -> void:
	var paint := [[Color("#c4302b"), WHITE], [Color("#2f6fb3"), WHITE], [Color("#2f7f6a"), Color("#e8c36a")]]
	var spots: Array = []
	for k in 13:
		spots.append(Vector2(-118.0 + k * 27.0, -14.6 - 0.8 * (k % 2)))
	for k in 15:
		var x := -112.0 + k * 21.0
		if absf(x - 84.0) > 8.0:
			spots.append(Vector2(x, canal(x) + (11.2 if k % 2 else -11.2)))
	for n in spots.size():
		for k in 3:
			var p: Vector2 = spots[n] + Vector2(k * 1.5 - 1.5, 0.5 * sin(n + k * 2.0))
			if _track.clearance(p) < Track.WIDTH * 0.5 + 1.5 and p.y < 30.0 or _track.in_gap(s_near(p.x, p.y)) and _track.clearance(p) < 9.0:
				continue
			var c: Array = paint[n % 3]
			var lean := Transform3D(Basis(Vector3.BACK, 0.05 * sin(n * 2.0 + k)), Vector3(p.x, 0, p.y))
			var y := -3.4
			for q in 9:
				Folds.lathe(b, lean, [[0.17, y], [0.17, y + 0.72]], [c[q % 2]], 7, 0.04)
				y += 0.72
			Folds.lathe(b, lean, [[0.23, y], [0.27, y + 0.16], [0.0, y + 0.42]], [Color("#e8b23a")], 7)


## High water in the street: one clear sheet, and duckboards for those on foot.
func _tide() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flood.gdshader")
	var from := _world.sea(TIDE)
	for k: String in ["relief", "bed", "bed_rect"]:
		m.set_shader_parameter(k, from.get_shader_parameter(k))
	m.set_shader_parameter("level", TIDE)
	_world.materials.append(m)
	var b := PaperKit.Builder.new(3)
	var r := FLOOD.grow(4.5)
	var x := r.position.x
	while x < r.end.x:
		var z := r.position.y
		while z < r.end.y:
			b.quad(Vector3(x, TIDE, z), Vector3(x + 6.0, TIDE, z), Vector3(x + 6.0, TIDE, z + 6.0), Vector3(x, TIDE, z + 6.0), Vector3.UP, PaperKit.lin(Color("#5fa79c")))
			z += 6.0
		x += 6.0
	add(b, m, false)
	var w := PaperKit.Builder.new(5)
	w.skin = PaperKit.PLANKS
	for z: float in [127.6, 157.0]:
		for k in 24:
			var at := Vector3(-120.0 + k * 3.2, 0.32, z)
			w.box(at, Vector3(3.1, 0.1, 1.1), Folds.I, [Color("#a87a4c"), Color("#b98a5a"), Color("#9a6d42")][k % 3])
			w.box(at + Vector3(0, -0.4, 0), Vector3(0.1, 0.8, 1.0), Folds.I, Color("#5d6873"))
			if k % 3 == 1:
				var coat: Color = [Color("#d8402f"), Color("#2f6fb3"), Color("#e8b23a"), Color("#2f7f6a")][(k / 3) % 4]
				Folds.person(w, Folds.at(at.x, 0.37, z, PI if z > 140.0 else 0.0), coat, Color("#3b4252"), Folk.SKINS[k % 5], Color(-1, 0, 0), {"pose": ["wave", "phone", "cheer", "point"][k % 4]})
	add(w)


## Cafe tables where the road sweeps through the square, more afloat in the drowned street, and barrels by the landing stages.
func _furniture() -> void:
	var on := func(kind: String, p: Vector2, turn: float) -> void:
		var i := _track.nearest(p)
		if i >= 0 and _track.pts[i].distance_to(p) > Track.WIDTH * 0.5 + 1.2 and not _track.over_water(p):
			smash.append([kind, Vector3(p.x, maxf(_track.ground(p), -0.5) if not FLOOD.has_point(p) else -0.5, p.y), turn])
	for k in 5:
		for q in 3:
			on.call("cafe", Vector2(118.0 + q * 4.6, 146.0 + k * 5.0 + 1.4 * (q % 2)), k * 1.3 + q)
			on.call("cafe", Vector2(170.0 + q * 4.4, 154.0 + k * 4.6 + 1.6 * (q % 2)), k * 0.9 + q * 2.0)
	for k in 6:
		on.call("cafe", Vector2(-112.0 + k * 11.5, 149.6 + 1.2 * (k % 2)), k * 1.7)
		on.call("cafe", Vector2(-106.0 + k * 11.5, 132.4 - 1.0 * (k % 2)), k * 1.1)
	for k in 5:
		on.call("barrels" if k % 2 else "crates", Vector2(134.0 + k * 10.0, 9.4), k * 0.6)


# --- houses ------------------------------------------------------------------------------------------------------

## A window with a pointed head on the wall that xf faces out of: stone frame, lit pane, a sill, perhaps a balcony.
func _lancet(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, lit: bool, frame := WHITE) -> void:
	var n := (xf.basis * Vector3.BACK).normalized()
	for coat in 2:
		var hw := w * 0.5 + (0.14 if coat == 0 else 0.0)
		var top := h * 0.5 + (0.05 if coat == 0 else 0.0)
		var tip := top + w * (0.85 if coat == 0 else 0.62)
		var z := 0.05 + 0.03 * coat
		var ink := PaperKit.lin(frame) if coat == 0 else PaperKit.lin(Color("#ffdf9e") if lit else Color("#46606e"), 0.0 if lit else 1.0)
		b.quad(xf * Vector3(-hw, -h * 0.5, z), xf * Vector3(hw, -h * 0.5, z), xf * Vector3(hw, top, z), xf * Vector3(-hw, top, z), n, ink)
		b.tri3(xf * Vector3(-hw, top, z), xf * Vector3(hw, top, z), xf * Vector3(0, tip, z), n, ink, ink, ink)
	b.box(Vector3(0, -h * 0.5 - 0.08, 0.1), Vector3(w + 0.44, 0.13, 0.22), xf, frame)


func _balcony(b: PaperKit.Builder, xf: Transform3D, w: float) -> void:
	b.box(Vector3(0, 0, 0.45), Vector3(w, 0.14, 0.9), xf, WHITE)
	b.box(Vector3(0, 0.72, 0.84), Vector3(w, 0.1, 0.12), xf, WHITE)
	for k in int(w / 0.34):
		b.box(Vector3(-w * 0.5 + 0.17 + k * 0.34, 0.38, 0.84), Vector3(0.09, 0.62, 0.09), xf, PALE)


## The flared pots of Venice's chimneys.
func _pot(b: PaperKit.Builder, xf: Transform3D) -> void:
	b.box(Vector3(0, 0.6, 0), Vector3(0.55, 1.3, 0.55), xf, Color("#c98f72"))
	Folds.lathe(b, xf * Folds.at(0, 1.2, 0), [[0.3, 0.0], [0.62, 0.75], [0.62, 0.86], [0.0, 0.9]], [Color("#d8a584"), WHITE, Color("#6a4a44")], 8, 0.08)
	b.hearths.append([xf * Vector3(0, 2.15, 0), 0.6])


## A tall house: plaster worn to the brick at its foot, shutters, flowers, a tiled roof; some with a deck on the roof, a shop below.
func house(seed_v: int, floors: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	b.wear = 0.3
	var wall: Color = WALLS[seed_v % 8]
	var shut: Color = SHUT[(seed_v / 2) % 4]
	var w := 6.6 + 1.2 * (seed_v % 2)
	var d := 6.4
	var h := floors * 2.7 + 0.5
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, h * 0.5 - 0.5, 0), Vector3(w, h + 1.0, d), Folds.I, wall)
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, 0.0, 0), Vector3(w + 0.12, 1.5, d + 0.12), Folds.I, Color("#b0705a"))
	for f: Array in Folds.faces(w, d):      # where the damp has climbed and the plaster has let go
		for k in 2:
			Folds.bare_patch(b, Folds.on_wall(Folds.I, f, (rng.randf() - 0.5) * (float(f[2]) - 1.6), [1.0, h - 1.3][k] + rng.randf_range(-0.2, 0.5)), rng.randf_range(0.5, 1.0), rng.randi() % 50)
	b.skin = PaperKit.GRANITE
	if seed_v % 2 == 0:      # dressed stones up the corners
		for x: float in [-1.0, 1.0]:
			for k in int((h - 1.2) / 0.62):
				var big := 0.62 if k % 2 else 0.4
				b.box(Vector3(x * (w * 0.5 - big * 0.5 + 0.05), 1.2 + k * 0.62, d * 0.5 - 0.16), Vector3(big, 0.5, 0.44), Folds.I, PALE)
	b.box(Vector3(0, 0.82, 0), Vector3(w + 0.2, 0.16, d + 0.2), Folds.I, WHITE)
	b.box(Vector3(0, h - 0.1, 0), Vector3(w + 0.5, 0.28, d + 0.5), Folds.I, WHITE)
	var faces := Folds.faces(w, d)
	for f in 4:
		var n := 3 if f == 0 else 2
		for fl in floors:
			for k in n:
				var x := (k - (n - 1) * 0.5) * float(faces[f][2]) / n
				var at := Folds.on_wall(Folds.I, faces[f], x, 1.75 + fl * 2.7)
				if f == 0 and fl == 0:
					if k == 1:
						Folds.door(b, Folds.on_wall(Folds.I, faces[f], x, 0.05), 1.1, 2.0, shut, WHITE)
					elif seed_v % 3 == 0:      # a shop front with its awning
						b.box(Vector3(0, -0.1, 0.05), Vector3(1.7, 1.4, 0.08), at, Color("#ffe2a0"), Color(-1, 0, 0), true)
						Seaside.cloth(b, at * Vector3(-1.0, 1.0, 0.05), at * Vector3(1.0, 1.0, 0.05), at * Vector3(1.0, 0.5, 1.1), at * Vector3(-1.0, 0.5, 1.1), 6, [Color("#c4302b"), Color("#2f7f6a"), Color("#e2a83a")][seed_v % 3])
					else:
						_lancet(b, at, 0.8, 1.0, true)
					continue
				var lit := rng.randf() < 0.7
				if fl == 1 and f == 0:
					_lancet(b, at, 0.85, 1.35, lit)
					if k == 1:
						_balcony(b, at * Folds.at(0, -0.85, 0.02), 1.9)
				else:
					Folds.window(b, at, 0.75, 1.1, WHITE, lit, shut if (k + fl + f) % 3 else Color(-1, 0, 0))
				if f % 2 == 0 and rng.randf() < 0.4:      # a box of geraniums
					b.box(Vector3(0, -0.72, 0.28), Vector3(0.95, 0.2, 0.26), at, Color("#a85530"))
					for q in 4:
						Folds.lathe(b, at * Folds.at(-0.33 + q * 0.22, -0.6, 0.3), [[0.15, 0.0], [0.0, 0.26]], [[Color("#d8402f"), Color("#5f8f45"), Color("#e87aa0"), Color("#5f8f45")][q]], 5, 0.1)
	if seed_v % 4 == 1:      # flat, with a wooden deck to sit out on
		b.box(Vector3(0, h + 0.05, 0), Vector3(w, 0.12, d), Folds.I, Color("#c98f72"))
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, h + 1.1, 0), Vector3(4.2, 0.12, 4.0), Folds.I, Color("#b98a5a"))
		for x: float in [-2.0, 2.0]:
			for z: float in [-1.9, 1.9]:
				b.box(Vector3(x, h + 1.0, z), Vector3(0.14, 2.0, 0.14), Folds.I, Color("#8a5a3b"))
		for z: float in [-1.9, 1.9]:
			b.box(Vector3(0, h + 1.95, z), Vector3(4.1, 0.1, 0.1), Folds.I, Color("#8a5a3b"))
		b.skin = PaperKit.CARD
		Folds.lathe(b, Folds.at(0.7, h + 1.1, 0.4), [[1.2, 1.7], [0.6, 2.05], [0.0, 2.25]], [[Color("#d8402f"), Color("#e8b23a")][seed_v % 2], WHITE], 8, 0.06)
	else:
		Folds.hip(b, Folds.at(0, h, 0), w + 0.9, d + 0.9, 1.5, TILES, 0.3, 4)
		_pot(b, Folds.at(w * 0.27, h + 0.4, -d * 0.2))
	if seed_v % 4 == 2:
		_pot(b, Folds.at(-w * 0.3, h + 0.4, d * 0.16))
	return b.mesh()


## A flat window for walls seen from a distance: frame, pane, sill and shutters, in as few faces as will do.
func _pane(b: PaperKit.Builder, at: Transform3D, w: float, h: float, lit: bool, shut: Color, open := true) -> void:
	var n := (at.basis * Vector3.BACK).normalized()
	var flat := func(x: float, y: float, z: float, wide: float, tall: float, ink: Color) -> void:
		b.quad(at * Vector3(x - wide, y - tall, z), at * Vector3(x + wide, y - tall, z), at * Vector3(x + wide, y + tall, z), at * Vector3(x - wide, y + tall, z), n, ink)
	b.skin = PaperKit.PLASTER
	flat.call(0.0, 0.0, 0.03, w * 0.5 + 0.13, h * 0.5 + 0.13, PaperKit.lin(WHITE))
	b.skin = PaperKit.PLANKS
	if open:
		flat.call(0.0, 0.0, 0.05, w * 0.5, h * 0.5, PaperKit.lin(Color("#ffdf9e") if lit else Color("#46606e"), 0.0 if lit else 1.0))
		flat.call(0.0, 0.0, 0.07, 0.04, h * 0.5, PaperKit.lin(WHITE))
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * (w * 0.5 + 0.12 + w * 0.25), 0, 0.07), Vector3(w * 0.48, h + 0.1, 0.09), at, shut)
	else:
		for s: float in [-1.0, 1.0]:
			flat.call(s * w * 0.25, 0.0, 0.06 + 0.02 * s, w * 0.24, h * 0.5, PaperKit.lin(shut))
	b.box(Vector3(0, -h * 0.5 - 0.12, 0.12), Vector3(w + 0.4, 0.1, 0.24), at, PALE)


## The houses behind: plainer, but no two alike in shape. Some have a lower wing, a gable, an upper room or a deck on the roof.
func block(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7
	var b := PaperKit.Builder.new(seed_v)
	b.wear = 0.4
	var kind := seed_v % 6
	var parts := [[Vector2(0, 0), Vector2(9.4, 9.0), 6.0 + 1.6 * (seed_v % 3)]]
	if kind in [1, 4]:
		parts = [[Vector2(-1.9, 0), Vector2(5.6, 9.0), 8.4 - 0.4 * kind], [Vector2(2.8, 0.8), Vector2(3.8, 7.4), 5.2]]
	elif kind == 5:
		parts = [[Vector2(0, -1.4), Vector2(9.4, 6.2), 7.6], [Vector2(-1.6, 3.0), Vector2(6.0, 3.0), 3.4]]
	for n in parts.size():
		var mid: Vector2 = parts[n][0]
		var size: Vector2 = parts[n][1]
		var h: float = parts[n][2]
		var at := Folds.at(mid.x, 0, mid.y)
		var wall: Color = WALLS[(seed_v * 3 + n * 2) % 8]
		var shut: Color = SHUT[(seed_v + n) % 4]
		b.skin = PaperKit.PLASTER
		b.box(Vector3(0, h * 0.5 - 0.5, 0), Vector3(size.x, h + 1.0, size.y), at, wall)
		b.skin = PaperKit.BRICK
		b.box(Vector3(0, 0.0, 0), Vector3(size.x + 0.12, 1.3, size.y + 0.12), at, Color("#b0705a"))
		for f: Array in Folds.faces(size.x, size.y):
			var many := maxi(1, int(float(f[2]) / 2.5))
			Folds.bare_patch(b, Folds.on_wall(at, f, (rng.randf() - 0.5) * (float(f[2]) - 2.0), rng.randf_range(1.0, h - 1.0)), rng.randf_range(0.6, 1.2), rng.randi() % 50)
			for fl in int(h / 2.6):
				for k in many:
					var spot := Folds.on_wall(at, f, (k - (many - 1) * 0.5) * float(f[2]) / many, h - 1.4 - fl * 2.5)
					if rng.randf() < 0.88:
						_pane(b, spot, 0.8, 1.2, rng.randf() < 0.55, shut, rng.randf() < 0.75)
		b.skin = PaperKit.PLASTER
		b.box(Vector3(0, h - 0.08, 0), Vector3(size.x + 0.4, 0.24, size.y + 0.4), at, WHITE)
		if kind == 2 or n == 1 and kind != 5:
			Folds.gable(b, at * Folds.at(0, h, 0) * (Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) if size.y > size.x else Folds.I), maxf(size.x, size.y), minf(size.x, size.y), 1.7, TILES, 0.3, 4, wall)
		elif kind == 3:      # flat, with a room on top and washing out to dry
			b.skin = PaperKit.TILES
			b.box(Vector3(0, h + 0.04, 0), Vector3(size.x, 0.1, size.y), at, Color("#c98f72"))
			b.skin = PaperKit.PLASTER
			for f: Array in Folds.faces(size.x - 0.2, size.y - 0.2):
				b.box(Vector3(0, 0.35, 0), Vector3(float(f[2]), 0.7, 0.2), Folds.on_wall(at, f, 0, h), wall.lightened(0.08))
			b.box(Vector3(-2.0, h + 1.2, -1.6), Vector3(4.2, 2.4, 4.4), at, wall.lightened(0.05))
			_pane(b, at * Folds.at(-2.0, h + 1.2, 0.6), 0.9, 1.2, true, shut)
			Folds.hip(b, at * Folds.at(-2.0, h + 2.4, -1.6), 5.0, 5.2, 1.1, TILES, 0.3, 3)
			b.skin = PaperKit.CANVAS
			for k in 4:
				b.box(Vector3(0.9 + k * 0.85, h + 1.25, 1.6), Vector3(0.7, 0.9, 0.04), at, [Color("#f4efe4"), Color("#d8604a"), Color("#f4efe4"), Color("#6f9ab8")][k])
			b.skin = PaperKit.PLANKS
			Folds.strut(b, at * Vector3(0.3, h + 1.75, 1.6), at * Vector3(4.3, h + 1.75, 1.6), 0.05, WHITE)
			for x: float in [0.3, 4.3]:
				Folds.strut(b, at * Vector3(x, h, 1.6), at * Vector3(x, h + 1.8, 1.6), 0.09, Color("#8a5a3b"))
		else:
			Folds.hip(b, at * Folds.at(0, h, 0), size.x + 0.8, size.y + 0.8, 1.9, TILES, 0.3, 4)
		b.skin = PaperKit.CARD
		_pot(b, at * Folds.at(size.x * 0.26, h + 0.5, -size.y * 0.2))
	return b.mesh()


## A palace on the Grand Canal, its water front toward +z: a loggia of pointed arches over a water gate, a crest of stone along the top.
func palace(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.wear = 0.25
	var wall: Color = [Color("#d98a7a"), Color("#e6cf9f"), Color("#c9694a"), Color("#e8dcc4")][seed_v % 4]
	var w := 12.6
	var d := 8.0
	var h := 9.4
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, h * 0.5 - 1.7, 0), Vector3(w, h + 3.4, d), Folds.I, wall)
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 0.0, 0), Vector3(w + 0.2, 5.4, d + 0.2), Folds.I, WHITE.darkened(0.04) if seed_v % 2 else wall.lerp(WHITE, 0.55))
	for f: Array in Folds.faces(w, d):
		for k in 2:
			Folds.bare_patch(b, Folds.on_wall(Folds.I, f, (0.5 - k) * (float(f[2]) - 2.2), 3.7 + 3.9 * ((k + seed_v) % 2)), 0.7 + 0.1 * (seed_v % 3), seed_v + k * 7)
	b.skin = PaperKit.GRANITE
	for y: float in [3.2, 6.3, h - 0.1]:
		b.box(Vector3(0, y, 0), Vector3(w + 0.4, 0.26, d + 0.4), Folds.I, WHITE)
	for turn in 2:
		var xf := Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		for fl in 2:
			var y := 4.55 + fl * 3.1
			for k in 6:      # the loggia: slim columns and pointed heads, close together
				_lancet(b, xf * Folds.at(-2.1 + k * 0.84, y - 0.1, d * 0.5), 0.6, 1.7, (k + fl) % 3 != 0)
				b.box(Vector3(-2.52 + k * 0.84, y - 0.05, d * 0.5 + 0.14), Vector3(0.12, 1.9, 0.12), xf, Color("#fbf5e8"))
			for k in 5:
				Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-1.68 + k * 0.84, y + 1.38, d * 0.5 + 0.02)), [[0.26, 0.08], [0.0, 0.09]], [WHITE], 8, 0.0)
				Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-1.68 + k * 0.84, y + 1.38, d * 0.5 + 0.03)), [[0.14, 0.09], [0.0, 0.1]], [Color("#46606e")], 6, 0.0)
			_balcony(b, xf * Folds.at(0, y - 1.15, d * 0.5), 5.6)
			for x: float in [-4.6, 4.6]:
				_lancet(b, xf * Folds.at(x, y, d * 0.5), 0.85, 1.5, true)
				_balcony(b, xf * Folds.at(x, y - 1.1, d * 0.5), 1.7)
		for x: float in [-4.6, -2.6, 2.6, 4.6]:
			_lancet(b, xf * Folds.at(x, 1.6, d * 0.5 + 0.1), 0.8, 1.2, x > 0.0)
		b.box(Vector3(0, 1.0, d * 0.5 + 0.12), Vector3(2.4, 3.4, 0.14), xf, Color("#3a2f30"))      # the water gate
		_arch(b, xf * Folds.at(0, 1.9, d * 0.5 + 0.2), 2.2, 1.0, 0.24, WHITE, 0.3, 0.2)
		for k in 4:
			b.box(Vector3(0, -0.1 - k * 0.35, d * 0.5 + 0.4 + k * 0.35), Vector3(3.4 + k * 0.2, 0.36, 0.5), xf, PALE)
		if seed_v % 2 == 0:
			for k in 15:      # a lace of stone against the sky
				Folds.lathe(b, xf * Folds.at(-w * 0.5 + 0.45 + k * 0.84, h, d * 0.5 + 0.02), [[0.2, 0.0], [0.26, 0.35], [0.1, 0.6], [0.0, 1.25 if k % 2 else 0.9]], [WHITE], 4, 0.1)
	for f: float in [-1.0, 1.0]:
		for fl in 3:
			for z: float in [-1.8, 1.8]:
				Folds.window(b, Folds.at(f * (w * 0.5 + (0.1 if fl == 0 else 0.0)), 1.5 + fl * 3.1, z, f * PI * 0.5), 0.8, 1.3, WHITE, fl != 1, SHUT[seed_v % 4])
	Folds.hip(b, Folds.at(0, h, 0), w - 0.8, d - 0.8, 1.5, TILES, 0.5, 3)
	_pot(b, Folds.at(3.6, h + 0.3, 0.6))
	_pot(b, Folds.at(-3.9, h + 0.3, -0.8))
	return b.mesh()


## A long arcaded side of the square, front toward +z: three rows of arches, each finer than the one below.
func arcade(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var w := 16.0
	var h := 9.0
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, h * 0.5, -3.2), Vector3(w, h, 6.0), Folds.I, PALE)
	b.box(Vector3(0, 1.7, -0.15), Vector3(w, 3.4, 0.2), Folds.I, Color("#5a4a44"))
	for k in 5:
		var x := -6.4 + k * 3.2
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(x + 1.6, 1.4, 0.3), Vector3(0.6, 2.8, 0.7), Folds.I, WHITE)
		b.skin = PaperKit.GRANITE
		_arch(b, Folds.at(x, 2.0, 0.3), 2.5, 1.0, 0.7, WHITE, 0.36)
		b.box(Vector3(x, 0.95, -0.02), Vector3(2.0, 1.7, 0.1), Folds.I, Color("#ffe2a0"), Color(-1, 0, 0), true)
		Seaside.cloth(b, Vector3(x - 1.2, 2.5, 0.7), Vector3(x + 1.2, 2.5, 0.7), Vector3(x + 1.2, 1.9, 2.1), Vector3(x - 1.2, 1.9, 2.1), 6, Color("#e9e0cc") if seed_v % 2 else Color("#c9694a"))
	for fl in 2:
		b.box(Vector3(0, 3.6 + fl * 2.6, 0.1), Vector3(w + 0.2, 0.3, 1.3), Folds.I, Color("#f6efe0"))
		for k in 10:
			var at := Folds.at(-7.2 + k * 1.6, 4.9 + fl * 2.6, -0.2)
			_lancet(b, at, 0.75, 1.0, (k * 3 + fl) % 4 != 0)
			Folds.lathe(b, Folds.at(-8.0 + k * 1.6, 3.75 + fl * 2.6, 0.12), [[0.16, 0.0], [0.13, 1.7], [0.22, 1.95]], [WHITE], 6, 0.08)
	b.box(Vector3(0, h, 0.0), Vector3(w + 0.2, 0.4, 1.3), Folds.I, WHITE)
	for k in 9:
		Folds.lathe(b, Folds.at(-7.2 + k * 1.8, h + 0.2, 0.2), [[0.2, 0.0], [0.24, 0.2], [0.1, 0.5], [0.0, 0.9]], [WHITE], 5, 0.1)
	Folds.gable(b, Folds.at(0, h + 0.1, -3.4), w, 5.6, 1.4, TILES, 0.2, 4, PALE)
	return b.mesh()


## St Mark's: five deep porches, gold in the arches, four bronze horses, five domes with their lanterns.
func basilica() -> Mesh:
	var b := PaperKit.Builder.new(90)
	var gold := Color("#f0b93a")
	var lead := [Color("#7f97a5"), Color("#8ca5b2"), Color("#99b1bc"), Color("#a6bcc6")]
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 3.4, -8.0), Vector3(25.0, 8.0, 15.6), Folds.I, Color("#e2d3b8"), PALE)
	b.skin = PaperKit.GRANITE
	for k in 5:
		var x := -10.0 + k * 5.0
		var big := k == 2
		var w := 4.6 if big else 3.6
		var y := 3.1 if big else 2.5
		b.skin = PaperKit.PLANKS
		b.box(Vector3(x, y * 0.5, 0.05), Vector3(w - 0.4, y, 0.12), Folds.I, Color("#6b3a2c"))
		b.box(Vector3(x, 1.0, 0.13), Vector3(w * 0.42, 2.0, 0.1), Folds.I, Color("#8a5a34"))
		b.skin = PaperKit.GRANITE
		for q in 3:
			b.skin = PaperKit.RELIEF if q == 2 else PaperKit.GRANITE
			_arch(b, Folds.at(x, y, 0.35 - q * 0.16), w - 0.5 - q * 0.5, 1.6 if big else 1.3, 0.5, [WHITE, Color("#c98f86"), gold][q], 0.34)
		b.skin = PaperKit.RELIEF
		for q in 5:      # the mosaic in the half round
			var t := PI * (q + 0.5) / 5.0
			var c := PaperKit.lin([gold, Color("#3f78b0"), Color("#ffd86a"), Color("#b5402f"), gold][q])
			b.tri3(Vector3(x, y, 0.16), Vector3(x + cos(t - 0.31) * w * 0.34, y + sin(t - 0.31) * 1.1, 0.16), Vector3(x + cos(t + 0.31) * w * 0.34, y + sin(t + 0.31) * 1.1, 0.16), Vector3.BACK, c, c, c)
		b.skin = PaperKit.GRANITE
		for s: float in [-1.0, 1.0]:      # clusters of coloured columns
			for q in 2:
				Folds.lathe(b, Folds.at(x + s * (w * 0.5 - 0.1), q * 1.5, 0.55), [[0.17, 0.0], [0.14, 1.3], [0.24, 1.5]], [[Color("#b57a72"), Color("#7f9a86"), Color("#d8cbb0")][(k + q) % 3], WHITE], 7, 0.08)
	b.box(Vector3(0, 5.0, 0.3), Vector3(25.6, 0.4, 1.8), Folds.I, WHITE)
	for k in 32:
		b.box(Vector3(-12.4 + k * 0.8, 5.55, 1.05), Vector3(0.12, 0.75, 0.12), Folds.I, WHITE)
	b.box(Vector3(0, 5.98, 1.05), Vector3(25.4, 0.12, 0.18), Folds.I, WHITE)
	for k in 5:      # the upper row, with its flame-shaped gables and pinnacles
		var x := -10.0 + k * 5.0
		var w := 4.4
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(x, 6.6, -0.2), Vector3(w, 2.4, 0.5), Folds.I, Color("#e2d3b8"))
		b.skin = PaperKit.GRANITE
		_arch(b, Folds.at(x, 7.4, 0.12), w - 0.9, 1.5, 0.3, WHITE, 0.4, 0.9)
		b.skin = PaperKit.RELIEF
		for q in 5:
			var t := PI * (q + 0.5) / 5.0
			var c := PaperKit.lin([Color("#3f78b0"), gold, Color("#ffd86a"), gold, Color("#3f78b0")][q] if k != 2 else Color("#ffdf9e"), 0.0 if k == 2 else 1.0)
			b.tri3(Vector3(x, 7.4, 0.1), Vector3(x + cos(t - 0.31) * 1.7, 7.4 + sin(t - 0.31) * 1.5, 0.1), Vector3(x + cos(t + 0.31) * 1.7, 7.4 + sin(t + 0.31) * 1.5, 0.1), Vector3.BACK, c, c, c)
		b.skin = PaperKit.GRANITE
		Folds.lathe(b, Folds.at(x, 10.1, 0.0), [[0.12, 0.0], [0.24, 0.3], [0.0, 1.0]], [gold], 6)
	for k in 6:
		var x := -12.5 + k * 5.0
		b.box(Vector3(x, 7.6, 0.0), Vector3(0.8, 3.4, 0.8), Folds.I, WHITE)
		Folds.lathe(b, Folds.at(x, 9.3, 0.0), [[0.62, 0.0], [0.4, 0.8], [0.0, 2.4]], [WHITE, Color("#dccfb6")], 6)
	for k in 4:      # the horses over the middle door, each with a foot raised
		var way := Transform3D(Basis(Vector3.UP, [0.12, -0.1, 0.1, -0.14][k]).scaled(Vector3.ONE * 0.92), Vector3(-2.1 + k * 1.4, 5.3, 0.6))
		Folds.cast(b, way, "horse", Color("#b98a3a") if k % 2 else Color("#a87a30"), PaperKit.CARD)
		b.box(Vector3(-2.1 + k * 1.4, 5.25, 0.6), Vector3(0.9, 0.14, 2.4), Folds.I, WHITE)
	b.skin = PaperKit.CARD
	for q: Array in [[0, -8.2, 3.7], [0, -2.9, 2.9], [0, -13.2, 2.9], [-7.6, -8.2, 3.0], [7.6, -8.2, 3.0]]:
		var r: float = q[2]
		Folds.lathe(b, Folds.at(q[0], 7.3, q[1]), [[r, 0.0], [r, 1.7]], [WHITE], 16, 0.06)
		for k in 8:
			var a := TAU * k / 8.0
			_lancet(b, Folds.at(q[0] + sin(a) * r * 0.98, 8.2, q[1] + cos(a) * r * 0.98, a), 0.4, 0.8, true)
		Folds.lathe(b, Folds.at(q[0], 9.0, q[1]), [[r * 1.08, 0.0], [r * 1.12, r * 0.35], [r * 0.96, r * 0.8], [r * 0.62, r * 1.16], [r * 0.24, r * 1.36], [0.0, r * 1.42]], lead, 16, 0.08)
		Folds.lathe(b, Folds.at(q[0], 9.0 + r * 1.36, q[1]), [[r * 0.2, 0.0], [r * 0.18, 0.8], [r * 0.32, 0.95], [r * 0.34, 1.3], [0.0, 1.9]], [WHITE, WHITE, lead[1], lead[2]], 10, 0.06)
		b.box(Vector3(q[0], 9.0 + r * 1.36 + 2.4, q[1]), Vector3(0.1, 1.2, 0.1), Folds.I, gold)
		b.box(Vector3(q[0], 9.0 + r * 1.36 + 2.55, q[1]), Vector3(0.6, 0.1, 0.1), Folds.I, gold)
	return b.mesh()


## The bell tower: a brick shaft, a white loggia with the bells, a green spire and the gold angel.
func campanile() -> Mesh:
	var b := PaperKit.Builder.new(91)
	var brick := Color("#b0705a")
	for k in 4:
		b.box(Vector3(0, 0.2 + k * 0.3, 0), Vector3(9.0 - k * 0.6, 0.4, 9.0 - k * 0.6), Folds.I, WHITE if k % 2 else PALE)
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, 9.0, 0), Vector3(6.2, 16.0, 6.2), Folds.I, brick)
	b.skin = PaperKit.CARD
	for f: Array in Folds.faces(6.2, 6.2):
		for x: float in [-2.6, -1.3, 0.0, 1.3, 2.6]:
			b.box(Vector3(0, 0, 0.05), Vector3(0.5, 15.0, 0.16), Folds.on_wall(Folds.I, f, x, 9.0), brick.lightened(0.07))
		for k in 4:
			b.box(Vector3(0, 0, 0.1), Vector3(0.34, 0.9, 0.1), Folds.on_wall(Folds.I, f, 0.65 if k % 2 else -0.65, 4.0 + k * 3.4), Color("#3a2a28"))
		_arch(b, Folds.on_wall(Folds.I, f, 0.0, 15.7) * Folds.at(0, 0, 0.08), 4.6, 0.8, 0.2, brick.lightened(0.12), 0.3)
	b.box(Vector3(0, 17.2, 0), Vector3(7.0, 0.6, 7.0), Folds.I, WHITE)
	b.box(Vector3(0, 19.0, 0), Vector3(3.6, 3.2, 3.6), Folds.I, Color("#5a4038"))
	for f: Array in Folds.faces(6.0, 6.0):
		for k in 5:
			b.box(Vector3(0, 0, -0.25), Vector3(0.36, 2.4, 0.5), Folds.on_wall(Folds.I, f, -2.7 + k * 1.35, 18.6), WHITE)
		for k in 4:
			_arch(b, Folds.on_wall(Folds.I, f, -2.02 + k * 1.35, 19.6) * Folds.at(0, 0, -0.25), 0.96, 0.5, 0.5, WHITE, 0.24)
	for q: Array in [[-1.0, 2.1], [1.0, 2.1], [2.1, 1.0], [2.1, -1.0], [-2.1, 1.0], [-2.1, -1.0]]:
		Folds.lathe(b, Folds.at(q[0], 18.2, q[1]), [[0.5, 0.0], [0.34, 0.5], [0.26, 0.9], [0.0, 1.05]], [Color("#c99a3a"), Color("#e0b858")], 8)
	b.box(Vector3(0, 20.7, 0), Vector3(6.8, 0.6, 6.8), Folds.I, WHITE)
	b.box(Vector3(0, 22.0, 0), Vector3(5.6, 2.2, 5.6), Folds.I, brick.lightened(0.05))
	for f: Array in Folds.faces(5.6, 5.6):      # a lion in relief on each side
		var at := Folds.on_wall(Folds.I, f, 0.0, 22.0)
		b.box(Vector3(-0.1, 0.0, 0.08), Vector3(1.6, 0.5, 0.2), at, WHITE)
		b.box(Vector3(0.8, 0.35, 0.1), Vector3(0.6, 0.6, 0.24), at, WHITE)
		b.box(Vector3(-0.1, 0.5, 0.06), Vector3(1.1, 0.5, 0.12), at, WHITE)
		for x: float in [-0.8, 0.5]:
			b.box(Vector3(x, -0.45, 0.08), Vector3(0.2, 0.6, 0.18), at, WHITE)
	b.box(Vector3(0, 23.2, 0), Vector3(6.4, 0.3, 6.4), Folds.I, WHITE)
	Folds.hip(b, Folds.at(0, 23.3, 0), 6.0, 6.0, 6.0, [Color("#4f9a86"), Color("#5ba893"), Color("#468a78")], 0.0, 6)
	Folds.lathe(b, Folds.at(0, 29.2, 0), [[0.3, 0.0], [0.42, 0.5], [0.16, 1.2], [0.2, 1.5], [0.0, 1.8]], [Color("#ffc93a")], 7)
	for s: float in [-1.0, 1.0]:
		Folds.strut(b, Vector3(0, 30.1, 0), Vector3(s * 0.9, 30.7, 0), 0.16, Color("#ffd86a"))
	return b.mesh()


## The Doge's palace: two storeys of white tracery under a wall of rose and white lozenges.
func doge() -> Mesh:
	var b := PaperKit.Builder.new(92)
	var w := 27.0
	var d := 13.0
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 2.0, 0), Vector3(w - 2.4, 5.0, d - 2.4), Folds.I, Color("#7a665c"))
	b.box(Vector3(0, 8.0, 0), Vector3(w, 5.2, d), Folds.I, Color("#e8b8a4"), PALE)
	b.skin = PaperKit.GRANITE
	for f: Array in Folds.faces(w, d):
		var n := int(float(f[2]) / 2.7)
		var each := float(f[2]) / n
		for k in n:
			var x := -float(f[2]) * 0.5 + (k + 0.5) * each
			var at := Folds.on_wall(Folds.I, f, x, 0.0)
			Folds.lathe(b, at * Folds.at(-each * 0.5, 0, -0.3), [[0.34, 0.0], [0.28, 1.4], [0.48, 1.8]], [WHITE], 8, 0.06)
			_arch(b, at * Folds.at(0, 1.8, -0.3), each - 0.5, 0.8, 0.5, WHITE, 0.3, 0.35)
			for q in 2:
				var a := at * Folds.at((q - 0.5) * each * 0.5, 3.3, -0.25)
				b.box(Vector3(-each * 0.25, 0.6, 0), Vector3(0.18, 1.3, 0.2), a, WHITE)
				_arch(b, a * Folds.at(0, 1.1, 0), each * 0.5 - 0.2, 0.4, 0.3, WHITE, 0.16, 0.25)
			Folds.lathe(b, at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 5.15, -0.2)), [[0.34, 0.16], [0.0, 0.17]], [WHITE], 8, 0.0)
			# lozenges of rose and white, laid as a net
			b.skin = PaperKit.PLASTER
			for r in 4:
				for c in 2:
					var p := at * Folds.at((c - 0.25 - 0.5 * (r % 2)) * each * 0.5, 6.2 + r * 1.1, 0.03)
					var ink := PaperKit.lin([Color("#d9917c"), Color("#f4e6d6")][(c + r) % 2])
					b.quad(p * Vector3(-each * 0.22, 0, 0), p * Vector3(0, -0.5, 0), p * Vector3(each * 0.22, 0, 0), p * Vector3(0, 0.5, 0), (p.basis * Vector3.BACK).normalized(), ink)
			b.skin = PaperKit.GRANITE
			if k % 2 == 1:
				_lancet(b, at * Folds.at(0, 8.0, 0.05), 1.3, 2.0, true)
			Folds.lathe(b, at * Folds.at(0, 10.6, -0.3), [[0.34, 0.0], [0.42, 0.4], [0.14, 0.8], [0.0, 1.7]], [WHITE], 5, 0.1)
		b.box(Vector3(0, 0, -0.2), Vector3(float(f[2]) + 0.3, 0.3, 0.7), Folds.on_wall(Folds.I, f, 0, 2.95), WHITE)
		b.box(Vector3(0, 0, -0.2), Vector3(float(f[2]) + 0.3, 0.3, 0.7), Folds.on_wall(Folds.I, f, 0, 5.5), WHITE)
	Folds.hip(b, Folds.at(0, 10.6, 0), w - 1.6, d - 1.6, 1.8, TILES, 0.6, 3)
	return b.mesh()


## The covered bridge of white stone where the prisoners sighed.
func sighs() -> Mesh:
	var b := PaperKit.Builder.new(93)
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 5.7, 0), Vector3(12.0, 2.6, 3.0), Folds.I, WHITE)
	_arch(b, Folds.at(0, 2.4, 0), 9.2, 2.0, 3.0, PALE, 0.5)
	for x: float in [-5.4, 5.4]:
		b.box(Vector3(x, 1.4, 0), Vector3(1.6, 6.4, 3.0), Folds.I, PALE)
	for turn in 2:
		var xf := Transform3D(Basis(Vector3.UP, PI * turn), Vector3.ZERO)
		for x: float in [-2.4, 2.4]:
			b.box(Vector3(x, 5.8, 1.52), Vector3(1.5, 1.3, 0.06), xf, Color("#46606e"))
			for k in 4:
				b.box(Vector3(x - 0.55 + k * 0.37, 5.8, 1.58), Vector3(0.07, 1.3, 0.05), xf, WHITE)
		for x: float in [-4.4, 0.0, 4.4]:
			b.box(Vector3(x, 5.8, 1.6), Vector3(0.5, 2.6, 0.24), xf, Color("#fbf5e8"))
		b.box(Vector3(0, 7.1, 1.5), Vector3(12.2, 0.24, 0.5), xf, Color("#fbf5e8"))
	b.prism(PackedVector2Array([Vector2(-1.7, 7.0), Vector2(-1.1, 8.0), Vector2(0, 8.4), Vector2(1.1, 8.0), Vector2(1.7, 7.0)]), -6.0, 6.0, Folds.I, Color("#9fb0b8"))
	return b.mesh()


## One of the two columns by the water: 0 has the winged lion on it, 1 the saint on his crocodile.
func pillar(which: int) -> Mesh:
	var b := PaperKit.Builder.new(94)
	for k in 3:
		b.box(Vector3(0, 0.15 + k * 0.32, 0), Vector3(3.2 - k * 0.6, 0.34, 3.2 - k * 0.6), Folds.I, PALE)
	Folds.lathe(b, Folds.at(0, 1.0, 0), [[0.72, 0.0], [0.62, 7.6], [1.0, 8.3], [1.0, 8.5], [0.0, 8.5]], [Color("#a8877a") if which else Color("#8f9690"), WHITE], 12, 0.05)
	var gold := Color("#b98f3e")
	if which == 0:
		Folds.cast(b, Transform3D(Basis().scaled(Vector3.ONE * 1.15), Vector3(0, 9.5, 0)), "lion", gold, PaperKit.CARD)
		for s: float in [-1.0, 1.0]:
			for k in 4:
				Folds.strut(b, Vector3(s * 0.4, 11.1, 0.3), Vector3(s * (1.0 + k * 0.12), 12.7 - k * 0.32, -0.5 - k * 0.35), 0.2, gold.lightened(0.05 * k))
	else:
		b.box(Vector3(0, 9.7, 0), Vector3(0.6, 0.4, 2.3), Folds.I, Color("#6f8a6a"))
		Folds.person(b, Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3(0, 9.8, 0)), Color("#d8ccb4"), Color("#c9bda5"), Color("#d8ccb4"), Color(-1, 0, 0), {"pose": "point"})
		Folds.strut(b, Vector3(0.6, 9.8, 0.4), Vector3(0.6, 13.0, 0.4), 0.1, gold)
	return b.mesh()


## The clock tower: a gold and blue face, a lion on stars and two bronze men who strike the bell.
func clock() -> Mesh:
	var b := PaperKit.Builder.new(95)
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 7.0, 0), Vector3(6.4, 14.0, 5.4), Folds.I, Color("#e6d8bc"), PALE)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.8, 2.72), Vector3(3.2, 3.6, 0.1), Folds.I, Color("#4a3a38"))
	b.skin = PaperKit.GRANITE
	_arch(b, Folds.at(0, 3.0, 2.8), 3.0, 1.4, 0.4, WHITE, 0.4)
	var face := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 7.0, 2.72))
	Folds.lathe(b, face, [[2.5, 0.0], [2.4, 0.2], [2.05, 0.2]], [WHITE], 20, 0.0)
	b.skin = PaperKit.RELIEF
	Folds.lathe(b, face, [[2.05, 0.14], [1.5, 0.15], [0.7, 0.16], [0.0, 0.17]], [Color("#2f5fa8"), Color("#e8b23a"), Color("#2f5fa8")], 20, 0.05)
	b.skin = PaperKit.CARD
	for k in 12:
		var a := TAU * k / 12.0
		b.box(Vector3(sin(a) * 1.78, 7.0 + cos(a) * 1.78, 2.92), Vector3(0.18, 0.3, 0.06), Folds.I, Color("#ffd86a"))
	Folds.strut(b, Vector3(0, 7.0, 2.96), Vector3(0.9, 8.1, 2.96), 0.14, Color("#fff4d0"))
	b.box(Vector3(0, 11.9, 2.74), Vector3(5.6, 2.6, 0.1), Folds.I, Color("#2f5fa8"))
	for k in 14:
		b.box(Vector3(-2.5 + (k % 7) * 0.84, 11.2 + (k / 7) * 1.4, 2.8), Vector3(0.12, 0.12, 0.04), Folds.I, Color("#ffe08a"))
	b.box(Vector3(-0.1, 11.6, 2.86), Vector3(1.9, 0.6, 0.24), Folds.I, Color("#f2c94a"))
	b.box(Vector3(1.0, 12.1, 2.9), Vector3(0.75, 0.75, 0.3), Folds.I, Color("#ffdc7a"))
	for y: float in [4.6, 9.8, 13.6]:
		b.box(Vector3(0, y, 0), Vector3(6.8, 0.3, 5.8), Folds.I, WHITE)
	Folds.lathe(b, Folds.at(0, 14.0, 0), [[1.0, 0.4], [0.85, 1.2], [0.5, 1.9], [0.0, 2.1]], [Color("#c99a3a"), Color("#e0b858")], 12)
	for s: float in [-1.0, 1.0]:
		Folds.person(b, Transform3D(Basis(Vector3.UP, -s * 1.2).scaled(Vector3.ONE * 1.2), Vector3(s * 1.9, 14.0, 0)), Color("#6b4a33"), Color("#5a3b28"), Color("#7a5538"), Color(-1, 0, 0), {"pose": "point"})
	return b.mesh()


# --- boats -------------------------------------------------------------------------------------------------------

## Long, black and bent like a slice of melon, with the toothed iron at the bow, red seats and gold trim. Bow toward +z.
func gondola(seed_v: int, crew := true, race := false) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var black := Color("#26262e") if not race else [Color("#d8402f"), Color("#2f6fb3"), Color("#e8b23a"), Color("#2f7f6a"), Color("#c24f9a")][seed_v % 5] as Color
	var gold := Color("#e8b23a") if not race else Color("#fff4e4")
	var cloth: Color = [Color("#b5202a"), Color("#2f4f8f"), Color("#7a2f6a"), Color("#1f7f6a")][seed_v % 4]
	var n := 14
	var long := 10.6
	var rows: Array = []
	for k in n + 1:
		var t := float(k) / n
		var u := t * 2.0 - 1.0
		var half := 0.72 * pow(maxf(1.0 - u * u, 0.0), 0.8) + 0.03
		rows.append([half, 0.34 + 1.05 * pow(absf(u), 2.6) * (1.0 if u > 0.0 else 0.82), u * long * 0.5, -0.24 + 0.85 * pow(absf(u), 3.0)])
	for k in n:
		var p: Array = rows[k]
		var q: Array = rows[k + 1]
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * p[0] * 0.55, p[3], p[2])
			var c := Vector3(s * q[0] * 0.55, q[3], q[2])
			var d := Vector3(s * q[0], q[1], q[2])
			var e := Vector3(s * p[0], p[1], p[2])
			b.quad(a, c, d, e, Vector3(s, 0.05, 0), PaperKit.lin(black.lightened(0.04 * (k % 2))))
			b.quad(e, d, Vector3(d.x * 0.84, d.y + 0.03, d.z), Vector3(e.x * 0.84, e.y + 0.03, e.z), Vector3.UP, PaperKit.lin(gold))
			b.quad(Vector3(e.x * 0.84, e.y, e.z), Vector3(d.x * 0.84, d.y, d.z), Vector3(d.x * 0.6, minf(d.y, 0.12), d.z), Vector3(e.x * 0.6, minf(e.y, 0.12), e.z), Vector3(-s, 0.3, 0), PaperKit.lin(black.lightened(0.1)))
		var decked := absf(float(p[2])) > 2.7
		b.quad(Vector3(-p[0] * 0.84, p[1] - 0.02 if decked else 0.12, p[2]), Vector3(p[0] * 0.84, p[1] - 0.02 if decked else 0.12, p[2]), Vector3(q[0] * 0.84, q[1] - 0.02 if decked else 0.12, q[2]), Vector3(-q[0] * 0.84, q[1] - 0.02 if decked else 0.12, q[2]), Vector3.UP, PaperKit.lin(black.lightened(0.14) if decked else Color("#8a5a3b")))
	var tip := Vector3(0, 1.35, long * 0.5)      # the iron: a blade with six teeth
	b.box(tip + Vector3(0, 0.2, 0.05), Vector3(0.06, 1.3, 0.16), Folds.I, Color("#d6dde2"))
	b.box(tip + Vector3(0, 0.9, 0.12), Vector3(0.06, 0.3, 0.44), Folds.I, Color("#eef3f6"))
	for k in 6:
		b.box(tip + Vector3(0, 0.55 - k * 0.17, 0.2), Vector3(0.05, 0.09, 0.26), Folds.I, Color("#eef3f6"))
	b.box(Vector3(0, 1.35, -long * 0.5), Vector3(0.1, 0.5, 0.2), Folds.I, Color("#d6dde2"))
	if not race:
		b.box(Vector3(0, 0.42, -0.9), Vector3(1.05, 0.36, 0.7), Folds.I, cloth)
		b.box(Vector3(0, 0.85, -1.3), Vector3(1.1, 0.75, 0.16), Folds.I, cloth.lightened(0.08), gold)
		b.box(Vector3(0, 0.36, 0.9), Vector3(0.95, 0.3, 0.45), Folds.I, cloth)
		for s: float in [-0.26, 0.26]:
			Folds.person(b, Folds.at(s, 0.16, -0.95), [Color("#e8b23a"), Color("#4f8fd0"), Color("#e87aa0"), Color("#f4ead6")][(seed_v + int(s * 4.0)) % 4], Color("#3b4252"), Folk.SKINS[(seed_v + (1 if s > 0.0 else 0)) % 5], Color(-1, 0, 0), {"sit": true, "light": true})
	if crew:
		var stripe := Color("#e84a3a") if seed_v % 2 else Color("#2f5fa8")
		for z: float in ([-3.4] if not race else [-3.0, -1.0, 1.0, 3.0]):
			var foot := 0.62 if not race else 0.14
			Folds.person(b, Folds.at(0.0, foot, z, 0.15), Color("#f8f4ea"), Color("#26262e"), Folk.SKINS[seed_v % 5], Color("#f0dc9a"), {"pose": "hold", "hat": "sun", "bib": stripe})
			Folds.strut(b, Vector3(0.15, foot + 1.35, z + 0.4), Vector3(1.5, -0.5, z - 1.7), 0.07, Color("#c99a62"))
			b.box(Vector3(1.32, -0.3, z - 1.5), Vector3(0.05, 0.9, 0.24), Folds.I, Color("#c99a62"))
	return b.mesh()


## The water bus: a white hull with a cabin of windows, a wheelhouse, a yellow stripe and people at the rail.
func water_bus() -> Mesh:
	var b := PaperKit.Builder.new(88)
	var hull := Color("#f4f0e6")
	b.prism(PackedVector2Array([Vector2(6.8, 0.9), Vector2(5.2, -0.6), Vector2(-6.2, -0.6), Vector2(-6.6, 0.9)]), -1.5, 1.5, Folds.I, hull)
	b.box(Vector3(0, 0.55, -0.1), Vector3(3.06, 0.24, 12.4), Folds.I, Color("#e8b23a"))
	b.box(Vector3(0, 0.0, -0.3), Vector3(3.04, 0.7, 11.6), Folds.I, Color("#2f3a48"))
	b.box(Vector3(0, 0.95, 0), Vector3(3.0, 0.1, 13.0), Folds.I, Color("#8d9aa3"))
	b.box(Vector3(0, 1.75, -1.6), Vector3(2.6, 1.6, 7.0), Folds.I, hull, Color("#dfe5e4"))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			b.box(Vector3(s * 1.31, 1.9, -4.3 + k * 1.35), Vector3(0.05, 0.75, 1.0), Folds.I, Color("#4b6f86"))
	b.box(Vector3(0, 2.7, -0.2), Vector3(3.1, 0.16, 10.4), Folds.I, Color("#f8f6ee"))
	b.box(Vector3(0, 1.9, 3.6), Vector3(1.6, 1.8, 1.4), Folds.I, hull)
	b.box(Vector3(0, 2.1, 4.32), Vector3(1.3, 0.7, 0.05), Folds.I, Color("#4b6f86"))
	for k in 6:
		Folds.person(b, Folds.at(-1.1 + (k % 2) * 2.2, 1.0, 2.2 - (k / 2) * 0.1 + (k % 3) * 1.3 - (0.0 if k < 3 else 8.6), k), [Color("#d8402f"), Color("#2f6fb3"), Color("#e8b23a")][k % 3], Color("#3b4252"), Folk.SKINS[k % 5], Color(-1, 0, 0), {"light": true})
	Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.42, 1.5, 2.2)), [[0.42, 0.0], [0.42, 0.14], [0.22, 0.14]], [Color("#e8622a"), Color("#fff4e4")], 10, 0.2)
	return b.mesh()


## A flat working boat piled with crates, fruit and barrels.
func barge(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.skin = PaperKit.PLANKS
	b.prism(PackedVector2Array([Vector2(4.4, 0.95), Vector2(3.4, -0.5), Vector2(-3.8, -0.5), Vector2(-4.0, 0.7)]), -1.05, 1.05, Folds.I, [Color("#2f7f6a"), Color("#3f6fa8"), Color("#b5402f")][seed_v % 3])
	b.box(Vector3(0, 0.72, -0.2), Vector3(1.9, 0.1, 7.4), Folds.I, Color("#a87a4c"))
	b.skin = PaperKit.CARD
	for k in 9:
		var at := Vector3(-0.45 + (k % 2) * 0.9, 1.05 + (0.55 if k > 6 else 0.0), -1.6 + (k / 2) * 1.05)
		b.box(at, Vector3(0.8, 0.55, 0.9), Folds.I, [Color("#c99a62"), Color("#b58350"), Color("#d8ae74")][k % 3])
		for q in 4:
			b.box(at + Vector3(-0.2 + (q % 2) * 0.4, 0.34, -0.2 + (q / 2) * 0.4), Vector3(0.3, 0.24, 0.3), Folds.I, [Color("#d8402f"), Color("#e8a030"), Color("#6f9a45"), Color("#7a4a8a")][(k + seed_v) % 4])
	Folds.person(b, Folds.at(0, 0.75, -3.1), Color("#4b6f86"), Color("#3b4252"), Folk.SKINS[seed_v % 5], Color("#6b4a33"), {"pose": "hold", "hat": "cap"})
	return b.mesh()


# --- setting out -------------------------------------------------------------------------------------------------

func biome_at(p: Vector2) -> Variant:
	if shore(p, _track.terrain) < 1.0 or SQUARE.grow(4.0).has_point(p) or FLOOD.grow(3.0).has_point(p):
		return {}
	if p.y < -30.0:
		return {"tall": ["cypress0", "cypress1", "pine_umbrella"], "low": ["shrub0", "shrub1"], "open": -0.1, "share": 0.8}
	return {"tall": [], "low": ["urn", "shrub0", "well", "shrub1", "crates0", "urn"], "open": 9.0, "share": 0.13}


func library(lib: Dictionary) -> void:
	for k in 2:
		lib["cypress%d" % k] = Folds.spire(430 + k, 6.4 + k, 0.85, [Color("#2f5c3a"), Color("#3b6b43"), Color("#4a7a4c")])
		lib["shrub%d" % k] = Folds.clump(450 + k, 0.9, 1.0, [Color("#d8407a"), Color("#5f8f45"), Color("#e87aa0")] if k == 0 else [Color("#e8f0dc"), Color("#4f7f45"), Color("#5f8f45")], 7)
	lib["pine_umbrella"] = Folds.cloud_tree(460, 5.0, 2.6, [Color("#3f7a4a"), Color("#4f8f55"), Color("#356b40")], Color("#7a5538"), 4, 0.3)
	var u := PaperKit.Builder.new(61)
	Folds.lathe(u, Folds.I, [[0.4, 0.0], [0.62, 0.7], [0.0, 0.66]], [Color("#c0683e"), Color("#5a3b28")], 10)
	Folds.lathe(u, Folds.at(0, 0.66, 0), [[0.45, 0.0], [0.7, 0.45], [0.4, 1.0], [0.0, 1.2]], [Color("#3f7a3a"), Color("#5f9a4a"), Color("#74ad58")], 8, 0.14)
	lib["urn"] = u.mesh()
	var w := PaperKit.Builder.new(62)      # a carved well head on its step
	w.box(Vector3(0, 0.12, 0), Vector3(2.4, 0.26, 2.4), Folds.I, PALE)
	Folds.lathe(w, Folds.at(0, 0.24, 0), [[0.6, 0.0], [0.72, 0.6], [0.86, 0.95], [0.6, 0.95], [0.55, 0.5], [0.0, 0.5]], [WHITE, PALE, WHITE, PALE, Color("#4a5a58")], 8, 0.1)
	lib["well"] = w.mesh()
	lib["crates0"] = Harbour.clutter("barrel", 901)


func dress() -> void:
	_boats.clear()
	_racers.clear()
	# The square.
	put(campanile(), TOWER, 0.0, 6.0, 1.1)
	var church := Vector2(192, 172)
	put(basilica(), church, -PI * 0.5 - 0.35, 14.0, 1.0)
	put(clock(), Vector2(152, 196), PI, 5.0, 1.0)
	var row := arcade(1)
	var row2 := arcade(2)
	for k in 4:
		put(row, Vector2(109.0, 124.0 + k * 16.0), PI * 0.5, 8.0, 0.8)
	for k in 5:
		put(row2, Vector2(118.0 + k * 16.0, 117.0), 0.0, 8.0, 0.8)
	keep(Vector2(150, 160), 20.0)
	# By the water.
	put(pillar(0), Vector2(146, 13.5), PI, 2.6, 1.0)
	put(pillar(1), Vector2(164, 13.5), PI, 2.6, 1.0)
	put(doge(), Vector2(108, 24), 0.0, 13.0, 0.9)
	var cross := node_of(sighs())
	stand(cross, Vector2(CUTS[0], 24), 0.0, 5.0, 0.9, 0.0)
	# Palaces along the Grand Canal, fronts to the water.
	var grand: Array = []
	for k in 4:
		grand.append(palace(700 + k))
	var n := 0
	for s: float in [-1.0, 1.0]:
		var x := -112.0
		while x < 212.0:
			var p := Vector2(x, canal(x) + s * 20.6)
			var slope := (canal(x + 4.0) - canal(x - 4.0)) / 8.0
			if not CUTS.any(func(c: float) -> bool: return absf(p.x - c) < 11.5 and (c > 60.0 or s > 0.0)) and _track.clearance(p) > Track.WIDTH * 0.5 + 6.0 and not scenery._keep_clear.any(func(c): return p.distance_to(c[0]) < c[1] + 6.0):
				if put(grand[n % 4], p, (0.0 if s < 0.0 else PI) - atan(slope), 6.4, 0.9):
					n += 1
				x += 14.0
			else:
				x += 3.0
	# Houses wherever the lanes leave room, each looking on to the nearest road; plainer ones behind.
	var kinds: Array = []
	for k in 8:
		kinds.append(house(500 + k, 2 + (k * 5) % 3 % 2 + (1 if k % 4 == 3 else 0)))
	var behind: Array = []
	for k in 6:
		behind.append(block(540 + k))
	n = 0
	for back_row in 2:
		for gz in 34:
			for gx in 52:
				var p := Vector2(-176.0 + gx * 8.6 + 1.2 * sin(gz * 2.3), 11.0 + gz * 8.2)
				var far := _track.clearance(p)
				var near := far < 24.0
				if near == (back_row == 1) or far < Track.WIDTH * 0.5 + 5.2 or shore(p, _track.terrain) < 5.4 or _track.terrain.out(p) > 36.0 or SQUARE.grow(3.0).has_point(p) or FLOOD.grow(3.6).has_point(p):
					continue
				if back_row == 1 and (gx + gz) % 2 == 0:
					continue
				if scenery._keep_clear.any(func(c): return p.distance_to(c[0]) < c[1] + (3.7 if near else 5.2)):
					continue
				var i := _track.nearest(p)
				var way := _track.pts[i] - p if i >= 0 else Vector2.DOWN
				put(kinds[n * 3 % 8] if near else behind[n * 5 % 6], p, snappedf(atan2(way.x, way.y), PI * 0.5), 4.0 if near else 5.4, 0.8)
				n += 1
	# San Giorgio and its tower, out in the lagoon.
	put(_island_church(), Vector2(112, -76), 0.2, 9.0, 0.9)
	put(house(561, 2), Vector2(-60, -84), 0.4, 4.0)
	put(house(563, 2), Vector2(20, -106), -0.3, 4.0)
	for spot: Array in [[84.0, 104.0], [84.0, 150.0], [54.0, 122.0], [54.0, 172.0], [24.0, 104.0], [24.0, 152.0]]:
		stand(node_of(footbridge(570 + int(spot[1]))), Vector2(spot[0], spot[1]), 0.0, 6.0, 0.7, 0.0)
	for spot: Array in [[84.0, 128.0], [84.0, 176.0], [54.0, 146.0], [54.0, 184.0], [24.0, 128.0], [24.0, 178.0], [84.0, 38.0]]:
		stand(node_of(washing(580 + int(spot[1]))), Vector2(spot[0], spot[1]), 0.0, 4.0, 0.9, 0.0)
	_fleet()
	_lanes()
	trackside([[186, -9.4, 0.0], [-112, 9.4, PI]], [[-34, 9.6, PI, 5, 3.4, 0.0], [124, 9.8, PI, 3, 3.4, 0.0], [198, 143, 0.0, 3, -4.0, 0.0], [112, 192, PI, 2, 4.0, 0.0]])


func _island_church() -> Mesh:
	var b := PaperKit.Builder.new(96)
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, 3.6, -5.0), Vector3(9.0, 8.0, 15.0), Folds.I, Color("#c98468"))
	b.skin = PaperKit.BLOCKS
	b.box(Vector3(0, 4.0, 2.8), Vector3(10.0, 8.0, 1.2), Folds.I, WHITE)
	for x: float in [-4.0, -1.5, 1.5, 4.0]:
		Folds.column(b, Folds.at(x, 0.2, 3.8), 6.4, 0.42, Color("#fbf5e8"))
	var c := PaperKit.lin(WHITE)
	b.tri3(Vector3(-5.6, 8.0, 3.9), Vector3(5.6, 8.0, 3.9), Vector3(0, 10.8, 3.9), Vector3.BACK, c, c, c)
	b.box(Vector3(0, 7.8, 3.4), Vector3(11.0, 0.5, 1.6), Folds.I, PALE)
	Folds.door(b, Folds.at(0, 0, 3.45), 1.8, 3.4, Color("#6b4a33"), PALE)
	Folds.gable(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 7.6, -5.0)), 15.0, 9.0, 2.6, TILES, 0.3, 5, WHITE)
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, Folds.at(0, 9.0, -8.0), [[3.0, 0.0], [3.0, 2.2], [3.2, 2.3], [2.8, 3.9], [1.7, 5.2], [0.0, 5.8]], [WHITE, WHITE, Color("#8ca5b2"), Color("#99b1bc"), Color("#a6bcc6")], 16, 0.06)
	b.skin = PaperKit.BRICK
	b.box(Vector3(7.6, 7.0, -9.0), Vector3(3.4, 15.0, 3.4), Folds.I, Color("#bd6545"))
	b.skin = PaperKit.CARD
	b.box(Vector3(7.6, 15.6, -9.0), Vector3(3.8, 2.6, 3.8), Folds.I, WHITE)
	Folds.lathe(b, Folds.at(7.6, 16.9, -9.0), [[1.8, 0.0], [1.2, 1.8], [0.0, 4.6]], [Color("#4f9a86"), Color("#5ba893")], 10)
	return b.mesh()


## Everything afloat: gondolas under way and moored, the water bus, barges, and the regatta.
func _fleet() -> void:
	for k in 7:
		var node := node_of(gondola(600 + k))
		add_child(node)
		_boats.append([node, -150.0 + k * 58.0, (1.7 + 0.25 * (k % 3)) * (1.0 if k % 2 else -1.0), 3.4 + 1.2 * (k % 2), k * 1.7])
	for k in 2:
		var node := node_of(water_bus() if k == 0 else barge(80))
		add_child(node)
		_boats.append([node, 60.0 - 130.0 * k, 3.4 if k == 0 else -2.4, 7.4, k * 2.0])
	for k in 5:
		var node := node_of(gondola(620 + k, true, true))
		add_child(node)
		_racers.append([node, -60.0 - k * 3.0, -24.0 - k * 5.4, 0.95 + 0.02 * k])
	var moored: Array = []
	for k in 9:
		moored.append([Vector2(-112.0 + k * 27.0, -15.6), PI + 0.12 * sin(k * 2.0), k])
	for c: float in CUTS:
		moored.append([Vector2(c + 2.0, 100.0 + c * 0.2), 0.04, int(c)])
		moored.append([Vector2(c - 2.0, 160.0 - c * 0.2), PI, int(c) + 1])
	moored.append([Vector2(86.0, 34.0), 0.0, 3])
	for m: Array in moored:
		var p: Vector2 = m[0]
		if shore(p, _track.terrain) > -0.8 or _track.clearance(p, true) < Track.WIDTH * 0.5 + 1.2:
			continue
		var berth := Node3D.new()
		var boat := node_of(gondola(640 + int(m[2]) % 4, false) if int(m[2]) % 3 else barge(90 + int(m[2])))
		berth.add_child(boat)
		stand(berth, p, m[1], 0.0, 0.6, SEA + 0.05)
		scenery._afloat.append([boat, 0.0, p.x])


## A small bridge of steps over a side canal, with its iron rail and someone looking at the boats. Crosses along x.
func footbridge(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.skin = PaperKit.STONE
	_arch(b, Folds.at(0, -0.4, 0), 8.4, 1.5, 2.6, WHITE, 0.4)
	b.skin = PaperKit.CARD
	for k in 14:
		var x := -6.5 + k
		var y := 1.55 * cos(clampf(x / 6.5, -1.0, 1.0) * PI * 0.5)
		b.box(Vector3(x, y - 0.12, 0), Vector3(1.04, 0.34, 2.5), Folds.I, Color("#b8b0a4") if k % 2 else Color("#c6bfb2"))
	for s: float in [-1.2, 1.2]:
		for k in 13:
			var x := -6.0 + k
			var y := 1.55 * cos(x / 6.5 * PI * 0.5)
			var y2 := 1.55 * cos(minf(x + 1.0, 6.5) / 6.5 * PI * 0.5)
			b.box(Vector3(x, y + 0.45, s), Vector3(0.07, 0.95, 0.07), Folds.I, Color("#2f3a40"))
			if k < 12:
				Folds.strut(b, Vector3(x, y + 0.92, s), Vector3(x + 1.0, y2 + 0.92, s), 0.09, Color("#2f3a40"))
	for k in 2:
		Folds.person(b, Folds.at(-1.0 + k * 1.7, 1.56, 0.4, PI * k + 0.4), [Color("#d8402f"), Color("#2f6fb3"), Color("#e8b23a"), Color("#7a3f8a")][(seed_v + k) % 4], Color("#3b4252"), Folk.SKINS[(seed_v + k) % 5], Color(-1, 0, 0), {"pose": ["point", "phone"][k]})
	return b.mesh()


## Washing on lines between the windows, over a side canal.
func washing(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var cols := [Color("#f8f4ea"), Color("#4f8fd0"), Color("#e87a5a"), Color("#f2c94a"), Color("#f8f4ea"), Color("#7ab08a")]
	for row in 2:
		var y := 5.6 - row * 1.5
		var z := row * 1.6
		var dip := func(x: float) -> float: return y - 0.5 * (1.0 - x * x / 49.0)
		for k in 8:
			var x := -7.0 + k * 1.75
			Folds.strut(b, Vector3(x, dip.call(x), z), Vector3(x + 1.75, dip.call(x + 1.75), z), 0.04, Color("#e6e0d3"))
		for k in 7:
			var x := -5.4 + k * 1.8
			var top: float = dip.call(x)
			var c: Color = cols[(k + seed_v + row) % 6]
			if (k + row) % 3 == 0:      # a shirt
				b.box(Vector3(x, top - 0.5, z), Vector3(0.66, 0.95, 0.05), Folds.I, c)
				b.box(Vector3(x, top - 0.2, z), Vector3(1.2, 0.32, 0.05), Folds.I, c)
			else:
				b.box(Vector3(x, top - 0.6, z), Vector3(1.1, 1.2, 0.04), Folds.I, c, c.darkened(0.08))
	return b.mesh()


## Washing, lanterns and carnival flags slung across the lanes from house to house.
func _lanes() -> void:
	var flags := [Color("#d8402f"), Color("#e8b23a"), Color("#2f7f6a"), Color("#7a3f8a"), Color("#2f6fb3"), Color("#f4ead6")]
	for spot: Array in [[4, 201, 0], [-20, 201, 1], [-36, 168, 0], [228, 24, 1], [228, 104, 0], [-132, 114, 1], [-132, 22, 0], [40, 0, 1], [-70, 0, 0]]:
		var b := PaperKit.Builder.new(70 + int(spot[0]) % 7)
		for s: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 8.2, 0, 0), Vector3(s * 8.2, 7.2, 0), 0.2, Color("#6b4a33"))
			b.box(Vector3(s * 8.2, 7.3, 0), Vector3(0.36, 0.36, 0.36), Folds.I, Color("#e8b23a"))
		if spot[2] == 0:
			Folds.bunting(b, Vector3(-8.2, 7.0, 0), Vector3(8.2, 7.0, 0), 0.9, 16, flags)
		else:
			Folds.festoon(b, Vector3(-8.2, 7.0, 0), Vector3(8.2, 7.0, 0), 0.9, 8, [Color("#ffd98a"), Color("#ff9a7a"), Color("#ffe8c0")], 0.42)
		over_road(b.mesh(), spot[0], spot[1])


func loops(_kit: Sfx) -> Array:
	return [["waves", Sfx.loop("waves")], ["wade", Sfx.loop("wade")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for q: Array in _boats:
		q[1] = wrapf(q[1] + q[2] * delta, -200.0, 296.0)
		var x: float = q[1]
		var way := signf(q[2])
		var turn := atan((canal(x + 3.0) - canal(x - 3.0)) / 6.0)
		(q[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, way * PI * 0.5 - turn) * Basis(Vector3.BACK, 0.03 * sin(_clock * 1.1 + q[4])) * Basis(Vector3.RIGHT, 0.015 * sin(_clock * 0.9 + q[4])), Vector3(x, SEA + 0.12 + 0.05 * sin(_clock * 1.3 + q[4]), canal(x) + way * q[3]))
	# The regatta keeps the player company along the lagoon.
	var beside := car.pos.y < 20.0 and absf(car.fwd().x) > 0.7
	var hand := -1.0 if _track.back else 1.0
	for k in _racers.size():
		var r: Array = _racers[k]
		var lag: float = (car.pos.x - r[1]) * hand - 4.0 + k * 3.0
		var pace := clampf(car.speed() * float(r[3]) + lag * 0.35, 2.0, 40.0) if beside else 2.2
		r[1] += hand * pace * delta
		if (r[1] - (264.0 if hand > 0.0 else -170.0)) * hand > 0.0:
			r[1] = -168.0 if hand > 0.0 else 262.0
		var beat := _clock * (2.0 + pace * 0.12) + k
		(r[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, hand * PI * 0.5) * Basis(Vector3.RIGHT, -0.02 - 0.03 * absf(sin(beat))), Vector3(r[1] + hand * 0.4 * sin(beat), SEA + 0.12, r[2]))
	near_sound("waves", car, Vector2(car.pos.x, -14.0) if car.pos.y < 40.0 else Vector2(car.pos.x, canal(car.pos.x)), 50.0, -17.0, quiet, delta)
	if _sounds.has("wade"):
		var wading := not car.airborne and _track.awash(car.s) and car.speed() > 4.0
		var p: LoopPlayer = _sounds["wade"]
		p.loud = -80.0 if quiet else move_toward(p.loud, -12.0 + minf(car.speed() / 6.0, 5.0) if wading else -60.0, delta * 160.0)
