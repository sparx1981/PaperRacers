class_name Railway
extends Node3D
## A line on a viaduct or trestle straight over a circuit, and the train that thunders across it as the player comes near.

## Where each runs: middle, direction, height of the rails, what it stands on, which train.
const LINES := {
	"lake": [Vector2(2, 66), 1.5708, 11.6, "stone", "steam"], "lakes": [Vector2(11, 123), 1.40, 12.6, "arches", "express"],
	"canyon": [Vector2(-34, 75), 1.75, 18.8, "timber", "western"], "desk": [Vector2(-32, 89), 1.5708, 9.0, "toy", "toy"]}
const GLASS := Color("#5a6f80")
const DARK := Color("#26262c")
const IRON := Color("#4a4a52")
const BRASS := Color("#e2b04a")
const CREAM := Color("#f0e4cb")
const LIVERY := {"steam": [Color("#2f6b45"), Color("#b5382f")], "western": [Color("#a8322b"), Color("#c98a3a")], "toy": [Color("#2f7fc4"), Color("#e8b23a")], "express": [Color("#2f5fb0"), Color("#eef0f2")]}
const LEG := 8.7       # a leg stands at least this far from the middle of any road

var _track: Track
var _from: Vector2
var _way: Vector2
var _long := 0.0
var _high := 0.0
var _kind := ""
var _speed := 17.0
var _pace := 17.0
var _head := 0.0
var _dir := 1.0
var _wait := 2.0
var _cars: Array = []        # [node, how far behind the engine, [wheels], radius]
var _rods: Array = []
var _mains: Array = []       # the long rods of the western engine: [node, side]
var _smoke: CPUParticles3D
var _whistled := false
var _over: Array = []        # where it crosses the road: [lap distance, how far along the line]
var _met := -1                # the crossing it was last sent to meet the player at
var _train := 0.0
var _turn := 0.0
var _card: Material


func build(track: Track, world: World, scenery: Scenery) -> void:
	_track = track
	_card = scenery.still if scenery.still else scenery._track_mat
	var spec: Array = LINES[track.id]
	_way = Vector2.from_angle(spec[1])
	_high = spec[2]
	_kind = spec[4]
	var box := track.bounds.grow(78.0)
	var a := 0.0
	var c := 0.0
	while box.has_point(spec[0] + _way * (c + 2.0)):
		c += 2.0
	while box.has_point(spec[0] - _way * (a + 2.0)):
		a += 2.0
	_from = spec[0] - _way * a
	_long = a + c
	_bridge(spec[3])
	var last := -20.0
	for z in range(0, int(_long)):
		var i := track.nearest(_from + _way * z)
		if i >= 0 and z - last > 8.0 and track.pts[i].distance_to(_from + _way * z) < 1.6:
			_over.append([track.length * i / track.pts.size(), float(z)])
			track.roof(track.length * i / track.pts.size())
			last = z
	var k := 0.0
	while k < _long:
		scenery._keep_clear.append([_from + _way * k, 3.4])
		k += 3.0
	_make_train(world)


func _add(b: PaperKit.Builder, under: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = Boards.skin(m.mesh, _card)
	under.add_child(m)
	return m


# --- the bridge ----------------------------------------------------------------------------------------------

func _bridge(what: String) -> void:
	var frame := Transform3D(Basis(Vector3.UP, atan2(_way.x, _way.y)), Vector3(_from.x, 0, _from.y))      # z along the line
	var spots: Array = []      # where a pier may stand
	var step := 6.0 if what == "timber" else 9.0
	var z := 0.0
	while z <= _long:
		var p := _from + _way * z
		var side := Vector2(_way.y, -_way.x)
		if _track.clearance(p + side * 1.6) > LEG and _track.clearance(p - side * 1.6) > LEG and _track.ground(p) < _high - 1.2:
			spots.append(z)
			z += step
		else:
			z += 1.0
	var cell := 48.0      # in lengths, so that what is out of sight is not drawn
	var n := ceili(_long / cell)
	for q in n:
		var b := PaperKit.Builder.new(300 + q)
		b.wear = 0.5 if what != "toy" else 0.15
		var z0 := q * cell
		var z1 := minf(z0 + cell, _long)
		_deck(b, frame, z0, z1, what)
		for i in spots.size():
			if spots[i] >= z0 and spots[i] < z1:
				_pier(b, frame, spots[i], what)
				if i + 1 < spots.size():
					_span(b, frame, spots[i], spots[i + 1], what)
		_add(b)


func _deck(b: PaperKit.Builder, xf: Transform3D, z0: float, z1: float, what: String) -> void:
	var y := _high
	var mid := (z0 + z1) * 0.5
	var l := z1 - z0
	var wood := Color("#8a5f3c")
	match what:
		"timber":
			for x: float in [-0.85, 0.85]:
				b.box(Vector3(x, y - 0.62, mid), Vector3(0.34, 0.5, l), xf, wood.darkened(0.12), wood)
		"toy":
			b.box(Vector3(0, y - 0.36, mid), Vector3(3.0, 0.24, l), xf, Color("#e9c46a"), Color("#f2d588"))      # a wooden ruler
			for k in int(l):
				var long := 1.0 if k % 5 == 0 else 0.55
				b.box(Vector3(1.5 - long * 0.5, y - 0.235, z0 + k), Vector3(long, 0.02, 0.09), xf, DARK)
		_:
			var stone := Color("#b9a98e") if what == "stone" else Color("#e2d9c6")
			b.skin = PaperKit.STONE
			b.wear = 0.0      # stone neither rusts nor flakes
			b.box(Vector3(0, y - 0.72, mid), Vector3(3.4, 0.7, l), xf, stone, stone.lightened(0.05))
			for x: float in [-1.75, 1.75]:
				b.box(Vector3(x, y - 0.05, mid), Vector3(0.34, 1.0, l), xf, stone.lightened(0.05), stone.lightened(0.16))
			b.skin = PaperKit.CARD
			b.wear = 0.5
			b.box(Vector3(0, y - 0.30, mid), Vector3(3.0, 0.16, l), xf, Color("#8b7f73"))
	b.skin = PaperKit.PLANKS
	var k := z0 + 0.4
	while k < z1:
		b.box(Vector3(0, y - 0.18, k), Vector3(2.5 if what != "timber" else 3.0, 0.14, 0.34), xf, (wood if what != "toy" else Color("#b5382f")).darkened(0.05 + 0.06 * fmod(k * 3.7, 2.0)))
		k += 0.9 if what != "toy" else 2.0
	b.skin = PaperKit.CARD
	for x: float in [-0.72, 0.72]:
		b.box(Vector3(x, y - 0.05, mid), Vector3(0.12, 0.14, l), xf, IRON, Color("#b9bec4"))


func _pier(b: PaperKit.Builder, xf: Transform3D, z: float, what: String) -> void:
	var p := _from + _way * z
	var g := _track.ground(p) - 0.8
	var y := _high - 0.9
	var tall := y - g
	match what:
		"timber":
			var wood := Color("#7d5535")
			b.skin = PaperKit.PLANKS
			b.box(Vector3(0, y + 0.02, z), Vector3(3.0, 0.32, 0.4), xf, wood)
			for x: float in [-1.0, -0.35, 0.35, 1.0]:
				Folds.strut(b, xf * Vector3(x, y, z), xf * Vector3(x * (1.0 + tall * 0.11), g, z), 0.28, wood.darkened(0.08 * absf(x)))
			var h := y
			var flip := 1.0
			while h - 3.4 > g:
				var w0 := 1.0 + (y - h) * 0.11
				var w1 := 1.0 + (y - h + 3.4) * 0.11
				b.box(Vector3(0, h - 3.4, z), Vector3(w1 * 2.3, 0.22, 0.3), xf, wood.lightened(0.06))
				Folds.strut(b, xf * Vector3(-w0 * flip, h, z + 0.18), xf * Vector3(w1 * flip, h - 3.4, z + 0.18), 0.16, wood.lightened(0.1))
				Folds.strut(b, xf * Vector3(w0 * flip, h, z - 0.18), xf * Vector3(-w1 * flip, h - 3.4, z - 0.18), 0.16, wood)
				h -= 3.4
				flip = -flip
			b.skin = PaperKit.CARD
		"toy":      # stood on whatever was lying about: cotton reels, a stack of dice
			var col: Color = [Color("#d8402f"), Color("#3f8fd0"), Color("#4f9a5a"), Color("#e8b23a")][int(z / 9.0) % 4]
			for k in 2:
				var h := tall * 0.5
				Folds.lathe(b, xf * Transform3D(Basis(), Vector3(0, g + k * h, z)), [[1.25, 0.0], [1.25, h * 0.14], [0.8, h * 0.2], [0.8, h * 0.8], [1.25, h * 0.86], [1.25, h], [0.0, h]], [Color("#e2c79a"), Color("#d6b985"), col, Color("#d6b985"), Color("#e2c79a")], 12, 0.06)
		_:
			var stone := Color("#ad9d82") if what == "stone" else Color("#d9cfba")
			b.skin = PaperKit.BLOCKS
			b.wear = 0.0
			b.prism(PackedVector2Array([Vector2(-1.35, g), Vector2(1.35, g), Vector2(0.95, y), Vector2(-0.95, y)]), -1.6, 1.6, xf * Transform3D(Basis(), Vector3(0, 0, z)), stone)
			b.box(Vector3(0, y - 0.1, z), Vector3(3.7, 0.4, 2.3), xf, stone.lightened(0.1))
			b.skin = PaperKit.CARD
			b.wear = 0.5


## What carries the rails from pier to pier: arches where it is near, a girder where a road goes under.
func _span(b: PaperKit.Builder, xf: Transform3D, z0: float, z1: float, what: String) -> void:
	var l := z1 - z0
	var y := _high - 1.05
	if what == "toy":
		return
	if what != "timber" and l < 10.5:
		var stone := Color("#b3a388") if what == "stone" else Color("#ded4c0")
		b.skin = PaperKit.STONE
		b.wear = 0.0
		var r := l * 0.5 - 0.95
		var mid := (z0 + z1) * 0.5
		for s: float in [-1.6, 1.6]:
			var out := (xf.basis * Vector3(signf(s), 0, 0)).normalized()
			for k in 8:
				var a := PI * k / 8.0
				var c := PI * (k + 1) / 8.0
				var p0 := Vector3(s, y - r + sin(a) * r, mid - cos(a) * r)
				var p1 := Vector3(s, y - r + sin(c) * r, mid - cos(c) * r)
				b.quad(xf * p0, xf * p1, xf * Vector3(s, y + 0.3, p1.z), xf * Vector3(s, y + 0.3, p0.z), out, PaperKit.lin(stone))
				if s < 0.0:      # the underside
					var q0 := Vector3(-s, p0.y, p0.z)
					var q1 := Vector3(-s, p1.y, p1.z)
					b.quad(xf * p0, xf * p1, xf * q1, xf * q0, (xf.basis * Vector3(0, -sin((a + c) * 0.5), cos((a + c) * 0.5))).normalized(), PaperKit.lin(stone.darkened(0.25)))
		b.skin = PaperKit.CARD
		b.wear = 0.5
	elif l > 10.0:
		var paint := Color("#a8432f") if what == "timber" else Color("#5f7f8f") if what == "arches" else Color("#8a3f34")
		var n := maxi(int(l / 3.0), 3)
		for s: float in [-1.75, 1.75]:
			b.box(Vector3(s, y + 0.25, (z0 + z1) * 0.5), Vector3(0.24, 0.3, l), xf, paint)
			b.box(Vector3(s, y + 2.75, (z0 + z1) * 0.5), Vector3(0.24, 0.26, l - l / n), xf, paint.lightened(0.08))
			for k in n:
				var a := z0 + l * k / n
				var c := z0 + l * (k + 1) / n
				var m := (a + c) * 0.5
				Folds.strut(b, xf * Vector3(s, y + 0.3, a), xf * Vector3(s, y + 2.7, m), 0.18, paint)
				Folds.strut(b, xf * Vector3(s, y + 2.7, m), xf * Vector3(s, y + 0.3, c), 0.18, paint.darkened(0.1))


# --- the train -----------------------------------------------------------------------------------------------

func _wheels(under: Node3D, r: float, zs: Array, col: Color, wide := 0.66) -> Array:
	var b := PaperKit.Builder.new(41)
	for s: float in [-1.0, 1.0]:
		var hub := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * wide, 0, 0))
		Folds.lathe(b, hub, [[r * 0.2, 0.09], [r, 0.09], [r, -0.09], [r * 0.2, -0.09]], [col, IRON.lightened(0.25), col], 12, 0.04)
		for k in 6:
			var a := TAU * k / 6.0
			b.box(Vector3(0, r * 0.5, 0), Vector3(0.24, r * 0.9, r * 0.13), Transform3D(Basis(Vector3.RIGHT, a), Vector3(s * wide, 0, 0)), col.lightened(0.25))
	var mesh := b.mesh()
	var made: Array = []
	for z: float in zs:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = _card
		m.position = Vector3(0, r + 0.03, z)
		under.add_child(m)
		made.append(m)
	return made


func _make_train(world: World) -> void:
	var paint: Array = LIVERY[_kind]
	var engine := Node3D.new()
	add_child(engine)
	if _kind == "express":
		_speed = 34.0
		for k in 6:
			var car := engine if k == 0 else Node3D.new()
			if k > 0:
				add_child(car)
			_add(_express(paint, k == 0, k == 5), car)
			_cars.append([car, k * 13.2, [], 1.0])
		_train = 6 * 13.2
	elif _kind == "western":
		_make_western(engine)
		_puffs(world)
	else:
		_add(_loco(paint), engine)
		var big := 0.82
		var drive := _wheels(engine, big, [-0.2, -2.0], paint[0].lerp(Color("#c4302b"), 0.7))
		var small := _wheels(engine, 0.44, [2.0, 3.1], paint[0].lerp(Color("#c4302b"), 0.7))
		for s: float in [-1.0, 1.0]:
			var r := PaperKit.Builder.new(42)
			r.box(Vector3(s * 0.86, 0, -1.1), Vector3(0.1, 0.16, 2.2), Transform3D(), Color("#c9ced2"))
			var rod := _add(r, engine)
			_rods.append([rod, big, s])
		_cars.append([engine, 0.0, drive, big])
		_cars.append([engine, 0.0, small, 0.44])
		var tender := Node3D.new()
		add_child(tender)
		_add(_tender(paint), tender)
		_cars.append([tender, 6.3, _wheels(tender, 0.44, [-1.1, 1.1], DARK), 0.44])
		var at := 6.3 + 2.0
		for k in 5 if _kind != "toy" else 4:
			var car := Node3D.new()
			add_child(car)
			var freight := _kind == "toy"
			var half := 3.9 if freight else 4.6
			_add(_wagon(k, paint) if freight else _coach(paint, k), car)
			at += half + 0.35
			_cars.append([car, at, _wheels(car, 0.42, [-half + 1.3, half - 1.3], DARK), 0.42])
			at += half
		_train = at
		_puffs(world)
	_head = -30.0


func _puffs(world: World) -> void:
	_smoke = world.puffs(34, 2.4, 2.6)
	_smoke.color = Color(0.93, 0.92, 0.90, 0.75)
	_smoke.direction = Vector3.UP
	_smoke.spread = 14.0
	_smoke.gravity = Vector3(0, 1.2, 0)
	_smoke.initial_velocity_min = 3.0
	_smoke.initial_velocity_max = 5.0


func _set_wheels(under: Node3D, mesh: Mesh, r: float, zs: Array) -> Array:
	var made: Array = []
	for z: float in zs:
		var w := MeshInstance3D.new()
		w.mesh = mesh
		w.material_override = _card
		w.position = Vector3(0, r + 0.03, z)
		under.add_child(w)
		made.append(w)
	return made


func _make_western(engine: Node3D) -> void:
	var line := "RED CANYON" if _track.id == "canyon" else "DUSTY GULCH"
	var red := Color("#b8352a")
	var small := WesternTrain.wheels(0.44, 8, red)
	_add(WesternTrain.engine(), engine)
	_cars.append([engine, 0.0, _set_wheels(engine, WesternTrain.wheels(0.82, 14, red, 0.4), 0.82, [-0.2, -2.0]), 0.82])
	_cars.append([engine, 0.0, _set_wheels(engine, small, 0.44, [2.0, 3.1]), 0.44])
	for s: float in [-1.0, 1.0]:
		_rods.append([_add(WesternTrain.side_rod(s), engine), 0.82, s])
		_mains.append([_add(WesternTrain.main_rod(s, 1.75), engine), s])
	var tender := Node3D.new()
	add_child(tender)
	_add(WesternTrain.tender(line), tender)
	_cars.append([tender, 6.3, _set_wheels(tender, small, 0.44, [-1.1, 1.1]), 0.44])
	var iron := WesternTrain.wheels(0.42, 6, IRON)
	var at := 6.3 + 2.0
	for k in 5:
		var car := Node3D.new()
		add_child(car)
		var half := 3.9 if k % 2 else 4.6
		var axles := [half - 0.75, half - 1.95, 0.75 - half, 1.95 - half]
		var b: PaperKit.Builder
		match k:
			1: b = WesternTrain.logs(axles)
			3: b = WesternTrain.van(line, axles)
			4: b = WesternTrain.caboose(line, axles)
			_: b = WesternTrain.coach(k, line, axles)
		_add(b, car)
		at += half + 0.35
		_cars.append([car, at, _set_wheels(car, iron, 0.42, axles), 0.42])
		at += half
	_train = at


## Rods go round with the pins they are on; a main rod points at the crosshead that slides to and fro.
func _run_rods() -> void:
	for r: Array in _rods:
		var a: float = _turn / float(r[1]) + (0.0 if r[2] > 0.0 else PI * 0.5)
		(r[0] as Node3D).position = Vector3(0, float(r[1]) + 0.03 + cos(a) * 0.4, sin(a) * 0.4 - (0.0 if _mains.is_empty() else 1.1))
	for r: Array in _mains:
		var a: float = _turn / 0.82 + (0.0 if r[1] > 0.0 else PI * 0.5)
		var y := 0.85 + cos(a) * 0.4
		(r[0] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, asin((y - 0.88) / 1.75)), Vector3(0, y, -0.2 + sin(a) * 0.4))


func _loco(paint: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(43)
	b.wear = 0.45 if _kind != "toy" else 0.15
	var I := Transform3D()
	var ahead := Basis(Vector3.RIGHT, PI * 0.5)      # lathes along z
	b.box(Vector3(0, 0.95, 0.2), Vector3(1.9, 0.3, 7.0), I, DARK, IRON)
	Folds.lathe(b, Transform3D(ahead, Vector3(0, 2.05, 0)), [[0.94, -1.3], [0.94, 1.0], [0.99, 1.0], [0.99, 1.14], [0.92, 1.14], [0.92, 2.6], [0.98, 2.6], [0.98, 3.6], [0.80, 3.72], [0.0, 3.78]],
		[paint[0], BRASS, BRASS, BRASS, paint[0].lightened(0.05), DARK, DARK, IRON, DARK], 14, 0.05)
	b.box(Vector3(0, 2.05, 3.80), Vector3(0.36, 0.36, 0.1), I, BRASS)
	Folds.lathe(b, Folds.at(0, 2.85, 3.05), [[0.34, 0.0], [0.28, 0.25], [0.30, 0.95], [0.42, 1.02], [0.42, 1.2], [0.0, 1.21]], [DARK, DARK, DARK, BRASS, DARK], 10, 0.08)
	b.box(Vector3(0, 1.0, 3.72), Vector3(2.4, 0.42, 0.18), I, Color("#c4302b"))
	for s: float in [-0.8, 0.8]:
		Folds.lathe(b, Transform3D(ahead, Vector3(s, 1.0, 3.8)), [[0.12, 0.0], [0.12, 0.3], [0.30, 0.3], [0.30, 0.4], [0.0, 0.41]], [IRON, IRON, Color("#9aa0a6"), IRON], 8, 0.05)
	b.box(Vector3(0, 3.1, 3.78), Vector3(0.34, 0.34, 0.2), I, Color("#fff0c0"), Color(-1, 0, 0), true)
	for d: Array in [[1.7, 0.36, BRASS if _kind != "steam" else paint[0]], [0.35, 0.32, BRASS]]:
		Folds.lathe(b, Folds.at(0, 2.9, d[0]), [[d[1], 0.0], [d[1], 0.3], [d[1] * 0.7, 0.55], [0.0, 0.62]], [d[2], (d[2] as Color).lightened(0.1), d[2]], 10, 0.05)
	for s: float in [-1.0, 1.0]:      # running boards, cylinders, handrail
		b.box(Vector3(s * 1.08, 1.32, 0.9), Vector3(0.42, 0.08, 5.0), I, DARK, Color("#8a5f3c"))
		b.box(Vector3(s * 1.02, 0.85, 2.7), Vector3(0.44, 0.52, 0.95), I, paint[0].darkened(0.1), BRASS)
		Folds.strut(b, Vector3(s * 1.0, 2.35, -1.2), Vector3(s * 1.0, 2.35, 3.4), 0.05, BRASS)
	b.box(Vector3(0, 1.75, -2.35), Vector3(2.3, 1.4, 2.1), I, paint[0])
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.12, 3.0, -1.42), Vector3(0.12, 1.2, 0.24), I, paint[0])
		b.box(Vector3(s * 1.12, 3.0, -3.28), Vector3(0.12, 1.2, 0.24), I, paint[0])
		b.box(Vector3(s * 1.17, 1.8, -2.35), Vector3(0.03, 0.8, 1.5), I, paint[0].lightened(0.12))
		b.box(Vector3(s * 0.62, 2.95, -1.33), Vector3(0.66, 0.7, 0.06), I, GLASS)
	b.box(Vector3(0, 2.6, -1.36), Vector3(2.2, 0.3, 0.08), I, paint[0])
	b.prism(PackedVector2Array([Vector2(-3.6, 3.55), Vector2(-1.05, 3.55), Vector2(-1.05, 3.68), Vector2(-3.6, 3.68)]), -1.4, 1.4, I, DARK)
	b.box(Vector3(0, 3.76, -2.35), Vector3(1.9, 0.12, 2.2), I, IRON)
	Folds.person(b, Folds.at(0.5, 1.9, -2.5), Color("#38507a"), Color("#38425a"), Color("#e8bf98"), Color("#38507a"), {"hat": "cap", "pose": "hold"})
	return b


func _tender(paint: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(44)
	b.wear = 0.45 if _kind != "toy" else 0.15
	b.box(Vector3(0, 0.95, 0), Vector3(1.9, 0.26, 3.8), Transform3D(), DARK)
	b.box(Vector3(0, 1.72, 0), Vector3(2.2, 1.3, 3.6), Transform3D(), paint[0])
	b.box(Vector3(0, 2.34, 0), Vector3(2.34, 0.12, 3.74), Transform3D(), BRASS)
	b.box(Vector3(0, 1.72, 0), Vector3(2.24, 0.7, 2.7), Transform3D(), paint[0].lightened(0.1))
	b.wear = 0.0
	for k in 14:
		Folds.lathe(b, Folds.at(-0.7 + (k % 4) * 0.47, 2.36, -1.3 + (k / 4) * 0.8, k), [[0.42, 0.0], [0.38, 0.28], [0.0, 0.5]], [Color("#33302f"), Color("#46424a")], 6, 0.12)
	return b


func _coach(paint: Array, k: int) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(45 + k)
	b.wear = 0.4
	var I := Transform3D()
	b.box(Vector3(0, 0.95, 0), Vector3(1.9, 0.24, 9.2), I, DARK)
	b.box(Vector3(0, 1.65, 0), Vector3(2.5, 1.2, 9.0), I, paint[1])
	b.box(Vector3(0, 2.62, 0), Vector3(2.46, 0.75, 8.9), I, GLASS)
	b.box(Vector3(0, 3.08, 0), Vector3(2.5, 0.24, 9.0), I, CREAM)
	b.prism(PackedVector2Array([Vector2(-4.75, 3.2), Vector2(4.75, 3.2), Vector2(4.55, 3.5), Vector2(-4.55, 3.5)]), -1.4, 1.4, I, Color("#5f5a58"))
	b.box(Vector3(0, 3.62, 0), Vector3(1.2, 0.26, 7.8), I, Color("#77706c"))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.27, 2.2, 0), Vector3(0.05, 0.1, 9.0), I, BRASS)
		for q in 9:
			b.box(Vector3(s * 1.25, 2.62, -4.4 + q * 1.1), Vector3(0.08, 0.76, 0.24), I, CREAM)
			if q < 8 and (q * 5 + k) % 3 > 0:
				b.box(Vector3(s * 1.24, 2.6, -3.85 + q * 1.1), Vector3(0.05, 0.6, 0.72), I, Color("#ffe2a0"), Color(-1, 0, 0), true)
	return b


func _wagon(k: int, paint: Array) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(52 + k)
	b.wear = 0.6 if _kind != "toy" else 0.15
	var I := Transform3D()
	var col: Color = [paint[1], Color("#4f8a5a"), Color("#d8402f"), Color("#8a5fa8")][k % 4]
	b.box(Vector3(0, 0.95, 0), Vector3(1.9, 0.24, 7.6), I, DARK)
	b.box(Vector3(0, 1.7, 0), Vector3(2.4, 1.3, 7.4), I, col)
	b.box(Vector3(0, 2.3, 0), Vector3(2.55, 0.16, 7.55), I, col.lightened(0.2))
	b.box(Vector3(0, 2.36, 0), Vector3(2.0, 0.1, 7.0), I, DARK)
	for q in 12:      # sweets and building blocks
		var c: Color = [Color("#ff6f9a"), Color("#6fd0ff"), Color("#ffd23a"), Color("#8ee06a"), Color("#c58aff")][(q + k) % 5]
		b.box(Vector3(-0.6 + (q % 3) * 0.6, 2.6 + 0.1 * (q % 2), -2.7 + (q / 3) * 1.8), Vector3(0.72, 0.62, 0.8), Transform3D(Basis(Vector3.UP, q * 0.7), Vector3.ZERO) if false else I, c, c.lightened(0.2))
	return b


func _express(paint: Array, first: bool, last: bool) -> PaperKit.Builder:
	var b := PaperKit.Builder.new(60)
	b.wear = 0.12
	var I := Transform3D()
	var low := -6.4
	var top := 6.4
	b.box(Vector3(0, 0.55, 0), Vector3(2.0, 0.8, 12.0), I, DARK)
	if first or last:      # a long pointed nose
		var s := 1.0 if first else -1.0
		var xf := Transform3D(Basis(Vector3.UP, 0.0 if first else PI), Vector3.ZERO)
		b.prism(PackedVector2Array([Vector2(-6.4, 0.9), Vector2(6.2, 0.55), Vector2(6.5, 1.1), Vector2(3.6, 2.7), Vector2(1.8, 3.4), Vector2(-6.4, 3.5)]), -1.3, 1.3, xf, paint[1], {3: GLASS})
		b.prism(PackedVector2Array([Vector2(-6.42, 1.5), Vector2(5.9, 1.05), Vector2(5.0, 1.75), Vector2(-6.42, 2.1)]), -1.34, 1.34, xf, paint[0])
		for q: float in [-0.8, 0.8]:
			b.box(Vector3(q, 1.0, 6.35), Vector3(0.4, 0.2, 0.2), xf, Color("#fff4d0") if s > 0.0 else Color("#ff5040"), Color(-1, 0, 0), true)
		for q in 5:
			for e: float in [-1.0, 1.0]:
				b.box(Vector3(e * 1.32, 2.55, -5.6 + q * 1.5), Vector3(0.05, 0.62, 1.0), xf, GLASS)
	else:
		b.box(Vector3(0, 2.2, 0), Vector3(2.6, 2.6, top - low), I, paint[1])
		b.box(Vector3(0, 1.8, 0), Vector3(2.66, 0.6, top - low), I, paint[0])
		for q in 8:
			for e: float in [-1.0, 1.0]:
				b.box(Vector3(e * 1.32, 2.7, -5.4 + q * 1.54), Vector3(0.05, 0.66, 1.1), I, GLASS if q % 3 else Color("#ffe2a0"))
	b.box(Vector3(0, 3.56, 0), Vector3(1.7, 0.14, 11.0 if not first and not last else 6.0), Transform3D(Basis(), Vector3(0, 0, 0 if not first and not last else (-2.6 if first else 2.6))), Color("#c4cad0"))
	return b


# --- running ---------------------------------------------------------------------------------------------------

func update(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
	var near := Geometry2D.get_closest_point_to_segment(car.pos, _from, _from + _way * _long)
	# Sent off so that it thunders over the road just as the player gets there.
	for k in _over.size():
		var d := wrapf(float(_over[k][0]) - car.s, -_track.length * 0.5, _track.length * 0.5)
		if k == _met and (d < 0.0 or d > 200.0):
			_met = -1
		if _met < 0 and not quiet and d > 100.0 and d < 150.0 and car.vel.length() > 12.0 and not _in_sight(car.pos):
			var ride: float = (d / car.vel.length() - 0.8) * _speed
			var z: float = _over[k][1]
			_dir = 1.0 if z > _long - z else -1.0
			_head = maxf((z if _dir > 0.0 else _long - z) - ride, 0.0)
			_met = k
			_wait = 0.0
			_whistled = false
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			# Off again: from whichever end lets it cross over the player's head.
			_dir = 1.0 if (near - _from).dot(_way) > _long * 0.5 else -1.0
			_head = 0.0
			_whistled = false
		for c: Array in _cars:
			(c[0] as Node3D).visible = false
		if _smoke:
			_smoke.emitting = false
		return
	var pace := _speed
	if _met >= 0:      # makes up time, or takes its time, to be there when the player is
		var d := wrapf(float(_over[_met][0]) - car.s, -_track.length * 0.5, _track.length * 0.5)
		var left: float = (_over[_met][1] if _dir > 0.0 else _long - float(_over[_met][1])) - _head
		if left > 0.0 and d > 0.0:
			pace = clampf(left / maxf(d / maxf(car.vel.length(), 8.0) - 0.8, 0.2), _speed * 0.55, _speed * 1.9)
	_pace = lerpf(_pace, pace, 1.0 - exp(-3.0 * delta))
	_head += _pace * delta
	_turn += _pace * delta
	for c: Array in _cars:
		var at: float = _head - c[1]
		var node: Node3D = c[0]
		node.visible = at > 0.0 and at < _long
		if not node.visible:
			continue
		var z := at if _dir > 0.0 else _long - at
		var p := _from + _way * z
		var w := _way * _dir
		node.position = Vector3(p.x, _high + 0.02 + 0.012 * sin(_turn * 1.7 + float(c[1])), p.y)
		node.rotation = Vector3(0, atan2(w.x, w.y), 0.006 * sin(_turn * 0.9 + float(c[1])))
		for wheel: Node3D in c[2]:
			wheel.rotation.x = _turn / float(c[3])
	_run_rods()
	var engine: Node3D = _cars[0][0]
	var off := Vector2(engine.position.x, engine.position.z).distance_to(car.pos)
	if _smoke:
		_smoke.emitting = engine.visible and off < 130.0
		if engine.visible:
			_smoke.position = engine.transform * Vector3(0, 4.5, 3.0)
	if not _whistled and engine.visible and off < 75.0:
		_whistled = true
		if sfx and not quiet:
			sfx.play_at("whistle" if _kind != "express" else "ship_horn", Vector2(engine.position.x, engine.position.z), car.pos, 110.0, -9.0, 1.0 if _kind != "toy" else 1.5)
	if _head - _train > _long:
		_wait = 7.0


func _in_sight(p: Vector2) -> bool:
	return _wait <= 0.0 and _cars.any(func(c: Array) -> bool: return (c[0] as Node3D).visible and Vector2(c[0].position.x, c[0].position.z).distance_to(p) < 80.0)
