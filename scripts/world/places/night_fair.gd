extends Place
## Night Funfair: in through a clown's mouth, past a big wheel, a carousel, dodgems, a swinging ship and a big top, with
## a roller coaster roaring round the outside and strings of bulbs everywhere.

const CREAM := Color("#e2d9c6")
const RED := Color("#d8402f")
const BLUE := Color("#2f7fb0")
const GOLD := Color("#efb230")
const GREEN := Color("#38a08a")
const PURPLE := Color("#7a4fa8")
const LAMP := Color("#ffdf8a")
const COURSE := [Vector3(60, 7, 152), Vector3(84, 15, 153), Vector3(112, 8, 156), Vector3(142, 17, 152), Vector3(176, 11, 150), Vector3(192, 8, 128), Vector3(188, 13, 100), Vector3(182, 13, 70), Vector3(166, 11.5, 40), Vector3(150, 11, 18), Vector3(152, 11, -4), Vector3(170, 8, -22), Vector3(196, 7, -8), Vector3(208, 13, 26),
	Vector3(212, 17, 66), Vector3(214, 10, 110), Vector3(206, 14, 150), Vector3(180, 7, 174), Vector3(140, 13, 178), Vector3(98, 7, 176), Vector3(66, 12, 170)]
const RINK := Rect2(66, 20, 24, 16)

var _fair: Funfair
var _cars: Array = []
var _ship: Node3D
var _drop: Node3D
var _cups: Array = []
var _plate: Node3D
var _smokes: Array = []      # SmokeFan


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.0, "road": Color("#5d5a66"), "loam": Color("#8f7f6a"), "under": [Color("#6a6272"), Color("#5f5868")], "ends": Color("#5f5868"),
		"wall": [RED, CREAM, GOLD], "rail": "steel", "rail_cols": [RED, CREAM, GOLD], "legs": "timber", "leg_col": Color("#d9d0be"), "kerb": [RED, CREAM],
		"paving": {"coaster": {"cols": [Color("#b5473c"), Color("#cfc3ad"), Color("#a83f36"), Color("#c4b8a2")], "long": 2.0, "joint": Color("#3a3440"), "card": true, "grip": 0.97}},
		"sky": {"night": [Color("#b4b4ec"), 0.36, Color("#8478b4"), 0.50, Color("#1c1838"), Color("#3c2f6c")]}, "props": "straw", "dust": Color("#8f8494")}


static func land(p: Vector2, t: Terrain) -> float:
	var out: float = t.out(p)
	return -0.05 + smoothstep(34.0, 100.0, out + t.roll(p) * 14.0) * (7.0 + t.roll(p) * 9.0)


func make() -> void:
	ground(_world.concrete(), func(p: Vector2, h: float, _n: Vector3) -> Color:
		var out: float = _track.terrain.out(p)
		if out > 30.0 or h > 0.8:
			return [Color("#5a7a4a"), Color("#648552"), Color("#527044")][_rng.randi() % 3]
		var tile := posmod(int(floorf(p.x / 6.0)) + int(floorf(p.y / 6.0)), 2)
		var zone := int(floorf(p.x / 42.0)) + int(floorf(p.y / 42.0)) * 3
		var c: Color = [Color("#a08a8c"), Color("#8f93a0"), Color("#a3946f"), Color("#8a9c90"), Color("#9a86a4")][posmod(zone, 5)]
		return c.darkened(0.16 if tile else 0.0), false)
	_fair = Funfair.new()
	add_child(_fair)
	_fair.course = COURSE
	_fair.floor_at = func(p: Vector2) -> float: return _track.ground(p) - 0.3
	_fair.setup(_track, _mat)
	for k in COURSE.size():
		var p: Vector3 = COURSE[k]
		glow(p + Vector3(0, 1.0, 0), 4.0, [Color("#ff5a9a"), Color("#ffc23a"), Color("#4ac8ff")][k % 3], 3.0)
	var b := PaperKit.Builder.new(3)
	for k in 7:      # masts down the middle with strings of bulbs fanning from them
		var c: Vector2 = [Vector2(-22, 44), Vector2(30, 52), Vector2(108, 28), Vector2(76, 77), Vector2(132, 77), Vector2(84, 115), Vector2(136, 115)][k]
		b.box(Vector3(c.x, 4.5, c.y), Vector3(0.3, 9.4, 0.3), Folds.I, CREAM)
		Folds.lathe(b, Folds.at(c.x, 9.2, c.y), [[0.5, 0.0], [0.6, 0.4], [0.0, 1.4]], [GOLD, RED], 8)
		for q in 6:
			var a := TAU * q / 6.0 + k * 0.4
			var foot := c + Vector2(cos(a), sin(a)) * 11.0
			if _track.clearance(foot) < 7.6:
				foot = c + Vector2(cos(a), sin(a)) * 8.0
			if _track.clearance(foot) < 7.2:
				continue
			var y := _track.ground(foot)
			b.box(Vector3(foot.x, y + 1.7, foot.y), Vector3(0.16, 3.4, 0.16), Folds.I, [RED, BLUE, GOLD][q % 3])
			Folds.festoon(b, Vector3(c.x, 9.0, c.y), Vector3(foot.x, y + 3.4, foot.y), 1.2, 9, [Color("#ffd86a"), Color("#ff7a6a"), Color("#7ad8ff"), Color("#9aff9a")], 0.3)
		glow(Vector3(c.x, 5.0, c.y), 8.0, Color("#ffcf7a"), 1.8)
	add(b)


func biomes() -> Array:
	return [{"tall": ["folk0", "folk1"], "low": ["folk2", "bin", "bench", "tub", "folk0", "folk3"], "open": 0.30}, {"tall": ["folk1", "folk3"], "low": ["tub", "folk2", "bench"], "open": 0.34}]


func biome_at(p: Vector2) -> Variant:
	if RINK.grow(3.0).has_point(p):
		return {}
	return {"tall": ["tree0", "tree1", "spruce0"], "low": ["bush0", "tuft0", "bush1"], "open": -0.05} if _track.terrain.out(p) > 30.0 else null


func spacing() -> float:
	return 1.6


func library(lib: Dictionary) -> void:
	var coats := [Color("#d8402f"), Color("#2f7fb0"), Color("#efb230"), Color("#38a08a"), Color("#7a4fa8"), Color("#e2d9c6"), Color("#d86a9a")]
	for k in 4:
		var b := PaperKit.Builder.new(k)
		for q in 2 + k % 2:
			var a := q * 2.3 + k
			var xf := Folds.at(cos(a) * 0.6 * minf(q, 1), 0, sin(a) * 0.6 * minf(q, 1), a)
			Folds.person(b, xf, coats[(k * 2 + q) % 7], [Color("#38425a"), Color("#5a463c")][q % 2], [Color("#e8bf98"), Color("#a8704a"), Color("#f0cfae")][(q + k) % 3], coats[(k + q * 3 + 1) % 7] if q % 2 == 0 else Color(-1, 0, 0))
			if q == 0:      # candy floss
				Folds.strut(b, xf * Vector3(0.3, 1.0, 0.1), xf * Vector3(0.34, 1.5, 0.1), 0.03, CREAM)
				Folds.lathe(b, xf * Folds.at(0.34, 1.45, 0.1), [[0.05, 0.0], [0.22, 0.12], [0.19, 0.32], [0.0, 0.42]], [Color("#f0a8c8"), Color("#f8c8dc")], 7, 0.12)
		lib["folk%d" % k] = b.mesh()
	var n := PaperKit.Builder.new(9)
	Folds.lathe(n, Folds.I, [[0.32, 0.0], [0.36, 0.85], [0.0, 1.0]], [GREEN, CREAM], 8)
	n.box(Vector3(0, 0.5, 0), Vector3(0.74, 0.14, 0.74), Folds.I, GOLD)
	lib["bin"] = n.mesh()
	var be := PaperKit.Builder.new(11)
	for z: float in [0.0, 0.2, 0.4]:
		be.box(Vector3(0, 0.5, z), Vector3(1.8, 0.07, 0.16), Folds.I, Color("#a87a4c"))
	be.box(Vector3(0, 0.85, -0.12), Vector3(1.8, 0.4, 0.07), Folds.I, Color("#a87a4c"))
	for x: float in [-0.75, 0.75]:
		be.box(Vector3(x, 0.4, 0.15), Vector3(0.1, 0.8, 0.6), Folds.I, BLUE)
	Folds.person(be, Folds.at(0.3, 0.12, 0.2), PURPLE, Color("#38425a"), Folk.SKINS[2], Color(-1, 0, 0), {"sit": true, "pose": "phone"})
	lib["bench"] = be.mesh()
	var tu := PaperKit.Builder.new(12)
	Folds.lathe(tu, Folds.I, [[0.6, 0.0], [0.8, 0.7], [0.0, 0.64]], [RED, Color("#5a3b28")], 10)
	for k in 7:
		var a := TAU * k / 7.0
		Folds.lathe(tu, Folds.at(cos(a) * 0.45, 0.65, sin(a) * 0.45, k), [[0.2, -0.05], [0.28, 0.2], [0.0, 0.45]], [Color("#4f8a45"), [Color("#e2508f"), GOLD, CREAM][k % 3]], 6, 0.12)
	lib["tub"] = tu.mesh()


func dress() -> void:
	stand(_fair.big_wheel(), Vector2(6, 34), 0.0, 9.0, 1.0)
	stand(_fair.carousel(), Vector2(-22, 24), 0.0, 7.0, 0.8)
	stand(_fair.swings(), Vector2(34, 24), 0.0, 7.0, 0.9)
	for g: Array in [[Vector2(6, 34), 11.0, 14.0, Color("#ffd27a")], [Vector2(-22, 24), 4.6, 9.0, Color("#ffc25a")], [Vector2(34, 24), 7.0, 8.0, Color("#6ac8ff")], [Vector2(78, 28), 4.0, 12.0, Color("#ff6ab0")], [Vector2(118, 30), 6.0, 10.0, Color("#ffb04a")], [Vector2(4, 72), 6.0, 14.0, Color("#ff8a5a")], [Vector2(-26, 60), 8.0, 7.0, Color("#ffd27a")], [Vector2(78, 28), 5.0, 9.0, Color("#c48aff")], [Vector2(140, 26), 6.0, 8.0, Color("#7ad8ff")], [Vector2(104, 115), 3.0, 8.0, Color("#ff9ad0")], [Vector2(66, 77), 5.0, 9.0, Color("#8aff8a")]]:
		glow(Vector3(g[0].x, g[1], g[0].y), g[2], g[3], 1.8)
	put(Funfair.helter_skelter(), Vector2(-26, 62), 0.0, 4.0, 0.9)
	put(_big_top(), Vector2(4, 72), 0.0, 11.0, 0.9)
	_dodgems()
	_pirates(Vector2(118, 30))
	_tower(Vector2(140, 26))
	_teacups(Vector2(104, 115))
	across(_clown(), 26, 0, 1.0)
	put(_haunted(), Vector2(66, 77), 0.0, 7.0, 0.8)
	put(_haunted(), Vector2(-70, 40), PI * 0.5, 7.0, 0.8)
	over_road(Funfair.gateway(), 100, 0)
	over_road(Funfair.gateway(), 12, 96)
	over_road(Funfair.gateway(), -46, 66)
	# Stalls shoulder to shoulder along the lanes.
	var k := 0
	for r: Array in [[-24, -11.5, 9.0, 0.0, 9, 0.0], [70, -11.5, 9.0, 0.0, 8, 0.0], [54, 68, 9.0, 0.0, 0, 0.0], [98, 84.5, 9.0, 0.0, 6, PI], [-32, 108, 9.0, 0.0, 7, PI], [126, 122, 9.0, 0.0, 3, 0.0], [54, 122, 9.0, 0.0, 4, 0.0], [48, 108, 9.0, 0.0, 5, PI], [-58, 30, 0.0, 9.0, 6, PI * 0.5], [98, 14, 9.0, 0.0, 2, PI], [228, 18, 0.0, 9.0, 6, -PI * 0.5], [150, 27, 9.0, 0.0, 4, 0.0]]:
		for q in int(r[4]):
			var p := Vector2(r[0] + q * float(r[2]), r[1] + q * float(r[3]))
			if put(_stall(k), p, r[5], 3.4, 0.55):
				glow(Vector3(p.x, _track.ground(p) + 2.6, p.y), 3.6, [Color("#ffcf7a"), Color("#ff8ab0"), Color("#8ad8ff")][k % 3], 1.9)
			k += 1
	for s: Array in [["FUNFAIR", Vector2(6, -18), Neon.PINK], ["DODGEMS", Vector2(78, 15), Neon.BLUE], ["CIRCUS", Vector2(4, 88), Neon.GOLD], ["GHOST TRAIN", Vector2(66, 69), Neon.GREEN], ["COASTER", Vector2(120, 146), Neon.RED], ["WALTZER", Vector2(104, 124), Neon.VIOLET]]:
		_sign(s[0], s[1], s[2])
	for q: Array in [[60, 0], [140, 0], [-20, 96], [62, 96], [90, 96], [150, 66], [-46, 24]]:
		_bulbs(q[0], q[1])
	trackside([], [[42, 9.5, PI, 3, 4.0, 0.0], [130, 90, 0.0, 2, 4.0, 0.0]])
	for q: Array in [[Vector2(38.2, 16.2), PI, Color("#ff4fa0")], [Vector2(-32.8, 40.0), -PI * 0.5, Color("#25cfc4")]]:
		var fan := SmokeFan.new(_smokes.size(), q[2], -Vector2(0, 1).rotated(-float(q[1])))      # it blows away from the road
		stand(fan, q[0], q[1], 0.8, 0.5)
		_smokes.append(fan)


## A lit word on a dark board with bulbs round the edge.
func _sign(text: String, p: Vector2, col: Color) -> void:
	var b := PaperKit.Builder.new(31)
	var w := text.length() * 1.9 + 1.6
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 4.6, 0))
	b.box(Vector3(0, 0, -0.2), Vector3(w, 3.2, 0.3), lean, Color("#1d1a2a"), col.darkened(0.4))
	for x: float in [-w * 0.4, w * 0.4]:
		b.box(Vector3(x, 2.0, -0.5), Vector3(0.3, 4.6, 0.3), Folds.I, CREAM)
	var n := int(w / 0.8)
	for k in n:
		for y: float in [-1.45, 1.45]:
			b.box(Vector3(-w * 0.5 + 0.4 + k * (w - 0.8) / (n - 1), y, 0.02), Vector3(0.26, 0.26, 0.18), lean, LAMP, Color(-1, 0, 0), true)
	var node := node_of(b.mesh())
	var t := Neon.Tubes.new()
	Neon.word(t, text, lean * Transform3D(Basis(), Vector3(0, 0, 0.1)), 2.1, col, 0)
	node.add_child(Neon.node(t.mesh(), _world.neon))
	stand(node, p, 0.0, 3.0, 0.7)
	glow(Vector3(p.x, 5.0, p.y), 6.5, col, 1.6)


func _bulbs(x: float, z: float) -> void:
	var b := PaperKit.Builder.new(32)
	for side: float in [-9.0, 9.0]:
		for k in 5:
			b.box(Vector3(side, 0.6 + k * 1.3, 0), Vector3(0.3, 1.3, 0.3), Folds.I, RED if k % 2 == 0 else CREAM)
		b.box(Vector3(side, 6.9, 0), Vector3(0.6, 0.5, 0.6), Folds.I, LAMP, Color(-1, 0, 0), true)
	for k in 3:
		Folds.festoon(b, Vector3(-9, 6.5, 0), Vector3(9, 6.5, 0), 0.6 + k * 0.75, 12, [[Color("#ffd86a")], [Color("#ff7a9a"), Color("#ffd86a")], [Color("#7ad8ff"), Color("#9aff9a")]][k], 0.3)
	across(node_of(b.mesh()), x, z, 0.7)
	var i := _track.nearest(Vector2(x, z))
	glow(Vector3(_track.pts[i].x, _track.elev[i] + 5.4, _track.pts[i].y), 6.5, Color("#ffcf7a"), 1.7)


## The way in: a great clown's face with its mouth wide open over the road.
func _clown() -> Node3D:
	var b := PaperKit.Builder.new(33)
	var skin := Color("#e8dccb")
	for s: float in [-1.0, 1.0]:
		b.skin = PaperKit.PLASTER
		b.box(Vector3(s * 9.2, 3.4, 0), Vector3(2.4, 7.6, 1.6), Folds.I, skin)
		b.skin = PaperKit.CARD
		Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 9.0, 7.0, 0.6)), [[1.5, 0.0], [1.4, 0.4], [0.0, 0.75]], [Color("#e88a9a"), Color("#f0a0ae")], 12)
		for k in 6:      # orange hair in tufts
			var a := k * 0.5
			Folds.lathe(b, Folds.at(s * (10.6 + 0.8 * sin(a * 2.0)), 6.6 + k * 1.15, -0.3), [[1.0, -0.8], [1.5, 0.0], [0.9, 0.9], [0.0, 1.2]], [Color("#ee7a28"), Color("#f59038"), Color("#de6a1e")], 8, 0.14)
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 10.4, 0), Vector3(19.0, 6.0, 1.6), Folds.I, skin)
	b.box(Vector3(0, 13.8, 0), Vector3(15.0, 1.6, 1.5), Folds.I, skin)
	b.skin = PaperKit.CARD
	for k in 17:      # lips round the mouth, and teeth
		var a0 := PI * k / 17.0
		var a1 := PI * (k + 1) / 17.0
		var p := Vector3(-cos(a0) * 8.2, 4.2 + sin(a0) * 3.7, 0.95)
		var q := Vector3(-cos(a1) * 8.2, 4.2 + sin(a1) * 3.7, 0.95)
		Folds.strut(b, p, q, 0.85, RED)
		if k > 2 and k < 14:
			b.box((p + q) * 0.5 + Vector3(0, -0.75, -0.1), Vector3(0.95, 0.85, 0.3), Folds.I, Color("#f0e8da"))
	for s: float in [-1.0, 1.0]:
		var eye := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 3.6, 11.6, 0.8))
		Folds.lathe(b, eye, [[1.5, 0.0], [1.5, 0.15], [0.0, 0.2]], [BLUE, Color("#f0e8da")], 16, 0.0)
		Folds.lathe(b, eye, [[0.7, 0.16], [0.7, 0.32], [0.0, 0.34]], [Color("#26222c")], 12, 0.0)
		b.box(Vector3(s * 3.4, 11.95, 1.2), Vector3(0.35, 0.35, 0.05), Folds.I, Color("#ffffff"), Color(-1, 0, 0), true)
		b.box(Vector3(0, 0, 0), Vector3(2.6, 0.45, 0.3), Transform3D(Basis(Vector3.BACK, -s * 0.3), Vector3(s * 3.7, 13.6, 0.9)), Color("#ee7a28"))
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 9.7, 0.8)), [[1.1, 0.0], [1.35, 0.6], [0.9, 1.3], [0.0, 1.6]], [RED, Color("#ee5a40"), Color("#f57a60")], 14, 0.04)
	b.box(Vector3(0.3, 10.2, 2.25), Vector3(0.4, 0.4, 0.1), Folds.I, Color("#ffe0c0"), Color(-1, 0, 0), true)
	Folds.lathe(b, Folds.at(0, 14.5, 0), [[2.6, 0.0], [2.5, 0.4], [1.7, 0.5], [1.4, 3.0], [0.0, 3.1]], [GREEN, GOLD, PURPLE, PURPLE.lightened(0.1)], 14, 0.1)
	for k in 11:
		b.box(Vector3(-9.0 + k * 1.8, 7.75 if k in [0, 10] else 15.0 if k in [3, 4, 6, 7] else 13.6, 1.0 if k in [0, 10] else 0.85), Vector3(0.36, 0.36, 0.3), Folds.I, LAMP, Color(-1, 0, 0), true)
	# Bent back so it is seen from above.
	var node := node_of(b.mesh())
	var i := _track.nearest(Vector2(26, 0))
	glow(Vector3(_track.pts[i].x, 9.0, _track.pts[i].y), 9.0, Color("#ffb070"), 1.4)
	return node


func _big_top() -> Mesh:
	var b := PaperKit.Builder.new(34)
	b.skin = PaperKit.CANVAS
	var n := 16
	for k in n:
		var a := TAU * k / n
		var c := TAU * (k + 1) / n
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(c), 0, sin(c))
		var col: Color = RED if k % 2 == 0 else CREAM
		var out := (p + q).normalized()
		b.quad(p * 9.6 - Vector3(0, 0.5, 0), q * 9.6 - Vector3(0, 0.5, 0), q * 9.6 + Vector3(0, 3.2, 0), p * 9.6 + Vector3(0, 3.2, 0), out, PaperKit.lin(col.darkened(0.08)))
		for e: Array in [[10.2, 3.1, 6.0, 5.2], [6.0, 5.2, 2.6, 8.0], [2.6, 8.0, 0.5, 11.6]]:
			b.quad(p * e[0] + Vector3(0, e[1], 0), q * e[0] + Vector3(0, e[1], 0), q * e[2] + Vector3(0, e[3], 0), p * e[2] + Vector3(0, e[3], 0), (out + Vector3(0, 1.3, 0)).normalized(), PaperKit.lin(col))
		b.quad(p * 10.2 + Vector3(0, 2.4, 0), q * 10.2 + Vector3(0, 2.4, 0), q * 10.2 + Vector3(0, 3.15, 0), p * 10.2 + Vector3(0, 3.15, 0), out, PaperKit.lin(GOLD if k % 2 == 0 else BLUE))
		b.box(p * 10.3 + Vector3(0, 3.2, 0), Vector3(0.32, 0.32, 0.32), Folds.I, LAMP, Color(-1, 0, 0), true)
		if k % 2 == 0:
			for s in 5:
				var t := (s + 0.5) / 5.0
				b.box(p.lerp(p, t) * lerpf(9.4, 1.4, t) + Vector3(0, lerpf(3.6, 9.6, t * t * 0.6 + t * 0.4), 0), Vector3(0.24, 0.24, 0.24), Folds.I, LAMP, Color(-1, 0, 0), true)
			Folds.strut(b, p * 10.2 + Vector3(0, 3.1, 0), p * 12.2 - Vector3(0, 0.1, 0), 0.06, CREAM)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 12.4, 0), Vector3(0.16, 2.2, 0.16), Folds.I, GOLD)
	b.skin = PaperKit.CANVAS
	b.box(Vector3(0.8, 13.1, 0), Vector3(1.5, 0.8, 0.05), Folds.I, BLUE)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.8, 9.9), Vector3(4.6, 4.0, 0.8), Folds.I, BLUE, GOLD)
	b.skin = PaperKit.CANVAS
	b.box(Vector3(0, 1.4, 10.34), Vector3(2.8, 3.0, 0.1), Folds.I, Color("#ffd89a"), Color(-1, 0, 0), true)
	for s: float in [-1.0, 1.0]:
		b.quad(Vector3(s * 1.4, 2.9, 10.45), Vector3(s * 0.4, 2.9, 10.45), Vector3(s * 1.1, 0.0, 10.45), Vector3(s * 1.4, 0.0, 10.45), Vector3.BACK, PaperKit.lin(RED))
	for k in 7:
		b.box(Vector3(-2.1 + k * 0.7, 3.85, 10.35), Vector3(0.3, 0.3, 0.14), Folds.I, LAMP, Color(-1, 0, 0), true)
	return b.mesh()


## Stalls: hook-a-duck, coconuts, hot dogs, candy floss, each with its own stripes.
func _stall(k: int) -> Mesh:
	var b := PaperKit.Builder.new(35 + k % 6)
	b.skin = PaperKit.PLANKS
	var a: Color = [RED, BLUE, GREEN, PURPLE, Color("#d86a9a"), GOLD][k % 6]
	b.box(Vector3(0, 1.4, -1.4), Vector3(6.4, 3.0, 0.2), Folds.I, a.darkened(0.25))
	for x: float in [-3.1, 3.1]:
		b.box(Vector3(x, 1.4, 0), Vector3(0.2, 3.0, 2.8), Folds.I, a.darkened(0.1))
	b.skin = PaperKit.CANVAS
	b.box(Vector3(0, 0.55, 1.2), Vector3(6.4, 1.1, 0.4), Folds.I, a, CREAM)
	b.skin = PaperKit.PLANKS
	for q in 8:
		b.skin = PaperKit.CANVAS
		b.box(Vector3(-2.8 + q * 0.8, 0.55, 1.42), Vector3(0.4, 0.95, 0.04), Folds.I, CREAM)
		b.skin = PaperKit.PLANKS
	for q in 13:      # the awning
		var x := -3.25 + q * 0.5
		var c := PaperKit.lin(a if q % 2 == 0 else CREAM)
		b.skin = PaperKit.CANVAS
		b.skin = PaperKit.CARD
		b.quad(Vector3(x, 2.55, 2.3), Vector3(x + 0.5, 2.55, 2.3), Vector3(x + 0.5, 3.35, -0.2), Vector3(x, 3.35, -0.2), Vector3(0, 0.95, 0.3), c)
		b.quad(Vector3(x, 3.35, -0.2), Vector3(x + 0.5, 3.35, -0.2), Vector3(x + 0.5, 2.9, -1.6), Vector3(x, 2.9, -1.6), Vector3(0, 0.95, -0.3), c)
		b.skin = PaperKit.CANVAS
		b.box(Vector3(x + 0.25, 2.4, 2.3), Vector3(0.48, 0.34, 0.05), Folds.I, a if q % 2 == 0 else CREAM)
		b.skin = PaperKit.PLANKS
		if q % 2 == 0:
			b.box(Vector3(x + 0.25, 2.62, 2.36), Vector3(0.2, 0.2, 0.2), Folds.I, LAMP, Color(-1, 0, 0), true)
	b.box(Vector3(0, 1.9, -1.26), Vector3(6.0, 1.7, 0.06), Folds.I, Color("#ffdf9e"), Color(-1, 0, 0), true)
	match k % 4:
		0:      # prizes on hooks
			for q in 10:
				var c: Color = [Color("#efb230"), Color("#d86a9a"), Color("#6ab0d8"), Color("#a87a4c")][q % 4]
				var at := Vector3(-2.5 + (q % 5) * 1.25, 2.1 - (q / 5) * 0.75, -1.05)
				b.skin = PaperKit.CARD
				b.box(at, Vector3(0.42, 0.45, 0.3), Folds.I, c)
				b.box(at + Vector3(0, 0.36, 0), Vector3(0.34, 0.3, 0.3), Folds.I, c.lightened(0.1))
				b.skin = PaperKit.PLANKS
				for s: float in [-0.13, 0.13]:
					b.skin = PaperKit.CARD
					b.box(at + Vector3(s, 0.56, 0), Vector3(0.12, 0.14, 0.1), Folds.I, c.darkened(0.1))
					b.skin = PaperKit.PLANKS
		1:      # a trough of ducks
			b.box(Vector3(0, 1.0, 0.3), Vector3(5.4, 0.2, 1.4), Folds.I, Color("#58b4c8"))
			for q in 9:
				var at := Vector3(-2.3 + q * 0.57, 1.2, 0.3 + 0.4 * sin(q * 2.0))
				b.box(at, Vector3(0.26, 0.18, 0.36), Folds.I, GOLD)
				b.box(at + Vector3(0, 0.18, 0.14), Vector3(0.17, 0.18, 0.17), Folds.I, GOLD.lightened(0.1))
				b.box(at + Vector3(0, 0.17, 0.26), Vector3(0.09, 0.05, 0.09), Folds.I, Color("#e8702a"))
		2:      # coconuts
			for q in 5:
				b.skin = PaperKit.CANVAS
				b.box(Vector3(-2.3 + q * 1.15, 1.0, -0.7), Vector3(0.14, 1.8, 0.14), Folds.I, RED if q % 2 else CREAM)
				b.skin = PaperKit.PLANKS
				b.skin = PaperKit.CARD
				Folds.lathe(b, Folds.at(-2.3 + q * 1.15, 1.9, -0.7), [[0.16, 0.0], [0.28, 0.2], [0.0, 0.5]], [Color("#7a5538"), Color("#8a6444")], 7)
				b.skin = PaperKit.PLANKS
		3:      # a giant hot dog on the roof
			b.skin = PaperKit.CARD
			Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.9, 3.9, -0.2)), [[0.0, 0.0], [0.5, 0.25], [0.55, 1.9], [0.5, 3.5], [0.0, 3.8]], [Color("#d99a52"), Color("#e2a860"), Color("#d99a52")], 9)
			Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.2, 4.25, -0.2)), [[0.0, 0.0], [0.3, 0.2], [0.32, 2.2], [0.3, 4.1], [0.0, 4.4]], [Color("#b5482e"), Color("#c4543a")], 8)
			b.skin = PaperKit.PLANKS
			for q in 9:
				b.box(Vector3(-1.8 + q * 0.42, 4.58, -0.2 + 0.12 * (1 if q % 2 else -1)), Vector3(0.44, 0.1, 0.12), Folds.I, GOLD)
	Folds.person(b, Folds.at(1.2 - (k % 3) * 1.1, 0.0, -0.2), CREAM, Color("#38425a"), Folk.SKINS[k % 5], a, {"hat": "cap", "pose": ["wave", "chat", "hips"][k % 3]})
	return b.mesh()


## The dodgems: a floor of coloured plates under a roof frame, with eight cars that never stop.
func _dodgems() -> void:
	var c := RINK.get_center()
	var b := PaperKit.Builder.new(41)
	b.box(Vector3(0, 0.1, 0), Vector3(RINK.size.x + 1.4, 0.5, RINK.size.y + 1.4), Folds.I, RED, Color("#4a4658"))
	for x in 8:
		for z in 5:
			b.box(Vector3(-RINK.size.x * 0.5 + 1.5 + x * 3.0, 0.36, -RINK.size.y * 0.5 + 1.6 + z * 3.2), Vector3(2.9, 0.04, 3.1), Folds.I, [Color("#5a5670"), Color("#6a6484")][(x + z) % 2])
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(0, 0.7, s * (RINK.size.y * 0.5 + 0.4)), Vector3(RINK.size.x + 1.4, 0.7, 0.35), Folds.I, GOLD, CREAM)
		b.box(Vector3(s * (RINK.size.x * 0.5 + 0.4), 0.7, 0), Vector3(0.35, 0.7, RINK.size.y + 1.4), Folds.I, GOLD, CREAM)
		for k in 5:
			var x := -RINK.size.x * 0.5 + k * RINK.size.x / 4.0
			for y in 4:
				b.box(Vector3(x, 0.7 + y * 1.0, s * (RINK.size.y * 0.5 + 0.7)), Vector3(0.34, 1.0, 0.34), Folds.I, RED if y % 2 == 0 else CREAM)
		b.box(Vector3(0, 4.7, s * (RINK.size.y * 0.5 + 0.7)), Vector3(RINK.size.x + 2.4, 0.9, 0.4), Folds.I, PURPLE, GOLD)
		for k in 21:
			b.box(Vector3(-RINK.size.x * 0.5 - 0.6 + k * 1.26, 4.7, s * (RINK.size.y * 0.5 + 0.7) + 0.24), Vector3(0.34, 0.34, 0.12), Folds.I, [LAMP, Color("#ff9ac0"), Color("#9ae0ff")][k % 3], Color(-1, 0, 0), true)
	for k in 5:      # open rafters, so the cars can be seen
		b.box(Vector3(-RINK.size.x * 0.5 + k * RINK.size.x / 4.0, 4.9, 0), Vector3(0.26, 0.3, RINK.size.y + 1.4), Folds.I, CREAM)
	var node := node_of(b.mesh())
	for k in 8:
		var m := PaperKit.Builder.new(50 + k)
		var paint: Color = [RED, BLUE, GOLD, GREEN, PURPLE, Color("#d86a9a"), Color("#e8782a"), CREAM][k]
		Folds.lathe(m, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 1.3)), Vector3.ZERO), [[0.85, 0.12], [0.95, 0.25], [0.95, 0.45], [0.8, 0.55]], [Color("#2b2930"), Color("#3a3742"), paint], 12, 0.05)
		m.prism(PackedVector2Array([Vector2(1.1, 0.5), Vector2(1.0, 0.85), Vector2(0.35, 1.0), Vector2(0.2, 0.55)]), -0.55, 0.55, Folds.I, paint)
		m.box(Vector3(0, 0.85, -0.75), Vector3(1.2, 0.75, 0.3), Folds.I, paint.darkened(0.12))
		m.box(Vector3(0, 0.75, -0.4), Vector3(1.1, 0.4, 0.5), Folds.I, CREAM.darkened(0.2))
		Folds.strut(m, Vector3(0, 0.6, -0.95), Vector3(0, 4.7, -1.2), 0.06, Color("#c9ced2"))
		for s: float in [-0.35, 0.35]:
			m.box(Vector3(s, 0.8, 1.02), Vector3(0.2, 0.2, 0.08), Folds.I, LAMP, Color(-1, 0, 0), true)
		m.box(Vector3(0, 1.1, -0.35), Vector3(0.42, 0.55, 0.3), Folds.I, [BLUE, GOLD, RED][k % 3])
		m.box(Vector3(0, 1.55, -0.35), Vector3(0.27, 0.3, 0.27), Folds.I, Color("#e8bf98"))
		var car := node_of(m.mesh())
		node.add_child(car)
		_cars.append(car)
	stand(node, c, 0.0, 12.0, 0.7)


## The swinging ship.
func _pirates(p: Vector2) -> void:
	var b := PaperKit.Builder.new(42)
	for z: float in [-2.6, 2.6]:
		for s: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 5.4, 0, z * 1.3), Vector3(0, 10.4, z), 0.5, PURPLE)
			for k in 8:
				var at := Vector3(s * 5.4, 0, z * 1.3).lerp(Vector3(0, 10.4, z), (k + 0.5) / 8.0)
				b.box(at + Vector3(0, 0, signf(z) * 0.3), Vector3(0.28, 0.28, 0.16), Folds.I, LAMP, Color(-1, 0, 0), true)
	b.box(Vector3(0, 10.5, 0), Vector3(1.0, 1.0, 6.4), Folds.I, GOLD)
	b.box(Vector3(0, 0.25, 0), Vector3(14.0, 0.5, 7.4), Folds.I, BLUE, Color("#5a5670"))
	var node := node_of(b.mesh())
	var s := PaperKit.Builder.new(43)
	var hull := PackedVector2Array([Vector2(-5.6, -6.4), Vector2(-4.2, -8.6), Vector2(-2.0, -9.4), Vector2(2.0, -9.4), Vector2(4.2, -8.6), Vector2(5.8, -6.2), Vector2(4.4, -7.0), Vector2(0, -7.7), Vector2(-4.4, -7.0)])
	var turn := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	s.skin = PaperKit.PLANKS
	s.prism(PackedVector2Array(Array(hull).slice(0, 6)), -1.5, 1.5, turn, Color("#8a4f34"))
	s.skin = PaperKit.CARD
	for q in 6:
		s.box(Vector3(-3.6 + q * 1.44, -7.05 + 0.10 * absf(q - 2.5), 0), Vector3(0.5, 0.5, 2.6), Folds.I, RED)
		for z: float in [-0.7, 0.0, 0.7]:
			var at := Vector3(-3.3 + q * 1.44, -6.5 + 0.10 * absf(q - 2.5), z)
			s.box(at, Vector3(0.36, 0.6, 0.42), Folds.I, [BLUE, GOLD, GREEN, CREAM, RED][(q * 3 + int(z * 2.0) + 2) % 5])
			s.box(at + Vector3(0, 0.45, 0), Vector3(0.27, 0.28, 0.27), Folds.I, Color("#e8bf98"))
	for z: float in [-1.55, 1.55]:
		s.box(Vector3(0, -7.75, z), Vector3(9.4, 0.35, 0.12), Folds.I, GOLD)
		for x: float in [-3.6, 3.6]:
			Folds.strut(s, Vector3(0, 0, z), Vector3(x, -7.2, z), 0.2, CREAM)
	Folds.strut(s, Vector3(5.4, -6.6, 0), Vector3(7.4, -4.9, 0), 0.4, GOLD)
	Folds.lathe(s, Folds.at(7.4, -5.0, 0), [[0.3, 0.0], [0.5, 0.4], [0.0, 0.9]], [GOLD], 7)
	_ship = node_of(s.mesh())
	_ship.position = Vector3(0, 10.4, 0)
	node.add_child(_ship)
	stand(node, p, 0.0, 8.0, 1.0)


## A drop tower whose ring of seats climbs slowly and falls.
func _tower(p: Vector2) -> void:
	var b := PaperKit.Builder.new(44)
	b.box(Vector3(0, 0.3, 0), Vector3(6.6, 0.6, 6.6), Folds.I, GREEN, CREAM)
	for k in 13:
		b.box(Vector3(0, 1.2 + k * 1.3, 0), Vector3(1.5, 1.28, 1.5), Folds.at(0, 0, 0, 0.0), [BLUE, CREAM][k % 2])
		for s in 4:
			b.box(Vector3(0, 1.2 + k * 1.3, 0.8), Vector3(0.34, 0.34, 0.14), Folds.at(0, 0, 0, s * PI * 0.5), [LAMP, Color("#ff7a9a"), Color("#7ad8ff")][k % 3], Color(-1, 0, 0), true)
	Folds.lathe(b, Folds.at(0, 17.9, 0), [[1.8, 0.0], [1.8, 0.5], [0.0, 2.8]], [GOLD, RED], 8)
	var node := node_of(b.mesh())
	var r := PaperKit.Builder.new(45)
	for k in 10:
		var xf := Folds.at(0, 0, 0, TAU * k / 10.0)
		r.box(Vector3(0, 0, 1.6), Vector3(1.05, 0.5, 0.8), xf, [RED, GOLD][k % 2])
		r.box(Vector3(0, 0.65, 1.35), Vector3(0.9, 1.0, 0.2), xf, PURPLE)
		r.box(Vector3(0, 0.6, 1.75), Vector3(0.42, 0.65, 0.34), xf, [BLUE, GREEN, CREAM][k % 3])
		r.box(Vector3(0, 1.08, 1.75), Vector3(0.28, 0.3, 0.28), xf, Color("#e8bf98"))
		r.box(Vector3(0, -0.45, 2.0), Vector3(0.36, 0.7, 0.2), xf, Color("#38425a"))
	_drop = node_of(r.mesh())
	node.add_child(_drop)
	stand(node, p, 0.0, 5.0, 1.0)
	glow(Vector3(p.x, 17.0, p.y), 7.0, Color("#ff7a9a"), 1.4)


func _teacups(p: Vector2) -> void:
	var b := PaperKit.Builder.new(46)
	Folds.lathe(b, Folds.I, [[7.2, -0.2], [7.0, 0.5], [0.0, 0.52]], [PURPLE, Color("#6a6484")], 18)
	for k in 18:
		var a := TAU * k / 18.0
		b.box(Vector3(cos(a) * 7.0, 0.65, sin(a) * 7.0), Vector3(0.3, 0.3, 0.3), Folds.I, [LAMP, Color("#ff9ac0"), Color("#9ae0ff")][k % 3], Color(-1, 0, 0), true)
	var node := node_of(b.mesh())
	_plate = Node3D.new()
	node.add_child(_plate)
	for k in 6:
		var c := PaperKit.Builder.new(47 + k)
		var tint: Color = [Color("#d86a9a"), BLUE, GOLD, GREEN, RED, CREAM][k]
		Folds.lathe(c, Folds.I, [[0.9, 0.55], [1.5, 0.65], [1.5, 0.75], [0.7, 0.8], [1.2, 1.4], [1.35, 1.9], [1.15, 1.9], [0.8, 1.1], [0.0, 1.1]], [CREAM, CREAM, tint, tint, tint.lightened(0.08), CREAM, tint.darkened(0.2), tint.darkened(0.3)], 12, 0.06)
		for q in 3:
			Folds.strut(c, Vector3(1.25 + 0.4 * sin(q * 1.0), 1.7 - q * 0.3, 0), Vector3(1.25 + 0.4 * sin((q + 1) * 1.0), 1.4 - q * 0.3, 0), 0.14, CREAM)
			var at := Vector3(cos(q * 2.1) * 0.6, 1.65, sin(q * 2.1) * 0.6)
			c.box(at, Vector3(0.38, 0.6, 0.32), Folds.I, [GREEN, RED, BLUE][q])
			c.box(at + Vector3(0, 0.45, 0), Vector3(0.27, 0.28, 0.27), Folds.I, Color("#e8bf98"))
		var cup := node_of(c.mesh())
		cup.position = Vector3(cos(TAU * k / 6.0) * 4.6, 0, sin(TAU * k / 6.0) * 4.6)
		_plate.add_child(cup)
		_cups.append(cup)
	stand(node, p, 0.0, 7.5, 0.7)


## A ghost train: crooked house, bats, boards over the windows and a skull for a door.
func _haunted() -> Mesh:
	var b := PaperKit.Builder.new(48)
	b.skin = PaperKit.PLANKS
	var wall := Color("#5a4a78")
	b.box(Vector3(0, 2.6, 0), Vector3(12.0, 5.4, 6.0), Folds.I, wall)
	for k in 12:
		b.box(Vector3(-5.5 + k, 2.6, 3.04), Vector3(0.08, 5.3, 0.06), Folds.I, wall.darkened(0.25))
	for q: Array in [[-4.2, 3.4, 4.6], [4.2, 3.4, 3.4], [0.0, 4.4, 2.4]]:
		var xf := Transform3D(Basis(Vector3.BACK, 0.06 * signf(q[0] + 0.1)), Vector3(q[0], 5.2, 0.4))
		b.box(Vector3(0, float(q[2]) * 0.5, 0), Vector3(q[1], q[2], 3.6), xf, wall.lightened(0.06))
		Folds.hip(b, xf * Folds.at(0, q[2], 0), float(q[1]) + 0.8, 4.4, 3.4, [Color("#3a3352"), Color("#453c60")], 0.0, 5)
		b.box(Vector3(0, float(q[2]) * 0.5, 1.84), Vector3(1.1, 1.5, 0.1), xf, Color("#8aff7a"), Color(-1, 0, 0), true)
		b.box(Vector3(0, float(q[2]) * 0.5, 1.94), Vector3(1.6, 0.2, 0.08), xf * Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0.2, 0, 0)), Color("#8a6a4a"))
	b.skin = PaperKit.BONE
	b.box(Vector3(0, 2.3, 3.2), Vector3(4.6, 4.6, 0.5), Folds.I, Color("#e2d9c6"))      # the skull
	b.skin = PaperKit.PLANKS
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.1, 3.4, 3.5), Vector3(1.1, 1.1, 0.12), Folds.I, Color("#ff4a5a"), Color(-1, 0, 0), true)
		b.box(Vector3(s * 4.2, 2.2, 3.1), Vector3(1.5, 1.7, 0.12), Folds.I, Color("#ffb24a"), Color(-1, 0, 0), true)
		b.box(Vector3(s * 4.2, 2.2, 3.18), Vector3(2.2, 0.24, 0.08), Transform3D(Basis(Vector3.BACK, s * 0.2), Vector3(0, -s * 0.0, 0)), Color("#8a6a4a"))
	b.box(Vector3(0, 1.1, 3.5), Vector3(2.8, 2.2, 0.12), Folds.I, Color("#241f30"))
	for k in 6:
		b.box(Vector3(-1.15 + k * 0.46, 2.05, 3.58), Vector3(0.36, 0.5, 0.1), Folds.I, Color("#f0e8da"))
	for k in 5:      # bats on wires
		var at := Vector3(-5.0 + k * 2.5, 8.6 + 1.6 * sin(k * 2.0), 2.6)
		var c := PaperKit.lin(Color("#2a2438"))
		for s: float in [-1.0, 1.0]:
			b.tri3(at, at + Vector3(s * 1.1, 0.5, 0), at + Vector3(s * 0.6, -0.3, 0), Vector3.BACK, c, c, c)
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["organ", Sfx.loop("fair")], ["crowd", Sfx.loop("crowd")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	_fair.update(delta)
	for fan: SmokeFan in _smokes:
		fan.update(delta)
	for k in _cars.size():
		var t := _clock * (0.42 + 0.05 * (k % 3)) + k * 1.9
		var at := func(u: float) -> Vector3: return Vector3(sin(u * 1.3 + k) * (RINK.size.x * 0.5 - 1.8), 0.3, sin(u * 1.9 + k * 2.0) * (RINK.size.y * 0.5 - 1.6))
		var p: Vector3 = at.call(t)
		var q: Vector3 = at.call(t + 0.05)
		(_cars[k] as Node3D).position = p
		(_cars[k] as Node3D).rotation.y = atan2(q.x - p.x, q.z - p.z)
	if _ship:
		_ship.rotation.z = sin(_clock * 1.15) * 1.05
		var u := fmod(_clock, 11.0)
		_drop.position.y = 1.4 + (smoothstep(0.0, 6.0, u) * 14.0 if u < 7.5 else maxf(14.0 - 11.0 * pow(u - 7.5, 2.0), 0.0) if u < 9.0 else 0.0)
		_plate.rotation.y = _clock * 0.5
		for k in _cups.size():
			_cups[k].rotation.y = -_clock * (1.6 + 0.4 * (k % 3))
	near_sound("organ", car, Vector2(4, 40), 110.0, -13.0, quiet, delta)
	if _sounds.has("crowd"):
		_sounds.crowd.loud = move_toward(_sounds.crowd.loud, -80.0 if quiet else -20.0, delta * 40.0)
