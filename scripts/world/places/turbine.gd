extends Place
## Paper Rally's power station, driven the long way round: through the hall between the turbines, up a corkscrew about the tall
## chimney and off the top of it, up the coal belt, over the roofs, and home past the ash heaps. On the last lap the condemned
## chimney comes down beside the start.

const BRICK := [Color("#94483b"), Color("#8a4035"), Color("#9e5142")]
const DARK := Color("#6f342c")
const CREAM := Color("#e8dcc0")
const STONE := Color("#c9bca2")
const SLATE := [Color("#5d5560"), Color("#544c57"), Color("#665e69")]
const RED := Color("#a9503c")
const STEEL := Color("#5d6873")
const PALE := Color("#c9ced2")
const GREEN := Color("#4c7f70")
const YELLOW := Color("#f0b32e")
const INK := Color("#2f2f36")
const COAL := [Color("#35323a"), Color("#434049"), Color("#2b2930"), Color("#514d57")]
const ASH := [Color("#8d8782"), Color("#9c9691"), Color("#7d7772"), Color("#aaa49e")]
const WARM := Color("#ffd58a")
const MID := 58.0                      # the road through the hall
const HALF := 16.0                     # from the middle of it to the walls
const TALL := 10.0
const SETS := [82.0, 110.0, 138.0]     # where the turbines stand, one to either side
const CHIMNEY := Vector2(12, 97)
const OLD := Vector2(51, 14.8)         # the one that is to come down, back along the start toward x = 16
const OLD_TALL := 34.0
const BOILERS := [[29.4, 81.5, 12.4, "BOILER HOUSE"], [-47.5, 2.6, 11.0, "SWITCH HOUSE"]]      # from x, to x, roof, name
const TOWERS := [[Vector2(-97, 74), 17.0, 30.0], [Vector2(-84, 128), 14.0, 26.0]]

var _hall: Burrow
var _rotors: Array = []       # [node, radians a second, about which axis]
var _lumps: MultiMeshInstance3D
var _belts: Array = []        # [from, to] in lap distance of the coal belts beside the road
var _laid := {}               # each square metre that has been paved
var _old := {}                # the condemned chimney
var _fall := -1.0             # seconds since the charges went off
var _lean := 0.0
var _swing := 0.0
var _cloud: Array[CPUParticles3D] = []
var _bricks: CPUParticles3D
var _holder: Array = []       # the lifts of the gasholder


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.6, "strata": 0.08, "patchy": 0.05, "road": Color("#8f8a88"), "loam": Color("#9a8d7c"), "under": [Color("#8c8073"), Color("#7f7468")], "ends": BRICK[1], "pier": Color("#8d4636"),
		"wall": [BRICK[0], BRICK[1], CREAM], "kerb": [RED, Color("#efe6d2")], "rail": "steel", "leg_col": Color("#8d4636"), "rail_cols": [RED, Color("#8d4636"), Color("#c26a50")],
		"rut": Color("#6f655c"), "dust": Color("#cfc3b2"), "line": Color("#efe6d2"), "props": "drum", "lamp_col": INK, "lamp_glow": Color("#ffc878"), "masonry": PaperKit.BRICK,
		"heaven": [Color("#6f7fb4"), Color("#f2b48c"), Color("#d8a07c"), Color("#ffe2b8")],
		"dusk_ends": 0.45, "dusk": [
			[Color("#ffb06c"), 1.04, Color("#c8bee2"), 0.45, Color("#e59c70"), Color("#6a5488")],
			[Color("#ff8c48"), 0.92, Color("#c0a8c0"), 0.52, Color("#d87848"), Color("#6a4a68")],
			[Color("#f07c4c"), 0.60, Color("#a894b0"), 0.50, Color("#8e4c50"), Color("#4c3c60")]],
		"paving": {
			"plates": {"cols": [Color("#7d7f86"), Color("#74767d")], "long": 2.0, "joint": Color("#5b5d64"), "side": Color("#5d5f66"), "grip": 1.0},
			"grating": {"cols": [Color("#7a6f69"), Color("#72675f")], "long": 3.0, "joint": Color("#54494a"), "side": Color("#8d4636"), "legs": true, "grip": 1.0},
			"belt": {"cols": [Color("#4a474c"), Color("#444147")], "long": 2.0, "joint": Color("#6a655f"), "side": Color("#5d6873"), "legs": true, "grip": 1.0},
			"felt": {"cols": [Color("#8b857f"), Color("#837d77")], "long": 5.5, "joint": Color("#6c6661"), "side": Color("#8f3f35"), "grip": 1.0},
			"ash": {"cols": [Color("#8c857e"), Color("#847d76")], "long": 3.4, "side": Color("#6b655f"), "grip": 0.86, "loose": true}}}


static func land(p: Vector2, t: Terrain) -> float:
	var h := -0.05 + smoothstep(34.0, 100.0, t.out(p)) * (4.0 + t.roll(p) * 8.0) + smoothstep(8.0, 20.0, t.out(p)) * t.fine(p) * 0.3
	# Old tips, long since grassed over, behind the ash heaps.
	h += 7.0 * smoothstep(1.0, 0.2, ((p - Vector2(-214, 62)) / Vector2(26, 52)).length())
	return h


func make() -> void:
	ground(_world.concrete(), func(p: Vector2, h: float, _n: Vector3) -> Color:
		var c: Color = [Color("#9d948c"), Color("#958c85"), Color("#a69d94")][_rng.randi() % 3]
		var soot := smoothstep(46.0, 10.0, p.distance_to(Vector2(112, 150))) + smoothstep(34.0, 10.0, p.distance_to(Vector2(130, 212)))
		var ash := smoothstep(52.0, 18.0, p.distance_to(Vector2(-186, 72)))
		var green := smoothstep(-0.04, 0.10, _track.terrain.roll(p * 1.7) + _wild(p))
		if green > 0.0:
			green *= smoothstep(1.5, 6.0, _track.clearance(p) - Track.WIDTH * 0.5)
		c = c.lerp([Color("#7f863c"), Color("#8c8f40"), Color("#737f38")][_rng.randi() % 3], green * (1.0 - clampf(maxf(soot, ash), 0.0, 1.0)))
		c = c.lerp(Color("#57525a"), clampf(soot, 0.0, 1.0) * 0.7).lerp(Color("#857f7b"), clampf(ash, 0.0, 1.0) * 0.8)
		return c.lerp(Color("#7d8b44"), smoothstep(0.8, 3.0, h) * 0.8))
	_yards()
	_the_hall()
	_corkscrew_chimney()
	_coal_belt()
	for k in BOILERS.size():
		_boiler_house(k)
	_the_lane()
	_condemned()
	for q: Array in [[-104, 9.6, "crates"], [-70, -9.6, "drums"], [-40, 9.6, "tyres"], [62, 10.0, "drums"], [82, -10.0, "crates"]]:
		smash.append([q[2], edge(s_near(q[0], 0), 0.0) + Vector3(0, 0, q[1]), q[0]])
	for q: Array in [[186, 34, "drums"], [178, 146, "crates"], [172, 128, "drums"], [-104, 158, "tyres"], [-132, 122, "crates"], [-168, 60, "drums"], [-150, 44, "tyres"]]:
		var p := Vector2(q[0], q[1])
		if _track.clearance(p) > Track.WIDTH * 0.5 + 0.8:
			smash.append([q[2], Vector3(p.x, _track.ground(p), p.y), p.x])


## How much of the ground is grass: all of it out by the fence, little where people work.
func _wild(p: Vector2) -> float:
	var works := minf(minf(p.x + 62.0, 206.0 - p.x), minf(p.y - 6.0, 212.0 - p.y))      # how deep inside the works
	return 0.30 * smoothstep(10.0, -14.0, works) - 0.15


const SLAB := [Color("#b9b1a8"), Color("#aea69d"), Color("#c2bab0"), Color("#a59d95")]
const SETT := [Color("#8f857c"), Color("#857b73"), Color("#998f85")]
const TAR := [Color("#6b686c"), Color("#636065"), Color("#737074")]
## Where the ground is laid: concrete slabs, setts, or tar. [from the left, from the near side, how wide, how deep, kind]
const YARDS := [[56, 14, 144, 28, 0], [56, 76, 132, 34, 0], [-20, 80, 62, 34, 1], [172, 44, 24, 60, 2], [-88, 24, 40, 44, 2], [-66, 68, 18, 92, 2], [-60, 196, 160, 14, 1], [-30, 10, 82, 32, 2], [24, 140, 34, 22, 1], [-112, -58, 72, 48, 0], [82, -62, 52, 30, 0], [-104, 150, 48, 16, 2], [-20, 136, 44, 22, 1], [176, 66, 12, 44, 0]]


## Slabs and setts, with a few gone and grass in the gaps; sidings, and what has been painted on the ground.
func _yards() -> void:
	var b := PaperKit.Builder.new(30)
	const CELL := 4.0
	var free := func(p: Vector2, room: float) -> bool: return _track.clearance(p) > Track.WIDTH * 0.5 + room and absf(_track.ground(p) + 0.05) < 0.07
	for y: Array in YARDS:
		b.skin = [PaperKit.PLASTER, PaperKit.BLOCKS, PaperKit.GRANITE][y[4]]
		var cols: Array = [SLAB, SETT, TAR][y[4]]
		for q in int(y[2] / CELL):
			for r in int(y[3] / CELL):
				var a := Vector2(y[0] + q * CELL, y[1] + r * CELL)
				var edge_ := q == 0 or r == 0 or q == int(y[2] / CELL) - 1 or r == int(y[3] / CELL) - 1
				var dice := fposmod(sin(a.x * 12.9898 + a.y * 78.233) * 43758.5, 1.0)
				if dice < (0.30 if edge_ else 0.05) or not free.call(a, 2.6) or not free.call(a + Vector2(CELL, CELL), 2.6) or not free.call(a + Vector2(CELL, 0), 2.6) or not free.call(a + Vector2(0, CELL), 2.6):
					continue
				for u in 4:
					for w in 4:
						_laid[Vector2i(int(a.x) + u, int(a.y) + w)] = true
				var g := 0.07 if y[4] == 0 else 0.0
				var ink := PaperKit.lin((cols[int(dice * 97.0) % cols.size()] as Color).darkened(0.12 if int(dice * 53.0) % 9 == 0 else 0.0))
				b.quad(Vector3(a.x + g, 0.02, a.y + g), Vector3(a.x + CELL - g, 0.02, a.y + g), Vector3(a.x + CELL - g, 0.02, a.y + CELL - g), Vector3(a.x + g, 0.02, a.y + CELL - g), Vector3.UP, ink)
	b.skin = PaperKit.CARD
	# Sidings.
	for line: Array in [[Vector2(58, 36), Vector2(196, 36)], [Vector2(60, 162), Vector2(140, 162)], [Vector2(62, 104), Vector2(140, 104)], [Vector2(-56, 74), Vector2(-56, 158)], [Vector2(-94, 208), Vector2(88, 208)], [Vector2(182, 62), Vector2(182, 108)]]:
		_siding(b, line[0], line[1], free)
	# Hatching, bays and words, flat on the ground.
	var paint := func(at: Vector2, w: float, d: float, turn: float, col: Color) -> void:
		if free.call(at, 1.6):
			var xf := Folds.at(at.x, 0.05, at.y, turn)
			b.quad(xf * Vector3(-w * 0.5, 0, -d * 0.5), xf * Vector3(w * 0.5, 0, -d * 0.5), xf * Vector3(w * 0.5, 0, d * 0.5), xf * Vector3(-w * 0.5, 0, d * 0.5), Vector3.UP, PaperKit.lin(col))
	for q: Array in [[Vector2(-78, 44), 6], [Vector2(70, 26), 8], [Vector2(150, 24), 6], [Vector2(-88, 158), 6], [Vector2(-20, 24), 5]]:      # bays for the lorries
		for k in int(q[1]) + 1:
			paint.call(q[0] + Vector2(k * 3.6, 0), 0.24, 7.0, 0.0, CREAM)
		paint.call(q[0] + Vector2(int(q[1]) * 1.8, -3.5), int(q[1]) * 3.6 + 0.24, 0.24, 0.0, CREAM)
	for q: Array in [[Vector2(74, 81), 14.0], [Vector2(116, 81), 14.0], [Vector2(146, 81), 10.0], [Vector2(88, 40.4), 14.0], [Vector2(132, 40.4), 14.0]]:      # keep-clear boxes at the doors
		for k in int(float(q[1]) / 1.4):
			paint.call(q[0] + Vector2(-float(q[1]) * 0.5 + (k + 0.5) * 1.4, 0), 0.4, 3.6, 0.7, YELLOW)
		for e: float in [-1.6, 1.6]:
			paint.call(q[0] + Vector2(0, e), q[1], 0.26, 0.0, YELLOW)
	for q: Array in [[Vector2(96, 90), 0.0, "KEEP CLEAR", 2.4], [Vector2(114, 27), PI, "SHIFT CHANGE", 2.2], [Vector2(-58, 116), PI * 0.5, "SLOW", 3.0], [Vector2(-70, 34), 0.0, "NO PARKING", 1.8], [Vector2(6, 88), 0.0, "PUMP", 1.6], [Vector2(184, 74), PI * 0.5, "WAY OUT", 2.0]]:
		if free.call(q[0], 3.0):
			Folds.letters(b, Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(q[0].x, 0.05, q[0].y)), q[2], q[3], CREAM, 0.02)
	for k in 34:      # drains, patches of oil, and coal that fell off a wagon
		var p := Vector2(_rng.randf_range(-84, 196), _rng.randf_range(12, 210))
		if not free.call(p, 3.0):
			continue
		var r := _rng.randf_range(0.7, 1.9)
		var drain := k % 3 == 0
		for q in 9:
			var a := TAU * q / 9.0
			var c := TAU * (q + 1) / 9.0
			var ra := 0.6 if drain else r * (0.8 + 0.3 * sin(q * 2.1 + k))
			var rc := 0.6 if drain else r * (0.8 + 0.3 * sin(((q + 1) % 9) * 2.1 + k))
			var ink := PaperKit.lin(STEEL.darkened(0.3) if drain else Color("#4f4a4e"))
			b.tri3(Vector3(p.x, 0.045, p.y), Vector3(p.x + cos(c) * rc, 0.045, p.y + sin(c) * rc), Vector3(p.x + cos(a) * ra, 0.045, p.y + sin(a) * ra), Vector3.UP, ink, ink, ink)
		if drain:
			for q in 4:
				b.box(Vector3(p.x - 0.36 + q * 0.24, 0.06, p.y), Vector3(0.08, 0.03, 0.9), Folds.I, PALE.darkened(0.2))
	add(b)


func _siding(b: PaperKit.Builder, from: Vector2, to: Vector2, free: Callable) -> void:
	var way := (to - from).normalized()
	var turn := atan2(way.x, way.y)
	var long := from.distance_to(to)
	for k in int(long / 1.5):
		var p := from + way * (k + 0.5) * 1.5
		if not free.call(p, 3.4):
			continue
		var xf := Folds.at(p.x, 0, p.y, turn)
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, 0.05, 0), Vector3(3.0, 0.14, 0.5), xf, [Color("#6b5442"), Color("#735b48"), Color("#624c3c")][k % 3])
		b.skin = PaperKit.CARD
		for e: float in [-1.0, 1.0]:
			b.box(Vector3(e, 0.19, 0), Vector3(0.15, 0.18, 1.5), xf, PALE)
	for q: Vector2 in [from, to]:      # a buffer at either end
		if free.call(q, 3.4):
			var xf := Folds.at(q.x, 0, q.y, turn)
			b.box(Vector3(0, 0.9, 0), Vector3(2.8, 0.5, 0.4), xf, RED)
			for e: float in [-1.0, 1.0]:
				b.box(Vector3(e, 0.5, 0), Vector3(0.3, 1.1, 0.5), xf, INK)
				b.box(Vector3(e, 0.9, 0), Vector3(0.5, 0.5, 0.62), xf, CREAM)


# --- brickwork ----------------------------------------------------------------------------------------------------

## A bay of wall with a tall round-headed window that glows: w wide and h high, its foot at the origin of xf, facing +z.
func _bay(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, sill: float, span: float, spring: float, col: Color, both := false, lit := true) -> void:
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, sill * 0.5 - 0.1, 0), Vector3(w, sill + 0.2, 0.7), xf, col.darkened(0.06))
	var up := xf * Folds.at(0, sill, 0)
	Folds.arch(b, up, w, h - sill, 0.7, span, spring, col, col.darkened(0.3), 0.0, 8, both)
	b.skin = PaperKit.CARD
	_glass(b, up, span, spring, lit)
	for s: float in ([1.0, -1.0] if both else [1.0]):
		var face := up if s > 0.0 else up * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		b.skin = PaperKit.PLASTER
		Folds.voussoirs(b, face, span, spring, 0.37, CREAM, 0.42, 9)
		b.box(Vector3(0, -0.12, 0.42), Vector3(span + 0.9, 0.26, 0.34), face, CREAM.darkened(0.08))
		b.skin = PaperKit.BRICK
		for e: float in [-1.0, 1.0]:      # half a buttress to either side; the next bay has the other half
			b.box(Vector3(e * (w * 0.5 - 0.24), h * 0.5 - sill - 0.1, 0.5), Vector3(0.48, h + 0.2, 0.42), face, col.lightened(0.05))
			b.box(Vector3(e * (w * 0.5 - 0.24), 0.45 - sill, 0.6), Vector3(0.48, 1.1, 0.66), face, DARK)
	b.skin = PaperKit.CARD


## The glazing of such a window: small panes, no two quite the same, and iron bars.
func _glass(b: PaperKit.Builder, xf: Transform3D, span: float, spring: float, lit := true, both := true) -> void:
	var cols := 4
	var rows := maxi(int(spring / 1.25), 2)
	var half := span * 0.5
	for r in rows:
		for c in cols:
			var x0 := -half + c * span / cols
			var x1 := x0 + span / cols
			var y0 := r * spring / rows
			var y1 := y0 + spring / rows
			var dice := fposmod(sin(r * 12.9 + c * 41.3 + xf.origin.x * 3.7 + xf.origin.z) * 437.5, 1.0)
			var tone := Color("#ffc46a").lerp(Color("#e88a3c"), dice).lerp(Color("#ffe4ac"), 0.7 if dice > 0.8 else 0.0)
			var ink := PaperKit.lin(tone if lit and dice > 0.06 else Color("#4b5a66"), 0.0 if lit and dice > 0.06 else 1.0)
			b.quad(xf * Vector3(x0, y0, 0), xf * Vector3(x1, y0, 0), xf * Vector3(x1, y1, 0), xf * Vector3(x0, y1, 0), xf.basis.z, ink)
			if both and dice > 0.55:      # from the other side one looks in between the panes that have been painted over
				b.quad(xf * Vector3(x0, y0, -0.02), xf * Vector3(x1, y0, -0.02), xf * Vector3(x1, y1, -0.02), xf * Vector3(x0, y1, -0.02), -xf.basis.z, ink)
	for k in 8:
		var a := PI * k / 8.0
		var c := PI * (k + 1) / 8.0
		var ink := PaperKit.lin(WARM.lerp(Color("#ffb060"), 0.5 * (k % 2)), 0.0 if lit else 1.0) if lit else PaperKit.lin(Color("#4b5a66"))
		b.tri3(xf * Vector3(0, spring, 0), xf * Vector3(cos(a) * half, spring + sin(a) * half, 0), xf * Vector3(cos(c) * half, spring + sin(c) * half, 0), xf.basis.z, ink, ink, ink)
	for s: float in ([1.0, -1.0] if both else [1.0]):
		for c in range(1, cols):
			b.box(Vector3(-half + c * span / cols, spring * 0.5 + half * 0.4, s * 0.05), Vector3(0.09, spring + half * (0.8 if c != cols / 2 else 1.15), 0.06), xf, INK)
		for r in range(1, rows + 1):
			b.box(Vector3(0, r * spring / rows, s * 0.05), Vector3(span, 0.09, 0.06), xf, INK)


## One pane of a skylight: some glow from below, some hold the sky, a few have been mended with tin.
func _pane(k: int) -> Color:
	var n := absi(k * 7 + k / 3) % 11
	if n < 5:
		return PaperKit.lin([Color("#e8a24a"), Color("#f0b660"), Color("#d98c3c"), Color("#f6cc84"), Color("#e09844")][n], 0.0)
	return PaperKit.lin([Color("#a9bcc4"), Color("#93a9b5"), Color("#bccbd0"), Color("#8199a8"), Color("#9fb4be"), Color("#8a7f78")][n - 5])


## Dentils and a coping along the top of a wall, w long, its lower edge at the origin.
func _cornice(b: PaperKit.Builder, xf: Transform3D, w: float, col: Color) -> void:
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 0.35, 0.28), Vector3(w, 0.22, 0.5), xf, CREAM)
	b.box(Vector3(0, 1.02, 0.12), Vector3(w, 0.2, 1.0), xf, CREAM, STONE)
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, 0.6, 0.02), Vector3(w, 0.8, 0.72), xf, col)
	b.skin = PaperKit.CARD
	for k in int(w / 0.9):
		b.box(Vector3(-w * 0.5 + (k + 0.5) * 0.9, 0.14, 0.4), Vector3(0.34, 0.26, 0.26), xf, CREAM.darkened(0.12))


# --- the turbine hall -----------------------------------------------------------------------------------------------

func _the_hall() -> void:
	_hall = Burrow.new()
	add_child(_hall)
	_hall.dig(self, _track.def.tunnel, {"left": HALF, "right": HALF, "tall": TALL, "each": 8.0, "open": 2.3, "wall": _hall_wall, "lid": _hall_roof, "floor": _hall_floor})
	var b := PaperKit.Builder.new(40)
	for which in 2:
		_front(b, _hall.mouth(which, 0.36), which)
	add(b)
	# The turbines themselves.
	var still := PaperKit.Builder.new(41)
	still.wear = 0.22
	_turbine(still)
	var body := still.mesh()
	var turn := PaperKit.Builder.new(42)
	turn.wear = 0.2
	_rotor(turn)
	var rotor := turn.mesh()
	var steam: Array = []
	var sparks: Array = []
	for k in SETS.size():
		for side: float in [-1.0, 1.0]:
			var n := node_of(body)
			n.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 * (1.0 if (k % 2 == 0) == (side > 0.0) else -1.0)), Vector3(SETS[k], 0.0, MID + side * 11.4))
			add_child(n)
			var r := node_of(rotor)
			r.position = Vector3(0, 3.5, 0)
			n.add_child(r)
			_rotors.append([r, 7.0 + 1.3 * k + side, Vector3.BACK])
			var at := n.transform
			steam.append([at * Vector3(0.6, 5.0, 5.6), 0.55, 6, 0.3 + 0.2 * k])
			steam.append([at * Vector3(-1.0, 5.2, 2.2), 0.45, 5, 0.6 + 0.1 * k])
			sparks.append([at * Vector3(1.0, 3.7, -10.3), 0.10, 14, 0.17 * k + 0.4 * side + 0.5])
			glow(at * Vector3(0, 5.0, -0.8), 3.0, Color("#ffb468"), 1.8)
	plume(steam, [Color("#f6f0e6"), Color("#ece6dc")], {"life": 2.2, "way": Vector3(0.5, 4.2, 0.3), "scatter": 0.7, "grow": 3.2})
	plume(sparks, [Color("#ffd070"), Color("#ff9a3c")], {"life": 0.8, "way": Vector3(0.0, 2.4, 0.0), "scatter": 2.6, "grow": 0.5, "weight": 7.0, "burst": 2.4, "hot": 1.0})
	for k in 6:      # lamps down both sides
		for side: float in [-1.0, 1.0]:
			var p := Vector3(70.0 + k * 16.0, 8.0, MID + side * 8.4)
			glow(p, 2.0, Color("#ffca80"), 3.0)
			lantern(p, 4.5, Color("#ffbe70"))


## One bay of the hall's side wall, inside and out. Its origin is the foot of the wall and +x is into the hall.
func _hall_wall(b: PaperKit.Builder, xf: Transform3D, long: float, k: int, side: float) -> void:
	var on := xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.35, 0, 0))
	_bay(b, on, long, TALL, 2.3, 4.6, 4.0, BRICK[k % 3], true)
	# Glazed tiles as high as a man can reach, a rail for the crane, a post at every joint.
	b.skin = PaperKit.TILES
	b.box(Vector3(0, 1.0, 0.42), Vector3(long, 2.0, 0.10), on, Color("#4f8a80"))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 2.08, 0.46), Vector3(long, 0.16, 0.2), on, CREAM)
	b.box(Vector3(0, 9.0, 0.95), Vector3(long, 0.55, 0.5), on, RED)
	b.box(Vector3(0, 9.36, 0.95), Vector3(long, 0.14, 0.22), on, PALE)
	b.box(Vector3(long * 0.5, 4.6, 0.8), Vector3(0.5, 9.2, 0.6), on, RED.darkened(0.12))
	b.box(Vector3(long * 0.5, 0.3, 0.8), Vector3(0.9, 0.6, 0.9), on, STONE)
	var back := on * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_cornice(b, back * Folds.at(0, TALL - 1.15, 0.36), long, BRICK[(k + 1) % 3])
	if (k + int(side)) % 3 == 0:      # a board of dials against the wall
		_dials(b, on * Folds.at(0.4, 0, 1.1), k)
	elif (k + int(side)) % 3 == 1:
		for q in 3:      # pipes along the wall, with a valve
			var r := 0.16 + 0.05 * q
			Folds.bar(b, on * Vector3(-long * 0.5, 2.7 + q * 0.5, 0.75), on * Vector3(long * 0.5, 2.7 + q * 0.5, 0.75), r, r, [[Color("#c98f3a"), Color("#d8a452")], [GREEN, GREEN.lightened(0.1)], [PALE, STEEL.lightened(0.3)]][q], 6, false)
		_valve(b, on * Folds.at(1.2, 2.7, 1.1), 0.42)
	if k % 4 == 1:      # outside, a buddleia-coloured door and a lamp
		var door := back * Folds.at(long * 0.5, 0, 0.55)
		b.box(Vector3(0, 1.2, 0.2), Vector3(1.7, 2.5, 0.14), door, Color("#3f6f8a"))
		b.box(Vector3(0, 2.55, 0.3), Vector3(2.1, 0.16, 0.5), door, CREAM)
		b.box(Vector3(0, 3.0, 0.45), Vector3(0.4, 0.24, 0.5), door, WARM, INK, true)


## A desk of dials and lamps, facing +z.
func _dials(b: PaperKit.Builder, xf: Transform3D, k: int) -> void:
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 1.45, 0), Vector3(3.6, 2.9, 0.5), xf, GREEN, GREEN.lightened(0.12))
	b.box(Vector3(0, 0.62, 0.55), Vector3(3.6, 0.9, 0.7), xf, GREEN.darkened(0.12), CREAM)
	for q in 3:
		_dial(b, xf * Folds.at(-1.15 + q * 1.15, 2.1, 0.27), 0.5, 0.6 + fposmod(k * 1.7 + q * 2.3, 2.0))
	for q in 9:
		b.box(Vector3(-1.4 + q * 0.35, 1.2, 0.27), Vector3(0.16, 0.16, 0.08), xf, [Color("#ff5040"), Color("#60ff8a"), Color("#ffc040")][(q * 5 + k) % 3], Color(-1, 0, 0), true)
	for q in 4:
		b.box(Vector3(-1.2 + q * 0.8, 1.14, 0.62), Vector3(0.1, 0.3, 0.1), xf, RED)


## A round dial with a brass rim, marks and a needle, lit from behind, facing +z.
func _dial(b: PaperKit.Builder, at: Transform3D, r: float, way: float) -> void:
	var ink := PaperKit.lin(Color("#f6e6bc"), 0.0)
	for a in 16:
		var p := Vector3(cos(TAU * a / 16.0), sin(TAU * a / 16.0), 0)
		var q := Vector3(cos(TAU * (a + 1) / 16.0), sin(TAU * (a + 1) / 16.0), 0)
		b.tri3(at * Vector3(0, 0, 0.03), at * (p * r * 0.9 + Vector3(0, 0, 0.03)), at * (q * r * 0.9 + Vector3(0, 0, 0.03)), at.basis.z, ink, ink, ink)
		b.quad(at * (p * r * 0.88 + Vector3(0, 0, 0.09)), at * (p * r + Vector3(0, 0, 0.09)), at * (q * r + Vector3(0, 0, 0.09)), at * (q * r * 0.88 + Vector3(0, 0, 0.09)), at.basis.z, PaperKit.lin(Color("#d8a452")))
		if a % 2 == 0 and a < 11:
			var u := Vector3(cos(-0.5 + a * 0.41), sin(-0.5 + a * 0.41), 0)
			Folds.strut(b, at * (u * r * 0.66 + Vector3(0, 0, 0.05)), at * (u * r * 0.84 + Vector3(0, 0, 0.05)), r * 0.07, INK if a < 9 else Color("#c8302a"))
	Folds.strut(b, at * Vector3(-cos(way) * r * 0.18, -sin(way) * r * 0.18, 0.08), at * Vector3(cos(way) * r * 0.72, sin(way) * r * 0.72, 0.08), r * 0.09, Color("#c8302a"))


## A spoked handwheel facing +z.
func _valve(b: PaperKit.Builder, xf: Transform3D, r: float) -> void:
	var last := Vector3(r, 0, 0)
	for k in 10:
		var a := TAU * (k + 1) / 10.0
		var p := Vector3(cos(a) * r, sin(a) * r, 0)
		Folds.strut(b, xf * last, xf * p, r * 0.22, Color("#c8402f"))
		if k % 2 == 0:
			Folds.strut(b, xf * Vector3.ZERO, xf * p, r * 0.14, Color("#a83426"))
		last = p
	b.box(Vector3(0, 0, -r * 0.5), Vector3(r * 0.24, r * 0.24, r), xf, STEEL)


## One leaf of the roof: slates and a long skylight above, boards and a steel truss below.
func _hall_roof(b: PaperKit.Builder, wide: float, long: float, k: int) -> void:
	var rise := 3.4
	var at := func(u: float, z: float, up := 0.0) -> Vector3: return Vector3(u * wide, u * rise + up, z)
	var n := Vector3(-rise, wide, 0).normalized()
	var h := long * 0.5
	for q: Array in [[-0.06, 0.20, 0], [0.20, 0.36, 1], [0.74, 0.88, 2], [0.88, 1.0, 0]]:
		b.skin = PaperKit.TILES
		b.quad(at.call(q[0], -h, 0.30), at.call(q[1], -h, 0.26), at.call(q[1], h, 0.26), at.call(q[0], h, 0.30), n, PaperKit.lin((SLATE[q[2]] as Color).darkened(0.03 * k)))
		b.skin = PaperKit.PLANKS
		b.quad(at.call(q[0], -h, 0.04), at.call(q[1], -h, 0.04), at.call(q[1], h, 0.04), at.call(q[0], h, 0.04), -n, PaperKit.lin(CREAM.darkened(0.10 + 0.05 * int(q[2]))))
	b.skin = PaperKit.CARD
	for c in 3:      # the skylight
		for r in 4:
			var z0 := -h + 0.3 + r * (long - 0.6) / 4.0
			var z1 := z0 + (long - 0.6) / 4.0
			var u0 := 0.36 + c * 0.38 / 3.0
			var u1 := u0 + 0.38 / 3.0
			b.quad(at.call(u0, z0, 0.2), at.call(u1, z0, 0.2), at.call(u1, z1, 0.2), at.call(u0, z1, 0.2), n, _pane(c * 5 + r * 3 + k * 7))
	for r in 5:
		var z := -h + 0.3 + r * (long - 0.6) / 4.0
		Folds.strut(b, at.call(0.36, z, 0.26), at.call(0.74, z, 0.26), 0.14, INK)
	for c in 4:
		Folds.strut(b, at.call(0.36 + c * 0.38 / 3.0, -h, 0.26), at.call(0.36 + c * 0.38 / 3.0, h, 0.26), 0.14 if c % 3 else 0.24, INK if c % 3 else CREAM)
	# The truss: a top boom, a bottom boom, and a zigzag between them.
	for z: float in [-h + 0.12, 0.0]:
		Folds.strut(b, at.call(0.0, z, -0.1), at.call(1.0, z, -0.1), 0.24, RED)
		var low := func(u: float) -> Vector3: return Vector3(u * wide, lerpf(-0.45, rise - 1.5, u * 0.55), z)
		Folds.strut(b, low.call(0.0), low.call(1.0), 0.2, RED.darkened(0.1))
		for q in 6:
			var u := q / 6.0
			Folds.strut(b, low.call(u + 0.04), at.call(u + 0.12, z, -0.1), 0.13, RED.lightened(0.05))
			Folds.strut(b, at.call(u + 0.12, z, -0.1), low.call(minf(u + 0.2, 1.0)), 0.13, RED.lightened(0.05))


## A chequered floor to either side of the road.
func _hall_floor(b: PaperKit.Builder, xf: Transform3D, long: float, k: int) -> void:
	b.skin = PaperKit.PLASTER
	var each := long / 4.0
	for s: float in [-1.0, 1.0]:
		for c in 5:
			for r in 4:
				var x0 := s * (6.0 + c * 2.0)
				var x1 := s * (8.0 + c * 2.0)
				var z0 := -long * 0.5 + r * each
				b.quad(xf * Vector3(x0, -0.03, z0), xf * Vector3(x1, -0.03, z0), xf * Vector3(x1, -0.03, z0 + each), xf * Vector3(x0, -0.03, z0 + each), Vector3.UP, PaperKit.lin(Color("#b0584a") if (c + r + k * 4) % 2 else Color("#d9cba8")))
	b.skin = PaperKit.CARD


## A turbine and its generator, 21 m long and lying along z, with the lid off the part where the great wheels turn.
func _turbine(b: PaperKit.Builder) -> void:
	const AXIS := 3.5
	var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, AXIS, 0))      # what a lathe turns about y now lies along z
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 0.45, 0), Vector3(5.6, 1.1, 21.4), Folds.I, STONE, STONE.lightened(0.06))
	b.box(Vector3(0, 1.2, 7.0), Vector3(3.4, 0.6, 5.6), Folds.I, STONE.darkened(0.08))
	b.box(Vector3(0, 1.3, -7.2), Vector3(4.0, 0.8, 6.0), Folds.I, STONE.darkened(0.08))
	b.skin = PaperKit.CARD
	for s: float in [-1.0, 1.0]:
		Works.stripes(b, Folds.at(s * 2.84, 0.55, 0, s * PI * 0.5), 21.0, 0.4)
	# High pressure, then intermediate: fat ribbed casings bolted along the middle.
	Folds.lathe(b, lie, [[0.55, 10.2], [0.6, 9.7], [1.25, 9.4], [1.5, 8.7], [1.5, 7.4], [1.3, 7.0], [0.7, 6.8]], [STEEL, GREEN.lightened(0.14), GREEN, GREEN.lightened(0.08), GREEN, STEEL], 16, 0.05)
	Folds.lathe(b, lie, [[0.7, 6.3], [1.6, 6.0], [1.95, 5.2], [1.95, 3.7], [1.7, 3.1], [0.8, 2.9]], [STEEL, GREEN.lightened(0.14), GREEN, GREEN.lightened(0.08), STEEL], 16, 0.05)
	for q: Array in [[8.05, 3.5, 2.2], [4.5, 4.5, 2.6]]:
		b.box(Vector3(0, AXIS, q[0]), Vector3(q[1], 0.32, q[2]), Folds.I, PALE)
		for k in 5:
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * (float(q[1]) * 0.5 - 0.14), AXIS + 0.24, float(q[0]) + (k - 2) * float(q[2]) * 0.22), Vector3(0.2, 0.2, 0.2), Folds.I, Color("#d8a452"))
	# The low pressure casing stands open: its lower half, and the hoops the lid bolts to.
	var r := 3.0
	for k in 9:
		var a := PI + PI * k / 9.0
		var c := PI + PI * (k + 1) / 9.0
		var p := Vector3(cos(a) * r, AXIS + sin(a) * r * 0.86, 0)
		var q := Vector3(cos(c) * r, AXIS + sin(c) * r * 0.86, 0)
		var n := Vector3(cos((a + c) * 0.5), sin((a + c) * 0.5), 0)
		var z0 := Vector3(0, 0, -3.9)
		var z1 := Vector3(0, 0, 2.4)
		b.quad(p + z0, q + z0, q + z1, p + z1, n, PaperKit.lin(GREEN.darkened(0.06 * (k % 2))))
		b.quad(p * Vector3(0.95, 1, 1) + z0 + Vector3(0, 0.12, 0), q * Vector3(0.95, 1, 1) + z0 + Vector3(0, 0.12, 0), q * Vector3(0.95, 1, 1) + z1 + Vector3(0, 0.12, 0), p * Vector3(0.95, 1, 1) + z1 + Vector3(0, 0.12, 0), -n, PaperKit.lin(Color("#7a4a3a")))
	for z: float in [-3.95, -0.75, 2.45]:
		var last := Vector3.ZERO
		for k in 13:
			var a := PI * k / 12.0
			var p := Vector3(cos(a) * r, AXIS + sin(a) * r, z)
			if k:
				Folds.strut(b, last, p, 0.26, YELLOW if absf(z + 0.75) < 0.1 else GREEN.lightened(0.14))
			last = p
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * r, AXIS + 0.02, -0.75), Vector3(0.5, 0.3, 6.7), Folds.I, PALE)
		for k in 9:
			b.box(Vector3(s * (r + 0.08), AXIS + 0.24, -3.7 + k * 0.74), Vector3(0.2, 0.2, 0.2), Folds.I, Color("#d8a452"))
		# Steam comes over in two fat pipes.
		var from := Vector3(s * 0.9, AXIS + 1.7, 4.4)
		var line := [from, from + Vector3(s * 0.3, 1.0, 0), from + Vector3(s * 1.2, 1.35, -0.7), Vector3(s * 3.0, AXIS + 1.6, 2.7), Vector3(s * 3.1, AXIS + 0.1, 2.5)]
		for k in line.size() - 1:
			Folds.bar(b, line[k], line[k + 1], 0.42, 0.42, [PALE, PALE.darkened(0.08)], 8, false)
		_valve(b, Folds.at(s * 1.75, AXIS + 1.1, 7.9, s * PI * 0.5), 0.5)
	# The generator: a long finned drum, with a cooler on its back and a small exciter behind.
	var fins: Array = [[1.0, -4.3], [2.05, -4.5]]
	var cols: Array = [STEEL]
	for k in 7:
		fins.append([2.05, -4.6 - k * 0.72])
		fins.append([2.05, -4.6 - k * 0.72 - 0.42])
		fins.append([1.88, -4.6 - k * 0.72 - 0.44])
		fins.append([1.88, -4.6 - k * 0.72 - 0.70])
		cols.append_array([RED, RED.lightened(0.08), RED.darkened(0.25), RED.darkened(0.12)])
	fins.append([0.9, -9.8])
	cols.append(STEEL)
	fins.reverse()
	cols.reverse()
	Folds.lathe(b, lie, fins, cols, 16, 0.04)
	b.box(Vector3(0, AXIS + 2.2, -7.1), Vector3(1.7, 0.8, 3.4), Folds.I, CREAM, CREAM.lightened(0.05))
	for k in 6:
		b.box(Vector3(0, AXIS + 2.64, -8.5 + k * 0.56), Vector3(1.5, 0.1, 0.24), Folds.I, STEEL)
	b.box(Vector3(0, AXIS, -10.2), Vector3(1.4, 1.5, 0.7), Folds.I, Color("#c98f3a"))
	for s: float in [-1.0, 1.0]:      # a railed step along each side, and its own dials
		b.box(Vector3(s * 2.45, 1.7, -7.1), Vector3(0.7, 0.1, 5.4), Folds.I, STEEL.lightened(0.1))
		for k in 4:
			b.box(Vector3(s * 2.76, 2.3, -9.6 + k * 1.66), Vector3(0.09, 1.2, 0.09), Folds.I, YELLOW)
		b.box(Vector3(s * 2.76, 2.9, -7.1), Vector3(0.1, 0.1, 5.1), Folds.I, YELLOW)
		b.box(Vector3(s * 2.76, 2.35, -7.1), Vector3(0.08, 0.08, 5.1), Folds.I, YELLOW)
		var board := Folds.at(s * 2.5, 1.0, 5.9, s * PI * 0.5)
		b.box(Vector3(0, 0.8, 0), Vector3(1.6, 1.7, 0.3), board, CREAM)
		for q in 2:
			b.box(Vector3(-0.36 + q * 0.72, 1.1, 0.17), Vector3(0.52, 0.52, 0.06), board, Color("#fff0c4"), Color(-1, 0, 0), true)
			Folds.strut(b, board * Vector3(-0.36 + q * 0.72, 1.1, 0.23), board * Vector3(-0.22 + q * 0.6, 1.28, 0.23), 0.06, Color("#b3302a"))
		b.box(Vector3(0, 0.45, 0.17), Vector3(1.2, 0.16, 0.06), board, Color("#60ff8a"), Color(-1, 0, 0), true)


## What spins: a shaft, and wheels of blades that grow toward both ends of the casing.
func _rotor(b: PaperKit.Builder) -> void:
	b.skin = PaperKit.CARD
	Folds.bar(b, Vector3(0, 0, -4.4), Vector3(0, 0, 3.2), 0.5, 0.5, [PALE, STEEL, PALE.darkened(0.1)], 9)
	for q: Array in [[-3.35, 2.72], [-2.65, 2.4], [-1.95, 2.05], [-1.35, 1.7], [-0.15, 1.7], [0.45, 2.05], [1.15, 2.4], [1.85, 2.72]]:
		var z: float = q[0]
		var r: float = q[1]
		var hub := r * 0.42
		Folds.bar(b, Vector3(0, 0, z - 0.16), Vector3(0, 0, z + 0.16), hub, hub, [Color("#d8a452"), Color("#b98638")], 12)
		var n := 18
		for k in n:
			var a := TAU * k / n
			var u := Vector3(cos(a), sin(a), 0)
			var t := Vector3(-sin(a), cos(a), 0)
			var lean := 1.0 if z > -0.75 else -1.0
			var c0 := t * hub * 0.13 + Vector3(0, 0, 0.17 * lean)
			var c1 := t * r * 0.13 + Vector3(0, 0, 0.10 * lean)
			var col := Color("#ff9a3c") if k == 0 else Color("#e2e6e8") if k % 2 else Color("#aab4bb")
			var face := (u.cross(c1)).normalized()
			b.quad(u * hub - c0, u * hub + c0, u * r + c1, u * r - c1, face, PaperKit.lin(col))
			b.quad(u * hub - c0 - face * 0.02, u * hub + c0 - face * 0.02, u * r + c1 - face * 0.02, u * r - c1 - face * 0.02, -face, PaperKit.lin(col.darkened(0.12)))


## The end of the hall: an arch wide enough for the race, a stepped gable, and what the place is called.
func _front(b: PaperKit.Builder, xf: Transform3D, which: int) -> void:
	var col: Color = BRICK[0]
	b.skin = PaperKit.BRICK
	const SPAN := 14.8
	const WALL := 33.4
	Folds.arch(b, xf, WALL, TALL + 1.4, 0.9, SPAN, 4.6, col, DARK, -0.32, 14)
	for k in 7:      # the gable goes up in steps, each with a stone on it
		var w := WALL - 2.6 - k * 4.2
		var y := TALL + 1.4 + k * 0.62
		b.skin = PaperKit.BRICK
		b.box(Vector3(0, y + 0.31, 0), Vector3(w, 0.62, 0.9), xf, col.darkened(0.04 * (k % 2)))
		b.skin = PaperKit.PLASTER
		for e: float in [-1.0, 1.0]:
			b.box(Vector3(e * (w * 0.5 - 0.9), y + 0.70, 0), Vector3(2.4, 0.18, 1.2), xf, CREAM)
	b.skin = PaperKit.PLASTER
	Folds.voussoirs(b, xf, SPAN, 4.6, 0.46, CREAM, 0.75, 17, -0.32)
	Folds.voussoirs(b, xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), SPAN, 4.6, 0.46, CREAM, 0.75, 17, -0.32)
	b.box(Vector3(0, TALL + 1.0, 0.5), Vector3(WALL + 0.3, 0.3, 0.35), xf, CREAM)
	for e: float in [-1.0, 1.0]:
		b.skin = PaperKit.BRICK
		for x: float in [8.3, 16.2]:
			b.box(Vector3(e * x, TALL * 0.5 + 0.4, 0.5), Vector3(1.1, TALL + 1.0, 0.5), xf, col.lightened(0.05))
			b.box(Vector3(e * x, 0.6, 0.62), Vector3(1.3, 1.4, 0.8), xf, DARK)
		b.skin = PaperKit.CARD
		_glass(b, xf * Folds.at(e * 12.2, 3.4, 0.5), 3.4, 3.4, true, false)
		b.skin = PaperKit.PLASTER
		Folds.voussoirs(b, xf * Folds.at(e * 12.2, 3.4, 0), 3.4, 3.4, 0.52, CREAM, 0.42, 9)
		b.box(Vector3(e * 12.2, 3.2, 0.6), Vector3(4.4, 0.3, 0.4), xf, CREAM)
		# An old wheel of blades on a plinth, still turning in the wind.
		var at := xf * Folds.at(e * 11.4, 0, 3.4)
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(0, 0.6, 0), Vector3(2.6, 1.4, 1.8), at, STONE)
		b.skin = PaperKit.CARD
		Folds.strut(b, at * Vector3(-0.9, 1.2, -0.4), at * Vector3(0, 3.6, -0.4), 0.3, RED)
		Folds.strut(b, at * Vector3(0.9, 1.2, -0.4), at * Vector3(0, 3.6, -0.4), 0.3, RED)
		var fan := node_of(_fan())
		fan.transform = at * Folds.at(0, 3.6, 0)
		add_child(fan)
		_rotors.append([fan, 1.6 * e, Vector3.BACK])
	# Within: tiles, windows, a row of great dials over the way out.
	var back := xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for e: float in [-1.0, 1.0]:
		b.skin = PaperKit.TILES
		b.box(Vector3(e * 12.0, 1.0, 0.5), Vector3(8.4, 2.0, 0.12), back, Color("#4f8a80"))
		b.skin = PaperKit.PLASTER
		b.box(Vector3(e * 12.0, 2.1, 0.55), Vector3(8.4, 0.18, 0.24), back, CREAM)
		Folds.voussoirs(b, back * Folds.at(e * 12.2, 3.4, 0), 3.4, 3.4, 0.52, CREAM, 0.42, 9)
		b.skin = PaperKit.CARD
		_glass(b, back * Folds.at(e * 12.2, 3.4, 0.5), 3.4, 3.4, true, false)
		b.box(Vector3(e * 8.3, 5.0, 0.6), Vector3(0.7, 10.0, 0.5), back, RED.darkened(0.12))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 11.6, 0.5), Vector3(13.0, 2.7, 0.2), back, GREEN.darkened(0.1))
	b.box(Vector3(0, 10.2, 0.56), Vector3(13.4, 0.2, 0.3), back, CREAM)
	for q in 5:
		_dial(b, back * Folds.at(-5.0 + q * 2.5, 11.65, 0.64), 1.3 if q == 2 else 0.95, 0.5 + 0.55 * q)
	var words := "TURBINE HALL" if which == 0 else "MIND THE BLADES"
	b.box(Vector3(0, TALL + 2.95, 0.5), Vector3(17.0 if which == 0 else 19.0, 2.1, 0.2), xf, DARK)
	Folds.letters(b, xf * Folds.at(0, TALL + 2.95, 0.62), words, 1.5, CREAM, 0.16)
	var lamp := xf * Vector3(0, TALL + 4.6, 1.4)
	glow(lamp, 3.0, Color("#ffca80"), 2.6)


static var _fan_mesh: Mesh

func _fan() -> Mesh:
	if _fan_mesh == null:
		var b := PaperKit.Builder.new(43)
		b.wear = 0.5
		Folds.bar(b, Vector3(0, 0, -0.3), Vector3(0, 0, 0.35), 0.62, 0.5, [Color("#d8a452"), Color("#b98638")], 12)
		for k in 14:
			var a := TAU * k / 14.0
			var u := Vector3(cos(a), sin(a), 0)
			var t := Vector3(-sin(a), cos(a), 0)
			var c0 := t * 0.13 + Vector3(0, 0, 0.16)
			var c1 := t * 0.34 + Vector3(0, 0, 0.10)
			var face := u.cross(c1).normalized()
			b.quad(u * 0.5 - c0, u * 0.5 + c0, u * 2.3 + c1, u * 2.3 - c1, face, PaperKit.lin([STEEL.lightened(0.2), PALE][k % 2]))
			var w := Vector3(cos(a + TAU / 14.0), sin(a + TAU / 14.0), 0)
			Folds.strut(b, u * 2.36, w * 2.36, 0.24, RED if k % 2 else CREAM)
			Folds.strut(b, u * 1.4, w * 1.4, 0.10, Color("#d8a452"))
		_fan_mesh = b.mesh()
	return _fan_mesh


# --- the tall chimney, with the road winding round it ----------------------------------------------------------------------

## A square shaft through a list of [half its width, height], a colour to each length of it.
func _shaft(b: PaperKit.Builder, xf: Transform3D, rings: Array, cols: Array) -> void:
	for r in rings.size() - 1:
		var w0: float = rings[r][0]
		var y0: float = rings[r][1]
		var w1: float = rings[r + 1][0]
		var y1: float = rings[r + 1][1]
		for k in 4:
			var t := Basis(Vector3.UP, k * PI * 0.5)
			var n := (xf.basis * t * Vector3(0, w0 - w1, y1 - y0 + 0.0001)).normalized()
			b.quad(xf * (t * Vector3(-w0, y0, w0)), xf * (t * Vector3(w0, y0, w0)), xf * (t * Vector3(w1, y1, w1)), xf * (t * Vector3(-w1, y1, w1)), n, PaperKit.lin((cols[r % cols.size()] as Color).darkened(0.04 * (k % 2))))


func _corkscrew_chimney() -> void:
	const TOP := 32.0
	var b := PaperKit.Builder.new(50)
	var xf := Folds.at(CHIMNEY.x, 0, CHIMNEY.y)
	for k in 4:      # a red foot with a window to each side, as on Paper Rally's
		_bay(b, xf * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO) * Folds.at(0, 0, 5.4), 11.4, 5.6, 1.2, 3.6, 1.7, BRICK[0], false, k != 1)
		_cornice(b, xf * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO) * Folds.at(0, 4.9, 5.8), 11.8, BRICK[1])
	b.skin = PaperKit.PLASTER
	b.quad(xf * Vector3(-5.8, 6.0, -5.8), xf * Vector3(5.8, 6.0, -5.8), xf * Vector3(5.8, 6.0, 5.8), xf * Vector3(-5.8, 6.0, 5.8), Vector3.UP, PaperKit.lin(STONE))
	var half := func(y: float) -> float: return lerpf(4.3, 2.7, (y - 6.0) / (TOP - 6.0))
	b.skin = PaperKit.BRICK
	var rings: Array = []
	var cols: Array = []
	for k in 14:
		var y := 6.0 + k * (TOP - 6.0) / 13.0
		rings.append([half.call(y), y])
		cols.append([CREAM, CREAM.darkened(0.05), CREAM.darkened(0.02)][k % 3] if k < 12 else BRICK[1])
	_shaft(b, xf, rings, cols)
	b.skin = PaperKit.CARD
	for k in 4:
		var y := 9.0 + k * 5.2      # iron bands
		var w: float = half.call(y) * 2.0 + 0.16
		b.box(Vector3(0, y, 0), Vector3(w, 0.22, w), xf, STEEL.darkened(0.2))
	for k in 4:      # a chequered band, as this is a race
		var face := xf * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		for r in 3:
			for c in 6:
				var y := 25.6 + r * 1.0
				var w0: float = half.call(y)
				var w1: float = half.call(y + 1.0)
				var u0 := -1.0 + c / 3.0
				var u1 := u0 + 1.0 / 3.0
				b.quad(face * Vector3(u0 * w0, y, w0 + 0.04), face * Vector3(u1 * w0, y, w0 + 0.04), face * Vector3(u1 * w1, y + 1.0, w1 + 0.04), face * Vector3(u0 * w1, y + 1.0, w1 + 0.04), face.basis.z, PaperKit.lin(INK if (r + c) % 2 else Color("#f4ecdc")))
		# A bolt of lightning, painted where the cars come round.
		var bolt := [Vector2(0.5, 21.5), Vector2(-1.5, 16.6), Vector2(-0.1, 16.6), Vector2(-0.9, 12.6), Vector2(1.7, 18.0), Vector2(0.3, 18.0), Vector2(1.5, 21.5)]
		for coat in 2:
			var at := func(v: Vector2) -> Vector3:
				var p := v if coat else Vector2(0.1, 17.0) + (v - Vector2(0.1, 17.0)) * Vector2(1.24, 1.12)
				return face * Vector3(p.x, p.y, float(half.call(p.y)) + 0.05 + 0.03 * coat)
			for t: Array in [[0, 1, 2], [0, 2, 5], [0, 5, 6], [2, 3, 4], [2, 4, 5]]:
				var ink := PaperKit.lin(YELLOW if coat else BRICK[0])
				b.tri3(at.call(bolt[t[0]]), at.call(bolt[t[1]]), at.call(bolt[t[2]]), face.basis.z, ink, ink, ink)
	for q: Array in [[0, -1.8, 11.0, 0.9], [1, 1.4, 13.0, 1.0], [2, -1.2, 9.8, 0.8], [3, 1.6, 22.6, 0.7], [0, 2.0, 23.6, 0.6]]:
		var face := xf * Transform3D(Basis(Vector3.UP, int(q[0]) * PI * 0.5), Vector3.ZERO)
		Folds.bare_patch(b, face * Folds.at(q[1], q[2], half.call(q[2]) + 0.02), q[3], int(q[2]), BRICK[0].lightened(0.12), CREAM.darkened(0.16))
	b.skin = PaperKit.PLASTER
	_shaft(b, xf, [[2.7, TOP], [3.3, TOP + 0.5], [3.3, TOP + 1.2], [2.95, TOP + 1.4], [2.95, TOP + 2.2], [2.3, TOP + 2.2]], [DARK, INK.lightened(0.1), DARK, DARK.darkened(0.2), INK])
	b.quad(xf * Vector3(-2.3, TOP + 1.7, -2.3), xf * Vector3(2.3, TOP + 1.7, -2.3), xf * Vector3(2.3, TOP + 1.7, 2.3), xf * Vector3(-2.3, TOP + 1.7, 2.3), Vector3.UP, PaperKit.lin(Color("#1c1a20")))
	b.skin = PaperKit.CARD
	for k in 26:      # rungs all the way up
		var y := 6.3 + k
		b.box(Vector3(float(half.call(y)) + 0.16, y, 0.0), Vector3(0.12, 0.10, 0.9), xf, STEEL)
	for e: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			b.box(Vector3(e * 3.2, TOP + 1.5, f * 3.2), Vector3(0.5, 0.5, 0.5), xf, Color("#ff5040"), Color(-1, 0, 0), true)
			glow(xf * Vector3(e * 3.4, TOP + 1.6, f * 3.4), 1.6, Color("#ff4a38"), 0.0)
	# At its foot: the pump house, and two tanks with their pipes.
	var pump := xf * Folds.at(-17.0, 0, 0)
	for e: float in [-1.0, 1.0]:
		for q in 2:
			_bay(b, pump * Folds.at(e * 0.0, 0, 0, 0.0 if e > 0.0 else PI) * Folds.at(-3.2 + q * 6.4, 0, 5.4), 6.4, 4.6, 1.1, 2.8, 1.5, BRICK[1])
	b.skin = PaperKit.BRICK
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 6.2, 2.3, 0), Vector3(0.6, 4.6, 10.6), pump, BRICK[2])
	Folds.gable(b, pump * Folds.at(0, 4.6, 0), 12.8, 11.6, 2.2, SLATE, 0.3, 5, BRICK[2])
	b.skin = PaperKit.CARD
	for q: Array in [[17.0, -5.5, 3.2, 5.2], [22.5, 4.0, 3.8, 4.2]]:
		_tank(b, xf * Folds.at(q[0], 0, q[1]), q[2], q[3], CREAM if q[0] < 20.0 else GREEN)
	Folds.bar(b, xf * Vector3(5.6, 3.6, 0.0), xf * Vector3(18.6, 3.6, 4.0), 0.45, 0.45, [PALE, PALE.darkened(0.08)], 8)
	Folds.bar(b, xf * Vector3(5.6, 2.4, -2.0), xf * Vector3(14.0, 2.4, -5.5), 0.4, 0.4, [Color("#d8a452"), Color("#c08f42")], 8)
	add(b)
	plume([[xf * Vector3(0, TOP + 2.2, 0), 1.5, 12, 1.0]], [Color("#efe6e0"), Color("#e4d9d6"), Color("#d8ccd0")], {"life": 5.0, "way": Vector3(-9.0, 7.0, 4.0), "scatter": 1.2, "grow": 3.0})
	plume([[xf * Vector3(17.0, 5.6, -5.5), 0.5, 7, 0.4], [xf * Vector3(-15.0, 6.6, 3.0), 0.45, 7, 0.8]], [Color("#f6f0e6")], {"life": 2.0, "way": Vector3(-1.5, 4.0, 1.0), "scatter": 0.6, "grow": 3.0})
	for k in 4:
		glow(xf * Transform3D(Basis(Vector3.UP, k * PI * 0.5 + 0.4), Vector3.ZERO) * Vector3(0, 3.0, 8.0), 1.6, Color("#ffca80"), 3.4)


## A riveted tank on a slab, with a ladder and a rail round its lid.
func _tank(b: PaperKit.Builder, xf: Transform3D, r: float, h: float, col: Color) -> void:
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, xf, [[r + 0.6, -0.1], [r + 0.6, 0.35], [r, 0.35]], [STONE], 16, 0.03)
	b.skin = PaperKit.CARD
	Folds.lathe(b, xf, [[r, 0.3], [r, h * 0.34], [r * 1.02, h * 0.36], [r, h * 0.38], [r, h * 0.68], [r * 1.02, h * 0.70], [r, h * 0.72], [r, h], [r * 0.5, h + 0.5], [0.0, h + 0.66]], [col, RED, RED, col.darkened(0.04), RED, RED, col, col.lightened(0.08), col.lightened(0.12)], 16, 0.05)
	for k in 12:
		var a := TAU * k / 12.0
		var c := TAU * (k + 1) / 12.0
		var p := Vector3(cos(a) * r, h, sin(a) * r)
		var q := Vector3(cos(c) * r, h, sin(c) * r)
		Folds.strut(b, xf * p, xf * (p + Vector3.UP * 0.9), 0.08, YELLOW)
		Folds.strut(b, xf * (p + Vector3.UP * 0.9), xf * (q + Vector3.UP * 0.9), 0.08, YELLOW)
	for k in int(h / 0.5):
		b.box(Vector3(0, 0.5 + k * 0.5, -r - 0.14), Vector3(0.8, 0.08, 0.1), xf, STEEL)
	for e: float in [-0.4, 0.4]:
		b.box(Vector3(e, h * 0.5 + 0.3, -r - 0.14), Vector3(0.08, h, 0.1), xf, STEEL)


# --- up the coal belt --------------------------------------------------------------------------------------------------------

const BELT := [138.0, 81.6]      # along x, on the straight at z = 180
var _climb_at := PackedFloat32Array()      # how high the belt is, half a metre at a time

func _belt_y(x: float) -> float:
	var k := clampf((BELT[0] - x) * 2.0, 0.0, _climb_at.size() - 1.001)
	return lerpf(_climb_at[int(k)], _climb_at[int(k) + 1], k - floorf(k))


func _coal_belt() -> void:
	var on := s_near(BELT[0], 180.0)
	var ahead := -1.0 if _track.back else 1.0
	on += (_track.pts[_track.index_at(on)].x - BELT[0]) * ahead      # to the inch: the nearest point of the road may be a hand's breadth off
	for k in int((BELT[0] - BELT[1]) * 2.0) + 4:
		_climb_at.append(_track.deck(on + ahead * k * 0.5))
	var b := PaperKit.Builder.new(60)
	var at := func(x: float, z: float, up: float) -> Vector3: return Vector3(x, _belt_y(x) + up, 180.0 + z)
	var each := 2.35
	var n := int((BELT[0] - BELT[1]) / each)
	for k in n:
		var x0: float = BELT[0] - k * each
		var x1 := x0 - each
		for s: float in [-1.0, 1.0]:
			# The lattice down each side, and beyond it a narrow belt that carries the coal.
			Folds.strut(b, at.call(x0, s * 7.1, -0.7), at.call(x1, s * 7.1, -0.7), 0.34, RED)
			Folds.strut(b, at.call(x0, s * 9.6, -0.2), at.call(x1, s * 9.6, -0.2), 0.3, RED)
			if k % 2 == 0:
				Folds.strut(b, at.call(x0, s * 9.6, -0.2), at.call(x1, s * 7.1, -0.7), 0.16, STEEL)
			b.skin = PaperKit.PLASTER
			b.quad(at.call(x0, s * 7.5, 0.34), at.call(x1, s * 7.5, 0.34), at.call(x1, s * 9.2, 0.34), at.call(x0, s * 9.2, 0.34), Vector3.UP, PaperKit.lin(INK.lightened(0.05 * (k % 2))))
			b.quad(at.call(x0, s * 9.2, 0.34), at.call(x1, s * 9.2, 0.34), at.call(x1, s * 9.5, 0.62), at.call(x0, s * 9.5, 0.62), Vector3(0, 1, -s).normalized(), PaperKit.lin(INK.lightened(0.12)))
			b.skin = PaperKit.CARD
			b.box(at.call(x0, s * 8.35, 0.1), Vector3(0.3, 0.3, 2.3), Folds.I, PALE)
			if k % 3 == 0:
				b.box(at.call(x0, s * 7.2, 0.5), Vector3(0.24, 1.7, 0.24), Folds.I, YELLOW)
		if k % 5 == 2:      # ribs that curl over the coal and stop short of the road, a lamp at the end of each
			for s: float in [-1.0, 1.0]:
				var last := Vector3.ZERO
				for q in 6:
					var a := 0.30 * q
					var p: Vector3 = at.call(x0, s * (7.4 + cos(a) * 2.5), sin(a) * 4.6)
					if q:
						Folds.strut(b, last, p, 0.3, RED if q % 2 else CREAM)
					last = p
				b.box(last + Vector3(0, -0.1, -s * 0.4), Vector3(0.5, 0.26, 1.0), Folds.I, WARM, INK, true)
				glow(last + Vector3(0, -0.2, -s * 0.6), 1.8, Color("#ffca80"), 3.0)
		# Legs, splayed, down to the yard.
		if k % 6 == 0 and _belt_y(x0) > 2.4:
			for s: float in [-1.0, 1.0]:
				var top: Vector3 = at.call(x0, s * 9.4, -0.3)
				var foot := Vector3(x0, 0.0, 180.0 + s * 11.4)
				Folds.strut(b, foot, top, 0.44, RED)
				Folds.strut(b, foot + Vector3(1.6, 0, 0), top + Vector3(-1.0, 0, 0), 0.24, RED.darkened(0.15))
				b.box(foot + Vector3(0.6, 0.2, 0), Vector3(2.8, 0.6, 1.4), Folds.I, STONE)
	# The hopper that feeds it, and the drums it turns on.
	for s: float in [-1.0, 1.0]:
		var foot := Folds.at(BELT[0] + 1.4, 0, 180.0 + s * 10.6)
		b.skin = PaperKit.TIN
		_shaft(b, foot, [[1.0, 1.6], [2.5, 4.4], [2.5, 6.2]], [STEEL.lightened(0.1), GREEN])
		b.skin = PaperKit.CARD
		for e: float in [-1.0, 1.0]:
			for f: float in [-1.0, 1.0]:
				b.box(Vector3(e * 2.4, 2.2, f * 2.4), Vector3(0.3, 4.6, 0.3), foot, RED)
		Works.stripes(b, foot * Folds.at(0, 5.8, s * 2.53, 0.0 if s > 0.0 else PI), 5.0, 0.6)
		Folds.bar(b, Vector3(BELT[0] + 0.2, 0.55, 180.0 + s * 7.4), Vector3(BELT[0] + 0.2, 0.55, 180.0 + s * 9.3), 0.5, 0.5, [PALE, STEEL], 10)
	add(b)
	var coal := node_of(Folds.heap(61, 2.3, 1.5, COAL))
	coal.position = Vector3(BELT[0] + 1.4, 6.0, 190.6)
	add_child(coal)
	var more := node_of(Folds.heap(62, 2.3, 1.3, COAL))
	more.position = Vector3(BELT[0] + 1.4, 6.0, 169.4)
	add_child(more)
	# Arrows running up the belt itself.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in int((BELT[0] - BELT[1]) * 2.0):
		for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var x: float = BELT[0] - (k + int(c[1])) * 0.5
			st.set_uv(Vector2(c[0], BELT[0] - x))
			st.add_vertex(at.call(x, lerpf(-5.6, 5.6, c[0]), 0.07))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/belt.gdshader")
	var run := node_of(st.commit(), m)
	run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(run)
	# And the coal.
	var lump := PaperKit.Builder.new(63)
	for q in 3:
		b = lump
		lump.box(Vector3((q - 1) * 0.42, 0.18 + 0.06 * q, 0.12 * (q - 1)), Vector3(0.52, 0.42, 0.56), Transform3D(Basis.from_euler(Vector3(0.4 * q, q * 1.3, 0.3)), Vector3.ZERO), COAL[q], COAL[3])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = lump.mesh()
	many.instance_count = 72
	_lumps = MultiMeshInstance3D.new()
	_lumps.multimesh = many
	_lumps.material_override = _mat
	_lumps.extra_cull_margin = 60.0
	add_child(_lumps)
	_move_coal(0.0)


func _move_coal(t: float) -> void:
	var n := _lumps.multimesh.instance_count / 2
	var long: float = BELT[0] - BELT[1]
	for k in n * 2:
		var side := 1.0 if k % 2 else -1.0
		var u := fposmod(float(k / 2) / n + t * 4.6 / long + 0.013 * (k % 5), 1.0)
		var x: float = BELT[0] - u * long
		var p := Vector3(x, _belt_y(x) + 0.36, 180.0 + side * (8.35 + 0.35 * sin(k * 2.3)))
		_lumps.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.9).scaled(Vector3.ONE * (0.8 + 0.3 * absf(sin(k * 1.3)))), p))


# --- over the roofs ------------------------------------------------------------------------------------------------------------

func _boiler_house(k: int) -> void:
	const NEAR := 164.0
	const FAR := 196.0
	var x0: float = BOILERS[k][0]
	var x1: float = BOILERS[k][1]
	var high: float = float(BOILERS[k][2]) - 0.14
	var long := x1 - x0
	var mid := (x0 + x1) * 0.5
	var b := PaperKit.Builder.new(70 + k)
	var col: Color = BRICK[k]
	var n := int(round(long / 8.6))
	for side: float in [-1.0, 1.0]:      # the long walls; the one toward the camera is the show side
		var xf := Folds.at(mid, 0, NEAR if side < 0.0 else FAR, PI if side < 0.0 else 0.0)
		for q in n:
			_bay(b, xf * Folds.at(-long * 0.5 + (q + 0.5) * long / n, 0, 0), long / n, high, 2.4, 4.4, 4.6, BRICK[(q + k) % 3])
		_cornice(b, xf * Folds.at(0, high - 1.15, 0.36), long + 0.8, col)
		b.box(Vector3(0, high - 1.95, 0.52), Vector3(15.6, 1.5, 0.2), xf, DARK)
		Folds.letters(b, xf * Folds.at(0, high - 1.95, 0.64), BOILERS[k][3], 1.05, CREAM, 0.12)
	for side: float in [-1.0, 1.0]:      # and the ends, lower in the middle where the road goes over
		var xf := Folds.at(x0 if side < 0.0 else x1, 0, (NEAR + FAR) * 0.5, side * PI * 0.5)
		for q in 4:
			_bay(b, xf * Folds.at(-12.0 + q * 8.0, 0, 0), 8.0, high - 0.1, 2.4, 4.0, 4.6, BRICK[(q + k + 1) % 3])
		for e: float in [-1.0, 1.0]:
			_cornice(b, xf * Folds.at(e * 11.9, high - 1.15, 0.36), 8.6, col)
	# The roof: sheets of felt and gravel, not quite of one colour.
	b.skin = PaperKit.PLASTER
	var cells := int(long / 4.3)
	for q in cells:
		for r in 8:
			var a := x0 + q * long / cells
			var c := a + long / cells
			var z := NEAR + r * 4.0
			b.quad(Vector3(a, high, z), Vector3(c, high, z), Vector3(c, high, z + 4.0), Vector3(a, high, z + 4.0), Vector3.UP, PaperKit.lin(([Color("#7f7972"), Color("#8a847c"), Color("#767069")][(q * 5 + r * 3) % 3] as Color)))
	b.skin = PaperKit.CARD
	var steam: Array = []
	for side: float in [-1.0, 1.0]:
		var z := 180.0 + side * 11.6
		for q in 3:      # skylights, warm from below
			var x := lerpf(x0 + 7.0, x1 - 7.0, q / 2.0)
			_skylight(b, Folds.at(x, high, z), 6.4 if k == 0 else 5.0, 3.0)
			glow(Vector3(x, high + 1.2, z), 2.2, Color("#ffb868"), 0.0)
		for q in 2:      # cowls that turn with the draught
			var x := lerpf(x0 + 7.0, x1 - 7.0, q * 0.5 + 0.25)
			Folds.lathe(b, Folds.at(x, high, z), [[0.7, 0.0], [0.55, 0.3], [0.5, 1.3]], [STEEL, PALE], 10, 0.05)
			var cowl := node_of(_cowl())
			cowl.position = Vector3(x, high + 1.3, z)
			add_child(cowl)
			_rotors.append([cowl, 3.0 + q + side, Vector3.UP])
	if k == 0:      # four stacks along the back, one for each boiler
		b.skin = PaperKit.PLASTER
		for q in 4:
			var at := Folds.at(lerpf(x0 + 5.0, x1 - 6.0, q / 3.0), high, 193.0)
			Folds.lathe(b, at, [[1.7, -0.2], [1.7, 0.8], [1.25, 1.0], [1.1, 5.0], [1.16, 5.0], [1.12, 6.2], [1.05, 6.2], [0.95, 9.6], [1.25, 9.9], [1.25, 10.5], [0.9, 10.5], [0.85, 9.8]], [DARK, DARK, CREAM, CREAM, RED, RED, CREAM, INK, INK, INK, Color("#1c1a20")], 14, 0.04)
			steam.append([at * Vector3(0, 10.6, 0), 0.9, 9, 0.2 + 0.2 * q])
	else:      # a pigeon loft and a water tank on the switch house
		var loft := Folds.at(x0 + 12.0, high, 192.4, PI)
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, 1.2, 0), Vector3(5.0, 2.4, 2.4), loft, Color("#6f9aa8"))
		Folds.gable(b, loft * Folds.at(0, 2.4, 0), 5.0, 2.6, 1.0, [RED, RED.lightened(0.1)], 0.25, 3, Color("#6f9aa8"))
		b.skin = PaperKit.CARD
		for q in 6:
			b.box(Vector3(-1.8 + q * 0.72, 1.5, 1.22), Vector3(0.4, 0.5, 0.05), loft, INK)
			b.box(Vector3(-1.8 + q * 0.72, 1.2, 1.36), Vector3(0.5, 0.06, 0.3), loft, CREAM)
		var tank := Folds.at(x1 - 10.0, high, 192.0)
		for e: float in [-1.0, 1.0]:
			for f: float in [-1.0, 1.0]:
				Folds.strut(b, tank * Vector3(e * 1.9, 0, f * 1.9), tank * Vector3(e * 1.4, 3.0, f * 1.4), 0.26, RED)
		b.skin = PaperKit.PLANKS
		Folds.lathe(b, tank * Folds.at(0, 3.0, 0), [[0.0, 0.0], [2.2, 0.0], [2.2, 3.2], [2.4, 3.2], [0.0, 4.6]], [DARK, Color("#a87a4c"), RED, RED], 14, 0.08)
		b.skin = PaperKit.CARD
	add(b)
	if steam:
		plume(steam, [Color("#f2e9e2"), Color("#e2d6d4")], {"life": 3.6, "way": Vector3(-5.0, 7.5, 3.0), "scatter": 0.9, "grow": 3.0})


## A glazed lantern on a roof, w long and d wide.
func _skylight(b: PaperKit.Builder, xf: Transform3D, w: float, d: float) -> void:
	b.box(Vector3(0, 0.3, 0), Vector3(w, 0.6, d), xf, CREAM.darkened(0.08))
	var ridge := 1.7
	for s: float in [-1.0, 1.0]:
		for c in 5:
			var x0 := -w * 0.5 + c * w / 5.0
			var x1 := x0 + w / 5.0
			b.quad(xf * Vector3(x0, 0.6, s * d * 0.5), xf * Vector3(x1, 0.6, s * d * 0.5), xf * Vector3(x1, ridge, 0), xf * Vector3(x0, ridge, 0), (xf.basis * Vector3(0, d * 0.5, s * (ridge - 0.6))).normalized(), _pane(c * 3 + int(s) * 2 + int(absf(xf.origin.x))))
		for c in 6:
			var x := -w * 0.5 + c * w / 5.0
			Folds.strut(b, xf * Vector3(x, 0.6, s * (d * 0.5 + 0.03)), xf * Vector3(x, ridge + 0.03, 0), 0.10, INK)
	b.box(Vector3(0, ridge + 0.05, 0), Vector3(w + 0.2, 0.14, 0.24), xf, INK)
	for e: float in [-1.0, 1.0]:
		var ink := PaperKit.lin(CREAM)
		b.tri3(xf * Vector3(e * w * 0.5, 0.6, -d * 0.5), xf * Vector3(e * w * 0.5, 0.6, d * 0.5), xf * Vector3(e * w * 0.5, ridge, 0), xf.basis.x * e, ink, ink, ink)


static var _cowl_mesh: Mesh

func _cowl() -> Mesh:
	if _cowl_mesh == null:
		var b := PaperKit.Builder.new(76)
		for k in 10:      # a ball of vanes
			var a := TAU * k / 10.0
			var c := a + 0.42
			var last: Array = []
			for r in 4:
				var y := 0.05 + r * 0.42
				var w := 0.72 * sin(PI * (0.16 + 0.24 * r))
				var pair := [Vector3(cos(a) * w, y, sin(a) * w), Vector3(cos(c) * w * 0.8, y, sin(c) * w * 0.8)]
				if last:
					b.quad(last[0], last[1], pair[1], pair[0], Vector3(cos(a), 0.2, sin(a)).normalized(), PaperKit.lin([PALE, Color("#eef1f2")][k % 2]))
				last = pair
		b.box(Vector3(0, 1.38, 0), Vector3(0.4, 0.12, 0.4), Folds.I, RED)
		_cowl_mesh = b.mesh()
	return _cowl_mesh


## The lane that the cars leap over, from one roof to the next: setts, rails, and wagons full of coal.
func _the_lane() -> void:
	var b := PaperKit.Builder.new(80)
	b.skin = PaperKit.BLOCKS
	for q in 6:
		for r in 10:
			var x := 3.4 + q * 4.3
			var z := 160.0 + r * 4.0
			b.quad(Vector3(x, 0.02, z), Vector3(x + 4.3, 0.02, z), Vector3(x + 4.3, 0.02, z + 4.0), Vector3(x, 0.02, z + 4.0), Vector3.UP, PaperKit.lin([Color("#8b8178"), Color("#81776f"), Color("#958b81")][(q * 2 + r * 5) % 3]))
	b.skin = PaperKit.PLANKS
	for r in 34:
		b.box(Vector3(16.0, 0.06, 150.0 + r * 1.7), Vector3(3.2, 0.12, 0.5), Folds.I, Color("#6b5442"))
	b.skin = PaperKit.CARD
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(16.0 + e * 1.0, 0.18, 178.0), Vector3(0.16, 0.2, 58.0), Folds.I, PALE)
	add(b)
	for q: Array in [[195.0, 0], [202.5, 1], [163.5, 2], [156.0, 3]]:
		var w := node_of(_wagon(q[1]))
		w.position = Vector3(16.0, 0.2, q[0])
		add_child(w)


## An open wagon heaped with coal, 6.6 m long, along z.
func _wagon(k: int) -> Mesh:
	var b := PaperKit.Builder.new(84 + k)
	b.wear = 0.4
	var paint: Color = [Color("#6d6a70"), RED, Color("#4f6f8a"), Color("#7a5a44")][k % 4]
	b.box(Vector3(0, 0.95, 0), Vector3(2.5, 0.3, 6.6), Folds.I, INK)
	b.skin = PaperKit.PLANKS
	for e: float in [-1.0, 1.0]:
		b.box(Vector3(e * 1.2, 1.75, 0), Vector3(0.14, 1.4, 6.4), Folds.I, paint)
		b.box(Vector3(0, 1.75, e * 3.15), Vector3(2.5, 1.4, 0.14), Folds.I, paint.darkened(0.08))
	b.skin = PaperKit.CARD
	for e: float in [-1.0, 1.0]:
		for q in 5:
			b.box(Vector3(e * 1.3, 1.7, -2.9 + q * 1.45), Vector3(0.1, 1.5, 0.16), Folds.I, paint.darkened(0.3))
		for z: float in [-1.9, 1.9]:
			ArenaKit.wheel(b, Vector3(e * 1.0, 0.45, z), 0.45, 0.16, STEEL)
		Folds.letters(b, Folds.at(e * 1.29, 1.8, 0.0, e * PI * 0.5), "PR %d" % (26 + k * 7), 0.7, CREAM, 0.03)
	b.add_mesh(Folds.heap(90 + k, 1.25, 0.8, COAL), Transform3D(Basis().scaled(Vector3(0.95, 1.0, 1.3)), Vector3(0, 2.1, -1.4)))
	b.add_mesh(Folds.heap(94 + k, 1.25, 0.7, COAL), Transform3D(Basis().scaled(Vector3(0.95, 1.0, 1.3)), Vector3(0, 2.1, 1.5)))
	b.box(Vector3(0, 2.1, 0), Vector3(2.3, 0.2, 6.2), Folds.I, COAL[0])
	return b.mesh()


# --- the one that comes down ----------------------------------------------------------------------------------------------------

## An old round chimney beside the start, ringed with tape and drilled for the charges. See `_topple`.
func _condemned() -> void:
	var where := Vector3(OLD.x, 0, OLD.y)
	var half := OLD_TALL * 0.5
	var cols := [Color("#a35a48"), Color("#9a5241"), Color("#ad6552")]
	var low := PaperKit.Builder.new(100)
	low.skin = PaperKit.BRICK
	Folds.lathe(low, Folds.I, [[2.15, 0.9], [2.1, 4.0], [2.0, 8.0], [1.9, 12.0], [1.78, half]], [cols[0], cols[1], cols[2], cols[1]], 16, 0.03)
	low.skin = PaperKit.CARD
	for y: float in [3.0, 7.0, 11.0, 15.0]:
		Folds.lathe(low, Folds.at(0, y, 0), [[2.24 - y * 0.022, 0.0], [2.24 - y * 0.022, 0.24]], [STEEL.darkened(0.25)], 16, 0.02)
	for k in 5:      # a great red cross on either side: this one
		for s: float in [-1.0, 1.0]:
			var a := Vector3(0, 6.4 + k * 0.72, s * 2.06)
			for e: float in [-1.0, 1.0]:
				low.box(a + Vector3(e * (k - 2.0) * 0.5, 0, 0.04 * s), Vector3(0.62, 0.62, 0.12), Folds.I, Color("#f3ead6"))
	var high := PaperKit.Builder.new(101)
	high.skin = PaperKit.BRICK
	Folds.lathe(high, Folds.I, [[1.78, 0.0], [1.68, 4.0], [1.56, 8.0], [1.45, half - 4.6]], [cols[2], cols[0], cols[1]], 16, 0.03)
	Folds.lathe(high, Folds.at(0, half - 4.6, 0), [[1.45, 0.0], [1.42, 1.2], [1.36, 2.4], [1.36, 2.9]], [CREAM, cols[1], CREAM], 16, 0.03)
	Folds.lathe(high, Folds.at(0, half - 1.7, 0), [[1.36, 0.0], [1.75, 0.5], [1.75, 1.1], [1.5, 1.7], [1.05, 1.7], [1.0, 0.2]], [cols[0], DARK, cols[0], DARK, Color("#1c1a20")], 16, 0.03)
	high.skin = PaperKit.CARD
	for y: float in [2.6, 6.8, 10.6]:
		Folds.lathe(high, Folds.at(0, y, 0), [[1.80 - y * 0.026, 0.0], [1.80 - y * 0.026, 0.22]], [STEEL.darkened(0.25)], 16, 0.02)
	Folds.bar(high, Vector3(1.0, half - 0.2, 0), Vector3(1.0, half + 1.4, 0), 0.05, 0.03, [PALE], 5)
	high.skin = PaperKit.BRICK      # the broken end, seen when it snaps
	for k in 9:
		var a := TAU * k / 9.0
		high.box(Vector3(cos(a) * 1.5, -0.1, sin(a) * 1.5), Vector3(0.7, 0.5 + 0.3 * (k % 3), 0.7), Folds.I, cols[k % 3].lightened(0.1))
	var stump := PaperKit.Builder.new(102)
	stump.skin = PaperKit.BRICK
	Folds.lathe(stump, Folds.I, [[2.5, -0.2], [2.5, 0.5], [2.2, 0.7], [2.15, 1.0], [1.6, 1.0], [1.5, 0.3]], [DARK, DARK, cols[0], cols[1], cols[2].darkened(0.3)], 16, 0.03)
	for k in 7:
		var a := TAU * k / 7.0
		stump.box(Vector3(cos(a) * 1.85, 1.1, sin(a) * 1.85), Vector3(0.6, 0.3 + 0.3 * (k % 3), 0.5), Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO), cols[k % 3])
	stump.skin = PaperKit.CARD
	for k in 8:      # sticks of dynamite all round its foot, on a wire
		var a := TAU * k / 8.0
		var p := Vector3(cos(a) * 2.35, 0.95, sin(a) * 2.35)
		for q in 3:
			Folds.bar(stump, p + Vector3(sin(a), 0, -cos(a)) * (q - 1) * 0.24 - Vector3(0, 0.34, 0), p + Vector3(sin(a), 0, -cos(a)) * (q - 1) * 0.24 + Vector3(0, 0.34, 0), 0.12, 0.12, [Color("#d8402c")], 7)
	add_child(_place_at(node_of(stump.mesh()), where))
	var lean := Node3D.new()
	add_child(_place_at(lean, where))
	lean.add_child(node_of(low.mesh()))
	var top := _place_at(node_of(high.mesh()), Vector3(0, half, 0))
	lean.add_child(top)
	# What is left of it: lengths of shaft with their backs broken, among heaps of brick. Along +x from the stump, and then turned to where it falls.
	var b := PaperKit.Builder.new(103)
	b.skin = PaperKit.BRICK
	for q: Array in [[3.6, 4.6, 1.9, 0.05], [9.6, 4.2, 1.8, -0.09], [15.4, 4.4, 1.66, 0.07], [21.4, 3.8, 1.5, -0.12], [27.0, 3.6, 1.4, 0.16]]:
		var at := Folds.at(q[0], 0, 0.6 * sin(float(q[0])), q[3])
		var r: float = q[2]
		for k in 9:      # the crown has fallen in: only the lower part of the ring stands
			var a := PI * (-0.12 + 1.24 * k / 9.0) + PI
			var c := PI * (-0.12 + 1.24 * (k + 1) / 9.0) + PI
			var p := Vector3(0, r * 0.7 + sin(a) * r, cos(a) * r)
			var u := Vector3(0, r * 0.7 + sin(c) * r, cos(c) * r)
			var n := at.basis * Vector3(0, sin((a + c) * 0.5), cos((a + c) * 0.5))
			var jag := 0.5 * float(k % 3)
			var x0 := Vector3(-0.0 + jag * 0.4, 0, 0)
			var x1 := Vector3(float(q[1]) - jag, 0, 0)
			b.quad(at * (p + x0), at * (p + x1), at * (u + x1), at * (u + x0), n, PaperKit.lin(cols[k % 3]))
			b.quad(at * (p * Vector3(1, 1, 0.88) + x0 + Vector3(0, 0.1, 0)), at * (p * Vector3(1, 1, 0.88) + x1 + Vector3(0, 0.1, 0)), at * (u * Vector3(1, 1, 0.88) + x1 + Vector3(0, 0.1, 0)), at * (u * Vector3(1, 1, 0.88) + x0 + Vector3(0, 0.1, 0)), -n, PaperKit.lin(Color("#4a3a38")))
		b.add_mesh(Folds.heap(110 + int(q[0]), 2.5, 1.0, [cols[0], cols[1], Color("#b8a596"), cols[2]]), Folds.at(float(q[0]) + 2.0, -0.05, 0.4))
	b.skin = PaperKit.BRICK
	_rng.seed = 12
	for k in 90:
		var p := Vector3(_rng.randf_range(1.0, 35.0), 0.12, _rng.randf_range(-1.0, 1.0) * _rng.randf_range(1.5, 4.6))
		b.box(Vector3.ZERO, Vector3(0.62, 0.3, 0.34) * _rng.randf_range(0.8, 1.7), Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5))), p), (cols[k % 3] as Color).lightened(_rng.randf() * 0.14))
	var rubble := _place_at(node_of(b.mesh()), where)
	rubble.basis = Basis(Vector3.UP, PI)
	rubble.visible = false
	add_child(rubble)
	_old = {"lean": lean, "top": top, "rubble": rubble, "home": lean.basis}
	for k in 4:
		var p := _world.puffs(40, 7.4, 3.6)
		p.color = [Color("#e2bd9c"), Color("#d8ae90"), Color("#ecd0b2"), Color("#d2a88c")][k]
		p.explosiveness = 0.86
		p.direction = Vector3(0, 0.55, -1.0)
		p.spread = 62.0
		p.gravity = Vector3(0, -0.6, 0)
		p.damping_min = 2.0
		p.damping_max = 4.0
		_cloud.append(p)
	_bricks = CPUParticles3D.new()
	var one := PaperKit.Builder.new(104)
	one.box(Vector3.ZERO, Vector3(0.62, 0.3, 0.34), Folds.I, cols[2], cols[0])
	for k in 3:      # and scraps of paper with them
		var at := Vector3(1.1 * cos(k * 2.1), 0.5 * k, 1.1 * sin(k * 2.1))
		one.box(at, Vector3(0.5, 0.03, 0.42), Folds.I, [CREAM, Color("#f6eedc"), cols[0].lightened(0.2)][k])
	_bricks.mesh = one.mesh()
	_bricks.material_override = _mat
	_bricks.amount = 46
	_bricks.lifetime = 1.7
	_bricks.one_shot = true
	_bricks.emitting = false
	_bricks.explosiveness = 0.95
	_bricks.direction = Vector3(0, 1, -0.2)
	_bricks.spread = 50.0
	_bricks.initial_velocity_min = 4.0
	_bricks.initial_velocity_max = 13.0
	_bricks.gravity = Vector3(0, -16.0, 0)
	_bricks.angle_min = -180.0
	_bricks.angle_max = 180.0
	_bricks.particle_flag_rotate_y = true
	_bricks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bricks.emission_box_extents = Vector3(15.0, 0.4, 1.4)
	_bricks.scale_amount_min = 0.7
	_bricks.scale_amount_max = 1.5
	add_child(_bricks)


func _place_at(n: Node3D, at: Vector3) -> Node3D:
	n.position = at
	return n


## The last lap: the charges go off as the player comes up to the line, and it comes down beside the road just ahead of them.
func _topple(delta: float, car: Car, quiet: bool) -> void:
	if _old.is_empty():
		return
	if _fall < 0.0:
		if quiet or laps < 2 or car.progress < _track.length * (laps - 1) - 112.0:
			return
		_fall = 0.0
		_lean = 0.0
		_swing = 0.13
		for k in 2:
			_burst(_cloud[k], Vector3(OLD.x + (k * 2 - 1) * 1.6, 0.8, OLD.y - 1.0), Vector3(k * 2 - 1, 0.5, -0.6), 5.0)
		if _sfx:
			_sfx.play_at("bang", OLD, car.pos, 170.0, 2.0, 0.7)
			_sfx.play_at("rockfall", OLD, car.pos, 170.0, 0.0, 0.8)
		return
	var was := _lean
	_fall += delta
	if _lean < PI * 0.5:
		_swing += 2.7 * sin(_lean + 0.02) * minf(delta, 0.05)
		_lean = minf(_lean + _swing * delta, PI * 0.5)
		(_old.lean as Node3D).basis = Basis(Vector3.BACK, _lean)
		(_old.top as Node3D).basis = Basis(Vector3.BACK, -0.34 * sin(_lean * 2.0))      # the top cannot keep up, and its back breaks
		if _lean >= PI * 0.5 and was < PI * 0.5:
			(_old.lean as Node3D).visible = false
			var rubble: Node3D = _old.rubble
			rubble.visible = true
			for k in 4:
				_burst(_cloud[k], Vector3(OLD.x - 5.0 - k * 9.0, 0.8, OLD.y - 1.0), Vector3(-0.16 - 0.10 * k, 0.34, -1.0), 21.0)
			_bricks.position = Vector3(OLD.x - 17.0, 0.8, OLD.y)
			_bricks.restart()
			_bricks.emitting = true
			if _sfx:
				_sfx.play_at("collapse", OLD - Vector2(17, 0), car.pos, 220.0, 4.0)


func _burst(p: CPUParticles3D, at: Vector3, way: Vector3, fast: float) -> void:
	p.position = at
	p.direction = way.normalized()
	p.initial_velocity_min = fast * 0.3
	p.initial_velocity_max = fast
	p.restart()
	p.emitting = true


func new_race() -> void:
	_fall = -1.0
	_lean = 0.0
	if _old.is_empty():
		return
	(_old.lean as Node3D).visible = true
	(_old.lean as Node3D).basis = Basis()
	(_old.top as Node3D).basis = Basis()
	(_old.rubble as Node3D).visible = false
	for p in _cloud:
		p.emitting = false
	_bricks.emitting = false


# --- what pops up ----------------------------------------------------------------------------------------------------------------

func dress() -> void:
	for x in 6:
		keep(Vector2(66.0 + x * 18.0, MID), 20.0)
	for q: Array in BOILERS:
		for x in 5:
			keep(Vector2(lerpf(q[0], q[1], x / 4.0), 180.0), 21.0)
	keep(Vector2(16, 180), 26.0)
	keep(CHIMNEY, 15.0)
	keep(CHIMNEY + Vector2(-17, 0), 9.0)
	keep(CHIMNEY + Vector2(20, 0), 9.0)
	for x in 6:
		keep(Vector2(14.0 + x * 7.6, OLD.y), 6.0)
	for t: Array in TOWERS:
		var node := node_of(_cooling_tower(t[1], t[2]))
		stand(node, t[0], 0.0, float(t[1]) + 2.5, 1.0, 0.0)
	var steam: Array = []
	for t: Array in TOWERS:
		for k in 5:
			var a := TAU * k / 5.0
			steam.append([Vector3(t[0].x + cos(a) * t[1] * 0.36, float(t[2]) - 0.5, t[0].y + sin(a) * t[1] * 0.36), 4.6, 6, 0.75])
	plume(steam, [Color("#f7e9e0"), Color("#efdcd6"), Color("#fff4ea")], {"life": 7.0, "way": Vector3(-7.0, 7.5, 4.0), "scatter": 1.6, "grow": 2.4})
	# The blasting party: tape, a hut, a plunger, and men with their fingers in their ears.
	put(_blast_party(), Vector2(4, 13), 0.0, 3.0, 0.5)
	for x: float in [-8.0, 61.0]:
		put(_warning(), Vector2(x, 9.8), PI, 1.0, 0.5)
	# The coal yard, low enough to see over from the road beyond.
	for q: Array in [[Vector2(96, 144), 7.0, 4.4], [Vector2(116, 150), 8.5, 5.2], [Vector2(134, 142), 6.0, 3.6], [Vector2(74, 142), 5.0, 2.8], [Vector2(104, 210), 9.0, 7.0], [Vector2(132, 214), 11.0, 8.5], [Vector2(166, 210), 8.0, 6.0]]:
		put(Folds.heap(130 + int(q[0].x), q[1], q[2], COAL), q[0], 0.0, q[1], 0.7)
	put(Works.digger(_mat, YELLOW, 1.4, COAL, 2.0), Vector2(150, 144), 2.4, 5.0, 0.8)
	put(Works.digger(_mat, Color("#d8702c"), 1.6, COAL, 9.0), Vector2(150, 206), -2.2, 5.0, 0.8)
	put(Works.hauler(_mat, 1, "tip", 3.0), Vector2(84, 150), 0.6, 5.0, 0.7)
	put(Works.jib(_mat, 0, 4.0), Vector2(120, 197), 0.0, 5.0, 0.9)
	for q: Array in [[Vector2(170, 196), 1.5, 2], [Vector2(84, 36), PI * 0.5, 0], [Vector2(91.4, 36), PI * 0.5, 1], [Vector2(98.8, 36), PI * 0.5, 3], [Vector2(160, 36), PI * 0.5, 2], [Vector2(84, 104), PI * 0.5, 1], [Vector2(118, 104), PI * 0.5, 0], [Vector2(125.4, 104), PI * 0.5, 2], [Vector2(-56, 88), 0.0, 3], [Vector2(-56, 95.4), 0.0, 1], [Vector2(-56, 140), 0.0, 0], [Vector2(-40, 208), PI * 0.5, 0], [Vector2(-32.6, 208), PI * 0.5, 2], [Vector2(182, 84), 0.0, 1]]:
		put(_wagon(q[2]), q[0], q[1], 3.2, 0.6)
	# The ash tips on the way home.
	for q: Array in [[Vector2(-184, 58), 8.0, 5.0], [Vector2(-196, 78), 10.0, 7.0], [Vector2(-178, 104), 7.0, 4.4], [Vector2(-128, 74), 5.0, 2.6], [Vector2(-140, 60), 4.0, 2.0]]:
		put(Folds.heap(150 + int(-q[0].x), q[1], q[2], ASH), q[0], 0.0, q[1], 0.7)
	put(Works.digger(_mat, YELLOW, 1.6, ASH, 5.0), Vector2(-178, 88), 1.2, 5.5, 0.8)
	put(Works.hauler(_mat, 2, "tip", 1.0), Vector2(-140, 40), 0.4, 5.0, 0.7)
	put(Works.hauler(_mat, 0, "", 1.0), Vector2(-182, 34), 2.6, 5.0, 0.7)
	# The switchyard along the start, and pylons that walk away with the power.
	for q: Array in [[-92, -21], [-72, -21], [-52, -21], [92, -44], [116, -46]]:
		put(_transformer(int(q[0])), Vector2(q[0], q[1]), 0.0, 5.0, 0.7)
	for q: Array in [[-82, -34], [-60, -34], [104, -58]]:
		put(_busbar(), Vector2(q[0], q[1]), 0.0, 5.0, 0.7)
	var pylons: Array = [Vector3(-118, 0, -34), Vector3(-34, 0, -46), Vector3(46, 0, -52), Vector3(140, 0, -66)]
	for k in pylons.size():
		put(_pylon(), Vector2(pylons[k].x, pylons[k].z), 0.0, 3.4, 0.9)
	# A gasholder that breathes, workshops, and the streets of the town.
	_gasholder(Vector2(238, 122), 13.0)
	_gasholder(Vector2(236, 88), 10.0)
	for q: Array in [[Vector2(238, 40), -PI * 0.5, 0], [Vector2(240, 4), -PI * 0.5, 1], [Vector2(222, 158), -PI * 0.5, 2], [Vector2(222, 192), -PI * 0.5, 3]]:
		put(_workshop(q[2]), q[0], q[1], 12.0, 0.8)
	for k in 8:
		put(_terrace(k), Vector2(-104.0 + k * 21.0, 214.0 + 3.0 * (k % 2)), PI, 8.0, 0.7)
	for k in 5:
		put(_terrace(k + 3), Vector2(-148.0 - 3.0 * (k % 2), 206.0 - k * 21.0), PI * 0.5, 8.0, 0.7)
	for q: Array in [[Vector2(-66, 30), 0.0], [Vector2(-90, 34), 0.0]]:
		put(_store(int(q[0].x)), q[0], PI, 7.0, 0.7)
	# People, and where they sit.
	for q: Array in [[Vector2(-28, 14.5), PI, 0], [Vector2(-46, 14.5), PI, 1], [Vector2(78, 20), PI, 2]]:
		put(bleacher(5, 14.0, 40 + q[2], [RED, GREEN, YELLOW][q[2]], [GREEN, YELLOW, RED][q[2]]), q[0], q[1], 6.5, 0.7)
	for q: Array in [["burger", Vector2(-10, -14), 0.0, 2], ["van", Vector2(60, -16), 0.4, 3], ["lorry", Vector2(-20, 40), 1.2, 1], ["lorry", Vector2(-66, 100), 0.2, 2], ["van", Vector2(166, 20), 1.2, 1]]:
		put(kit(q[0], q[3]), q[1], q[2], 4.0, 0.7)
	for q: Array in [[Vector2(-4, 150), 0.3], [Vector2(-60, 60), 1.4], [Vector2(74, 98), 0.0], [Vector2(96, 98), 0.0], [Vector2(118, 100), 0.4], [Vector2(170, 90), 1.2]]:
		put(_pipe_rack(), q[0], q[1], 4.0, 0.6)
	for q: Array in [[Vector2(66, 82), 2.8, 3.6], [Vector2(86, 84), 3.4, 4.4], [Vector2(140, 90), 4.2, 5.0], [Vector2(-58, 156), 3.2, 4.0], [Vector2(-66, 122), 3.0, 4.4]]:
		var b := PaperKit.Builder.new(170 + int(q[0].x))
		_tank(b, Folds.I, q[1], q[2], [CREAM, GREEN, Color("#6f9aa8")][int(absf(q[0].x)) % 3])
		put(b.mesh(), q[0], q[0].x, float(q[1]) + 1.0, 0.7)
	for q: Vector2 in [Vector2(-34, 12), Vector2(68, 13), Vector2(90, 13), Vector2(168, 40), Vector2(166, 108), Vector2(-50, 92), Vector2(-54, 122), Vector2(168, 166), Vector2(-106, 148), Vector2(-104, 170), Vector2(-146, 16), Vector2(-174, 20), Vector2(-60, 164)]:
		put(_mast(), q, q.x * 0.7, 1.4, 0.7)
		glow(Vector3(q.x, _track.ground(q) + 7.8, q.y), 4.4, Color("#ffd79a"), 2.4)
	trackside([[-64, 12, PI], [96, -13, 0.0], [172, 16, -PI * 0.5], [-108, 164, PI * 0.5], [-146, 30, PI * 0.5]], [[-100, 9.6, PI, 3, 4.0, 0.0], [52, -9.8, 0.0, 3, 4.0, 0.0], [172, 60, -PI * 0.5, 0, 0.0, 4.0], [-107, 132, PI * 0.5, 3, 0.0, 4.0]])
	smoke_fans([[Vector2(-37, 12.4), PI, Color("#1f8cff")], [Vector2(-103.0, 146), -PI * 0.5, Color("#f03428")]])


## Paper Rally's smoke stood over a power station too: a tower drawn in at the waist, open at the top, on crossed legs.
func _cooling_tower(r: float, h: float) -> Mesh:
	var b := PaperKit.Builder.new(180 + int(r))
	b.skin = PaperKit.PLASTER
	const FOOT := 3.4
	var wide := func(y: float) -> float:
		var u := (y - h * 0.76) / (h * 0.76)
		return r * 0.56 * sqrt(1.0 + u * u * 2.2)
	var out: Array = []
	var cols: Array = []
	for k in 13:
		var y := lerpf(FOOT, h, k / 12.0)
		out.append([wide.call(y), y])
		cols.append([Color("#cfc4b6"), Color("#c6baac"), Color("#d6ccbf")][k % 3].lerp(Color("#8d8078"), 0.34 * (1.0 - smoothstep(0.0, 5.0, float(k)))))
	cols[9] = RED
	cols[11] = RED.lightened(0.06)
	Folds.lathe(b, Folds.I, out, cols, 28, 0.02)
	var inner: Array = [[wide.call(h), h], [float(wide.call(h)) + 0.35, h + 0.05], [float(wide.call(h)) + 0.35, h + 0.6], [float(wide.call(h)) - 0.5, h + 0.6]]
	Folds.lathe(b, Folds.I, inner, [CREAM, CREAM, CREAM], 28, 0.02)
	var down: Array = []
	for k in 5:
		var y := h + 0.6 - k * h * 0.09
		down.append([float(wide.call(y)) - 0.5, y])
	Folds.lathe(b, Folds.I, down, [Color("#8f7f78"), Color("#75676a"), Color("#5b5058"), Color("#443d48")], 28, 0.02)
	Folds.lathe(b, Folds.I, [[float(down[4][0]), float(down[4][1])], [0.0, float(down[4][1])]], [Color("#3a3440")], 28, 0.0)
	b.skin = PaperKit.CARD
	var foot: float = wide.call(FOOT)
	for k in 28:      # crossed legs, with the dark pond behind them
		var a := TAU * k / 28.0
		var c := TAU * (k + 1) / 28.0
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(c), 0, sin(c))
		Folds.strut(b, p * (foot + 0.9), q * foot + Vector3(0, FOOT, 0), 0.36, STONE)
		Folds.strut(b, q * (foot + 0.9), p * foot + Vector3(0, FOOT, 0), 0.36, STONE.darkened(0.08))
	Folds.lathe(b, Folds.I, [[foot - 0.8, 0.0], [foot - 0.8, FOOT + 0.2]], [Color("#3f4a55")], 28, 0.0)
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, Folds.I, [[foot + 1.8, -0.4], [foot + 1.8, 0.7], [foot + 1.3, 0.7], [foot + 1.3, 0.1]], [STONE, CREAM, STONE.darkened(0.2)], 28, 0.02)
	b.skin = PaperKit.CARD
	for e: float in [-0.35, 0.35]:      # a caged ladder up one side
		for k in 12:
			var y0 := lerpf(0.0, h, k / 12.0)
			var y1 := lerpf(0.0, h, (k + 1) / 12.0)
			Folds.strut(b, Vector3(e, y0, float(wide.call(maxf(y0, FOOT))) + 0.3), Vector3(e, y1, float(wide.call(maxf(y1, FOOT))) + 0.3), 0.12, STEEL)
	for k in int(h / 0.7):
		b.box(Vector3(0, 0.4 + k * 0.7, float(wide.call(maxf(0.4 + k * 0.7, FOOT))) + 0.3), Vector3(0.7, 0.09, 0.1), Folds.I, STEEL)
	return b.mesh()


func _blast_party() -> Mesh:
	var b := PaperKit.Builder.new(190)
	for k in 9:      # sandbags to hide behind
		b.box(Vector3(-1.8 + (k % 5) * 0.8 + 0.4 * (k / 5), 0.2 + 0.36 * (k / 5), -1.0), Vector3(0.78, 0.36, 0.5), Folds.I, [Color("#b3a57e"), Color("#a89a74")][k % 2])
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0.2, 0.34, 0.1), Vector3(0.6, 0.6, 0.5), Folds.I, RED)
	b.skin = PaperKit.CARD
	b.box(Vector3(0.2, 0.9, 0.1), Vector3(0.09, 0.6, 0.09), Folds.I, PALE)
	b.box(Vector3(0.2, 1.2, 0.1), Vector3(0.8, 0.1, 0.12), Folds.I, INK)
	Folk.add(b, Folds.at(0.2, 0, 0.9, PI), Color("#4f6f8a"), Color("#3b4252"), Color("#e8bf98"), {"pose": "point", "hat": "hard", "bib": YELLOW})
	Folk.add(b, Folds.at(-1.3, 0, 0.5, PI - 0.3), Color("#7a5a44"), Color("#3f3a40"), Color("#a8714e"), {"pose": "wave", "hat": "hard", "bib": Color("#e8702c")})
	Folk.add(b, Folds.at(1.7, 0, 0.7, PI + 0.4), Color("#6d6a70"), Color("#4a3f3a"), Color("#d8a27c"), {"pose": "hips", "hat": "hard", "bib": YELLOW})
	return b.mesh()


func _warning() -> Mesh:
	var b := PaperKit.Builder.new(191)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.5, 1.0, 0), Vector3(0.12, 2.0, 0.12), Folds.I, INK)
	b.box(Vector3(0, 1.55, 0.04), Vector3(3.6, 1.2, 0.1), Folds.I, YELLOW)
	b.box(Vector3(0, 1.55, -0.04), Vector3(3.8, 1.4, 0.08), Folds.I, INK)
	Folds.letters(b, Folds.at(0, 1.78, 0.11), "BLASTING", 0.46, INK, 0.03)
	Folds.letters(b, Folds.at(0, 1.25, 0.11), "ON THE LAST LAP", 0.26, Color("#b3302a"), 0.03)
	return b.mesh()


func _transformer(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(200 + absi(seed_v))
	b.wear = 0.5
	b.box(Vector3(0, 0.2, 0), Vector3(7.0, 0.6, 5.0), Folds.I, STONE)
	b.box(Vector3(0, 1.9, 0), Vector3(3.8, 2.9, 2.4), Folds.I, GREEN.darkened(0.08), GREEN)
	for s: float in [-1.0, 1.0]:
		for k in 9:      # cooling fins
			b.box(Vector3(-1.7 + k * 0.42, 1.8, s * 1.55), Vector3(0.12, 2.3, 0.75), Folds.I, GREEN.lightened(0.10 if k % 2 else 0.02))
		b.box(Vector3(s * 2.02, 1.4, 0), Vector3(0.1, 0.8, 0.8), Folds.I, YELLOW)
	for k in 3:      # tall ribbed insulators, each with a wire to the next frame
		var at := Folds.at(-1.2 + k * 1.2, 3.3, 0)
		Folds.lathe(b, at, [[0.26, 0.0], [0.14, 0.2], [0.34, 0.34], [0.14, 0.5], [0.32, 0.64], [0.14, 0.8], [0.30, 0.94], [0.12, 1.1], [0.26, 1.24], [0.1, 1.4], [0.16, 1.5], [0.0, 1.66]], [Color("#7a4632"), Color("#8f5640"), Color("#7a4632"), Color("#9a6048"), Color("#7a4632"), Color("#8f5640"), Color("#7a4632"), Color("#9a6048"), Color("#7a4632"), PALE, PALE], 9, 0.03)
	var tank := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.6, 4.2, 1.1))
	Folds.lathe(b, tank, [[0.0, 0.0], [0.5, 0.05], [0.5, 2.8], [0.0, 2.85]], [GREEN, GREEN.lightened(0.12), GREEN], 10, 0.04)
	b.box(Vector3(0, 3.5, 1.1), Vector3(0.2, 0.8, 0.2), Folds.I, STEEL)
	for e: float in [-3.4, 3.4]:
		for z: float in [-2.4, 0.0, 2.4]:
			b.box(Vector3(e, 0.95, z), Vector3(0.1, 1.4, 0.1), Folds.I, YELLOW)
		b.box(Vector3(e, 1.6, 0), Vector3(0.1, 0.1, 4.9), Folds.I, YELLOW)
	return b.mesh()


## Frames hung with insulators and copper rails.
func _busbar() -> Mesh:
	var b := PaperKit.Builder.new(210)
	b.wear = 0.4
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-2.6, 2.6]:
			Folds.strut(b, Vector3(x - 0.5, 0, z), Vector3(x, 5.6, z), 0.2, PALE)
			Folds.strut(b, Vector3(x + 0.5, 0, z), Vector3(x, 5.6, z), 0.2, PALE.darkened(0.1))
			for k in 4:
				b.box(Vector3(x, 0.8 + k * 1.2, z), Vector3(0.9 - k * 0.2, 0.08, 0.08), Folds.I, STEEL)
		b.box(Vector3(x, 5.6, 0), Vector3(0.36, 0.36, 6.0), Folds.I, PALE)
		for k in 3:
			Folds.lathe(b, Folds.at(x, 4.4, -1.8 + k * 1.8), [[0.1, 0.0], [0.26, 0.14], [0.1, 0.28], [0.26, 0.42], [0.1, 0.56], [0.26, 0.7], [0.1, 0.84], [0.08, 1.05]], [Color("#7a4632"), Color("#8f5640"), Color("#9a6048"), Color("#7a4632"), Color("#8f5640"), Color("#9a6048"), STEEL], 8, 0.03)
	for k in 3:
		Folds.bar(b, Vector3(-7.0, 4.36, -1.8 + k * 1.8), Vector3(7.0, 4.36, -1.8 + k * 1.8), 0.09, 0.09, [Color("#d8873c"), Color("#c0702c")], 6)
	return b.mesh()


func _pylon() -> Mesh:
	var b := PaperKit.Builder.new(211)
	const H := 15.0
	var half := func(y: float) -> float: return lerpf(1.9, 0.42, minf(y / 10.5, 1.0))
	for k in 4:
		var u := Vector3(1, 0, 1).rotated(Vector3.UP, k * PI * 0.5)
		var w := Vector3(1, 0, 1).rotated(Vector3.UP, (k + 1) * PI * 0.5)
		Folds.strut(b, u * 1.9, u * 0.42 + Vector3(0, 10.5, 0), 0.2, PALE)
		Folds.strut(b, u * 0.42 + Vector3(0, 10.5, 0), u * 0.2 + Vector3(0, H, 0), 0.16, PALE)
		for q in 6:
			var y0 := q * 1.75
			var y1 := y0 + 1.75
			Folds.strut(b, u * float(half.call(y0)) + Vector3(0, y0, 0), w * float(half.call(y1)) + Vector3(0, y1, 0), 0.10, PALE.darkened(0.14))
			Folds.strut(b, w * float(half.call(y0)) + Vector3(0, y0, 0), u * float(half.call(y1)) + Vector3(0, y1, 0), 0.10, PALE.darkened(0.08))
	for q: Array in [[9.6, 3.4], [11.8, 2.8], [13.8, 2.2]]:
		for s: float in [-1.0, 1.0]:
			var tip := Vector3(0, q[0], s * float(q[1]))
			for e: float in [-0.35, 0.35]:
				Folds.strut(b, Vector3(e, float(q[0]) - 0.1, 0), tip, 0.12, PALE)
			Folds.strut(b, Vector3(0, float(q[0]) + 0.8, 0), tip, 0.12, PALE)
			Folds.lathe(b, Transform3D(Basis(), tip - Vector3(0, 0.95, 0)), [[0.05, 0.0], [0.2, 0.1], [0.08, 0.25], [0.2, 0.4], [0.08, 0.55], [0.2, 0.7], [0.05, 0.9]], [Color("#7a4632"), Color("#8f5640"), Color("#9a6048")], 7, 0.03)
	b.box(Vector3(0, 2.0, 1.6), Vector3(0.9, 0.7, 0.06), Folds.I, YELLOW)
	return b.mesh()


## A gasholder: columns with three rings of girders, and a drum between them that rises and sinks.
func _gasholder(p: Vector2, r: float) -> void:
	var rig := Rig.new(_mat, p.x)
	var b := PaperKit.Builder.new(220 + int(r))
	const TOP := 11.0
	b.skin = PaperKit.BRICK
	Folds.lathe(b, Folds.I, [[r + 0.9, -0.6], [r + 0.9, 1.1], [r + 0.2, 1.1], [r + 0.2, 0.2]], [BRICK[1], CREAM, DARK], 20, 0.02)
	b.skin = PaperKit.CARD
	for k in 14:
		var a := TAU * k / 14.0
		var c := TAU * (k + 1) / 14.0
		var u := Vector3(cos(a), 0, sin(a)) * (r + 0.6)
		var w := Vector3(cos(c), 0, sin(c)) * (r + 0.6)
		Folds.bar(b, u, u + Vector3(0, TOP, 0), 0.24, 0.18, [RED, RED.lightened(0.08)], 6)
		Folds.lathe(b, Transform3D(Basis(), u + Vector3(0, TOP, 0)), [[0.34, 0.0], [0.34, 0.16], [0.16, 0.4], [0.0, 0.7]], [CREAM, YELLOW, YELLOW], 6, 0.0)
		for y: float in [TOP * 0.36, TOP * 0.68, TOP - 0.2]:
			Folds.strut(b, u + Vector3(0, y, 0), w + Vector3(0, y, 0), 0.24, RED)
			Folds.strut(b, u + Vector3(0, y - 0.7, 0), w + Vector3(0, y, 0), 0.10, RED.lightened(0.1))
	rig.part(b.mesh())
	var d := PaperKit.Builder.new(224 + int(r))
	d.wear = 0.6
	Folds.lathe(d, Folds.I, [[r, -9.0], [r, -2.4], [r + 0.12, -2.3], [r, -2.2], [r, 0.0], [r * 0.6, 0.9], [0.0, 1.2]], [Color("#6f8f8a"), PALE, PALE, Color("#7d9c96"), Color("#8aa8a2"), Color("#97b3ad")], 24, 0.03)
	d.box(Vector3(0, 1.4, 0), Vector3(0.5, 0.6, 0.5), Folds.I, Color("#ff5040"), Color(-1, 0, 0), true)
	var lift := rig.part(d.mesh())
	rig.anim(lift, "y", [[0.0, 3.0], [16.0, 9.6], [20.0, 9.6], [36.0, 3.0], [40.0, 3.0]], 40.0, p.y)
	put(rig, p, 0.0, r + 1.5, 0.9)


## A workshop with a saw-tooth roof, 22 m by 16, lit from its north lights.
func _workshop(k: int) -> Mesh:
	var b := PaperKit.Builder.new(230 + k)
	const W := 22.0
	const D := 16.0
	const H := 5.6
	for side in 4:
		var turned := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		var long := W if side % 2 == 0 else D
		var out := (D if side % 2 == 0 else W) * 0.5
		var n := 4 if side % 2 == 0 else 3
		for q in n:
			_bay(b, turned * Folds.at(-long * 0.5 + (q + 0.5) * long / n, 0, out), long / n, H, 1.6, 3.0, 2.0, BRICK[(q + k) % 3], false, (q + k + side) % 4 != 0)
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, H + 0.1, 0), Vector3(W + 0.6, 0.3, D + 0.6), Folds.I, CREAM)
	for q in 4:
		var x0 := -W * 0.5 + q * W / 4.0
		var x1 := x0 + W / 4.0
		var e := D * 0.5 + 0.1
		b.skin = PaperKit.TILES
		b.quad(Vector3(x0, H + 0.2, -e), Vector3(x1, H + 2.8, -e), Vector3(x1, H + 2.8, e), Vector3(x0, H + 0.2, e), Vector3(-2.6, W / 4.0, 0).normalized(), PaperKit.lin(SLATE[q % 3]))
		b.skin = PaperKit.CARD
		for r in 6:
			var z0 := -e + r * e / 3.0
			b.quad(Vector3(x1, H + 0.7, z0), Vector3(x1, H + 0.7, z0 + e / 3.0), Vector3(x1, H + 2.7, z0 + e / 3.0), Vector3(x1, H + 2.7, z0), Vector3.RIGHT, _pane(r * 3 + q))
			b.box(Vector3(x1 + 0.04, H + 1.6, z0), Vector3(0.1, 2.3, 0.14), Folds.I, INK)
		b.skin = PaperKit.BRICK
		for s: float in [-1.0, 1.0]:
			var ink := PaperKit.lin(BRICK[(k + q) % 3])
			b.tri3(Vector3(x0, H + 0.2, s * e), Vector3(x1, H + 0.2, s * e), Vector3(x1, H + 2.8, s * e), Vector3(0, 0, s), ink, ink, ink)
	b.skin = PaperKit.CARD
	b.box(Vector3(0, H - 0.5, D * 0.5 + 0.62), Vector3(10.0, 1.3, 0.16), Folds.I, DARK)
	Folds.letters(b, Folds.at(0, H - 0.5, D * 0.5 + 0.72), ["FITTERS", "FOUNDRY", "BOLTS", "GASKETS"][k % 4], 0.9, CREAM, 0.08)
	return b.mesh()


## Four houses of a brick terrace with their chimneys, washing in one yard.
func _terrace(k: int) -> Mesh:
	var b := PaperKit.Builder.new(240 + k)
	for q in 4:
		var xf := Folds.at(-7.8 + q * 5.2, 0, 0)
		var col: Color = [BRICK[0], BRICK[2], Color("#a8694f"), CREAM.darkened(0.08)][(q * 3 + k) % 4]
		b.skin = PaperKit.BRICK
		b.box(Vector3(0, 2.7, 0), Vector3(5.2, 5.6, 7.0), xf, col)
		b.skin = PaperKit.PLASTER
		b.box(Vector3(0, 2.9, 3.52), Vector3(5.2, 0.16, 0.12), xf, CREAM)
		b.skin = PaperKit.CARD
		Folds.door(b, xf * Folds.at(-1.4, 0, 3.52), 1.1, 2.2, [GREEN, RED, Color("#3f6f8a"), YELLOW][(q + k) % 4], CREAM)
		Folds.window(b, xf * Folds.at(1.0, 1.5, 3.52), 1.4, 1.3, CREAM, (q + k) % 3 != 0)
		for s: float in [-1.2, 1.2]:
			Folds.window(b, xf * Folds.at(s, 4.2, 3.52), 1.0, 1.2, CREAM, (q * 2 + k + int(s)) % 3 != 1)
		b.skin = PaperKit.BRICK
		b.box(Vector3(2.6, 7.5, 0), Vector3(0.9, 2.6, 1.8), xf, DARK)
		b.skin = PaperKit.CARD
		for z: float in [-0.5, 0.0, 0.5]:
			Folds.lathe(b, xf * Folds.at(2.6, 8.7, z), [[0.2, 0.0], [0.17, 0.6], [0.22, 0.66], [0.0, 0.66]], [Color("#c9764a"), Color("#b5643c"), INK], 7, 0.02)
	Folds.gable(b, Folds.at(0, 5.5, 0), 20.8, 7.0, 2.3, SLATE, 0.35, 6, BRICK[0])
	return b.mesh()


## An open-fronted store with drums and crates on its shelves.
func _store(k: int) -> Mesh:
	var b := PaperKit.Builder.new(250 + absi(k))
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, 1.9, -3.2), Vector3(13.0, 3.8, 0.5), Folds.I, BRICK[1])
	for x: float in [-6.4, 0.0, 6.4]:
		b.box(Vector3(x, 1.9, -0.2), Vector3(0.5, 3.8, 6.0), Folds.I, BRICK[0])
	b.skin = PaperKit.TIN
	b.quad(Vector3(-7.0, 3.5, -3.8), Vector3(7.0, 3.5, -3.8), Vector3(7.0, 4.7, 3.4), Vector3(-7.0, 4.7, 3.4), Vector3(0, 7.2, -1.2).normalized(), PaperKit.lin(RED))
	b.quad(Vector3(-7.0, 3.45, -3.8), Vector3(7.0, 3.45, -3.8), Vector3(7.0, 4.65, 3.4), Vector3(-7.0, 4.65, 3.4), Vector3(0, -7.2, 1.2).normalized(), PaperKit.lin(RED.darkened(0.4)))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 4.5, 3.4), Vector3(14.0, 0.5, 0.2), Folds.I, CREAM)
	for q in 8:
		var x := -5.6 + (q % 4) * 1.1 + 6.6 * (q / 4)
		Folds.lathe(b, Folds.at(x, 0, -1.4 + 1.3 * (q % 2)), [[0.42, 0.0], [0.42, 0.5], [0.46, 0.54], [0.42, 0.58], [0.42, 1.15], [0.0, 1.14]], [[RED, GREEN, YELLOW, Color("#4f6f8a")][q % 4]], 10, 0.04)
	b.skin = PaperKit.PLANKS
	for q in 5:
		b.box(Vector3(-4.6 + q * 2.4, 0.5, 1.5 - 0.5 * (q % 2)), Vector3(1.1, 1.0, 1.1), Folds.at(0, 0, 0, 0.0), Color("#b98a58"), Color("#caa070"))
	b.skin = PaperKit.CARD
	b.box(Vector3(-3.2, 3.6, 0.6), Vector3(0.9, 0.2, 0.9), Folds.I, WARM, INK, true)
	b.box(Vector3(3.2, 3.6, 0.6), Vector3(0.9, 0.2, 0.9), Folds.I, WARM, INK, true)
	return b.mesh()


## A run of lagged pipes on trestles with an expansion loop, valves and gauges.
func _pipe_rack() -> Mesh:
	var b := PaperKit.Builder.new(260)
	b.wear = 0.4
	for x: float in [-4.6, 0.0, 4.6]:
		for z: float in [-1.2, 1.2]:
			b.box(Vector3(x, 1.2, z), Vector3(0.24, 2.4, 0.24), Folds.I, RED)
		b.box(Vector3(x, 2.0, 0), Vector3(0.3, 0.24, 2.9), Folds.I, RED)
		b.box(Vector3(x, 0.1, 0), Vector3(0.8, 0.3, 3.2), Folds.I, STONE)
	for q: Array in [[-0.8, 0.34, PALE], [0.0, 0.26, Color("#d8a452")], [0.75, 0.3, GREEN]]:
		var r: float = q[1]
		var y := 2.12 + r
		var line := [Vector3(-6.0, y, q[0]), Vector3(-1.4, y, q[0]), Vector3(-1.4, y + 1.5 + float(q[0]) * 0.4, q[0]), Vector3(1.4, y + 1.5 + float(q[0]) * 0.4, q[0]), Vector3(1.4, y, q[0]), Vector3(6.0, y, q[0])]
		for k in line.size() - 1:
			Folds.bar(b, line[k], line[k + 1], r, r, [q[2], (q[2] as Color).darkened(0.08)], 8)
		for x: float in [-5.9, -3.0, 3.0, 5.9]:
			Folds.bar(b, Vector3(x - 0.09, y, q[0]), Vector3(x + 0.09, y, q[0]), r + 0.13, r + 0.13, [STEEL, STEEL.lightened(0.1)], 10)
	_valve(b, Folds.at(-3.8, 3.1, 1.0, 0.0), 0.5)
	_valve(b, Folds.at(3.9, 3.0, 1.0, 0.0), 0.42)
	return b.mesh()


func _mast() -> Mesh:
	var b := PaperKit.Builder.new(270)
	b.wear = 0.4
	b.box(Vector3(0, 0.2, 0), Vector3(1.0, 0.5, 1.0), Folds.I, STONE)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 0.4, 0.4, e * 0.4), Vector3(s * 0.16, 7.4, e * 0.16), 0.10, STEEL)
	for k in 7:
		var w := 0.8 - k * 0.07
		b.box(Vector3(0, 0.9 + k, 0), Vector3(w, 0.08, w), Folds.I, STEEL.lightened(0.12))
	b.box(Vector3(0, 7.6, 0), Vector3(2.4, 0.16, 0.3), Folds.I, STEEL)
	for x: float in [-0.85, 0.0, 0.85]:
		var xf := Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, 7.95, 0.12))
		b.box(Vector3.ZERO, Vector3(0.72, 0.56, 0.3), xf, INK)
		b.box(Vector3(0, 0, 0.17), Vector3(0.6, 0.44, 0.05), xf, Color("#ffeec4"), Color(-1, 0, 0), true)
	return b.mesh()


# --- plants and clutter ------------------------------------------------------------------------------------------------------------

func biomes() -> Array:
	return [
		{"tall": [], "low": ["weeds", "drums", "tuft1", "pallet", "weeds", "reel", "tuft0", "weeds"], "open": 0.60},
		{"tall": ["buddleia"], "low": ["weeds", "tuft0", "pipes", "weeds", "bricks", "tuft1", "barrow"], "open": 0.54},
		{"tall": [], "low": ["weeds", "crates", "tuft1", "weeds", "cone", "scrap", "weeds"], "open": 0.62},
	]


func biome_at(p: Vector2) -> Variant:
	if _track.terrain.out(p) > 40.0:
		return {"tall": ["poplar", "ash1", "buddleia", "poplar"], "low": ["bush5", "tuft0", "fern2", "weeds"], "open": 0.02}
	if _laid.has(Vector2i(p.floor())):
		return {"tall": [], "low": ["drums", "crates", "pallet", "cone", "reel", "barrow", "pipes"], "open": 0.84}
	if _wild(p) > 0.05:
		return {"tall": ["buddleia", "ash1", "poplar"], "low": ["tuft0", "weeds", "bush5", "tuft1", "fern2"], "open": 0.34}
	if p.distance_to(Vector2(116, 150)) < 44.0 or p.distance_to(Vector2(130, 208)) < 40.0:
		return {"tall": [], "low": ["coal0", "coal1", "barrow", "coal0", "scrap"], "open": 0.42}
	if p.distance_to(Vector2(-178, 74)) < 44.0:
		return {"tall": ["buddleia"], "low": ["ash_0", "ash_1", "weeds", "scrap"], "open": 0.36}
	return null


func library(lib: Dictionary) -> void:
	for k in 2:
		lib["coal%d" % k] = Folds.heap(300 + k, 0.8 + 0.5 * k, 0.4 + 0.3 * k, COAL)
		lib["ash_%d" % k] = Folds.heap(304 + k, 0.9 + 0.5 * k, 0.4 + 0.3 * k, ASH)
	var pile := PaperKit.Builder.new(308)      # a neat stack of bricks, and a few that have slid off it
	for y in 4:
		for q in 4 - y:
			for z in 2:
				pile.box(Vector3(-0.84 + 0.56 * q + 0.28 * y, 0.14 + 0.26 * y, -0.3 + 0.6 * z), Vector3(0.52, 0.24, 0.56), Folds.I, (BRICK[(q + y + z) % 3] as Color).lightened(0.16), Color("#c98d78"))
	for q in 4:
		pile.box(Vector3.ZERO, Vector3(0.52, 0.24, 0.3), Folds.at(cos(q * 1.7) * 1.35, 0.12, sin(q * 1.7) * 1.1, q * 1.1), Color("#b98270"), Color("#c98d78"))
	lib["bricks"] = pile.mesh()
	lib["buddleia"] = Folds.clump(309, 1.5, 2.0, [Color("#6f8a5a"), Color("#8f6fb0"), Color("#5f7a4c"), Color("#a586c4")])
	lib["poplar"] = Boards.column(310, 9.5, 1.5, [Color("#7f8f4a"), Color("#8f9c54"), Color("#6f8042"), Color("#b0a050")], Color("#6b5442"), 0.9)
	var w := PaperKit.Builder.new(311)
	for k in 13:
		var a := k * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * 0.09 * k
		var ink := PaperKit.lin([Color("#8f9a52"), Color("#7a8a48"), Color("#a8a05a")][k % 3])
		w.tri3(at + Vector3(0.09, 0, 0), at - Vector3(0.09, 0, 0), at + Vector3(cos(a) * 0.3, 0.7 + 0.35 * absf(sin(k * 2.0)), sin(a) * 0.3), Vector3.UP, ink, ink, ink)
	for k in 5:
		var a := k * 1.9
		var at := Vector3(cos(a), 0, sin(a)) * 0.6
		Folds.strut(w, at, at + Vector3(0, 0.8, 0), 0.05, Color("#7a8a48"))
		w.box(at + Vector3(0, 0.9, 0), Vector3(0.24, 0.24, 0.24), Folds.I, Color("#e8b83a") if k % 2 else Color("#c06a9a"))
	lib["weeds"] = w.mesh()
	var d := PaperKit.Builder.new(312)
	d.wear = 0.8
	for k in 3:
		Folds.lathe(d, Folds.at([0.0, 0.9, 0.4][k], 0, [0.0, 0.1, 0.78][k]), [[0.38, 0.0], [0.38, 0.45], [0.41, 0.48], [0.38, 0.52], [0.38, 1.0], [0.0, 0.99]], [[GREEN, RED, Color("#4f6f8a")][k]], 10)
	lib["drums"] = d.mesh()
	var p := PaperKit.Builder.new(313)
	p.skin = PaperKit.PLANKS
	for y: float in [0.1, 0.5]:
		for k in 5:
			p.box(Vector3(-0.8 + k * 0.4, y + 0.1, 0), Vector3(0.3, 0.06, 1.6), Folds.I, Color("#a87a4c"))
		for z: float in [-0.65, 0.0, 0.65]:
			p.box(Vector3(0, y, z), Vector3(1.9, 0.14, 0.14), Folds.I, Color("#8a5f3a"))
	p.skin = PaperKit.BRICK
	for y in 3:
		p.box(Vector3(0, 0.82 + y * 0.3, 0), Vector3(1.6 - 0.1 * y, 0.3, 1.3 - 0.1 * y), Folds.I, BRICK[y])
	lib["pallet"] = p.mesh()
	var r := PaperKit.Builder.new(314)
	r.skin = PaperKit.PLANKS
	var roll := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.9, -0.5))
	Folds.lathe(r, roll, [[0.0, 0.0], [0.9, 0.0], [0.9, 0.12], [0.45, 0.13]], [Color("#a87a4c"), Color("#c79a62"), Color("#a87a4c")], 14)
	Folds.lathe(r, roll, [[0.45, 0.88], [0.9, 0.88], [0.9, 1.0], [0.0, 1.0]], [Color("#a87a4c"), Color("#c79a62"), Color("#b88a56")], 14)
	Folds.lathe(r, roll, [[0.6, 0.12], [0.66, 0.5], [0.6, 0.88]], [Color("#c06a34"), Color("#d8873c")], 14)
	lib["reel"] = r.mesh()
	var pi := PaperKit.Builder.new(315)
	pi.skin = PaperKit.TIN
	for q: Array in [[-0.62, 0.3], [0.0, 0.3], [0.62, 0.3], [-0.31, 0.83], [0.31, 0.83]]:
		var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(q[0], q[1], -1.5))
		Folds.lathe(pi, lie, [[0.0, 0.03], [0.22, 0.03], [0.22, 0.0], [0.3, 0.0], [0.3, 3.0], [0.22, 3.0], [0.0, 2.97]], [INK, STEEL, PALE, PALE.darkened(0.08), PALE, INK], 9)
	lib["pipes"] = pi.mesh()
	var c := PaperKit.Builder.new(316)
	c.skin = PaperKit.PLANKS
	c.box(Vector3(0, 0.5, 0), Vector3(1.1, 1.0, 1.1), Folds.I, Color("#b98a58"), Color("#caa070"))
	c.box(Vector3(1.1, 0.4, 0.3), Vector3(0.8, 0.8, 0.8), Folds.at(0, 0, 0, 0.0), Color("#a87a4c"), Color("#c0925e"))
	c.box(Vector3(0.1, 1.36, 0), Vector3(0.7, 0.7, 0.7), Folds.at(0, 0, 0, 0.3), Color("#c49662"), Color("#d2a878"))
	c.skin = PaperKit.CARD
	for y: float in [0.1, 0.9]:
		c.box(Vector3(0, y, 0.56), Vector3(1.14, 0.12, 0.05), Folds.I, Color("#8a5f3a"))
	lib["crates"] = c.mesh()
	var s := PaperKit.Builder.new(317)
	s.wear = 0.9
	for k in 6:      # odd wheels, girders and plate
		var a := k * 2.1
		s.box(Vector3.ZERO, Vector3(0.24 + 0.2 * (k % 3), 0.12, 1.7 - 0.2 * k), Transform3D(Basis.from_euler(Vector3(0.24 * sin(a), a, 0.2)), Vector3(cos(a) * 0.4, 0.14 + 0.13 * k, sin(a) * 0.4)), [RED.darkened(0.2), STEEL, Color("#9a5a34")][k % 3])
	Folds.lathe(s, Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.7, 0.55, 0.5)), [[0.55, 0.0], [0.55, 0.14], [0.4, 0.14], [0.4, 0.0]], [PALE, STEEL, INK], 12, 0.05)
	lib["scrap"] = s.mesh()
	var cone := PaperKit.Builder.new(318)
	cone.box(Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.6), Folds.I, INK)
	Folds.lathe(cone, Folds.I, [[0.24, 0.1], [0.17, 0.35], [0.12, 0.6], [0.05, 0.85], [0.0, 0.86]], [Color("#ee6a28"), Color("#ece4d2"), Color("#ee6a28")], 8)
	lib["cone"] = cone.mesh()
	var bar := PaperKit.Builder.new(319)
	bar.box(Vector3(0, 0.62, 0), Vector3(0.75, 0.42, 1.0), Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3.ZERO), GREEN, COAL[1])
	ArenaKit.wheel(bar, Vector3(0, 0.28, 0.78), 0.28, 0.14, STEEL)
	for e: float in [-0.3, 0.3]:
		Folds.strut(bar, Vector3(e, 0.45, 0.5), Vector3(e * 1.2, 0.8, -1.2), 0.07, Color("#a87a4c"))
		Folds.strut(bar, Vector3(e, 0.5, -0.3), Vector3(e, 0.0, -0.5), 0.07, STEEL)
	lib["barrow"] = bar.mesh()


func grass() -> Variant:
	return {"tone": func(p: Vector2) -> Color:
		if _laid.has(Vector2i(p.floor())):
			return Color(0, 0, 0, 0)
		var c := _track.terrain.tone(p)
		c.a *= Meadow.green(c)
		return c}


# --- all that moves -----------------------------------------------------------------------------------------------------------------

func loops(_kit_sfx: Sfx) -> Array:
	return [["turbines", Sfx.loop("turbines")], ["conveyor", Sfx.loop("conveyor")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	_hall.chased = chased
	_hall.update(delta, car)
	for r: Array in _rotors:
		(r[0] as Node3D).rotate_object_local(r[2], float(r[1]) * delta)
	_move_coal(_clock)
	_topple(delta, car, quiet)
	near_sound("turbines", car, Vector2(110, MID), 95.0, -11.0, quiet, delta)
	near_sound("conveyor", car, Vector2(112, 180), 70.0, -13.0, quiet, delta)
