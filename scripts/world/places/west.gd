extends Place
## The Wild West: a main street of false fronts with the road straight through its saloon, a railway to race, a gold mine in the
## red hills, wild horses on the flats and tumbleweed blowing through it all.

const WOODS := [Color("#a98a6a"), Color("#957252"), Color("#b89a7a"), Color("#806048")]
const PAINT := [Color("#a8544a"), Color("#5f8a8c"), Color("#d2b878"), Color("#7f9a78"), Color("#b99078"), Color("#94707f"), Color("#d8ceb4"), Color("#6f86a8")]
const CREAM := Color("#f1e6cc")
const DARK := Color("#4a3428")
const ROCKS := [Color("#a8684a"), Color("#b98362"), Color("#9a5a40"), Color("#c49a76"), Color("#ad7252"), Color("#cfa884")]
const GOLD := Color("#ffc63a")
const MINE := Rect2(-104, 140, 62, 50)
const BUTTES := [[36, 26, 13, 13], [-84, 42, 12, 9], [-52, 126, 13, 12], [110, 126, 18, 17], [40, 122, 14, 10], [-140, 116, 14, 11], [150, 38, 11, 9], [250, 40, 22, 20], [-250, 20, 24, 18], [30, 190, 20, 19], [180, 150, 24, 23], [-180, 226, 20, 18]]
const SIGNS := ["BANK", "HOTEL", "SHERIFF", "GENERAL STORE", "BARBER", "GAZETTE", "BLACKSMITH", "UNDERTAKER"]

var _saloon: Burrow
var _mine: Burrow
var _train: RoadTrain
var _herd: Drove
var _doors: Array = []       # [node, which way it swings, how far it is open, its speed]
var _carts: Array = []       # [node, metres along the rails]
var _weeds: Array = []       # [node, spin, start, from which side, how far across, speed, kicked]
var _sails: Array = []
var _next_weed := 1.0


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 2.6, "ledges": true, "strata": 0.9, "patchy": 0.1, "road": Color("#b59a78"), "loam": Color("#b3956f"), "under": [Color("#9c7458"), Color("#8f684c")], "ends": Color("#9c7458"),
		"wall": [WOODS[1], WOODS[3], WOODS[2]], "kerb": [Color("#b5402f"), CREAM], "rail": "timber", "rail_cols": [WOODS[1], WOODS[3], WOODS[2]], "legs": "timber", "leg_col": Color("#7a5438"),
		"rut": Color("#7a4c2e"), "dust": Color("#e2bd8c"), "line": Color("#f0dfc0"), "props": "keg", "cliff": ["strata", 0.9], "lamp_col": Color("#4a3428"), "lamp_glow": Color("#ffd28a"),
		"paving": {
			"boards": {"cols": [WOODS[1], Color("#b58656"), Color("#966a42")], "long": 0.5, "side": Color("#7a5438"), "grip": 0.97, "card": true},
			"mine": {"cols": [Color("#6b5240"), Color("#5f4838"), Color("#75594a")], "long": 0.9, "side": Color("#4a382c"), "grip": 0.95, "card": true}}}


static func land(p: Vector2, t: Terrain) -> float:
	var rag := t.roll(p) * 0.6 + t.fine(p) * 0.5
	var h := 0.25 + t.roll(p * 0.7) * 1.1
	# The hill with the mine in it.
	var m := (p - Vector2(-74, 170)) / Vector2(44, 34)
	h = maxf(h, 19.0 * (1.0 - smoothstep(0.42, 1.0, m.length() + rag * 0.22)))
	for q: Array in BUTTES:
		var away := p.distance_to(Vector2(q[0], q[1])) - float(q[2]) * (1.0 + rag * 0.45)
		h = maxf(h, float(q[3]) * (1.0 - smoothstep(0.0, 7.0, away)))
	h = maxf(h, smoothstep(22.0, 50.0, t.out(p) + rag * 20.0) * (19.0 + rag * 11.0))
	# Level ground for the town and the railway.
	if t._track.def.has("rails"):
		h = lerpf(-0.02, h, smoothstep(4.6, 9.0, RoadTrain.off(p, t._track.def.rails)))
	return lerpf(0.0, h, smoothstep(0.0, 8.0, maxf(maxf(-46.0 - p.x, p.x - 120.0), maxf(-27.0 - p.y, p.y - 23.0))))


func make() -> void:
	var sands := [Color("#cfb48a"), Color("#d6bd95"), Color("#c8aa7e")]
	ground(_world.sand(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.72:
			return (ROCKS[posmod(int(floorf(h / 1.6)), 6)] as Color).darkened(0.05 * (_rng.randi() % 3))
		if h > 7.0:
			return [Color("#bd9270"), Color("#b58a68"), Color("#c69c7a")][_rng.randi() % 3]
		var c: Color = sands[_rng.randi() % 3]
		return c.lerp(Color("#a9a272"), smoothstep(0.05, 0.4, _track.terrain.roll(p * 1.9)) * 0.6))
	_saloon = Burrow.new()
	add_child(_saloon)
	_saloon.dig(self, _track.def.saloon, {"left": 10.6, "right": 10.6, "tall": 6.0, "each": 4.6, "open": 2.5, "wall": _saloon_wall, "lid": _saloon_lid, "floor": _saloon_floor})
	_saloon_ends()
	_mine = Burrow.new()
	add_child(_mine)
	_mine.dig(self, _track.def.tunnel, {"left": 7.0, "right": 10.4, "tall": 5.8, "each": 4.9, "open": 2.3, "wall": _mine_wall, "lid": _mine_lid, "floor": _mine_floor})
	_mine_ends()
	for k in 5:
		var cart := node_of(_cart(k))
		add_child(cart)
		_carts.append([cart, k * 3.1 + (9.0 if k > 2 else 0.0)])
	_train = RoadTrain.new()
	add_child(_train)
	_train.lay(self, _track.def.rails, Vector2(61, 79))
	var b := PaperKit.Builder.new(3)
	_rail_mouth(b)
	_station(b)
	add(b)
	# What the cars can go through.
	for k in 5:
		for side: float in [-1.0, 1.0]:
			smash.append([["cards", "barrels", "cards", "barrel", "cards"][k], edge(_saloon.from + 3.2 + k * 4.2, side * (5.0 - 0.3 * (k % 2)), 0.0), k * 1.3 + side])
	for q: Array in [[8, 9.2], [40, -9.6], [64, 9.4], [92, -9.0], [-20, 9.6], [-44, -9.3], [100, 9.2]]:
		_loose("barrels" if int(q[0]) % 3 else "crates", Vector2(q[0], q[1]))
	for q: Array in [[142, 87.5], [128, 70.0], [104, 69.6], [30, 70.2], [16, 88.0], [-10, 96.0], [-29, 118.0], [-12, 128.0]]:
		_loose("barrel" if int(q[0]) % 4 else "crates", Vector2(q[0], q[1]))


func _loose(kind: String, p: Vector2) -> void:
	var i := _track.nearest(p)
	if _track.pts[i].distance_to(p) > Track.WIDTH * 0.5 + 0.8:
		smash.append([kind, Vector3(p.x, _track.ground(p), p.y), p.x])


# --- the saloon --------------------------------------------------------------------------------------------------

## Boarded walls with a dado, mirrors and lamps on one side behind the bar, a gallery with rooms along the other.
func _saloon_wall(b: PaperKit.Builder, xf: Transform3D, long: float, k: int, side: float) -> void:
	b.skin = PaperKit.PLANKS
	b.box(Vector3(-0.15, 3.0, 0), Vector3(0.3, 6.0, long), xf, Color("#9c4038") if side > 0.0 else Color("#5f7a5a"))
	b.box(Vector3(0.08, 0.6, 0), Vector3(0.2, 1.2, long), xf, Color("#7a4f32"))
	b.box(Vector3(-0.42, 3.0, 0), Vector3(0.25, 6.0, long), xf, WOODS[2])      # what is seen from outside
	b.skin = PaperKit.CARD
	b.box(Vector3(0.1, 1.24, 0), Vector3(0.3, 0.12, long), xf, Color("#5a3822"))
	b.box(Vector3(0.1, 5.8, 0), Vector3(0.4, 0.4, long), xf, Color("#5a3822"))
	if side > 0.0:
		b.box(Vector3(2.2, 0.62, 0), Vector3(0.9, 1.24, long), xf, Color("#6b3f26"))      # the bar
		b.box(Vector3(2.2, 1.3, 0), Vector3(1.2, 0.12, long), xf, Color("#8a5632"), Color("#a86c3e"))
		b.box(Vector3(2.76, 0.28, 0), Vector3(0.08, 0.08, long), xf, Color("#e2b04a"))
		b.box(Vector3(0.12, 3.1, 0), Vector3(0.12, 2.0, long * 0.72), xf, Color("#e2b04a"))
		b.box(Vector3(0.2, 3.1, 0), Vector3(0.08, 1.8, long * 0.66), xf, Color("#a9c7cf"), Color(-1, 0, 0), true)
		for q in 9:      # bottles along two shelves
			for row in 2:
				var c: Color = [Color("#3f8a5a"), Color("#c4602a"), Color("#e0c070"), Color("#7a3f6a")][(q + row + k) % 4]
				Folds.lathe(b, xf * Folds.at(0.42, 1.7 + row * 0.62, -long * 0.42 + q * long * 0.105), [[0.08, 0.0], [0.08, 0.26], [0.03, 0.34], [0.03, 0.44], [0.0, 0.44]], [c, c.lightened(0.1), c], 6, 0.05)
		for row in 2:
			b.box(Vector3(0.4, 1.66 + row * 0.62, 0), Vector3(0.36, 0.06, long), xf, Color("#5a3822"))
		for q in 2:
			Folds.lathe(b, xf * Folds.at(3.4, 0.0, -1.1 + q * 2.3), [[0.24, 0.0], [0.06, 0.1], [0.06, 0.7], [0.27, 0.74], [0.0, 0.8]], [DARK, Color("#c9ced2"), Color("#a8342c")], 8, 0.05)
		Folds.person(b, xf * Folds.at(1.2, 0, 0.6 * (k % 3) - 0.5, PI * 0.5), CREAM, Color("#33302f"), Folk.SKINS[k % 5], Color(-1, 0, 0), {"pose": ["hold", "wave", "cheer"][k % 3], "hat": "none", "bib": Color("#a8342c")})
		if k % 2 == 0:
			_cowboy(b, xf * Folds.at(3.3, 0.36, -1.1, -PI * 0.5), k, "cheer")
	else:
		b.box(Vector3(1.6, 3.3, 0), Vector3(3.0, 0.16, long), xf, Color("#8a5632"), Color("#a86c3e"))      # the gallery
		b.box(Vector3(3.0, 4.2, 0), Vector3(0.12, 0.1, long), xf, Color("#e2b04a"))
		for q in 9:
			b.box(Vector3(3.0, 3.8, -long * 0.45 + q * long * 0.112), Vector3(0.07, 0.86, 0.07), xf, CREAM)
		b.box(Vector3(3.0, 1.6, long * 0.5 - 0.2), Vector3(0.24, 3.3, 0.24), xf, Color("#6b3f26"))
		Folds.door(b, xf * Folds.at(0.12, 3.4, 0.0, PI * 0.5), 1.0, 1.9, Color("#5a3822"), CREAM)
		if k % 2 == 1:      # an upright piano with its player, a tall clock
			b.box(Vector3(0.9, 0.8, 0), Vector3(0.8, 1.6, 1.9), xf, Color("#5a3020"))
			b.box(Vector3(1.4, 0.86, 0), Vector3(0.5, 0.1, 1.7), xf, Color("#fbf5e8"))
			for q in 8:
				b.box(Vector3(1.34, 0.93, -0.74 + q * 0.21), Vector3(0.3, 0.05, 0.08), xf, Color("#26262c"))
			Folds.person(b, xf * Folds.at(2.2, -0.05, 0, -PI * 0.5), Color("#c98a5a"), Color("#33302f"), Folk.SKINS[2], Color("#2f2a28"), {"pose": "hold", "sit": true, "hat": "top"})
		else:
			_cowboy(b, xf * Folds.at(2.6, 3.4, 0.8, PI * 0.5), k + 3, "cheer")
			Folds.person(b, xf * Folds.at(2.6, 3.4, -0.6, PI * 0.5), Color("#c4405f"), Color("#7a2f4a"), Folk.SKINS[0], Color(-1, 0, 0), {"pose": "wave", "hat": "none"})
	for s: float in [-1.0, 1.0]:
		var at := xf * Vector3(0.5, 2.5, s * long * 0.44)
		Folds.lathe(b, Transform3D(Basis(), at), [[0.09, 0.0], [0.16, 0.1], [0.12, 0.34], [0.0, 0.36]], [Color("#ffe6a8")], 6, 0.0)
	if side > 0.0:
		glow(xf * Vector3(3.0, 3.0, 0), 1.7, Color("#ffcf86"), 1.5)
		lantern(xf * Vector3(3.0, 3.0, 0), 1.8, Color("#ffb860"))


func _cowboy(b: PaperKit.Builder, xf: Transform3D, k: int, pose := "hips") -> void:
	var coat: Color = [Color("#a8442f"), Color("#4f6f8a"), Color("#c9a24a"), Color("#6f8a4f"), Color("#7a5a48"), Color("#d8cbb0")][posmod(k, 6)]
	Folds.person(b, xf, coat, [Color("#4a5570"), Color("#6b4d38"), Color("#3f3a3c")][posmod(k, 3)], Folk.SKINS[posmod(k * 2, 5)], [Color("#8a5f3c"), Color("#3f342e"), Color("#d2b182"), Color("#6b4530")][posmod(k, 4)], {"pose": pose, "hat": "cowboy", "bib": Color("#5a4030") if k % 2 else Color(-1, 0, 0)} if k % 2 else {"pose": pose, "hat": "cowboy"})


func _saloon_lid(b: PaperKit.Builder, wide: float, long: float, k: int) -> void:
	var slats := 9
	for q in slats:      # courses of shingles, up to the ridge
		var x := wide * (q + 0.5) / slats
		var slope := Transform3D(Basis(Vector3.BACK, 0.26), Vector3(x, 0.3 + x * 0.2, 0))
		for c in 5:
			var tone := Color("#7f6656").darkened(0.05 * ((q * 3 + c * 2 + k * 5) % 4))
			b.box(Vector3(0, 0, -long * 0.5 + (c + 0.5) * long / 5.0), Vector3(wide / slats * 1.12, 0.1, long / 5.0 - 0.02), slope, tone, tone.lightened(0.1))
	b.box(Vector3(wide * 0.5, 0.1, 0), Vector3(wide, 0.1, long), Folds.I, Color("#6b5444"))
	b.box(Vector3(wide * 0.5, -0.1, long * 0.5 - 0.15), Vector3(wide, 0.4, 0.3), Folds.I, Color("#5a4234"))      # a beam


func _saloon_floor(b: PaperKit.Builder, xf: Transform3D, long: float, k: int) -> void:
	for s: float in [-1.0, 1.0]:
		b.skin = PaperKit.PLANKS
		b.box(Vector3(s * 8.6, -0.06, 0), Vector3(4.4, 0.16, long), xf, WOODS[1].darkened(0.08 * (k % 2)), Color("#b58656").darkened(0.08 * (k % 2)))
		b.skin = PaperKit.CARD


## The street front with its great sign, its balcony and its swing doors; and a plainer back.
func _saloon_ends() -> void:
	var b := PaperKit.Builder.new(5)
	b.wear = 0.3
	for which in 2:
		var xf := _saloon.mouth(which, 0.2)
		var red := Color("#b5402f") if which == 0 else WOODS[1]
		b.skin = PaperKit.PLANKS
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 9.0, 3.6, 0), Vector3(4.2, 7.2, 0.4), xf, red)
			b.box(Vector3(s * 6.75, 2.7, 0.08), Vector3(0.5, 5.4, 0.6), xf, CREAM)
			b.box(Vector3(s * 11.1, 4.0, 0.08), Vector3(0.5, 8.0, 0.6), xf, CREAM)
		b.box(Vector3(0, 7.1, 0), Vector3(13.8, 2.8, 0.4), xf, red)
		b.skin = PaperKit.CARD
		b.box(Vector3(0, 5.6, 0.12), Vector3(14.0, 0.5, 0.7), xf, CREAM)
		b.box(Vector3(0, 8.6, 0.06), Vector3(23.4, 0.4, 0.8), xf, CREAM)
		if which == 0:      # stepped false front, higher in the middle
			b.box(Vector3(0, 9.9, 0), Vector3(15.0, 2.4, 0.4), xf, red)
			b.box(Vector3(0, 11.2, 0.06), Vector3(15.6, 0.36, 0.8), xf, CREAM)
			b.box(Vector3(0, 11.8, 0), Vector3(7.0, 1.0, 0.4), xf, red)
			b.box(Vector3(0, 12.4, 0.06), Vector3(7.6, 0.3, 0.8), xf, CREAM)
			b.box(Vector3(0, 9.7, 0.3), Vector3(12.4, 2.4, 0.2), xf, Color("#3a2a24"))
			b.box(Vector3(0, 9.7, 0.26), Vector3(12.8, 2.8, 0.2), xf, GOLD)
			Folds.letters(b, xf * Folds.at(0, 9.7, 0.42), "SALOON", 1.9, Color("#ffd86a"), 0.16)
			for k in 11:
				Folds.lathe(b, xf * Folds.at(-6.6 + k * 1.32, 11.4, 0.5), [[0.16, 0.0], [0.16, 0.22], [0.0, 0.3]], [Color("#ffe6a8")], 6, 0.0)
			# the balcony over the doors
			b.box(Vector3(0, 5.9, 1.4), Vector3(22.0, 0.2, 2.6), xf, Color("#8a5632"), Color("#a86c3e"))
			b.box(Vector3(0, 6.9, 2.6), Vector3(22.0, 0.12, 0.14), xf, CREAM)
			for k in 32:
				b.box(Vector3(-10.9 + k * 0.703, 6.4, 2.6), Vector3(0.08, 0.9, 0.08), xf, CREAM)
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * 10.8, 2.9, 2.6), Vector3(0.3, 6.0, 0.3), xf, CREAM)
				b.box(Vector3(s * 7.2, 2.9, 2.6), Vector3(0.3, 6.0, 0.3), xf, CREAM)
				for x: float in [8.0, 10.2]:
					Folds.window(b, xf * Folds.at(s * (x - 0.1), 7.3, 0.2), 1.1, 1.4, CREAM, true, Color("#3f6b52"))
				Folds.window(b, xf * Folds.at(s * 9.0, 2.4, 0.2), 2.0, 2.2, CREAM, true)
			for k in 5:
				if k % 2:
					_cowboy(b, xf * Folds.at(-8.0 + k * 4.0, 6.0, 1.7), k, "cheer")
				else:
					Folds.person(b, xf * Folds.at(-8.0 + k * 4.0, 6.0, 1.7), [Color("#c4405f"), Color("#3f7a8a"), Color("#d8a03a")][k / 2], Color("#7a2f4a"), Folk.SKINS[k % 5], Color(-1, 0, 0), {"pose": "wave", "hat": "sun"})
			Folds.bunting(b, xf * Vector3(-10.8, 6.9, 2.75), xf * Vector3(0, 6.9, 2.75), 0.7, 14, [Color("#c4302b"), CREAM, Color("#2f5f9a")])
			Folds.bunting(b, xf * Vector3(0, 6.9, 2.75), xf * Vector3(10.8, 6.9, 2.75), 0.7, 14, [Color("#c4302b"), CREAM, Color("#2f5f9a")])
		else:
			Folds.letters(b, xf * Folds.at(0, 7.2, 0.22), "HOWDY & GOODBYE", 0.95, CREAM, 0.1)
	add(b)
	# Swing doors, which every car sends flying.
	for which in 2:
		for s: float in [-1.0, 1.0]:
			var d := PaperKit.Builder.new(8)
			d.wear = 0.3
			d.box(Vector3(-s * 1.75, 0, 0), Vector3(3.5, 2.3, 0.12), Folds.I, Color("#8a5632"))
			for k in 9:
				d.box(Vector3(-s * 1.75, -0.85 + k * 0.21, 0), Vector3(3.0, 0.1, 0.2), Folds.I, WOODS[2])
			for x: float in [0.12, 3.38]:
				d.box(Vector3(-s * x, 0.05, 0), Vector3(0.24, 2.6, 0.2), Folds.I, Color("#6b3f26"))
			var node := node_of(d.mesh())
			var xf := _saloon.mouth(which, 0.2) * Folds.at(s * 6.4, 2.3, 0)
			node.transform = xf
			add_child(node)
			_doors.append([node, xf.basis, s, 0.0, 0.0, which])


# --- the mine ----------------------------------------------------------------------------------------------------

## Rough rock with seams of gold in it, pit props and hanging lanterns.
func _mine_wall(b: PaperKit.Builder, xf: Transform3D, long: float, k: int, _side: float) -> void:
	b.skin = PaperKit.ROCK
	var cols := [Color("#7a4f3c"), Color("#6b4334"), Color("#875a45")]
	for q in 3:
		var z := -long * 0.5 + q * long / 3.0
		var knee0 := 0.25 + 0.5 * absf(sin((k * 3 + q) * 2.3))
		var knee1 := 0.25 + 0.5 * absf(sin((k * 3 + q + 1) * 2.3))
		var pts := [[0.0, -0.4], [knee0, 1.7], [knee0 * 0.5, 3.7], [-0.4, 6.2]]
		var next := [[0.0, -0.4], [knee1, 1.7], [knee1 * 0.5, 3.7], [-0.4, 6.2]]
		for r in 3:
			var a := xf * Vector3(pts[r][0], pts[r][1], z)
			var c := xf * Vector3(next[r][0], next[r][1], z + long / 3.0)
			var d := xf * Vector3(next[r + 1][0], next[r + 1][1], z + long / 3.0)
			var e := xf * Vector3(pts[r + 1][0], pts[r + 1][1], z)
			var n := (c - a).cross(e - a).normalized()
			if n.dot(xf.basis.x) < 0.0:
				n = -n
			b.quad(a, c, d, e, n, PaperKit.lin(cols[(k + q + r) % 3]))
	b.skin = PaperKit.CARD
	for q in 4:      # gold in the rock
		Folds.lathe(b, xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.35, 0.8 + 1.1 * q * 0.8, -long * 0.3 + 0.9 * ((q * 7 + k * 3) % 5) * 0.5)), [[0.24, 0.0], [0.16, 0.2], [0.0, 0.3]], [GOLD, Color("#ffe27a")], 5, 0.15)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0.75, 2.75, long * 0.5 - 0.3), Vector3(0.42, 5.9, 0.42), xf, WOODS[3])
	Folds.strut(b, xf * Vector3(0.75, 4.3, long * 0.5 - 0.3), xf * Vector3(2.0, 5.65, long * 0.5 - 0.3), 0.3, Color("#7a5438"))
	b.skin = PaperKit.CARD
	var at := xf * Vector3(1.25, 3.5, long * 0.5 - 0.3)
	Folds.strut(b, at + Vector3(0, 0.5, 0), at + Vector3(0, 1.4, 0), 0.05, Color("#33302f"))
	b.box(at, Vector3(0.36, 0.5, 0.36), Folds.I, Color("#ffd98a"), Color(-1, 0, 0), true)
	b.box(at + Vector3(0, 0.34, 0), Vector3(0.5, 0.14, 0.5), Folds.I, Color("#33302f"))
	b.box(at - Vector3(0, 0.3, 0), Vector3(0.46, 0.12, 0.46), Folds.I, Color("#33302f"))
	glow(at, 1.5, Color("#ffb454"), 2.0)
	lantern(at, 2.6, Color("#ffa040"))


func _mine_lid(b: PaperKit.Builder, wide: float, long: float, k: int) -> void:
	# The red hill goes on over the road, in ledges like the buttes: flat on top, broken off steeply toward the outside.
	var steps := 5
	var down := 4
	var ledge := func(q: int, r: int) -> float:      # where ledge q breaks off; the ends of every panel agree
		if q >= steps:
			return wide + 0.02
		var far := -0.7 + (wide + 0.2) * pow(q / float(steps), 1.25)
		return far + (0.0 if r == 0 or r == down else 0.42 * sin(q * 2.3 + r * 2.9 + k * 2.1))
	var high := func(q: int) -> float: return 0.0 if q < 0 else 0.55 + 2.5 * sin(minf((q + 0.6) / steps, 1.0) * PI * 0.5)
	b.skin = PaperKit.SANDSTONE
	for q in steps:
		var y0: float = high.call(q - 1)
		var y1: float = high.call(q)
		var lie := PaperKit.lin((ROCKS[5] as Color).lerp(ROCKS[3], 0.35 * (q % 2)))
		var tone := PaperKit.lin(ROCKS[[2, 0, 4, 1, 0][q]])
		for r in down:
			var z0 := -long * 0.5 + long * r / down
			var z1 := -long * 0.5 + long * (r + 1) / down
			var a := Vector3(ledge.call(q, r), 0, z0)
			var c := Vector3(ledge.call(q, r + 1), 0, z1)
			var foot := Vector3(-0.16, y0, 0)
			var lip := Vector3(0, y1 - 0.16, 0)
			var out := Vector3(-(c.z - a.z), 0.25, c.x - a.x).normalized()
			b.quad(a + foot, c + foot, c + lip, a + lip, out, tone)
			var over := Vector3(-0.1, y1 - 0.16, 0)      # a harder layer sticks out at the top of every ledge
			b.quad(a + over, c + over, c + over + Vector3(0, 0.16, 0), a + over + Vector3(0, 0.16, 0), out, lie)
			var e := Vector3(ledge.call(q + 1, r) + 0.05, y1, z0)
			var g := Vector3(ledge.call(q + 1, r + 1) + 0.05, y1, z1)
			b.quad(a + over + Vector3(0, 0.16, 0), c + over + Vector3(0, 0.16, 0), g, e, Vector3.UP, lie)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(wide * 0.5 - 0.2, 0.3, 0), Vector3(wide + 0.6, 0.12, long), Folds.I, Color("#4f3c32"))
	b.box(Vector3(wide * 0.5, 0.05, long * 0.5 - 0.3), Vector3(wide, 0.42, 0.42), Folds.I, WOODS[3])
	if k == 1:
		Folds.hewn(b, 77, Vector3(1.0, 1.0, 0.8), [-0.4, 0.1, 0.6, 1.1, PI * 0.5], [ROCKS[5], ROCKS[3]], ROCKS, PaperKit.SANDSTONE)
	b.skin = PaperKit.CARD


## A narrow railway along the wide side of the road.
func _mine_floor(b: PaperKit.Builder, xf: Transform3D, long: float, k: int) -> void:
	b.box(Vector3(-8.2, -0.12, 0), Vector3(4.6, 0.2, long), xf, Color("#5f4838").darkened(0.06 * (k % 2)))
	for q in 5:
		b.box(Vector3(-8.0, 0.03, -long * 0.4 + q * long * 0.2), Vector3(1.7, 0.1, 0.24), xf, Color("#7a5438"))
	for s: float in [-0.5, 0.5]:
		b.box(Vector3(-8.0 + s, 0.13, 0), Vector3(0.1, 0.12, long), xf, Color("#b9b2a8"))


func _cart(k: int) -> Mesh:
	var b := PaperKit.Builder.new(120 + k)
	b.wear = 0.7
	b.prism(PackedVector2Array([Vector2(-1.15, 1.35), Vector2(1.15, 1.35), Vector2(0.85, 0.45), Vector2(-0.85, 0.45)]), -0.62, 0.62, Folds.I, Color("#6d747b"))
	b.box(Vector3(0, 1.36, 0), Vector3(1.4, 0.1, 2.4), Folds.I, Color("#8a5a3a"))
	b.box(Vector3(0, 0.42, 0), Vector3(0.9, 0.16, 1.9), Folds.I, Color("#4a4a52"))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.6, 0.6]:
			Folds.lathe(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.52, 0.42, z)), [[0.0, 0.06], [0.24, 0.06], [0.24, -0.06], [0.0, -0.06]], [Color("#3a3a42"), Color("#8d9298")], 8, 0.05)
	b.wear = 0.0
	for q in 8:
		Folds.lathe(b, Folds.at(-0.3 + 0.3 * (q % 3), 1.36, -0.8 + 0.23 * q, q), [[0.3, 0.0], [0.24, 0.22], [0.0, 0.36]], [GOLD if (q + k) % 2 else Color("#8a6a4c"), Color("#ffe27a") if (q + k) % 2 else Color("#a08060")], 5, 0.14)
	if k == 1:
		_cowboy(b, Folds.at(0, 0.75, 0.75), 2, "cheer")
	return b.mesh()


## Timbered mouths with the name over the one the traffic comes in by.
func _mine_ends() -> void:
	var b := PaperKit.Builder.new(6)
	for which in 2:
		var xf := _mine.mouth(which, 0.3)
		var flip := -1.0 if which == 0 else 1.0      # the rails are on the same side of the hill at both ends
		b.skin = PaperKit.PLANKS
		for x: float in [flip * 6.9, -flip * 10.2]:
			b.box(Vector3(x, 3.0, 0), Vector3(0.9, 7.0, 0.9), xf, WOODS[1])
			Folds.strut(b, xf * Vector3(x, 4.2, 0), xf * Vector3(x - signf(x) * 2.2, 6.3, 0), 0.5, WOODS[3])
		b.box(Vector3(-flip * 1.65, 6.6, 0), Vector3(19.4, 1.0, 1.0), xf, WOODS[3])
		b.box(Vector3(-flip * 1.65, 7.6, 0.1), Vector3(17.0, 0.8, 0.7), xf, WOODS[1])
		b.skin = PaperKit.ROCK
		for k in 9:      # rock piled round it
			var a := PI * (k + 0.5) / 9.0
			var tall := 3.4 + 1.2 * absf(sin(k * 1.9 + which))
			Folds.crag(b, xf * Folds.at(-flip * 1.65 + cos(a) * 12.0, sin(a) * 9.0 - 1.4, -1.6, k * 1.3), Vector3(4.6, tall, 3.6), [ROCKS[4], ROCKS[0], ROCKS[1]], ROCKS[3], 60 + k + which * 9)
		b.skin = PaperKit.CARD
		if which == 0:
			b.box(Vector3(1.6, 9.2, 0.6), Vector3(12.0, 1.9, 0.24), xf, Color("#3a2a24"), GOLD)
			Folds.letters(b, xf * Folds.at(1.6, 9.2, 0.74), "GOLD MINE", 1.35, GOLD, 0.12)
		else:
			b.box(Vector3(-1.6, 9.2, 0.6), Vector3(10.0, 1.6, 0.24), xf, Color("#e2c79a"), DARK)
			Folds.letters(b, xf * Folds.at(-1.6, 9.2, 0.74), "MIND THE GAP", 0.95, Color("#8a2f24"), 0.1)
	add(b)


# --- the railway -------------------------------------------------------------------------------------------------

func _rail_mouth(b: PaperKit.Builder) -> void:
	var line: Array = _track.def.rails
	var end := Vector2(line[-1][0], line[-1][1])
	var way := (Vector2(line[-2][0], line[-2][1]) - end).normalized()
	var xf := Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), Vector3(end.x + way.x * 2.0, 0, end.y + way.y * 2.0))
	b.box(Vector3(0, 2.6, -0.2), Vector3(4.6, 5.4, 0.2), xf, Color("#2a1f1c"))
	b.skin = PaperKit.STONE
	for k in 9:
		var a := PI * k / 8.0
		b.box(Vector3(cos(a) * 3.0, 2.8 + sin(a) * 2.9, 0.2), Vector3(1.1, 1.3, 1.4), xf, Color("#c9a47c") if k % 2 else Color("#b8916a"))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 3.0, 1.4, 0.2), Vector3(1.3, 3.0, 1.4), xf, Color("#c9a47c"))
		b.box(Vector3(s * 5.2, 2.6, -0.8), Vector3(3.6, 6.0, 2.0), xf, ROCKS[1])
	b.box(Vector3(0, 7.4, -0.8), Vector3(9.0, 3.0, 2.4), xf, ROCKS[0])
	b.skin = PaperKit.CARD


## A platform, a little station house, a water crane and people waving at the train.
func _station(b: PaperKit.Builder) -> void:
	b.wear = 0.3
	b.skin = PaperKit.PLANKS
	b.box(Vector3(150, 0.3, 99.0), Vector3(30, 0.9, 5.4), Folds.I, WOODS[3], Color("#b58656"))
	b.skin = PaperKit.CARD
	var xf := Folds.at(150, 0.7, 103.6, PI)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.8, 0), Vector3(12, 3.8, 4.4), xf, Color("#c9803f"))
	b.skin = PaperKit.CARD
	Folds.gable(b, xf * Folds.at(0, 3.6, 0), 13.0, 6.4, 2.0, [Color("#6f5a50"), Color("#7d675b"), Color("#64514a")], 0.8, 5, CREAM)
	b.box(Vector3(0, 4.1, 3.0), Vector3(7.4, 1.0, 0.16), xf, Color("#3a2a24"), CREAM)
	Folds.letters(b, xf * Folds.at(0, 4.1, 3.12), "DUSTY GULCH", 0.72, CREAM, 0.06)
	for x: float in [-4.2, 4.2]:
		Folds.window(b, xf * Folds.at(x, 1.8, 2.2), 1.3, 1.5, CREAM, true, Color("#5f8a8c"))
	Folds.door(b, xf * Folds.at(0, 0, 2.2), 1.4, 2.4, Color("#5f8a8c"), CREAM)
	for k in 7:
		_cowboy(b, Folds.at(139.0 + k * 3.6, 0.75, 98.0 + 0.6 * (k % 2), PI), k + 1, ["wave", "cheer", "point", "wave"][k % 4])
	for k in 3:
		b.box(Vector3(137.5 + k * 1.1, 1.15, 100.6), Vector3(0.9, 0.8, 0.7), Folds.I, [Color("#a5533f"), Color("#5f8a8c"), Color("#8a5f42")][k])
	var w := Folds.at(118, 0, 99.4)      # the tank the engines drink from
	b.skin = PaperKit.PLANKS
	Folds.lathe(b, w * Folds.at(0, 5.0, 0), [[2.2, 0.0], [2.3, 3.2], [2.5, 3.2], [0.0, 4.8]], [WOODS[1], Color("#5a4a42"), Color("#7a4f3c")], 12, 0.08)
	b.skin = PaperKit.CARD
	for y: float in [5.4, 6.4, 7.6]:
		Folds.lathe(b, w * Folds.at(0, y, 0), [[2.34, 0.0], [2.34, 0.16]], [Color("#4a4a52")], 12, 0.0)
	for k in 4:
		var a := TAU * k / 4.0 + 0.78
		Folds.strut(b, w * Vector3(cos(a) * 2.2, -0.2, sin(a) * 2.2), w * Vector3(cos(a) * 1.7, 5.0, sin(a) * 1.7), 0.32, Color("#7a5438"))
		Folds.strut(b, w * Vector3(cos(a) * 2.1, 0.6, sin(a) * 2.1), w * Vector3(cos(a + PI * 0.5) * 1.8, 4.4, sin(a + PI * 0.5) * 1.8), 0.14, Color("#7a5438"))
	Folds.strut(b, w * Vector3(0, 5.4, -2.2), w * Vector3(0, 4.7, -5.0), 0.34, Color("#6d747b"))


# --- the town ----------------------------------------------------------------------------------------------------

## A shop with a false front, a boardwalk under a porch, and its trade painted across the top.
func shop(k: int) -> Mesh:
	var b := PaperKit.Builder.new(200 + k)
	b.wear = 0.45
	var paint: Color = PAINT[k % 8]
	var w := 9.6 + 0.8 * (k % 3)
	var tall := 6.6 + 0.9 * (k % 2)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 2.6, -4.0), Vector3(w - 0.4, 5.6, 7.6), Folds.I, paint.lerp(WOODS[k % 4], 0.6))
	b.box(Vector3(0, tall * 0.5, 0), Vector3(w, tall, 0.4), Folds.I, paint)
	b.skin = PaperKit.CARD
	match k % 4:      # the shape along the top
		0:
			b.box(Vector3(0, tall + 0.5, 0), Vector3(w * 0.6, 1.1, 0.4), Folds.I, paint)
			b.box(Vector3(0, tall + 1.15, 0.05), Vector3(w * 0.66, 0.26, 0.7), Folds.I, CREAM)
		1:
			var c := PaperKit.lin(paint)
			for z: float in [0.2, -0.2]:
				b.tri3(Vector3(-w * 0.5, tall, z), Vector3(w * 0.5, tall, z), Vector3(0, tall + 1.9, z), Vector3(0, 0, signf(z)), c, c, c)
			for s: float in [-1.0, 1.0]:
				Folds.strut(b, Vector3(s * w * 0.52, tall, 0.1), Vector3(0, tall + 2.0, 0.1), 0.3, CREAM)
		2:
			Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, tall, -0.2)), [[0.0, 0.4], [w * 0.26, 0.4], [w * 0.26, 0.0], [0.0, 0.0]], [paint, CREAM, paint], 18, 0.0)
	b.box(Vector3(0, tall, 0.06), Vector3(w + 0.4, 0.3, 0.8), Folds.I, CREAM)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * w * 0.5, tall * 0.5, 0.06), Vector3(0.34, tall, 0.6), Folds.I, CREAM)
	b.box(Vector3(0, tall - 1.05, 0.24), Vector3(w * 0.86, 1.4, 0.14), Folds.I, CREAM if k % 2 else Color("#3a2a24"))
	var text: String = SIGNS[k % 8]
	Folds.letters(b, Folds.at(0, tall - 1.05, 0.34), text, minf(0.98, w * 0.86 / (text.length() * 0.8)), Color("#8a2f24") if k % 2 else Color("#ffd86a"), 0.08)
	# the boardwalk and its porch
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 0.12, 1.4), Vector3(w, 0.34, 2.8), Folds.I, WOODS[1], WOODS[(k + 2) % 4])
	b.box(Vector3(0, 3.6, 1.5), Vector3(w + 0.3, 0.16, 3.0), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.1, -0.4)), WOODS[3], WOODS[k % 4].lightened(0.06))
	b.skin = PaperKit.CARD
	for q in 4:
		b.box(Vector3(-w * 0.46 + q * w * 0.306, 1.85, 2.6), Vector3(0.2, 3.3, 0.2), Folds.I, CREAM)
	Folds.door(b, Folds.at(0, 0.3, 0.2), 1.5, 2.4, paint.darkened(0.45), CREAM)
	for s: float in [-1.0, 1.0]:
		Folds.window(b, Folds.at(s * w * 0.31, 1.9, 0.2), 1.9, 1.7, CREAM, true)
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.2, -5.6]:
			Folds.window(b, Folds.at(s * (w * 0.5 - 0.2), 2.2, z, s * PI * 0.5), 1.0, 1.4, CREAM, z < -3.0, paint.darkened(0.3))
	Folds.gable(b, Folds.at(0, 5.2, -4.2), w - 0.2, 7.6, 1.3, [Color("#7d675b"), Color("#6f5a50"), Color("#8a7365")], 0.3, 5, paint.lerp(WOODS[k % 4], 0.6))
	b.box(Vector3(w * 0.28, 6.6, -5.4), Vector3(0.8, 2.2, 0.8), Folds.I, Color("#9a5a48"))
	b.hearths.append([Vector3(w * 0.28, 7.8, -5.4), 0.6])
	match k % 8:      # what goes on outside
		0:
			_cowboy(b, Folds.at(-2.9, 0.3, 1.7, 0.3), 1, "folded")
			b.box(Vector3(2.8, 0.75, 1.0), Vector3(1.0, 0.9, 0.8), Folds.I, Color("#4a5a52"), GOLD)
		1:
			for q in 2:
				Folds.lathe(b, Folds.at(-3.2 + q * 6.4, 0.3, 1.0), [[0.4, 0.0], [0.5, 0.5], [0.0, 0.5]], [Color("#7a4f3c"), DARK], 8)
				Folds.lathe(b, Folds.at(-3.2 + q * 6.4, 0.8, 1.0), [[0.5, 0.0], [0.62, 0.5], [0.0, 1.1]], [Color("#7f9a4f"), Color("#98b060")], 7, 0.14)
			Folds.person(b, Folds.at(2.2, 0.3, 1.8, -0.2), Color("#c4405f"), Color("#7a2f4a"), Folk.SKINS[0], CREAM, {"pose": "wave", "hat": "sun"})
		2:
			_cowboy(b, Folds.at(2.7, 0.3, 1.8, -0.3), 2, "hips")
			for q in 6:
				b.box(Vector3(-w * 0.31 - 0.75 + q * 0.3, 1.9, 0.36), Vector3(0.09, 1.7, 0.09), Folds.I, Color("#4a4a52"))
			b.box(Vector3(-2.6, 0.9, 1.5), Vector3(0.6, 0.1, 0.6), Folds.I, WOODS[0])
		3, 6:
			for q in 5:
				b.box(Vector3(-3.6 + q * 0.95, 0.7 + 0.35 * (q % 2), 1.2), Vector3(0.8, 0.75 + 0.3 * (q % 2), 0.8), Folds.I, WOODS[(q + 1) % 4])
				Folds.lathe(b, Folds.at(-3.6 + q * 0.95, 1.1 + 0.5 * (q % 2), 1.2, q), [[0.3, 0.0], [0.26, 0.2], [0.0, 0.34]], [[Color("#d8602f"), Color("#7f9a4f"), Color("#e2b93a")][q % 3]], 6, 0.12)
			_cowboy(b, Folds.at(2.6, 0.3, 1.9, 0.2), 4, "chat")
		4:
			for q in 7:      # the barber's pole
				Folds.lathe(b, Folds.at(2.6, 0.5 + q * 0.32, 2.3), [[0.17, 0.0], [0.17, 0.32]], [[Color("#c4302b"), Color("#f8f4ea"), Color("#2f5f9a"), Color("#f8f4ea")][q % 4]], 8, 0.0)
			Folds.lathe(b, Folds.at(2.6, 2.74, 2.3), [[0.24, 0.0], [0.0, 0.34]], [GOLD], 8)
		7:
			b.box(Vector3(-3.0, 0.75, 1.2), Vector3(0.9, 0.6, 2.1), Folds.at(0, 0, 0, 0.0), Color("#5a3822"), Color("#6b4530"))
			Folds.person(b, Folds.at(2.4, 0.3, 1.8), Color("#33302f"), Color("#33302f"), Folk.SKINS[4], Color("#26262c"), {"pose": "folded", "hat": "top"})
	return b.mesh()


## The old mission: thick plastered walls gone pink with dust, a wall of bells for a front and a tiled dome over the altar.
func church() -> Mesh:
	var b := PaperKit.Builder.new(230)
	b.wear = 0.5
	var wall := Color("#efe2c8")
	var trim := Color("#cf9a6c")
	var tiles := [Color("#b8603e"), Color("#a5523a"), Color("#c4704a"), Color("#ad5a40")]
	b.skin = PaperKit.SANDSTONE
	b.box(Vector3(0, 0.1, -3.6), Vector3(10.6, 0.9, 17.6), Folds.I, trim.darkened(0.12), trim)
	for q in 3:
		b.box(Vector3(0, 0.28 - q * 0.17, 5.4 + q * 0.45), Vector3(4.4 + q * 0.7, 0.3, 0.6), Folds.I, trim.darkened(0.05 * q), trim.lightened(0.06))
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 3.4, -4.6), Vector3(8.0, 6.0, 13.0), Folds.I, wall)
	b.box(Vector3(0, 1.0, -4.6), Vector3(8.16, 1.1, 13.1), Folds.I, Color("#c98a68"))      # a painted dado
	for s: float in [-1.0, 1.0]:
		for k in 4:      # buttresses
			var z := -9.9 + k * 3.55
			b.box(Vector3(s * 4.4, 2.2, z), Vector3(1.1, 4.0, 1.0), Folds.I, wall.darkened(0.05), wall)
			b.quad(Vector3(s * 4.95, 4.2, z - 0.5), Vector3(s * 4.95, 4.2, z + 0.5), Vector3(s * 4.0, 5.6, z + 0.5), Vector3(s * 4.0, 5.6, z - 0.5), Vector3(s * 0.8, 0.55, 0), PaperKit.lin(wall, 1.0))
			if k < 3:
				var side := Folds.at(s * 4.0, 0.0, z + 1.78, s * PI * 0.5)
				b.skin = PaperKit.SANDSTONE
				Folds.voussoirs(b, side, 1.1, 3.9, 0.06, trim, 0.26, 7)
				b.box(Vector3(0, 2.62, 0.08), Vector3(1.7, 0.2, 0.34), side, trim)
				b.skin = PaperKit.PLANKS
				b.box(Vector3(0, 3.55, 0.03), Vector3(1.1, 1.7, 0.1), side, Color("#ffd98a"), Color(-1, 0, 0), true)
				for q in 3:
					b.box(Vector3(-0.36 + q * 0.36, 3.55, 0.1), Vector3(0.08, 1.8, 0.08), side, Color("#5a3f2c"))
				b.skin = PaperKit.PLASTER
	Folds.gable(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 6.3, -4.9)), 12.6, 8.2, 2.3, tiles, 0.42, 6, wall)
	# The dome, on a drum with little windows.
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, Folds.at(0, 6.2, -8.0), [[3.0, 0.0], [3.0, 2.7]], [wall], 12, 0.0)
	b.skin = PaperKit.SANDSTONE
	Folds.lathe(b, Folds.at(0, 8.8, -8.0), [[3.0, 0.0], [3.3, 0.1], [3.3, 0.4], [2.9, 0.4]], [trim, trim, trim.lightened(0.05)], 12, 0.0)
	b.skin = PaperKit.TILES
	Folds.lathe(b, Folds.at(0, 9.2, -8.0), [[2.9, 0.0], [2.7, 0.95], [2.15, 1.85], [1.3, 2.5], [0.5, 2.8]], [Color("#4f8a94"), Color("#5f9aa0"), Color("#47808c"), Color("#5f9aa0")], 12, 0.03)
	b.skin = PaperKit.PLASTER
	Folds.lathe(b, Folds.at(0, 11.9, -8.0), [[0.55, 0.0], [0.55, 0.9], [0.75, 0.95], [0.0, 1.7]], [wall, trim, Color("#4f8a94")], 8, 0.0)
	for k in 6:
		var a := TAU * k / 6.0
		b.box(Vector3.ZERO, Vector3(0.7, 1.3, 0.2), Folds.at(sin(a) * 2.95, 7.7, -8.0 + cos(a) * 2.95, a), Color("#ffd98a"), Color(-1, 0, 0), true)
	# The front: a wall with three bells in it, stepped and scrolled up to a cross.
	b.skin = PaperKit.PLASTER
	var front := Folds.at(0, 0.5, 3.0)
	Folds.arch(b, front, 10.0, 6.6, 1.5, 2.3, 2.7, wall, wall.darkened(0.15))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 2.7, 8.2, 0), Vector3(3.6, 3.2, 1.3), front, wall)
		Folds.arch(b, front * Folds.at(s * 1.7, 9.8, 0), 3.4, 3.2, 1.1, 1.5, 1.6, wall, wall.darkened(0.2))
		for q in 5:      # scrolls on the shoulders
			var t := (q + 0.5) / 5.0
			b.box(Vector3(s * (4.95 - 1.45 * t), 6.6 + 3.2 * t * t * 0.5, 0), Vector3(0.32, 3.2 * t * t + 0.1, 1.2), front, wall.darkened(0.03 * (q % 2)))
	b.box(Vector3(0, 8.2, 0), Vector3(1.9, 3.2, 1.0), front, wall.darkened(0.06))
	Folds.arch(b, front * Folds.at(0, 13.0, 0), 3.4, 2.9, 1.0, 1.4, 1.35, wall, wall.darkened(0.2))
	b.skin = PaperKit.SANDSTONE
	for q: Array in [[6.6, 10.4, 1.9], [9.8, 7.2, 1.6], [13.0, 6.9, 1.5], [15.9, 3.9, 1.4]]:
		b.box(Vector3(0, q[0], 0), Vector3(q[1], 0.32, q[2]), front, trim, trim.lightened(0.08))
	b.box(Vector3(0, 16.3, 0), Vector3(2.4, 0.5, 1.1), front, trim)
	b.box(Vector3(0, 16.75, 0), Vector3(1.3, 0.5, 1.0), front, trim)
	Folds.voussoirs(b, front, 2.3, 2.7, 0.8, trim, 0.42, 9)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.36, 1.35, 0.8), Vector3(0.42, 2.7, 0.2), front, trim)
		b.box(Vector3(s * 4.75, 3.3, 0.1), Vector3(0.7, 6.6, 1.6), front, trim.lightened(0.1))
		Folds.voussoirs(b, front * Folds.at(s * 1.7, 9.8, 0), 1.5, 1.6, 0.56, trim, 0.26, 7)
		Folds.lathe(b, front * Folds.at(s * 4.75, 6.8, 0), [[0.42, 0.0], [0.5, 0.5], [0.24, 0.8], [0.0, 1.5]], [trim, trim.lightened(0.1), trim], 8, 0.0)
	Folds.voussoirs(b, front * Folds.at(0, 13.0, 0), 1.4, 1.35, 0.52, trim, 0.26, 7)
	Folds.lathe(b, front * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 8.2, 0.5)), [[0.8, 0.0], [0.8, 0.3], [1.15, 0.3], [1.15, 0.0]], [trim.darkened(0.2), trim, trim], 12, 0.0)
	b.skin = PaperKit.CARD
	Folds.lathe(b, front * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 8.2, 0.5)), [[0.8, 0.08], [0.0, 0.08]], [Color("#ffd98a")], 12, 0.0)
	var bell := func(p: Vector3) -> void:
		b.skin = PaperKit.PLANKS
		b.box(p + Vector3(0, 0.62, 0), Vector3(1.7, 0.2, 0.24), front, WOODS[3])
		b.skin = PaperKit.CARD
		Folds.lathe(b, front * Transform3D(Basis(), p), [[0.52, -0.62], [0.42, -0.4], [0.32, 0.1], [0.22, 0.4], [0.0, 0.5]], [Color("#c98f3a"), Color("#d8a24a"), Color("#b8812f"), Color("#d8a24a")], 11, 0.0)
	bell.call(Vector3(-1.7, 11.3, 0))
	bell.call(Vector3(1.7, 11.3, 0))
	bell.call(Vector3(0, 14.3, 0))
	b.box(Vector3(0, 18.0, 0), Vector3(0.2, 2.2, 0.2), front, Color("#5a4a40"))
	b.box(Vector3(0, 18.3, 0), Vector3(1.2, 0.2, 0.2), front, Color("#5a4a40"))
	b.skin = PaperKit.PLANKS
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 0.57, 1.75, 0.1), Vector3(1.12, 3.5, 0.18), front, Color("#7a4a33"))
		for q in 3:
			b.box(Vector3(s * 0.57, 0.7 + q * 1.0, 0.24), Vector3(1.0, 0.12, 0.1), front, Color("#4a3428"))
	return b.mesh()


## A canvas-topped wagon with its team in front.
func wagon(k: int) -> Node3D:
	var b := PaperKit.Builder.new(240 + k)
	b.wear = 0.5
	b.skin = PaperKit.PLANKS
	b.prism(PackedVector2Array([Vector2(2.4, 2.0), Vector2(1.9, 0.95), Vector2(-1.9, 0.95), Vector2(-2.4, 2.0)]), -0.95, 0.95, Folds.I, [Color("#5f8a8c"), Color("#a5533f"), Color("#7f9a68")][k % 3])
	b.skin = PaperKit.CANVAS
	for q in 4:      # hoops of canvas
		var z := -2.4 + q * 1.2
		for r in 8:
			var a := PI * r / 8.0
			var c := PI * (r + 1) / 8.0
			var out: float = 0.2 * absf(q - 1.5)
			var p := func(t: float, zz: float, more: float) -> Vector3: return Vector3(cos(t) * (1.15 + more * 0.5), 2.0 + sin(t) * (1.7 + more), zz)
			var far := 0.2 * absf(q - 0.5)
			b.quad(p.call(a, z, out), p.call(c, z, out), p.call(c, z + 1.2, far), p.call(a, z + 1.2, far), Vector3(cos((a + c) * 0.5), sin((a + c) * 0.5), 0), PaperKit.lin(Color("#f4ecd8") if (q + r) % 2 else Color("#e6dcc4")))
	b.skin = PaperKit.CARD
	for z: float in [-1.6, 1.6]:
		var r := 0.95 if z < 0.0 else 0.78
		for s: float in [-1.0, 1.0]:
			var hub := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 1.2, r, z))
			Folds.lathe(b, hub, [[r - 0.14, 0.07], [r, 0.07], [r, -0.07], [r - 0.14, -0.07]], [WOODS[2], Color("#4a4a52"), WOODS[2]], 14, 0.03)
			for q in 8:
				b.box(Vector3(0, r * 0.5, 0), Vector3(0.09, r * 0.92, 0.1), Transform3D(Basis(Vector3.RIGHT, TAU * q / 8.0), Vector3(s * 1.2, r, z)), Color("#d8b98a"))
			Folds.lathe(b, hub, [[0.0, 0.14], [0.17, 0.14], [0.17, -0.14], [0.0, -0.14]], [WOODS[3]], 8, 0.0)
	Folds.strut(b, Vector3(0, 0.8, 2.0), Vector3(0, 1.0, 5.4), 0.14, WOODS[3])
	_cowboy(b, Folds.at(0.0, 1.4, 2.3), k + 5, "hold")
	var node := node_of(b.mesh())
	var team := Herd.still("horse", 2, ["", "sand", "donkey"][k % 3], Herd.skin("horse", _world.materials), 6.0)
	for q in 2:
		Herd.pose(team, q, Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3(-0.75 + q * 1.5, 0, 4.4)), 0.0, 0.0, 0.3 * q)
	node.add_child(team)
	return node


func hitched(k: int) -> Node3D:
	var b := PaperKit.Builder.new(250 + k)
	for x: float in [-2.2, 0.0, 2.2]:
		b.box(Vector3(x, 0.55, 0), Vector3(0.18, 1.3, 0.18), Folds.I, WOODS[3])
	b.box(Vector3(0, 1.1, 0), Vector3(5.0, 0.16, 0.16), Folds.I, WOODS[1])
	b.box(Vector3(0, 0.3, 0.6), Vector3(3.0, 0.5, 0.7), Folds.I, WOODS[2])
	b.box(Vector3(0, 0.5, 0.6), Vector3(2.7, 0.12, 0.5), Folds.I, Color("#7fc0c8"))
	var node := node_of(b.mesh())
	var team := Herd.still("horse", 2, ["", "sand", "ginger"][k % 3], Herd.skin("horse", _world.materials), 5.0)
	for q in 2:
		Herd.pose(team, q, Transform3D(Basis(Vector3.UP, PI + 0.2 - 0.4 * q).scaled(Vector3.ONE * 1.25), Vector3(-1.2 + q * 2.4, 0, 2.4)), 0.0, 0.0, 0.75 * q)
	node.add_child(team)
	return node


## Something with horses standing `nose` metres in front of it, `q` = [x, z, which way, ...]. Nobody may ever drive through a horse, so
## it moves along or back until they stand clear of all a car can reach, and is left out if there is no such place.
func _with_horses(node: Node3D, q: Array, nose: float, clear: float) -> void:
	var along := Vector2(cos(q[2]), -sin(q[2]))
	var ahead := Vector2(sin(q[2]), cos(q[2]))
	for go in 90:
		var step := (go / 6 + 1) / 2 * 2.5 * (1.0 if (go / 6) % 2 else -1.0)
		var p := Vector2(q[0], q[1]) + along * step - ahead * (go % 6) * 1.0
		var ok := scenery._keep_clear.all(func(c: Array) -> bool: return p.distance_to(c[0]) > (float(c[1]) + clear) * 0.8)
		for w: Array in [[-2.2, nose], [2.2, nose], [-2.2, 0.0], [2.2, 0.0]]:
			ok = ok and _track.clearance(p + along * float(w[0]) + ahead * float(w[1])) > Track.WIDTH * 0.5 + 1.0
		if ok:
			stand(node, p, q[2], clear, 0.7)
			return
	node.free()


## A pump turned by the wind: the wheel and its tail are a node of their own.
func windpump() -> Node3D:
	var b := PaperKit.Builder.new(260)
	b.wear = 0.4
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			Folds.strut(b, Vector3(s * 1.5, -0.3, t * 1.5), Vector3(s * 0.3, 9.0, t * 0.3), 0.2, WOODS[3])
	for k in 5:
		var y := 1.0 + k * 1.7
		var r := lerpf(1.4, 0.4, k / 5.0)
		for q in 4:
			var a := Vector3([1, 1, -1, -1][q], 0, [1, -1, -1, 1][q]) * r
			var c := Vector3([1, -1, -1, 1][q], 0, [-1, -1, 1, 1][q]) * r
			Folds.strut(b, a + Vector3(0, y, 0), c + Vector3(0, y, 0), 0.1, WOODS[1])
			Folds.strut(b, a + Vector3(0, y, 0), c * 0.82 + Vector3(0, y + 1.7, 0), 0.07, WOODS[2])
	Folds.lathe(b, Folds.at(2.8, 0, 0), [[1.4, 0.0], [1.4, 0.8], [1.25, 0.8], [1.25, 0.6], [0.0, 0.6]], [Color("#8d9298"), Color("#a7adb2"), Color("#8d9298"), Color("#5fb0bc")], 14, 0.05)
	var node := node_of(b.mesh())
	var w := PaperKit.Builder.new(261)
	for k in 16:
		var xf := Transform3D(Basis(Vector3.BACK, TAU * k / 16.0), Vector3.ZERO)
		w.box(Vector3(0, 1.5, 0), Vector3(0.46, 1.6, 0.05), xf * Transform3D(Basis(Vector3.UP, 0.5), Vector3.ZERO), Color("#d8dde0") if k % 4 else Color("#c4402f"))
	Folds.lathe(w, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.1)), [[0.34, 0.0], [0.34, 0.3], [0.0, 0.4]], [Color("#6d747b")], 9)
	var wheel := node_of(w.mesh())
	wheel.position = Vector3(0, 9.4, 0.7)
	node.add_child(wheel)
	_sails.append(wheel)
	var t := PaperKit.Builder.new(262)
	t.box(Vector3(0, 9.4, -0.9), Vector3(0.12, 0.12, 2.8), Folds.I, WOODS[3])
	t.box(Vector3(0, 9.5, -2.9), Vector3(0.08, 1.4, 1.6), Folds.I, Color("#c4402f"), CREAM)
	node.add_child(node_of(t.mesh()))
	return node


## The winding tower over the shaft, with its wheel, ore bins and a heap of what has been dug.
func headframe() -> Mesh:
	var b := PaperKit.Builder.new(270)
	b.wear = 0.5
	b.skin = PaperKit.PLANKS
	for s: float in [-1.0, 1.0]:
		Folds.strut(b, Vector3(s * 2.2, -0.4, 1.8), Vector3(s * 0.9, 11.0, 0.4), 0.4, WOODS[3])
		Folds.strut(b, Vector3(s * 2.2, -0.4, -1.8), Vector3(s * 0.9, 11.0, -0.4), 0.4, WOODS[1])
		Folds.strut(b, Vector3(s * 2.2, -0.4, -7.0), Vector3(s * 0.9, 10.2, -0.6), 0.4, WOODS[3])
		for k in 4:
			Folds.strut(b, Vector3(s * (2.0 - k * 0.32), 0.8 + k * 2.6, 1.6 - k * 0.35), Vector3(s * (1.7 - k * 0.3), 3.2 + k * 2.5, -1.4 + k * 0.3), 0.18, WOODS[2])
	for k in 5:
		var y := 1.6 + k * 2.2
		b.box(Vector3(0, y, 1.5 - k * 0.28), Vector3(4.2 - k * 0.5, 0.26, 0.26), Folds.I, WOODS[k % 4])
	b.box(Vector3(0, 11.0, 0), Vector3(3.2, 0.4, 2.0), Folds.I, WOODS[0])
	b.box(Vector3(0, 1.7, -9.4), Vector3(6.0, 4.0, 4.6), Folds.I, Color("#a5533f"))
	b.skin = PaperKit.CARD
	Folds.gable(b, Folds.at(0, 3.6, -9.4), 6.4, 5.0, 1.6, [Color("#8d9298"), Color("#a7adb2")], 0.4, 4, Color("#a5533f"))
	Folds.window(b, Folds.at(0, 2.0, -7.1), 1.4, 1.2, CREAM, true)
	var hub := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 12.2, 0))
	Folds.lathe(b, hub, [[1.35, 0.12], [1.6, 0.16], [1.6, -0.16], [1.35, -0.12]], [Color("#a5533f"), Color("#4a4a52"), Color("#a5533f")], 16, 0.03)
	for k in 6:
		b.box(Vector3(0, 0.7, 0), Vector3(0.1, 1.4, 0.14), Transform3D(Basis(Vector3.RIGHT, TAU * k / 6.0), Vector3(0, 12.2, 0)), WOODS[2])
	Folds.strut(b, Vector3(0, 12.2, 1.6), Vector3(0, 0.0, 1.7), 0.06, Color("#33302f"))
	Folds.strut(b, Vector3(0, 13.7, -0.4), Vector3(0, 3.6, -8.0), 0.06, Color("#33302f"))
	return b.mesh()


func gravestones() -> Mesh:
	var b := PaperKit.Builder.new(280)
	for k in 7:
		var xf := Folds.at((k % 4) * 1.9 - 2.8, 0, (k / 4) * 2.4 - 1.0, 0.1 * sin(k * 3.0)) * Transform3D(Basis(Vector3.BACK, 0.09 * sin(k * 2.0)), Vector3.ZERO)
		if k % 3 == 0:
			b.box(Vector3(0, 0.6, 0), Vector3(0.2, 1.6, 0.14), xf, WOODS[2])
			b.box(Vector3(0, 0.95, 0), Vector3(0.9, 0.2, 0.14), xf, WOODS[2])
		else:
			b.box(Vector3(0, 0.45, 0), Vector3(0.85, 1.1, 0.18), xf, Color("#b9b0a2"))
			Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.0, -0.09)), [[0.0, 0.18], [0.42, 0.18], [0.42, 0.0], [0.0, 0.0]], [Color("#c9c0b2"), Color("#b9b0a2"), Color("#b9b0a2")], 12, 0.0)
			Folds.letters(b, xf * Folds.at(0, 0.75, 0.1), "RIP", 0.3, Color("#5a5450"), 0.02)
		Folds.lathe(b, xf * Folds.at(0, -0.1, 1.0), [[0.5, 0.0], [0.4, 0.24], [0.0, 0.34]], [Color("#b3956f"), WOODS[2]], 7, 0.12)
	return b.mesh()


## Three round a fire with a pot on it, a bedroll and a guitar.
func camp() -> Mesh:
	var b := PaperKit.Builder.new(290)
	for k in 7:
		Folds.lathe(b, Folds.at(cos(TAU * k / 7.0) * 0.8, 0, sin(TAU * k / 7.0) * 0.8), [[0.26, 0.0], [0.2, 0.22], [0.0, 0.3]], [Color("#9a9184"), Color("#aaa193")], 6, 0.14)
	for k in 3:
		Folds.strut(b, Vector3(cos(k * 2.1) * 0.5, 0.1, sin(k * 2.1) * 0.5), Vector3(-cos(k * 2.1) * 0.3, 0.3, -sin(k * 2.1) * 0.3), 0.18, WOODS[3])
	for s: float in [-1.0, 1.0]:
		Folds.strut(b, Vector3(s * 1.1, 0, 0), Vector3(s * 1.0, 1.6, 0), 0.09, WOODS[3])
	Folds.strut(b, Vector3(-1.1, 1.55, 0), Vector3(1.1, 1.55, 0), 0.07, WOODS[1])
	Folds.lathe(b, Folds.at(0, 0.85, 0), [[0.2, 0.0], [0.3, 0.2], [0.26, 0.4], [0.0, 0.42]], [Color("#33302f"), Color("#46424a")], 9)
	for k in 3:
		var a := 0.6 + k * 1.5
		Folds.lathe(b, Folds.at(sin(a) * 2.3, 0, cos(a) * 2.3) * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.8, 0.24, 0)), [[0.0, 0.0], [0.26, 0.0], [0.26, 1.6], [0.0, 1.6]], [Color("#d8b98a"), Color("#7a5438"), Color("#d8b98a")], 8)
		_cowboy(b, Folds.at(sin(a) * 2.3, 0.04, cos(a) * 2.3, a + PI), k + 2, "hold")
	return b.mesh()


# --- setting out -------------------------------------------------------------------------------------------------

func biome_at(p: Vector2) -> Variant:
	if RoadTrain.off(p, _track.def.rails) < 5.0 or p.x > -46.0 and p.x < 122.0 and absf(p.y) < 24.0:
		return {}
	if _track.ground(p) > 7.0:
		return {"tall": ["saguaro0", "deadwood"], "low": ["sage0", "rock_a", "agave0"], "open": 0.35, "share": 0.4}
	return null


func biomes() -> Array:
	return [
		{"tall": ["saguaro0", "saguaro1", "saguaro2", "deadwood"], "low": ["pear0", "sage0", "rock_a", "agave0", "sage1"], "open": 0.18, "share": 0.42},
		{"tall": ["saguaro1", "saguaro3"], "low": ["sage0", "sage1", "bones", "rock_b", "agave1", "pear1"], "open": 0.3, "share": 0.5},
		{"tall": ["deadwood", "saguaro2"], "low": ["sage1", "rock_a", "wheel", "pear0", "agave0"], "open": 0.26, "share": 0.5}]


func library(lib: Dictionary) -> void:
	for k in 4:
		lib["saguaro%d" % k] = Canyon.saguaro(300 + k)
	for k in 2:
		lib["pear%d" % k] = Canyon.pear(310 + k)
		lib["agave%d" % k] = Canyon.agave(320 + k, k == 1)
		lib["sage%d" % k] = Folds.clump(330 + k, 1.0, 0.8, [Color("#a3a678"), Color("#8f9566"), Color("#b5b488")] if k == 0 else [Color("#c9a35e"), Color("#b58f4c"), Color("#d8b574")], 8)
	lib["rock_a"] = Folds.rock(340, 1.3, 1.2, [Color("#e0a874"), Color("#d8955f")], [ROCKS[0], ROCKS[1], ROCKS[2]])
	lib["rock_b"] = Folds.rock(341, 1.8, 2.2, [Color("#e0a874"), Color("#d8955f")], [ROCKS[4], ROCKS[1], ROCKS[2]])
	var d := Boards.new(350)
	d.trunk([[Vector3(0, -0.2, 0), 0.34], [Vector3(0.1, 1.4, 0), 0.26], [Vector3(-0.15, 2.8, 0.1), 0.2], [Vector3(0.3, 4.0, 0.0), 0.12]], [Color("#a8988a"), Color("#94847a")])
	for q: Array in [[1.4, 1.5, 0.4, 2.6], [2.2, -1.4, -0.5, 3.4], [2.8, 0.9, -0.9, 4.0]]:
		d.limb(Vector3(0, q[0], 0), Vector3(q[1], q[3], q[2]), 0.13, 0.03, [Color("#a8988a"), Color("#94847a")])
	lib["deadwood"] = d.mesh()
	lib["bones"] = preload("res://assets/models/statues/bones_far.res")
	var w := PaperKit.Builder.new(352)
	var hub := Transform3D(Basis(Vector3.BACK, PI * 0.5 - 0.3), Vector3(0, 0.75, 0))
	Folds.lathe(w, hub, [[0.75, 0.07], [0.9, 0.07], [0.9, -0.07], [0.75, -0.07]], [WOODS[2], Color("#5a5450"), WOODS[2]], 14, 0.03)
	for q in 8:
		w.box(Vector3(cos(TAU * q / 8.0) * 0.42, 0, sin(TAU * q / 8.0) * 0.42), Vector3(0.84, 0.08, 0.09), hub * Transform3D(Basis(Vector3.UP, -TAU * q / 8.0), Vector3.ZERO) * Transform3D(Basis(), Vector3(-cos(TAU * q / 8.0) * 0.42 + 0.42, 0, -sin(TAU * q / 8.0) * 0.42)), WOODS[1])
	lib["wheel"] = w.mesh()


func dress() -> void:
	_sails.clear()
	keep(Vector2(138.5, 0), 17.0)
	keep(Vector2(150, 101), 17.0)
	keep(Vector2(118, 99), 4.0)
	# Main street, both sides, with the back row looking the other way.
	var shops: Array = []
	for k in 8:
		shops.append(shop(k))
	var n := 0
	for side: float in [-1.0, 1.0]:
		var x := -38.0
		while x < 114.0:
			if put(shops[n % 8], Vector2(x, side * 18.6), PI if side > 0.0 else 0.0, 5.0, 1.0):
				n += 1
			x += 12.2
	put(church(), Vector2(-62, -21), 0.0, 8.0, 1.0)
	put(gravestones(), Vector2(-76, -17), 0.0, 4.0)
	for q: Array in [[-6, -13.6, 0.0, 0], [31, 13.4, PI, 1], [68, -13.6, 0.0, 2], [92, 13.4, PI, 0]]:
		_with_horses(hitched(q[3]), q, 4.2, 2.6)
	for q: Array in [[-86, 12.6, 1.5708, 0], [168, 66, -1.5708, 1], [4, 66, 1.2, 2], [-162, 30, 0.2, 0]]:
		_with_horses(wagon(q[3]), q, 6.6, 5.0)
	stand(windpump(), Vector2(98, 52), 0.7, 3.0, 1.0)
	stand(windpump(), Vector2(-120, 74), 2.2, 3.0, 1.0)
	put(headframe(), Vector2(-34, 186), 2.6, 6.0, 1.0)
	put(headframe(), Vector2(-118, 146), -0.6, 6.0, 1.0)
	for k in 3:
		put(Folds.heap(360 + k, 3.4, 2.4, [WOODS[2], Color("#9c7458"), GOLD]), Vector2(-46.0 - k * 38.0, 148.0 - 2.0 * k), k, 3.4)
	var fire := camp()
	var flames: Array = []
	for p: Vector2 in [Vector2(72, 58), Vector2(-124, 98), Vector2(-226, 150)]:
		if put(fire, p, p.x, 3.4):
			var at: Vector2 = scenery._keep_clear[-1][0]
			flames.append([Vector3(at.x, _track.ground(at) + 0.12, at.y), 0.5, 1.2])
			glow(Vector3(at.x, _track.ground(at) + 1.0, at.y), 2.0, Color("#ff9a4a"), 2.4)
	if get_node_or_null("fires"):
		get_node("fires").free()
	var burning := blaze(flames)
	burning.name = "fires"
	if _herd:
		_herd.free()
	_herd = Drove.new()
	add_child(_herd)
	_herd.gather(self, [[-200, 150], [-150, 18]], 1.0, [["horse", 5, ""], ["horse", 4, "sand"], ["horse", 3, "donkey"], ["horse", 3, "ginger"]], {"off": 3.4, "wide": 8.0, "gap": 2.4})
	for w: Array in _weeds:
		(w[0] as Node3D).free()
	_weeds.clear()
	var tumble := _weed()
	for k in 6:
		var node := node_of(tumble)
		node.visible = false
		add_child(node)
		_weeds.append([node, 0.0, Vector2.ZERO, Vector2.ZERO, 99.0, 0.0, 0.0])
	trackside([[-104, -9.4, 0.0], [116, 65.0, PI]], [[-14, -11.4, 0.0, 3, 3.2, 0.0], [40, 11.4, PI, 3, 3.2, 0.0], [84, -11.4, 0.0, 2, 3.2, 0.0], [122, 88.4, PI, 2, 3.2, 0.0], [-148, 154, 0.0, 3, 3.2, 0.0]])


func _weed() -> Mesh:
	var b := PaperKit.Builder.new(370)
	for k in 46:
		var y := 1.0 - 2.0 * (k + 0.5) / 46.0
		var a := k * 2.4
		var p := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)) * 0.75
		var q := p.rotated(Vector3(sin(k * 1.3), cos(k * 2.1), sin(k * 0.7)).normalized(), 1.0)
		Folds.strut(b, p, q * 0.9, 0.07, [Color("#c29a5e"), Color("#a37c48"), Color("#d8b070")][k % 3])
	return b.mesh()


func loops(_kit: Sfx) -> Array:
	return [["train", Sfx.loop("train")]] + ([["hooves", Sfx.loop("hooves")]] if ResourceLoader.exists("res://audio/loops/hooves.ogg") else [])


func new_race() -> void:
	_train._live = false


func move(delta: float, car: Car, entries: Array, _dark: float, quiet: bool) -> void:
	_saloon.chased = chased
	_mine.chased = chased
	_saloon.update(delta, car)
	_mine.update(delta, car)
	_train.update(delta, car, _sfx, quiet)
	_herd.update(delta, car, quiet)
	near_sound("train", car, _train.engine_at(), 95.0, -7.0, quiet, delta)
	near_sound("hooves", car, _herd.heart(), 70.0, -6.0 - 40.0 * (1.0 - _herd.thunder()), quiet, delta)
	for wheel: Node3D in _sails:
		wheel.rotation.z += delta * 2.4
	# Swing doors: pushed by whoever drives in, and flapping to a stop.
	for d: Array in _doors:
		var s: float = _saloon.from if (d[5] == 0) != _track.back else _saloon.to
		var push := 0.0
		if absf(wrapf(car.s - s, -_track.length * 0.5, _track.length * 0.5)) < 150.0:
			for e: Dictionary in entries:
				var c: Car = e.car
				var off := wrapf(c.s - s, -_track.length * 0.5, _track.length * 0.5)
				if absf(off) < 2.6 and c.speed() > 2.0:
					push = 1.0
		var inward := (1.0 if d[5] == 0 else -1.0) * (-1.0 if _track.back else 1.0)      # the way the traffic goes
		if push > 0.0:
			d[4] = move_toward(d[4], 9.0, delta * 120.0)
		d[4] += (-float(d[3]) * 38.0 - float(d[4]) * 2.6) * delta if push == 0.0 else 0.0
		d[3] = clampf(float(d[3]) + float(d[4]) * delta, -0.9, 1.65)
		(d[0] as Node3D).basis = (d[1] as Basis) * Basis(Vector3.UP, float(d[3]) * float(d[2]) * inward)
	# Carts roll through the hill at a steady trot.
	var long := _mine.to - _mine.from + 8.0
	for c: Array in _carts:
		c[1] = fposmod(c[1] + delta * 5.5, long)
		var s: float = _mine.from - 4.0 + (c[1] if not _track.back else long - c[1])
		var node: Node3D = c[0]
		node.visible = c[1] > 4.2 and c[1] < long - 4.2
		var xf := along(s, -8.0 * _track.hand, 0.0)
		node.transform = xf * Transform3D(Basis(Vector3.BACK, 0.02 * sin(c[1] * 3.0)), Vector3(0, 0.02 * absf(sin(c[1] * 5.0)), 0))
	_tumble(delta, car, quiet)


## Tumbleweed crosses the road some way ahead, bounding along on the wind, and is thrown up by a car that hits it.
func _tumble(delta: float, car: Car, quiet: bool) -> void:
	_next_weed -= delta
	if _next_weed < 0.0 and not quiet:
		_next_weed = _rng.randf_range(0.9, 2.6)
		for w: Array in _weeds:
			if w[4] >= 1.0:
				var s := car.s + _rng.randf_range(48.0, 85.0)
				if _track.in_tunnel(s, 14.0) or _track.in_gap(s) or absf(s - _saloon.from - 10.0) < 26.0:
					break
				var i := _track.index_at(s)
				var side := 1.0 if _rng.randf() < 0.75 else -1.0
				w[2] = _track.pts[i] + _track.nrm[i] * side * 17.0 - _track.tang[i] * 6.0
				w[3] = _track.pts[i] - _track.nrm[i] * side * 19.0 + _track.tang[i] * _rng.randf_range(2.0, 12.0)
				w[4] = 0.0
				w[5] = _rng.randf_range(0.18, 0.3)
				w[6] = 0.0
				break
	for w: Array in _weeds:
		var node: Node3D = w[0]
		node.visible = w[4] < 1.0
		if w[4] >= 1.0:
			continue
		w[4] += w[5] * delta
		w[1] += delta * float(w[5]) * 34.0
		var p: Vector2 = (w[2] as Vector2).lerp(w[3], w[4])
		var way: Vector2 = ((w[3] as Vector2) - w[2]).normalized()
		if p.distance_to(car.pos) < 2.0 and w[6] == 0.0:
			w[6] = 0.01
		if w[6] > 0.0:
			w[6] += delta
		var up: float = maxf(0.0, 9.0 * w[6] - 9.0 * w[6] * w[6]) if w[6] > 0.0 else 0.0
		var i := _track.nearest(p)
		var floor_y := maxf(_track.ground(p), _track.elev[i] if _track.pts[i].distance_to(p) < Track.WIDTH * 0.5 + 0.6 else -99.0)
		var fade := smoothstep(0.0, 0.08, w[4]) * smoothstep(1.0, 0.92, w[4])
		node.transform = Transform3D((Basis(Vector3(way.y, 0, -way.x), w[1])).scaled(Vector3.ONE * maxf(fade, 0.01)), Vector3(p.x, floor_y + 0.75 + absf(sin(float(w[1]) * 0.7)) * 1.1 + up, p.y))
