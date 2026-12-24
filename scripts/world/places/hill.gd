extends Place
## Hill Climb: a green moor with drystone walls, sheep and heather, wind turbines turning in the cloud, and a stone
## tower with a beacon on the summit.

const STONE := [Color("#a39a8c"), Color("#8f887b"), Color("#b3aa9b")]
const TOWER := Vector2(60, 184)
const MILLS := [[Vector2(-20, 184), 0.5], [Vector2(18, 192), 0.2], [Vector2(112, 190), -0.3], [Vector2(150, 178), -0.5], [Vector2(-92, 150), 0.7]]

var _rotors: Array = []
var _blink: MeshInstance3D
var _pennant: Node3D


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.6, "strata": 0.8, "patchy": 0.35, "road": Color("#5b5a60"), "loam": Color("#7d7355"), "under": [Color("#8f887b"), Color("#7f786c")],
		"ends": Color("#7f786c"), "rail": "stone", "legs": "stone", "leg_col": Color("#8f887b"), "rail_cols": [Color("#a39a8c"), Color("#8f887b"), Color("#c9c4ba")],
		"lamps": false, "rut": Color("#4a3a26"), "dust": Color("#a39877")}


static func land(p: Vector2, t: Terrain) -> float:
	var steps := [[-60.0, -3.0], [-14.0, -0.6], [0.0, 0.0], [28.0, 7.2], [56.0, 14.6], [84.0, 22.0], [112.0, 29.4], [154.0, 33.4], [180.0, 41.0], [205.0, 36.0], [270.0, 20.0]]
	var h: float = steps[-1][1]
	for k in steps.size() - 1:
		if p.y < steps[k + 1][0]:
			h = lerpf(steps[k][1], steps[k + 1][1], smoothstep(0.0, 1.0, clampf(inverse_lerp(steps[k][0], steps[k + 1][0], p.y), 0.0, 1.0)))
			break
	var west := smoothstep(20.0, -60.0, p.x)      # the long side of the hill is gentler
	h = lerpf(h, minf(h, p.y * 0.2 - 1.0), west * 0.8)
	h -= smoothstep(-78.0, -150.0, p.x) * 14.0 + smoothstep(160.0, 235.0, p.x) * 16.0
	return maxf(h + t.roll(p) * 5.0 + t.fine(p) * 1.4, -5.0)


func make() -> void:
	var moss := [Color("#648637"), Color("#74943c"), Color("#859a42"), Color("#5a7a34")]
	var rock := [Color("#877f73"), Color("#7a7368"), Color("#958c7e")]
	ground(_world.woodland(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.62:
			return rock[_rng.randi() % 3]
		var c: Color = moss[_rng.randi() % 4]
		var high := clampf((h - 14.0) / 20.0, 0.0, 1.0)      # yellower and browner higher up, with drifts of heather
		c = c.lerp(Color("#928a48"), high * 0.6)
		var bell := _track.terrain.roll(p * 2.3 + Vector2(90, 20))
		return c.lerp(Color("#986694"), smoothstep(0.06, 0.28, bell) * (0.4 + 0.45 * high)))
	var b := PaperKit.Builder.new(12)
	for line: Array in [[[-40, -26], [150, -24]], [[-20, -26], [-26, -70]], [[60, -25], [66, -80]], [[120, -24], [130, -70]], [[-34, 14], [-30, 60], [-38, 96]], [[10, 14], [8, 60], [12, 104]], [[-34, 60], [8, 60]], [[156, 6], [160, 60], [154, 130]],
			[[-30, 96], [12, 104], [16, 132]], [[-76, 10], [-80, 60], [-78, 120]], [[-80, 60], [-130, 66]], [[160, 60], [220, 66]], [[-40, 172], [30, 176]], [[90, 176], [150, 166]]]:
		field_wall(b, line.map(func(q): return Vector2(q[0], q[1])))
	_tower(b)
	add(b)
	_beck()


## The summit tower: rough stone, a parapet, slit windows and a beacon that burns in the murk.
func _tower(b: PaperKit.Builder) -> void:
	var was := b.skin
	b.skin = PaperKit.STONE
	var y := _track.ground(TOWER) - 0.6
	var xf := Folds.at(TOWER.x, y, TOWER.y)
	Folds.lathe(b, xf, [[4.6, -2.0], [4.4, 0.8], [3.5, 1.2], [3.1, 8.6], [3.7, 9.2], [3.7, 10.4]], [STONE[1], STONE[2], STONE[0], STONE[1], STONE[2]], 14, 0.1)
	Folds.lathe(b, xf, [[3.0, 9.8], [0.0, 9.85]], [Color("#6f685e")], 14)
	for k in 14:
		if k % 2 == 0:
			var a := TAU * (k + 0.5) / 14.0
			b.box(Vector3(cos(a) * 3.5, 10.8, sin(a) * 3.5), Vector3(0.9, 0.9, 0.9), Transform3D(xf.basis, xf.origin), STONE[2], STONE[0].lightened(0.15))
	for k in 5:
		var a := TAU * k / 5.0 - 1.9
		var w := xf * Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * 3.26, 4.0 + 1.1 * (k % 3), sin(a) * 3.26))
		b.box(Vector3.ZERO, Vector3(0.75, 1.5, 0.2), w, STONE[2])
		b.box(Vector3(0, 0, 0.1), Vector3(0.35, 1.1, 0.1), w, Color("#ffcf7a"), Color(-1, 0, 0), true)
	Folds.door(b, xf * Folds.at(0, 0.4, -3.5, PI), 1.2, 2.1, Color("#8c3b2e"), STONE[2])
	b.skin = PaperKit.CARD
	Folds.lathe(b, xf, [[0.5, 9.8], [0.8, 11.0], [1.1, 11.4]], [Color("#34343a")], 8)
	Folds.lathe(b, xf, [[0.9, 11.3], [0.5, 12.2], [0.0, 13.2]], [Color("#ff9a2e"), Color("#ffd25a")], 7)
	Folds.bar(b, Vector3(TOWER.x + 2.4, y + 10.0, TOWER.y), Vector3(TOWER.x + 2.4, y + 16.0, TOWER.y), 0.1, 0.06, [Color("#d8d2c4")], 6)
	b.skin = PaperKit.STONE
	glow(Vector3(TOWER.x, y + 13.5, TOWER.y), 7.0, Color("#ff9a3c"), 2.6)
	var f := PaperKit.Builder.new(3)
	for k in 5:
		f.skin = PaperKit.CANVAS
		f.box(Vector3(0.28 + k * 0.5, 0, 0), Vector3(0.52, 1.5 - k * 0.12, 0.05), Folds.I, [Color("#c4302b"), Color("#efe6d4")][k % 2])
		f.skin = PaperKit.CARD
	_pennant = add(f)
	_pennant.position = Vector3(TOWER.x + 2.4, y + 15.1, TOWER.y)
	# A mast with a red lamp that blinks.
	var m := Vector2(84, 188)
	var g := _track.ground(m)
	for k in 6:
		for side in 3:
			var a := TAU * side / 3.0
			var c := TAU * (side + 1) / 3.0
			var r0 := 1.1 - k * 0.16
			var r1 := 0.94 - k * 0.16
			Folds.strut(b, Vector3(m.x + cos(a) * r0, g + k * 2.6, m.y + sin(a) * r0), Vector3(m.x + cos(a) * r1, g + (k + 1) * 2.6, m.y + sin(a) * r1), 0.14, Color("#c4302b") if k % 2 == 0 else Color("#e9e2d4"))
			b.skin = PaperKit.CARD
			Folds.strut(b, Vector3(m.x + cos(a) * r0, g + k * 2.6, m.y + sin(a) * r0), Vector3(m.x + cos(c) * r1, g + (k + 1) * 2.6, m.y + sin(c) * r1), 0.08, Color("#d8d2c4"))
			b.skin = PaperKit.STONE
	var lamp := PaperKit.Builder.new(4)
	lamp.box(Vector3.ZERO, Vector3(0.6, 0.6, 0.6), Folds.I, Color("#ff5a3c"), Color(-1, 0, 0), true)
	_blink = add(lamp, null, false)
	_blink.position = Vector3(m.x, g + 16.0, m.y)
	for mill: Array in MILLS:
		var p: Vector2 = mill[0]
		var mg := _track.ground(p)
		b.skin = PaperKit.CARD
		Folds.lathe(b, Folds.at(p.x, mg, p.y), [[0.75, -0.6], [0.62, 1.0], [0.34, 15.0]], [Color("#c4302b"), Color("#e4dfd3")], 9)
		b.skin = PaperKit.STONE
		var head := Folds.at(p.x, mg + 15.2, p.y, mill[1] + PI)
		b.skin = PaperKit.CARD
		b.box(Vector3(0, 0, -0.5), Vector3(0.9, 0.95, 2.6), head, Color("#d9d3c6"))
		b.skin = PaperKit.STONE
		var r := PaperKit.Builder.new(5)
		Folds.lathe(r, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[0.5, 0.0], [0.4, 0.4], [0.0, 0.8]], [Color("#c4302b")], 8)
		for k in 3:
			var turn := Transform3D(Basis(Vector3.BACK, TAU * k / 3.0), Vector3.ZERO)
			for q: Array in [[0.4, 3.0, 0.55, 0.75], [3.0, 6.2, 0.75, 0.42], [6.2, 8.0, 0.42, 0.14]]:
				for face: float in [0.09, -0.09]:
					r.quad(turn * Vector3(-0.15, q[0], face), turn * Vector3(q[2], q[0], face * 0.2), turn * Vector3(q[3], q[1], face * 0.2), turn * Vector3(-0.12, q[1], face), Vector3(0, 0, signf(face)), PaperKit.lin(Color("#e4dfd3") if q[1] < 7.0 else Color("#c4302b")))
		var rotor := add(r)
		rotor.transform = head * Transform3D(Basis(), Vector3(0, 0, 0.9))
		_rotors.append(rotor)
	b.skin = was


## A beck that runs down off the top and pours into the gap under the first jump.
func _beck() -> void:
	for j: Dictionary in _track.jumps:
		var a := _track.pos_at(j.lip + j.gap * 0.32)
		var c := _track.pos_at(j.lip + j.gap * 0.68)
		var out := _track.nrm[_track.index_at(j.lip)] * -1.0
		if _track.ground(a + out * 34.0) < _track.ground(a - out * 34.0):
			out = -out
		var far := 24.0
		while far < 60.0 and _track.ground((a + c) * 0.5 + out * far) < float(j.floor) + 4.0:
			far += 1.5
		var top := _track.ground((a + c) * 0.5 + out * (far + 2.0)) + 0.4
		var p0 := a + out * (far + 0.5)
		var p1 := c + out * (far + 0.5)
		curtain(Vector3(p0.x, top, p0.y), Vector3(p1.x, top, p1.y), Vector3(-out.x, 0, -out.y) * 4.0, float(j.floor) + 0.1)
		stream(a, c, out, far - 2.0, float(j.floor) + 0.12, Color("#5aa7b8"))


func biomes() -> Array:
	return [
		{"tall": ["gorse0", "spruce1"], "low": ["ling0", "tuft0", "crag3", "gorse1", "tuft1", "fern0", "ling0", "foxglove"], "open": 0.12},
		{"tall": ["spruce0", "spruce1", "spruce0"], "low": ["fern0", "rock0", "ling1", "gorse0", "foxglove"], "open": -0.12},
		{"tall": ["gorse0", "gorse1"], "low": ["ling0", "ling2", "crag3", "tuft0", "rock2", "crag4"], "open": 0.1},
	]


func biome_at(p: Vector2) -> Variant:
	return {"tall": [], "low": ["ling0", "crag3", "tuft0", "crag4", "ling1", "ling2", "tuft1"], "open": 9.0, "share": 0.9} if p.y > 128.0 else null


func library(lib: Dictionary) -> void:
	for k in 3:
		lib["ling%d" % k] = Folds.clump(330 + k, [0.8, 1.1, 0.7][k], [0.5, 0.6, 0.55][k], [Color("#8a4f86"), Color("#a5689c"), Color("#6d7a3c"), Color("#7a4478")])
	var fg := PaperKit.Builder.new(9)
	for k in 5:
		var p := Vector3(cos(k * 2.4) * 0.35, 0, sin(k * 2.4) * 0.35)
		var tall := 1.1 + 0.25 * (k % 3)
		Folds.lathe(fg, Transform3D(Basis(Vector3.RIGHT, 0.08 * (k - 2)), p), [[0.05, 0.0], [0.17, tall * 0.4], [0.12, tall * 0.8], [0.0, tall * 1.15]], [Color("#6f9440"), [Color("#d06aa8"), Color("#e6b8d4"), Color("#b04f94")][k % 3], Color("#dc8abc")], 6, 0.14)
		Folds.lathe(fg, Transform3D(Basis(Vector3.UP, k), p), [[0.3, 0.02], [0.0, 0.22]], [Color("#5f8638")], 5, 0.2)
	lib["foxglove"] = fg.mesh()
	var pal := scenery._palette(1)
	for k in 2:
		lib["gorse%d" % k] = Pieces.area_lod(Pieces.make("bush", {"f_dark": Color("#3f5f2a"), "f_mid": Color("#5c7a30"), "f_light": Color("#e3b824"), "trunk": pal.trunk, "accent": Color("#f4d85a"), "accent2": pal.accent2, "flower": Color("#f4d85a"), "stone": pal.stone, "wood": pal.wood, "wall": pal.wall, "roof": pal.roof, "ground": pal.ground}, 300 + k)["mesh"], 0.01)
		lib["crag%d" % (3 + k)] = scenery._lump(320 + k, [1.0, 1.5][k], [0.9, 1.5][k], true, [Color("#8d9a5a"), Color("#a39a8c"), Color("#7d8a4a")], [Color("#8f887b"), Color("#a39a8c"), Color("#7a7368")])


func grass() -> Variant:
	var greens := [Color("#7d9a3e"), Color("#6b8b38"), Color("#93a548"), Color("#5f8036")]
	return {"reach": 40.0, "tall": 1.05, "wild": 0.8, "tone": func(p: Vector2) -> Color:
		if _track.terrain.in_gorge(p) or _track.terrain.normal(p).y < 0.66 or p.distance_to(TOWER) < 5.0:
			return Color(0, 0, 0, 0)
		var high := clampf((_track.ground(p) - 14.0) / 20.0, 0.0, 1.0)
		var c: Color = greens[int(absf(p.x * 7.1 + p.y * 3.7)) % 4]
		c = c.lerp(Color("#b8a456"), high * 0.65)
		return PaperKit.lin(c.lerp(Color("#a8709c"), smoothstep(0.08, 0.26, _track.terrain.roll(p * 2.3 + Vector2(90, 20))) * 0.55))}


func dress() -> void:
	var slate := [Color("#5d6670"), Color("#6a737c"), Color("#525b65")]
	var cream := Color("#ddd3bd")
	for h: Array in [[10, -15, 0.0, 7.0, 4.6, 1, cream, Color("#2f6f8f")], [96, -14.5, 0.1, 8.0, 4.8, 2, Color("#b3aa9b"), Color("#a8332a")], [-34, -16, -0.2, 6.4, 4.4, 1, Color("#b3aa9b"), Color("#3f7a4a")], [14, 72, 1.4, 6.0, 4.2, 1, cream, Color("#a8332a")], [156, 100, -1.4, 6.6, 4.4, 1, Color("#b3aa9b"), Color("#2f6f8f")]]:
		var b := PaperKit.Builder.new(20)
		Folds.house(b, Folds.I, h[3], h[4], h[5], h[6], slate, h[7], Color(-1, 0, 0), 2.0, STONE[1])
		put(b.mesh(), Vector2(h[0], h[1]), h[2], 5.0, 0.75)
	# The start: a marquee, the timing hut, a red telephone box and the paddock.
	put(_marquee(), Vector2(44, -15), 0.0, 6.0, 0.7)
	put(_hut(), Vector2(26, -10.6), 0.0, 2.6, 0.6)
	put(_phone_box(), Vector2(18, -10), 0.0, 1.4, 0.5)
	for s: Array in [[Vector2(72, -11), 0.0], [Vector2(150, 34), -1.6], [Vector2(18, 48), 1.6], [Vector2(142, 90), -1.6], [Vector2(18, 104), 1.6], [Vector2(150, 126), -1.6], [Vector2(-76, 96), 1.6]]:
		put(_signpost(), s[0], s[1], 1.2, 0.5)
	# Hairpin grandstands: earth banks with people on straw bales.
	for s: Array in [[Vector2(155, 14), -PI * 0.5], [Vector2(15, 42), PI * 0.5], [Vector2(145, 70), -PI * 0.5], [Vector2(15, 98), PI * 0.5]]:
		put(_bank(), s[0], s[1], 5.0, 0.7)
	for c: Array in [[74, 190], [40, 176], [96, 172], [-30, 170], [132, 176]]:
		put(_cairn(), Vector2(c[0], c[1]), c[0] * 0.3, 1.6, 0.5)
	var up := s_near(100, 154)
	over_road(_arch(), 100, 154)
	for k in 4:
		beside(Crowd.group(60 + k, scenery_mat), up - 12.0 + k * 7.0, k % 2 == 0, 2.6, 1.6, 0.4)
	trackside([[60, -11, 0.0], [128, 15, PI * 0.5]], [[52, -10, 0.0, 5, 4.0, 0.0], [-12, 9.6, PI, 4, 4.0, 0.0], [66, 14, PI, 4, 5.0, 0.0], [62, 42, 0.0, 4, 6.0, 0.0], [70, 98, 0.0, 4, 6.0, 0.0]])


func _marquee() -> Mesh:
	var b := PaperKit.Builder.new(31)
	b.skin = PaperKit.CANVAS
	var white := Color("#e6dfd0")
	for x: float in [-4.6, 0.0, 4.6]:
		for z: float in [-2.4, 2.4]:
			b.skin = PaperKit.PLANKS
			b.box(Vector3(x, 1.2, z), Vector3(0.14, 2.4, 0.14), Folds.I, Color("#8a5a3b"))
			b.skin = PaperKit.CANVAS
	for k in 2:
		var cx := -2.3 + k * 4.6
		Folds.hip(b, Folds.at(cx, 2.4, 0), 4.9, 5.3, 2.0, [white, Color("#c4302b"), white, white], 0.0, 4, 0.0, PaperKit.CANVAS)
		b.skin = PaperKit.PLANKS
		Folds.strut(b, Vector3(cx, 4.3, 0), Vector3(cx, 5.4, 0), 0.08, Color("#8a5a3b"))
		b.skin = PaperKit.CANVAS
		b.box(Vector3(cx + 0.4, 5.2, 0), Vector3(0.8, 0.4, 0.04), Folds.I, Color("#2f6f8f"))
	for k in 24:      # the scalloped edge
		var x := -4.5 + k * 0.39
		b.box(Vector3(x, 2.25, 2.62), Vector3(0.36, 0.3 + 0.1 * (k % 2), 0.04), Folds.I, white if k % 2 else Color("#c4302b"))
	b.box(Vector3(0, 0.9, -2.3), Vector3(9.2, 1.8, 0.08), Folds.I, white.darkened(0.08))
	b.skin = PaperKit.PLANKS
	b.box(Vector3(-1.6, 0.5, 0.6), Vector3(4.0, 0.9, 0.9), Folds.I, Color("#c29a6d"), Color("#e6dfd0"))
	b.skin = PaperKit.CANVAS
	for k in 4:
		b.skin = PaperKit.CARD
		Folds.lathe(b, Folds.at(-3.0 + k * 0.9, 0.95, 0.6), [[0.14, 0.0], [0.16, 0.28], [0.0, 0.32]], [[Color("#c4302b"), Color("#e8b04a"), Color("#3f7a4a"), Color("#2f6f8f")][k]], 7)
		b.skin = PaperKit.CANVAS
	for k in 3:
		Folds.person(b, Folds.at(-2.6 + k * 1.5, 0, -0.5, 0.2 * k), [Color("#2f6f8f"), Color("#e8b04a"), Color("#a8332a")][k], Color("#4a4438"), Folk.SKINS[k], [Color("#c4302b"), Color("#2f8f8a"), Color("#e8b04a")][k], {"hat": "wool"})
	return b.mesh()


func _hut() -> Mesh:
	var b := PaperKit.Builder.new(32)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, 1.15, 0), Vector3(3.0, 2.3, 2.2), Folds.I, Color("#3f7a4a"))
	for k in 6:
		b.box(Vector3(-1.25 + k * 0.5, 1.15, 1.12), Vector3(0.05, 2.2, 0.04), Folds.I, Color("#336640"))
	b.box(Vector3(0, 1.45, 1.13), Vector3(2.0, 0.8, 0.08), Folds.I, Color("#ffdf9e"), Color(-1, 0, 0), true)
	b.box(Vector3(0, 1.0, 1.35), Vector3(2.3, 0.1, 0.5), Folds.I, Color("#c29a6d"))
	Folds.gable(b, Folds.at(0, 2.3, 0), 3.0, 2.2, 0.9, [Color("#5d6670"), Color("#6a737c")], 0.35, 3, Color("#3f7a4a"))
	b.skin = PaperKit.CARD
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 3.5, 0.6)), [[0.75, -0.1], [0.75, 0.12], [0.0, 0.13]], [Color("#33302f"), Color("#efe6d4")], 14, 0.0)      # the big clock
	b.skin = PaperKit.PLANKS
	for k in 12:
		var a := TAU * k / 12.0
		b.skin = PaperKit.CARD
		b.box(Vector3(cos(a) * 0.6, 3.5 + sin(a) * 0.6, 0.75), Vector3(0.08, 0.08, 0.03), Folds.I, Color("#33302f"))
		b.skin = PaperKit.PLANKS
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 3.74, 0.76), Vector3(0.07, 0.5, 0.03), Folds.I, Color("#33302f"))
	b.box(Vector3(0.17, 3.5, 0.76), Vector3(0.36, 0.07, 0.03), Folds.I, Color("#c4302b"))
	b.skin = PaperKit.PLANKS
	return b.mesh()


func _phone_box() -> Mesh:
	var b := PaperKit.Builder.new(33)
	var red := Color("#c4302b")
	b.box(Vector3(0, 0.1, 0), Vector3(1.1, 0.2, 1.1), Folds.I, Color("#55504c"))
	b.box(Vector3(0, 1.25, 0), Vector3(0.96, 2.3, 0.96), Folds.I, red)
	b.box(Vector3(0, 2.5, 0), Vector3(1.08, 0.3, 1.08), Folds.I, red.lightened(0.05))
	Folds.hip(b, Folds.at(0, 2.65, 0), 1.0, 1.0, 0.22, [red], 0.0, 2)
	for f: Array in Folds.faces(0.96, 0.96):
		var w := Folds.on_wall(Folds.I, f, 0.0, 1.3)
		b.box(Vector3(0, 0.0, 0.02), Vector3(0.68, 1.75, 0.05), w, Color("#ffe6ae"), Color(-1, 0, 0), true)
		for k in 7:
			b.box(Vector3(0, -0.75 + k * 0.25, 0.05), Vector3(0.7, 0.04, 0.03), w, red)
		for x: float in [-0.12, 0.12]:
			b.box(Vector3(x, 0, 0.05), Vector3(0.04, 1.75, 0.03), w, red)
		b.box(Vector3(0, 1.2, 0.07), Vector3(0.7, 0.17, 0.03), w, Color("#efe6d4"))
	return b.mesh()


func _signpost() -> Mesh:
	var b := PaperKit.Builder.new(34)
	for k in 6:
		b.box(Vector3(0, 0.3 + k * 0.5, 0), Vector3(0.16, 0.5, 0.16), Folds.I, Color("#33302f") if k % 2 else Color("#efe6d4"))
	for a: Array in [[2.7, 0.3, 1.0], [2.3, -0.4, -1.0], [1.9, 0.1, 1.0]]:
		var xf := Folds.at(0, a[0], 0.1, a[1])
		b.box(Vector3(a[2] * 0.85, 0, 0), Vector3(1.5, 0.32, 0.06), xf, Color("#efe6d4"))
		var c := PaperKit.lin(Color("#efe6d4"))
		b.tri3(xf * Vector3(a[2] * 1.6, 0.24, 0.03), xf * Vector3(a[2] * 1.6, -0.24, 0.03), xf * Vector3(a[2] * 2.0, 0, 0.03), Vector3.BACK, c, c, c)
		b.box(Vector3(a[2] * 0.8, 0, 0.04), Vector3(1.1, 0.09, 0.02), xf, Color("#33302f"))
	return b.mesh()


## A turf bank cut into steps, with people in bright anoraks on straw bales.
func _bank() -> Mesh:
	var b := PaperKit.Builder.new(35)
	b.skin = PaperKit.STONE
	var coats := [Color("#c4302b"), Color("#2f6f8f"), Color("#e8b04a"), Color("#3f7a4a"), Color("#8a5a86"), Color("#e07a35"), Color("#3a4a8a")]
	for r in 3:
		var y := 0.55 + r * 0.6
		b.box(Vector3(0, y * 0.5 - 0.3, -1.2 * r), Vector3(11.0 - r * 1.2, y + 0.6, 1.3), Folds.I, Color("#7a5f3e"), [Color("#6d8539"), Color("#7b8a3e"), Color("#5f7a34")][r])
		for k in 7 - r:
			var x := -4.4 + r * 0.6 + k * 1.45
			var i := (k * 3 + r * 5) % 7
			if (k + r) % 4 == 3:
				b.skin = PaperKit.THATCH
				b.box(Vector3(x, y + 0.24, -1.2 * r), Vector3(1.0, 0.48, 0.55), Folds.at(0, 0, 0), Color("#c9a043"), Color("#dcb95a"))
				b.skin = PaperKit.STONE
				continue
			Folds.person(b, Folds.at(x, y, -1.2 * r, 0.3 * sin(k * 2.0 + r)), coats[i], Color("#3b4252"), Color("#e8bf98"), coats[(i + 3) % 7], {"light": true, "hat": ["wool", "cap", "wool"][k % 3]})
			if (k + r) % 3 == 0:      # an umbrella
				Folds.strut(b, Vector3(x + 0.35, y + 1.0, -1.2 * r), Vector3(x + 0.35, y + 2.2, -1.2 * r), 0.05, Color("#33302f"))
				b.skin = PaperKit.CANVAS
				Folds.lathe(b, Folds.at(x + 0.35, y + 1.9, -1.2 * r), [[0.85, 0.0], [0.5, 0.3], [0.0, 0.45]], [coats[(i + 2) % 7], Color("#efe6d4")], 8, 0.14)
				b.skin = PaperKit.STONE
	return b.mesh()


func _cairn() -> Mesh:
	var b := PaperKit.Builder.new(36)
	b.skin = PaperKit.ROCK
	for k in 7:
		var r := 1.15 - k * 0.15
		Folds.lathe(b, Folds.at(0.06 * sin(k * 2.0), k * 0.34, 0.06 * cos(k * 3.0), k * 0.7), [[r * 0.86, 0.0], [r, 0.14], [r * 0.85, 0.34], [0.0, 0.35]], [STONE[k % 3], STONE[(k + 1) % 3], STONE[(k + 2) % 3]], 7, 0.1)
	return b.mesh()


## The summit banner on two posts of the old gate.
func _arch() -> Mesh:
	var b := PaperKit.Builder.new(37)
	for x: float in [-1.0, 1.0]:
		var xf := Folds.at(x * 8.0, 0, 0)
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(0, 2.6, 0), Vector3(1.3, 5.6, 1.3), xf, STONE[0])
		b.skin = PaperKit.CARD
		for k in 5:
			b.skin = PaperKit.BLOCKS
			b.box(Vector3(0, 0.6 + k * 1.05, 0), Vector3(1.42, 0.5, 1.42), xf, STONE[1 + k % 2])
			b.skin = PaperKit.CARD
		b.skin = PaperKit.BLOCKS
		b.box(Vector3(0, 5.6, 0), Vector3(1.7, 0.4, 1.7), xf, STONE[2])
		Folds.lathe(b, xf * Folds.at(0, 5.8, 0), [[0.6, 0.0], [0.7, 0.5], [0.0, 1.2]], [STONE[1], STONE[2]], 8)
		b.skin = PaperKit.CARD
	b.skin = PaperKit.CANVAS
	b.box(Vector3(0, 5.6, 0), Vector3(14.6, 1.7, 0.12), Folds.I, Color("#2f6f8f"))
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 6.38, 0.03), Vector3(14.6, 0.16, 0.14), Folds.I, Color("#efe6d4"))
	b.box(Vector3(0, 4.82, 0.03), Vector3(14.6, 0.16, 0.14), Folds.I, Color("#efe6d4"))
	for k in 9:      # a row of peaks
		var x := -5.6 + k * 1.4
		var c := PaperKit.lin(Color("#efe6d4") if k % 2 == 0 else Color("#e8b04a"))
		for z: float in [-0.08, 0.08]:
			b.skin = PaperKit.CANVAS
			b.tri3(Vector3(x - 0.75, 5.05, z), Vector3(x + 0.75, 5.05, z), Vector3(x, 6.1 - 0.25 * (k % 2), z), Vector3(0, 0, signf(z)), c, c, c)
			b.skin = PaperKit.CARD
	return b.mesh()


func loops(_kit: Sfx) -> Array:
	return [["wind", Sfx.loop("wind")], ["fall", Sfx.loop("fall")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for k in _rotors.size():
		_rotors[k].rotate_object_local(Vector3.BACK, delta * (1.1 + 0.15 * k))
	_blink.visible = fmod(_clock, 1.6) < 0.8
	_pennant.rotation.y = 0.5 + 0.25 * sin(_clock * 2.6) + 0.12 * sin(_clock * 6.1)
	if _sounds.has("wind"):
		var high: float = clampf(_track.elev[car.ti] / 30.0, 0.0, 1.0)
		_sounds.wind.loud = move_toward(_sounds.wind.loud, -80.0 if quiet else lerpf(-34.0, -9.0, sqrt(high)), delta * 30.0)
	var j: Dictionary = _track.jumps[0]
	near_sound("fall", car, _track.pos_at(j.lip + j.gap * 0.5), 60.0, -14.0, quiet, delta)
