extends Place
## Old Airfield: a wartime runway in the rain, with a control tower, hangars, parked planes to jump over, the bare
## ribs of a bombed hangar standing over the road, and an old biplane that keeps coming round.

const CREAM := Color("#d9d0be")
const SILVER := Color("#b4bcc2")
const OLIVE := Color("#75804f")
const RED := Color("#c8402e")
const BLUE := Color("#3b6f9c")
const GOLD := Color("#e0a63a")
const TIN := Color("#8d9a9c")
const GLASS := Color("#2f4a60")
const LAMP := Color("#ffe6a8")
const CONCRETE := [Color("#8f9290"), Color("#9a9c98"), Color("#858886"), Color("#a3a49e")]
const STRIP := Rect2(-12, 92, 185, 10)       # the short runway in the middle, where a fighter takes off over the road
const APRON := [STRIP, Rect2(-60, 14, 190, 46), Rect2(-112, -20, 396, 11), Rect2(-112, 9, 396, 9), Rect2(-20, 181, 130, 11), Rect2(-20, 152, 130, 11), Rect2(130, 14, 150, 24), Rect2(128, 116, 60, 50)]

var _biplane: Node3D
var _flyer: Node3D      # the fighter on the short runway
var _flyer_prop: Node3D
var _flyer_from := 0.0
var _prop: Node3D
var _dish: Node3D
var _socks: Array = []
var _heading := 0.0


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 1.4, "road": Color("#6d7274"), "loam": Color("#7f7a60"), "under": [Color("#8b8c86"), Color("#7d7e78")], "ends": Color("#7d7e78"),
		"wall": [CREAM, Color("#b9b19f"), Color("#c9c0ad")], "legs": "none", "rut": Color("#4b4128"), "dust": Color("#a8a290"), "line": Color("#e6e2d6"), "lamps": false, "patchy": 0.3,
		"paving": {"slabs": {"cols": [Color("#8a8f90"), Color("#969a99"), Color("#808586"), Color("#9ea19e")], "long": 6.0, "joint": Color("#54585a"), "grip": 1.0}},
		"sky": {"rain": [Color("#d2dae4"), 0.62, Color("#bccada"), 0.48, Color("#8596a4"), Color("#5f6a80")]}}


static func land(p: Vector2, t: Terrain) -> float:
	var out: float = t.out(p)
	return -0.05 + smoothstep(30.0, 110.0, out + t.roll(p) * 16.0) * (9.0 + t.roll(p) * 12.0)


func _paved(p: Vector2) -> bool:
	return APRON.any(func(r: Rect2) -> bool: return r.has_point(p))


func make() -> void:
	var grass := [Color("#6f8a4c"), Color("#7a9553"), Color("#648045"), Color("#879a58")]
	ground(_world.woodland(), func(p: Vector2, _h: float, _n: Vector3) -> Color:
		var c: Color = grass[_rng.randi() % 4]
		return c.lerp(Color("#a89a5c"), smoothstep(0.0, 0.3, _track.terrain.roll(p * 2.0)) * 0.5))
	var b := PaperKit.Builder.new(3)
	for r: Rect2 in APRON:      # slabs, a few of them cracked, sunk or gone, with grass in the joints
		var z := r.position.y + 2.5
		while z < r.end.y - 1.0:
			var x := r.position.x + 2.5
			while x < r.end.x - 1.0:
				var p := Vector2(x, z)
				x += 5.0
				if _track.clearance(p) < 9.4 or _track.ground(p) > 0.4 or _rng.randf() < 0.035:
					continue
				var tilt := Basis(Vector3.RIGHT, _rng.randf_range(-0.006, 0.006)) * Basis(Vector3.BACK, _rng.randf_range(-0.006, 0.006))
				var c: Color = CONCRETE[_rng.randi() % 4]
				if _rng.randf() < 0.10:
					c = c.darkened(0.14)
				b.box(Vector3.ZERO, Vector3(4.84, 0.3, 4.84), Transform3D(tilt, Vector3(p.x, -0.06, p.y)), c.darkened(0.2), c)
			z += 5.0
	add(b, _world.concrete(), false)
	var m := PaperKit.Builder.new(4)
	var white := PaperKit.lin(Color("#e6e2d6"))
	var yellow := PaperKit.lin(GOLD)
	for k in 6:      # the piano keys at the end of the runway, either side of the road
		for side: float in [-1.0, 1.0]:
			var z := side * (10.2 + k * 1.1)
			if absf(z) < 17.6 and k < 6:
				m.quad(Vector3(-108, 0.12, z), Vector3(-90, 0.12, z), Vector3(-90, 0.12, z + 0.6), Vector3(-108, 0.12, z + 0.6), Vector3.UP, white)
	var taxi := [Vector2(-54, 36), Vector2(-10, 36), Vector2(20, 26), Vector2(72, 26), Vector2(100, 40), Vector2(126, 40), Vector2(168, 28), Vector2(272, 28)]
	for k in taxi.size() - 1:      # the yellow line the planes follow to their stands
		var way: Vector2 = (taxi[k + 1] - taxi[k]).normalized()
		var side := Vector2(-way.y, way.x) * 0.16
		var pts := [taxi[k] - side, taxi[k + 1] - side, taxi[k + 1] + side, taxi[k] + side].map(func(q: Vector2) -> Vector3: return Vector3(q.x, 0.13, q.y))
		m.quad(pts[0], pts[1], pts[2], pts[3], Vector3.UP, yellow)
	for q: Vector2 in [Vector2(-34, 28), Vector2(0, 48), Vector2(36, 42), Vector2(66, 44), Vector2(112, 28)]:      # a ring round each stand
		for k in 28:
			var a := TAU * k / 28.0
			var c := TAU * (k + 0.62) / 28.0
			var u := Vector3(cos(a), 0, sin(a))
			var v := Vector3(cos(c), 0, sin(c))
			var at := Vector3(q.x, 0.13, q.y)
			m.quad(at + u * 7.0, at + v * 7.0, at + v * 7.4, at + u * 7.4, Vector3.UP, yellow)
	for k in 15:
		m.box(Vector3(STRIP.position.x + 8.0 + k * 12.0, 0.12, 97), Vector3(6.0, 0.05, 0.5), Folds.I, Color("#e6e2d6"))
	for k in 5:
		m.box(Vector3(STRIP.position.x + 3.0, 0.12, 93.4 + k * 1.8), Vector3(5.0, 0.05, 0.8), Folds.I, Color("#e6e2d6"))
	add(m, null, false)
	var l := PaperKit.Builder.new(5)
	var s := 10.0
	while s < _track.length:      # runway lights, white down the straights and blue round the bends
		var i := _track.index_at(s)
		var straight := absf(_track.pts[i].y) < 1.0 or absf(_track.pts[i].y - 172.0) < 1.0
		for side: float in [-9.6, 9.6]:
			var p := _track.pts[i] + _track.nrm[i] * side
			if not _track.in_gap(s) and _track.clearance(p) > 9.0 and _track.ground(p) < 1.0:
				l.box(Vector3(p.x, 0.22, p.y), Vector3(0.5, 0.3, 0.5), Folds.I, GOLD)
				l.box(Vector3(p.x, 0.48, p.y), Vector3(0.36, 0.26, 0.36), Folds.I, Color("#fff2cc") if straight else Color("#58b4ff"), Color(-1, 0, 0), true)
		s += 12.0
	for k in 13:
		for z: float in [91.2, 102.8]:
			l.box(Vector3(STRIP.position.x + k * 15.0, 0.2, z), Vector3(0.5, 0.4, 0.5), Folds.I, GOLD)
			l.box(Vector3(STRIP.position.x + k * 15.0, 0.5, z), Vector3(0.36, 0.26, 0.36), Folds.I, Color("#ff7a50") if k > 9 else Color("#8affa0"), Color(-1, 0, 0), true)
	add(l, null, false)
	_flyer = Node3D.new()
	add_child(_flyer)
	_flyer.scale = Vector3.ONE * 1.2
	_flyer.add_child(node_of(plane("fighter", RED, CREAM, false)))
	var blades := PaperKit.Builder.new(6)
	for k in 3:
		blades.box(Vector3(0, 0.8, 0), Vector3(0.24, 1.5, 0.08), Transform3D(Basis(Vector3.BACK, TAU * k / 3.0), Vector3.ZERO), Color("#33302f"), GOLD)
	_flyer_prop = node_of(blades.mesh())
	_flyer_prop.position = Transform3D(Basis(Vector3.RIGHT, -0.13), Vector3(0, 1.55, 0)) * Vector3(0, 0, 3.7)
	_flyer.add_child(_flyer_prop)
	_biplane = Node3D.new()
	add_child(_biplane)
	var plane_node := node_of(plane("biplane", RED, CREAM, false))
	_biplane.add_child(plane_node)
	_biplane.scale = Vector3.ONE * 1.25
	var pr := PaperKit.Builder.new(6)
	for k in 2:
		pr.box(Vector3(0, 0.75 if k == 0 else -0.75, 0), Vector3(0.2, 1.4, 0.08), Folds.I, Color("#5a4030"))
	_prop = node_of(pr.mesh())
	_prop.position = Vector3(0, 1.75, 3.5)
	_biplane.add_child(_prop)


## A flat wing with a rounded front, tapering from root to tip. `side` is 1 or -1.
static func wing(b: PaperKit.Builder, xf: Transform3D, side: float, root: Vector3, span: float, c0: float, c1: float, rise: float, sweep: float, thick: float, col: Color, tip_col: Color) -> void:
	var cuts := 5
	for k in cuts:
		var t0 := float(k) / cuts
		var t1 := float(k + 1) / cuts
		var ink: Color = tip_col if k == cuts - 1 else col.lightened(0.04 * (k % 2))
		var row: Array = []
		for t: float in [t0, t1]:
			var c := lerpf(c0, c1, t)
			var at := root + Vector3(side * span * t, rise * t, -sweep * t)
			row.append([xf * (at + Vector3(0, 0, c * 0.5)), xf * (at + Vector3(0, thick * 0.5, c * 0.22)), xf * (at + Vector3(0, thick * 0.12, -c * 0.5)), xf * (at + Vector3(0, -thick * 0.4, c * 0.2))])
		for j: Array in [[0, 1, Vector3(0, 0.7, 0.7)], [1, 2, Vector3(0, 1, -0.1)], [2, 3, Vector3(0, -1, 0)], [3, 0, Vector3(0, -0.7, 0.7)]]:
			b.quad(row[0][j[0]], row[1][j[0]], row[1][j[1]], row[0][j[1]], (xf.basis * (j[2] as Vector3)).normalized(), PaperKit.lin(ink))


static func _disc(b: PaperKit.Builder, at: Transform3D, r: float) -> void:      # the squadron's badge
	for q: Array in [[r, BLUE], [r * 0.66, CREAM], [r * 0.34, GOLD]]:
		var y: float = 0.03 * (3.0 - float(q[0]) / r * 2.0)
		for k in 12:
			var a := TAU * k / 12.0
			var c := TAU * (k + 1) / 12.0
			var ink := PaperKit.lin(q[1])
			b.tri3(at * Vector3(0, y, 0), at * Vector3(cos(a) * q[0], y, sin(a) * q[0]), at * Vector3(cos(c) * q[0], y, sin(c) * q[0]), at.basis.y.normalized(), ink, ink, ink)


static func _airscrew(b: PaperKit.Builder, at: Vector3, r: float, blades: int, nose: Color, turn := 0.4) -> void:
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), [[r * 0.22, 0.0], [r * 0.18, r * 0.2], [0.0, r * 0.42]], [nose], 8)
	for k in blades:
		var spin := Basis(Vector3.BACK, TAU * k / blades + turn)
		b.box(Vector3(0, r * 0.58, 0.06), Vector3(r * 0.17, r * 0.86, 0.07), Transform3D(spin, at), Color("#33302f"))
		b.box(Vector3(0, r * 0.95, 0.06), Vector3(r * 0.17, r * 0.12, 0.08), Transform3D(spin, at), GOLD)


## Planes, nose toward +z and standing on their wheels: fighter, transport, biplane, bomber.
static func plane(kind: String, paint: Color, trim: Color, screw := true) -> Mesh:
	var b := PaperKit.Builder.new(80)
	b.wear = 0.4
	var nose := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)      # lathes run nose to tail
	var belly := paint.lightened(0.16)
	match kind:
		"fighter":
			var sit := Transform3D(Basis(Vector3.RIGHT, -0.13), Vector3(0, 1.55, 0))
			Folds.lathe(b, sit * nose, [[0.08, -4.6], [0.3, -3.6], [0.55, -1.6], [0.72, 0.4], [0.72, 2.0], [0.62, 3.3], [0.4, 3.7]], [paint, paint.darkened(0.08), paint, paint.lightened(0.06), paint.darkened(0.05), trim], 12, 0.05)
			Folds.lathe(b, sit * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.8, 1.0, 1.0)), Vector3(0, 0.55, -0.4)), [[0.0, -1.3], [0.4, -0.7], [0.46, 0.2], [0.0, 1.0]], [GLASS, Color("#a9c4d2"), GLASS], 8, 0.0)
			for s: float in [-1.0, 1.0]:
				wing(b, sit, s, Vector3(s * 0.45, -0.25, 0.7), 5.0, 2.3, 1.0, 0.55, 0.15, 0.34, paint, trim)
				wing(b, sit, s, Vector3(s * 0.1, 0.15, -3.9), 1.8, 1.1, 0.6, 0.0, 0.2, 0.14, paint, trim)
				_disc(b, sit * Transform3D(Basis(), Vector3(s * 3.4, 0.24, 0.55)), 0.62)
				for k in 3:
					b.box(Vector3(s * 0.62, 0.32, 2.0 + k * 0.4), Vector3(0.16, 0.13, 0.26), sit, Color("#33302f"))
				Folds.strut(b, sit * Vector3(s * 1.1, -0.2, 1.2), Vector3(s * 1.25, 0.4, 1.5), 0.14, SILVER)
				ArenaKit.wheel(b, Vector3(s * 1.28, 0.4, 1.5), 0.4, 0.22)
			b.prism(PackedVector2Array([Vector2(-4.7, 0.1), Vector2(-3.2, 0.2), Vector2(-3.9, 1.75), Vector2(-4.7, 1.8)]), -0.07, 0.07, sit, trim)
			if screw:
				_airscrew(b, sit * Vector3(0, 0, 3.7), 1.5, 3, trim)
		"transport", "bomber":
			var four := kind == "bomber"
			var long := 9.6 if four else 8.4
			var sit := Transform3D(Basis(Vector3.RIGHT, -0.10 if not four else -0.03), Vector3(0, 2.25, 0))
			Folds.lathe(b, sit * nose, [[0.1, -long], [0.5, -long * 0.8], [1.05, -long * 0.38], [1.22, 0.0], [1.22, long * 0.42], [1.05, long * 0.66], [0.62, long * 0.82], [0.0, long * 0.9]], [paint, paint.darkened(0.07), paint, paint.lightened(0.06), paint, paint.darkened(0.06), GLASS if four else trim], 14, 0.045)
			b.box(Vector3(0, 0.85, long * 0.58), Vector3(1.5, 0.62, 0.9), sit, GLASS)
			b.box(Vector3(0, 1.2, long * 0.54), Vector3(1.6, 0.12, 1.3), sit, paint)
			for x: float in [-0.4, 0.0, 0.4]:
				b.box(Vector3(x, 0.86, long * 0.58 + 0.46), Vector3(0.06, 0.6, 0.04), sit, paint)
			for s: float in [-1.0, 1.0]:
				if not four:
					b.box(Vector3(s * 1.17, 0.0, -0.4), Vector3(0.12, 0.34, 7.6), sit, trim)
				for k in 7 if not four else 0:
					b.box(Vector3(s * 1.17, 0.42, 2.6 - k * 0.95), Vector3(0.14, 0.42, 0.46), sit, Color("#ffe2a0") if k % 3 == 1 else GLASS)
				wing(b, sit, s, Vector3(s * 0.9, -0.35, 1.0), 9.6 if four else 8.6, 3.5, 1.3, 1.0, 1.0, 0.5, paint, trim)
				wing(b, sit, s, Vector3(s * 0.2, 0.25, -long * 0.86), 3.2, 1.7, 0.9, 0.0, 0.4, 0.2, paint, trim)
				_disc(b, sit * Transform3D(Basis(Vector3.BACK, 0.1 * s), Vector3(s * (7.8 if four else 6.4), 0.62, 0.35)), 0.95)
				for e: float in ([2.9, 5.4] if four else [2.7]):
					var at := Vector3(s * e, -0.2 + e * 0.1, 1.6)
					Folds.lathe(b, sit * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), [[0.2, -2.2], [0.62, -0.9], [0.72, 0.6], [0.66, 1.3], [0.3, 1.35]], [paint, belly.darkened(0.1), paint.darkened(0.12), Color("#33302f")], 10, 0.04)
					_airscrew(b, sit * (at + Vector3(0, 0, 1.4)), 1.35, 3, trim, 0.3 + e)
					if e < 3.0:
						Folds.strut(b, sit * (at + Vector3(0, -0.4, 0.2)), Vector3(at.x, 0.6, 1.9), 0.2, SILVER)
						ArenaKit.wheel(b, Vector3(at.x, 0.62, 1.9), 0.62, 0.36)
			b.prism(PackedVector2Array([Vector2(-long, 0.2), Vector2(-long * 0.62, 0.7), Vector2(-long * 0.84, 3.1), Vector2(-long * 1.0, 3.2)]), -0.1, 0.1, sit, paint)
			b.prism(PackedVector2Array([Vector2(-long * 0.975, 2.35), Vector2(-long * 0.80, 2.35), Vector2(-long * 0.84, 3.14), Vector2(-long * 1.0, 3.24)]), -0.12, 0.12, sit, trim)
			ArenaKit.wheel(b, Vector3(0, 0.3, -long * 0.86), 0.3, 0.16)
		"biplane":
			var sit := Transform3D(Basis(Vector3.RIGHT, -0.10 if screw else 0.0), Vector3(0, 1.75, 0))
			Folds.lathe(b, sit * nose, [[0.1, -3.9], [0.34, -2.6], [0.6, 0.2], [0.62, 2.2], [0.5, 2.5]], [paint, paint.darkened(0.08), paint, SILVER], 10, 0.05)
			b.box(Vector3(0, 0.62, -0.55), Vector3(0.7, 0.3, 0.9), sit, Color("#4a382c"))
			b.box(Vector3(0, 0.95, -0.6), Vector3(0.34, 0.44, 0.3), sit, Color("#7a5436"))
			b.box(Vector3(0, 1.27, -0.6), Vector3(0.28, 0.3, 0.3), sit, Color("#8a5f3a"))
			b.quad(sit * Vector3(-0.1, 1.15, -0.8), sit * Vector3(0.1, 1.15, -0.8), sit * Vector3(0.5, 1.3, -1.9), sit * Vector3(0.2, 1.35, -1.9), Vector3.UP, PaperKit.lin(CREAM))
			for s: float in [-1.0, 1.0]:
				wing(b, sit, s, Vector3(0, 1.65, 1.0), 4.7, 1.5, 1.3, 0.12, 0.0, 0.2, paint, trim)
				wing(b, sit, s, Vector3(s * 0.4, -0.3, 0.7), 4.2, 1.4, 1.2, 0.25, 0.0, 0.2, trim, paint)
				wing(b, sit, s, Vector3(0, 0.15, -3.4), 1.5, 1.0, 0.6, 0.0, 0.1, 0.12, paint, trim)
				_disc(b, sit * Transform3D(Basis(), Vector3(s * 3.3, 1.84, 1.0)), 0.55)
				for x: float in [1.0, 3.7]:
					for z: float in [0.55, 1.35]:
						Folds.strut(b, sit * Vector3(s * x, -0.1, z - 0.2), sit * Vector3(s * x * 0.98, 1.7, z), 0.09, GOLD)
				Folds.strut(b, sit * Vector3(s * 0.4, -0.5, 1.2), Vector3(s * 0.95, 0.4, 1.5), 0.11, SILVER)
				ArenaKit.wheel(b, Vector3(s * 0.95, 0.42, 1.5), 0.42, 0.16)
			b.prism(PackedVector2Array([Vector2(-4.0, 0.0), Vector2(-3.0, 0.2), Vector2(-3.4, 1.25), Vector2(-4.0, 1.2)]), -0.06, 0.06, sit, trim)
			if screw:
				_airscrew(b, sit * Vector3(0, 0, 2.5), 1.4, 2, SILVER)
	return b.mesh()


## A half-round tin hangar with its doors open. Faces +z.
func _hangar(k: int) -> Mesh:
	var b := PaperKit.Builder.new(82 + k)
	b.wear = 0.55
	b.skin = PaperKit.TIN
	var r := 8.6
	var long := 17.0
	var tin: Color = [TIN, Color("#7f8f78"), Color("#a08c74")][k % 3]
	var n := 14
	for q in n:
		var a := PI * q / n
		var c := PI * (q + 1) / n
		var p := Vector3(-cos(a) * r, sin(a) * r * 0.78, 0)
		var e := Vector3(-cos(c) * r, sin(c) * r * 0.78, 0)
		var out := Vector3(-cos((a + c) * 0.5), sin((a + c) * 0.5), 0)
		for z in 6:      # sheets lapped one over the next, some rusty
			var z0 := -long * 0.5 + z * long / 6.0
			var lift := out * (0.05 * (z % 2))
			var col := tin.darkened(0.06 * ((q + z) % 2))
			if (q * 7 + z * 5 + k) % 11 == 0:
				col = Color("#a8663f")
			b.quad(p + lift + Vector3(0, 0, z0), e + lift + Vector3(0, 0, z0), e + lift + Vector3(0, 0, z0 + long / 6.0), p + lift + Vector3(0, 0, z0 + long / 6.0), out, PaperKit.lin(col))
		var rim := tin.darkened(0.25)
		for z: float in [-long * 0.5, long * 0.5]:
			Folds.strut(b, p + Vector3(0, 0, z), e + Vector3(0, 0, z), 0.3, rim)
		if q > 0 and q < n - 1:      # the front above the doors
			var top := 4.9
			var ink := PaperKit.lin(CREAM.darkened(0.12 + 0.05 * (q % 2)))
			if p.y > top or e.y > top:
				b.quad(Vector3(p.x, minf(top, p.y), long * 0.5 - 0.3), Vector3(e.x, minf(top, e.y), long * 0.5 - 0.3), e + Vector3(0, 0, long * 0.5 - 0.3), p + Vector3(0, 0, long * 0.5 - 0.3), Vector3.BACK, ink)
	b.box(Vector3(0, 2.4, -long * 0.5 + 0.4), Vector3(15.4, 4.9, 0.2), Folds.I, Color("#3d4448"))
	b.box(Vector3(0, 0.12, 0.6), Vector3(16.0, 0.2, long + 1.2), Folds.I, CONCRETE[1])
	for s: float in [-1.0, 1.0]:      # the doors, run back
		b.box(Vector3(s * 6.8, 2.5, long * 0.5 + 0.1), Vector3(3.2, 4.9, 0.24), Folds.I, [BLUE, RED, OLIVE][k % 3])
		b.box(Vector3(s * 8.6, 2.5, long * 0.5 + 0.4), Vector3(3.2, 4.9, 0.24), Folds.I, ([BLUE, RED, OLIVE][k % 3] as Color).lightened(0.08))
		for q in 3:
			b.box(Vector3(s * 6.8, 0.9 + q * 1.6, long * 0.5 + 0.25), Vector3(3.2, 0.12, 0.08), Folds.I, CREAM)
	b.box(Vector3(0, 5.6, long * 0.5), Vector3(4.6, 1.5, 0.3), Folds.I, Color("#33302f"))
	var t := (k % 4) + 1
	for q in t:      # tally marks for its number
		b.box(Vector3((q - (t - 1) * 0.5) * 0.7, 5.6, long * 0.5 + 0.18), Vector3(0.3, 1.0, 0.06), Folds.I, GOLD)
	for x: float in [-3.4, 0.0, 3.4]:
		b.box(Vector3(x, 4.6, long * 0.5 - 1.0), Vector3(1.0, 0.24, 0.5), Folds.I, LAMP, Color(-1, 0, 0), true)
	b.add_mesh(plane(["fighter", "biplane", "fighter"][k % 3], [OLIVE, GOLD, SILVER][k % 3], [CREAM, BLUE, RED][k % 3]), Transform3D(Basis(), Vector3(0, 0.2, long * 0.5 - 2.0)))
	return b.mesh()


## What the bombs left of a hangar: bare arched ribs over the road, a few sheets still hanging on.
func _ribs() -> Mesh:
	var b := PaperKit.Builder.new(86)
	b.wear = 1.0
	b.skin = PaperKit.TIN
	var r := 10.2
	var n := 12
	for z in 7:
		var last := z == 5
		for q in n:
			if last and q > 6:      # one has fallen in half
				continue
			var a := PI * q / n
			var c := PI * (q + 1) / n
			var p := Vector3(-cos(a) * r, sin(a) * r * 0.86 - 0.3, -15.0 + z * 5.0)
			var e := Vector3(-cos(c) * r, sin(c) * r * 0.86 - 0.3, -15.0 + z * 5.0)
			var rust: Color = [Color("#a85f3c"), Color("#94533a"), Color("#8a6a58")][(q + z) % 3]
			Folds.strut(b, p, e, 0.42, rust)
			Folds.strut(b, p * Vector3(0.92, 0.92, 1), e * Vector3(0.92, 0.92, 1), 0.2, rust.darkened(0.1))
			Folds.strut(b, p, e * Vector3(0.92, 0.92, 1), 0.12, rust.darkened(0.15))
			if z < 6 and q in [2, 4, 8, 10] and not (z == 4 and q > 6):
				Folds.strut(b, p, p + Vector3(0, 0, 5.0), 0.18, rust.darkened(0.08))
			if z < 6 and (q < 3 or q > 8) and (q * 5 + z * 3) % 4 != 1:      # tin still on the sides
				var out := Vector3(-cos((a + c) * 0.5), sin((a + c) * 0.5), 0)
				var tin := TIN.darkened(0.08 * ((q + z) % 3))
				b.quad(p + out * 0.3, e + out * 0.3, e + out * 0.3 + Vector3(0, 0, 4.8), p + out * 0.3 + Vector3(0, 0, 4.8), out, PaperKit.lin(tin))
				b.quad(p + out * 0.22, e + out * 0.22, e + out * 0.22 + Vector3(0, 0, 4.8), p + out * 0.22 + Vector3(0, 0, 4.8), -out, PaperKit.lin(tin.darkened(0.25)))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * r, 0.3, 0), Vector3(1.0, 1.0, 31.0), Folds.I, CONCRETE[0], CONCRETE[3])
	return b.mesh()


func _tower() -> Node3D:
	var b := PaperKit.Builder.new(87)
	b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 3.2, 0), Vector3(10.0, 6.6, 8.0), Folds.I, CREAM)
	b.skin = PaperKit.GRANITE
	b.box(Vector3(0, 6.7, 0), Vector3(11.4, 0.4, 9.4), Folds.I, CREAM.darkened(0.15), CONCRETE[1])
	b.skin = PaperKit.PLASTER
	b.skin = PaperKit.BRICK
	b.box(Vector3(0, 0.5, 0), Vector3(10.2, 1.2, 8.2), Folds.I, OLIVE)
	b.skin = PaperKit.PLASTER
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 5.9, 0), Vector3(10.1, 0.5, 8.1), Folds.I, RED)
	b.skin = PaperKit.PLASTER
	for x: float in [-3.4, 0.0, 3.4]:
		for y: float in [2.3, 4.6]:
			if x != 0.0 or y > 3.0:
				b.skin = PaperKit.CARD
				Folds.window(b, Folds.at(x, y, 4.03), 1.6, 1.0, Color("#f0ead8"))
				b.skin = PaperKit.PLASTER
	b.skin = PaperKit.CARD
	Folds.door(b, Folds.at(0, 0, 4.03), 1.3, 2.4, BLUE, Color("#f0ead8"))
	b.skin = PaperKit.PLASTER
	for s in 4:      # the balcony rail
		var xf := Folds.at(0, 0, 0, s * PI * 0.5)
		var half: float = 5.6 if s % 2 else 4.6
		var wide: float = 4.6 if s % 2 else 5.6
		for y: float in [7.4, 7.9]:
			b.skin = PaperKit.CARD
			b.box(Vector3(0, y, half), Vector3(wide * 2.0, 0.09, 0.09), xf, Color("#f0ead8"))
			b.skin = PaperKit.PLASTER
		for k in 7:
			b.skin = PaperKit.CARD
			b.box(Vector3(-wide + k * wide / 3.0, 7.4, half), Vector3(0.09, 1.1, 0.09), xf, Color("#f0ead8"))
			b.skin = PaperKit.PLASTER
	b.box(Vector3(0, 7.3, 0), Vector3(6.6, 1.0, 5.4), Folds.I, CREAM)
	b.box(Vector3(0, 8.7, 0), Vector3(6.9, 1.9, 5.7), Folds.I, Color("#ffe9b4"), Color(-1, 0, 0), true)
	for s in 4:
		var xf := Folds.at(0, 0, 0, s * PI * 0.5)
		var half: float = 3.5 if s % 2 else 2.9
		var wide: float = 2.9 if s % 2 else 3.5
		for k in 6:
			b.skin = PaperKit.CARD
			b.box(Vector3(-wide + k * wide * 0.4, 8.7, half), Vector3(0.16, 1.9, 0.16), xf, Color("#3d4448"))
			b.skin = PaperKit.PLASTER
	b.skin = PaperKit.CARD
	b.box(Vector3(0, 9.9, 0), Vector3(8.4, 0.45, 7.2), Folds.I, Color("#4b5a58"), Color("#6a7c78"))
	b.skin = PaperKit.PLASTER
	for x: float in [-1.4, 1.2]:
		Folds.person(b, Folds.at(x, 6.9, 4.0), BLUE, Color("#38425a"), Folk.SKINS[0 if x < 0.0 else 2], BLUE.darkened(0.3), {"hat": "cap", "pose": "phone" if x < 0.0 else "point"})
	for q in 12:      # outside stairs
		b.skin = PaperKit.CARD
		b.box(Vector3(5.6, 0.4 + q * 0.55, -3.4 + q * 0.55), Vector3(1.2, 0.12, 0.6), Folds.I, SILVER)
		b.skin = PaperKit.PLASTER
	b.skin = PaperKit.CARD
	Folds.strut(b, Vector3(6.2, 1.4, -3.4), Vector3(6.2, 8.0, 3.0), 0.09, RED)
	b.box(Vector3(-3.0, 12.0, -2.0), Vector3(0.14, 4.2, 0.14), Folds.I, RED)
	b.skin = PaperKit.PLASTER
	for k in 3:
		b.box(Vector3(-3.0, 12.2 + k * 0.7, -2.0), Vector3(1.6 - k * 0.4, 0.07, 0.07), Folds.I, CREAM)
	b.box(Vector3(-3.0, 14.2, -2.0), Vector3(0.34, 0.34, 0.34), Folds.I, Color("#ff4a3a"), Color(-1, 0, 0), true)
	b.skin = PaperKit.CARD
	b.box(Vector3(1.6, 10.6, 0), Vector3(0.4, 1.2, 0.4), Folds.I, SILVER)
	b.skin = PaperKit.PLASTER
	var node := node_of(b.mesh())
	var d := PaperKit.Builder.new(88)
	for k in 6:
		b = d
		var x := -1.8 + k * 0.72
		d.box(Vector3(x, 0.9, 0.14 * pow(absf(x) / 1.8, 2.0) * 3.0), Vector3(0.7, 1.4, 0.1), Folds.I, RED if k % 2 == 0 else CREAM)
	d.box(Vector3(0, 0.1, -0.2), Vector3(0.3, 0.5, 0.3), Folds.I, SILVER)
	Folds.strut(d, Vector3(0, 0.6, -0.1), Vector3(0, 0.9, 1.2), 0.1, SILVER)
	_dish = node_of(d.mesh())
	_dish.position = Vector3(1.6, 11.2, 0)
	node.add_child(_dish)
	return node


func _sock() -> Node3D:
	var b := PaperKit.Builder.new(89)
	b.box(Vector3(0, 3.4, 0), Vector3(0.2, 7.0, 0.2), Folds.I, CREAM)
	b.skin = PaperKit.GRANITE
	b.box(Vector3(0, 0.2, 0), Vector3(1.2, 0.5, 1.2), Folds.I, CONCRETE[0])
	b.skin = PaperKit.CARD
	var node := node_of(b.mesh())
	var s := PaperKit.Builder.new(90)
	for k in 5:
		s.skin = PaperKit.CANVAS
		Folds.lathe(s, Transform3D(Basis(Vector3.BACK, -PI * 0.5 - 0.06 * k), Vector3(0.1 + k * 0.85, -0.05 * k * k, 0)), [[0.62 - k * 0.09, 0.0], [0.54 - k * 0.09, 0.87]], [RED if k % 2 == 0 else CREAM], 9, 0.03)
		s.skin = PaperKit.CARD
	var sock := node_of(s.mesh())
	sock.position = Vector3(0, 6.6, 0)
	node.add_child(sock)
	_socks.append(sock)
	return node


func biomes() -> Array:
	return [
		{"tall": [], "low": ["tuft0", "tuft1", "reeds", "poppies", "tuft0"], "open": 0.10},
		{"tall": ["thorn"], "low": ["tuft1", "poppies", "tuft0", "rubble"], "open": 0.16},
		{"tall": [], "low": ["reeds", "tuft1", "poppies", "tuft1"], "open": 0.10},
	]


func biome_at(p: Vector2) -> Variant:
	if _paved(p):
		return {"tall": [], "low": ["puddled", "cones", "barrel1", "tuft1", "chocks", "crates", "sandbags"], "open": 0.74}
	return {"tall": ["oak0", "ash0", "oak2", "thorn"], "low": ["bush5", "fern2", "tuft0", "poppies"], "open": -0.10} if _track.terrain.out(p) > 36.0 else null


func library(lib: Dictionary) -> void:
	lib["thorn"] = Folds.clump(740, 1.6, 1.7, [Color("#5f7a40"), Color("#6f8a4a"), Color("#546e3a"), Color("#e4dccb")])
	var p := PaperKit.Builder.new(1)
	for k in 9:
		var a := k * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * (0.25 + 0.1 * k)
		Folds.strut(p, at, at + Vector3(0.05, 0.62, 0), 0.04, Color("#5f7a40"))
		Folds.lathe(p, Transform3D(Basis(), at + Vector3(0.05, 0.6, 0)), [[0.05, 0.0], [0.2, 0.12], [0.08, 0.1], [0.0, 0.14]], [Color("#e0452e"), Color("#c93a26"), Color("#33302f")], 6, 0.1)
	lib["poppies"] = p.mesh()
	var r := PaperKit.Builder.new(2)
	for k in 14:
		var a := k * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * 0.08 * k
		var ink := PaperKit.lin([Color("#a8a05a"), Color("#8f9a52"), Color("#bcae6a")][k % 3])
		r.tri3(at + Vector3(0.1, 0, 0), at - Vector3(0.1, 0, 0), at + Vector3(cos(a) * 0.35, 1.0 + 0.3 * sin(k * 2.0), sin(a) * 0.35), Vector3.UP, ink, ink, ink)
	lib["reeds"] = r.mesh()
	lib["rubble"] = Folds.heap(741, 1.1, 0.5, CONCRETE)
	var s := PaperKit.Builder.new(3)
	for y in 3:
		for k in 4 - (y % 2):
			s.box(Vector3(-1.05 + k * 0.7 + 0.35 * (y % 2), 0.16 + y * 0.3, 0), Vector3(0.68, 0.3, 0.5), Folds.I, [Color("#a89a74"), Color("#b3a57e"), Color("#9c8e6a")][(k + y) % 3])
	lib["sandbags"] = s.mesh()
	var c := PaperKit.Builder.new(4)
	for q: Array in [[0.0, 0.45, 0.0, 0.9], [0.95, 0.35, 0.1, 0.7], [0.3, 1.2, 0.0, 0.6]]:
		Folds.block(c, Folds.at(q[0], q[1], q[2], q[1] * 0.4), Vector3(q[3] * 1.2, q[3], q[3]), OLIVE.lightened(0.05), 5)
		c.box(Vector3(q[0], q[1], q[2]), Vector3(float(q[3]) * 1.24, 0.1, float(q[3]) * 1.04), Folds.at(0, 0, 0), CREAM)
	lib["crates"] = c.mesh()
	var h := PaperKit.Builder.new(5)
	for x: float in [-0.5, 0.5]:
		h.prism(PackedVector2Array([Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0.0, 0.36)]), x - 0.3, x + 0.3, Folds.I, GOLD)
	Folds.strut(h, Vector3(-0.5, 0.1, 0.2), Vector3(0.5, 0.1, 0.2), 0.05, Color("#33302f"))
	lib["chocks"] = h.mesh()
	var d := PaperKit.Builder.new(6)      # a sheet of water lying on the slabs
	var ink := PaperKit.lin(Color("#a9bccb"))
	for k in 12:
		var a := TAU * k / 12.0
		var e := TAU * (k + 1) / 12.0
		d.tri3(Vector3(0, 0.15, 0), Vector3(cos(a) * 1.7, 0.15, sin(a) * 0.9) * (0.85 + 0.15 * sin(k * 2.0)) + Vector3(0, 0.02, 0), Vector3(cos(e) * 1.7, 0.15, sin(e) * 0.9) * (0.85 + 0.15 * sin((k + 1) * 2.0)) + Vector3(0, 0.02, 0), Vector3.UP, ink, ink, ink)
	lib["puddled"] = d.mesh()


func grass() -> Variant:
	return {"tone": func(p: Vector2) -> Color:
		if APRON.any(func(r: Rect2) -> bool: return r.grow(0.4).has_point(p)):
			return Color(0, 0, 0, 0)
		var c := _track.terrain.tone(p)
		c.a *= Meadow.green(c)
		return c}


func dress() -> void:
	for k in 32:
		scenery._keep_clear.append([Vector2(STRIP.position.x + k * 6.0, 97), 7.5])
	for k in 3:      # the planes to be jumped
		var j: Dictionary = _track.jumps[k]
		var s: float = j.lip + j.gap * 0.5
		var i := _track.index_at(s)
		var p := _track.pos_at(s)
		var node := node_of(plane(["transport", "fighter", "bomber"][k], [SILVER, GOLD, OLIVE][k], [RED, BLUE, CREAM][k]))
		node.scale = Vector3.ONE * [0.98, 1.3, 0.9][k]
		stand(node, p, atan2(_track.nrm[i].x, _track.nrm[i].y), 12.0, 0.8, float(j.floor))
	for q: Array in [["fighter", Vector2(-34, 28), 0.5, OLIVE, CREAM, 1.15], ["transport", Vector2(0, 46), PI - 0.4, SILVER, BLUE, 0.9], ["fighter", Vector2(36, 42), PI, SILVER, RED, 1.15], ["biplane", Vector2(66, 44), PI + 0.4, GOLD, BLUE, 1.2], ["fighter", Vector2(112, 28), 2.4, BLUE, CREAM, 1.15],
			["bomber", Vector2(166, 134), -0.6, OLIVE, GOLD, 1.0], ["biplane", Vector2(178, 26), 0.3, RED, CREAM, 1.2], ["fighter", Vector2(140, 122), 0.6, OLIVE, RED, 1.15], ["transport", Vector2(48, 136), 0.2, CREAM, RED, 0.95], ["bomber", Vector2(222, 34), PI + 0.3, SILVER, BLUE, 1.0], ["fighter", Vector2(262, 30), PI - 0.4, OLIVE, RED, 1.15], ["biplane", Vector2(286, 56), -1.2, BLUE, CREAM, 1.2], ["transport", Vector2(230, 66), 1.5, OLIVE, CREAM, 0.9], ["fighter", Vector2(-108, 42), 1.0, SILVER, GOLD, 1.15], ["fighter", Vector2(8, 134), -0.5, OLIVE, CREAM, 1.15], ["biplane", Vector2(86, 132), 0.4, BLUE, GOLD, 1.2]]:
		put(plane(q[0], q[3], q[4]), q[1], q[2], 9.0 if q[0] in ["transport", "bomber"] else 6.0, 0.75, q[5])
	for q: Array in [[Vector2(-44, -32), 0], [Vector2(-22, -32), 1], [Vector2(84, -32), 2], [Vector2(106, -32), 0], [Vector2(172, -34), 1], [Vector2(20, 72), 2], [Vector2(74, 74), 1], [Vector2(-4, 206), 0], [Vector2(74, 206), 2], [Vector2(150, 118), 1], [Vector2(216, -32), 0], [Vector2(244, -32), 2], [Vector2(182, 74), 0], [Vector2(-96, 118), 1]]:
		put(_hangar(q[1]), q[0], PI if q[0].y > 190.0 or q[0].x < 80.0 and q[0].y > 60.0 else -PI * 0.5 if q[0].x > 180.0 else 0.0, 11.0, 0.85)
	stand(_tower(), Vector2(34, -25), 0.0, 8.0, 0.8)
	over_road(_ribs(), -6, 172, 0.8)
	for p: Vector2 in [Vector2(12, 13), Vector2(150, 16), Vector2(-60, 46), Vector2(118, 80), Vector2(30, 156), Vector2(196, 130), Vector2(282, 16), Vector2(-120, 24)]:
		stand(_sock(), p, 0.0, 1.6, 0.8)
	for q: Array in [["fuel", [[Vector2(20, 54), 0.0], [Vector2(-24, 62), 0.0], [Vector2(130, 60), 0.0]], 3.0], ["fire", [[Vector2(28, 116), 0.0], [Vector2(150, 78), 0.0], [Vector2(100, 116), 0.0]], 5.0], ["fuel", [[Vector2(210, 104), 0.0], [Vector2(186, 50), 0.0], [Vector2(150, 60), 0.0]], 3.4]]:
		scenery.rounds(q[1], 14.0, 5.5, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
			var rig := Rig.new(card, q[2] * 3.0)
			var body := rig.part(_truck(q[0]))
			var axles := [Works.axle(rig, "lorry", Vector3(0, 0.5, 1.7), 0.5, [0.95], 0.32, CREAM, body), Works.axle(rig, "lorry", Vector3(0, 0.5, -1.9), 0.5, [0.95], 0.32, CREAM, body)]
			Works.beacon(rig, Vector3(0.0, 2.42, 1.7), body, Color("#58b4ff") if q[0] == "fire" else Works.AMBER)
			rig.drive([[body, 0.0, axles, 0.5]], loop, q[2], ground)
			return rig)
	put(_dart(), Vector2(-66, 26), 0.8, 6.0, 0.9)
	put(_dart(), Vector2(244, 148), -2.2, 6.0, 0.9)
	for q: Array in [[Vector2(-58, -14), 0.0], [Vector2(140, -14), 0.0], [Vector2(-30, 154), PI], [Vector2(112, 184), 0.0], [Vector2(300, 48), PI * 0.5]]:
		put(_caravan(), q[0], q[1], 3.0, 0.6)
	trackside([[52, -13, 0.0], [176, -12, 0.0], [260, -12, 0.0], [90, 160, PI]], [[8, -9.6, 0.0, 3, 4.0, 0.0], [66, -9.6, 0.0, 3, 4.0, 0.0], [70, 181, 0.0, 2, 4.0, 0.0]])


func _truck(what: String) -> Mesh:
	var b := PaperKit.Builder.new(92)
	b.wear = 0.5
	var paint := OLIVE if what == "fuel" else RED
	b.box(Vector3(0, 0.85, 0), Vector3(1.9, 0.3, 5.8), Folds.I, Color("#33302f"))
	b.box(Vector3(0, 1.65, 1.6), Vector3(2.0, 1.4, 1.4), Folds.I, paint)
	b.box(Vector3(0, 1.3, 2.6), Vector3(1.5, 0.9, 1.0), Folds.I, paint.lightened(0.06))
	b.box(Vector3(0, 1.95, 2.32), Vector3(1.8, 0.6, 0.06), Folds.I, GLASS)
	b.box(Vector3(0, 2.38, 1.6), Vector3(2.1, 0.08, 1.5), Folds.I, CREAM)
	for k in 4:
		b.box(Vector3(0, 1.0 + k * 0.18, 3.11), Vector3(0.8, 0.08, 0.06), Folds.I, SILVER)
	for s: float in [-0.6, 0.6]:
		b.box(Vector3(s, 1.2, 3.12), Vector3(0.3, 0.3, 0.08), Folds.I, LAMP, Color(-1, 0, 0), true)
	if what == "fuel":
		Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.85, -1.1)), [[0.0, -1.85], [0.95, -1.75], [0.98, -0.5], [0.98, 0.7], [0.95, 1.85], [0.0, 1.95]], [paint, paint.lightened(0.1), GOLD, paint.lightened(0.1), paint], 12, 0.03)
		b.box(Vector3(0, 2.85, -1.1), Vector3(0.6, 0.14, 2.6), Folds.I, SILVER)
	else:
		b.box(Vector3(0, 1.6, -1.1), Vector3(2.0, 1.2, 3.5), Folds.I, paint, SILVER)
		b.box(Vector3(0, 1.5, -1.1), Vector3(2.06, 0.18, 3.56), Folds.I, CREAM)
		for s: float in [-0.35, 0.35]:
			b.box(Vector3(s, 2.45, -0.8), Vector3(0.1, 0.12, 5.0), Folds.I, CREAM)
		for k in 9:
			b.box(Vector3(0, 2.45, -3.0 + k * 0.55), Vector3(0.7, 0.08, 0.08), Folds.I, CREAM)
	return b.mesh()


## A giant folded paper dart: the one plane here that was never metal.
func _dart() -> Mesh:
	var b := PaperKit.Builder.new(93)
	var nose := Vector3(0, 1.6, 6.0)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(0, 0.4, -5.0), Vector3(s * 0.5, 2.5, -5.0), 0.12], [Vector3(s * 0.5, 2.5, -5.0), Vector3(s * 2.4, 2.8, -5.0), 0.0], [Vector3(s * 2.4, 2.8, -5.0), Vector3(s * 4.6, 2.5, -5.2), 0.06]]:
			var n: Vector3 = (q[1] - q[0]).cross(nose - q[0]).normalized()
			if n.y < 0.0:
				n = -n
			var ink := PaperKit.lin(Color("#dcd5c4").darkened(q[2]))
			b.tri3(nose, q[0], q[1], n, ink, ink, ink)
			b.tri3(nose, q[1], q[0], -n, ink, ink, ink)
		for k in 5:      # it was somebody's homework
			var t := 0.25 + k * 0.14
			var from := nose.lerp(Vector3(s * 0.7, 2.56, -5.0), t)
			var to := nose.lerp(Vector3(s * 4.2, 2.58, -5.1), t)
			Folds.strut(b, from, to, 0.05, BLUE.lightened(0.2))
	return b.mesh()


## The chequered caravan at the runway's edge.
func _caravan() -> Mesh:
	var b := PaperKit.Builder.new(94)
	b.wear = 0.45
	for x in 6:
		for y in 3:
			for z: float in [-1.02, 1.02]:
				b.box(Vector3(-1.75 + x * 0.7, 1.0 + y * 0.6, z), Vector3(0.7, 0.6, 0.06), Folds.I, RED if (x + y) % 2 == 0 else CREAM)
	b.box(Vector3(0, 1.6, 0), Vector3(4.2, 1.8, 2.0), Folds.I, CREAM, RED)
	b.box(Vector3(0.6, 2.85, 0), Vector3(1.6, 0.8, 1.5), Folds.I, Color("#ffe9b4"), Color(-1, 0, 0), true)
	b.box(Vector3(0.6, 3.32, 0), Vector3(1.9, 0.16, 1.8), Folds.I, CREAM)
	for s: float in [-1.0, 1.0]:
		ArenaKit.wheel(b, Vector3(s, 0.45, 1.0), 0.45, 0.2)
	b.box(Vector3(-1.6, 3.4, 0), Vector3(0.08, 1.8, 0.08), Folds.I, SILVER)
	b.box(Vector3(-1.1, 4.0, 0), Vector3(1.0, 0.6, 0.05), Folds.I, GOLD)
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["prop", Sfx.loop("prop")], ["wind", Sfx.loop("wind")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	if _dish:
		_dish.rotation.y = _clock * 1.1
	for k in _socks.size():
		_socks[k].rotation = Vector3(0, 0.5 + 0.25 * sin(_clock * 0.9 + k), 0.10 * sin(_clock * 3.1 + k * 2.0))
	# The biplane flies wide lazy rounds over the field, low enough to throw its shadow on the road.
	var at := func(u: float) -> Vector3: return Vector3(66.0 + cos(u) * 120.0, 17.0 + 3.0 * sin(u * 3.0), 86.0 + sin(u * 2.0) * 78.0)
	var u := _clock * 0.16
	var p: Vector3 = at.call(u)
	var q: Vector3 = at.call(u + 0.01)
	var r: Vector3 = at.call(u + 0.08)
	var way := (q - p).normalized()
	var side := Vector3.UP.cross(way).normalized()
	var bank := clampf((r - p).normalized().dot(side) * 2.4, -0.7, 0.7)
	var x := side.rotated(way, -bank)
	_biplane.transform = Transform3D(Basis(x, way.cross(x), way).scaled(Vector3.ONE * 1.25), p)
	_prop.rotation.z = _clock * 31.0
	_take_off(fposmod(_clock + 6.0, 27.0))
	near_sound("prop", car, Vector2(p.x, p.z), 90.0, -14.0, quiet, delta)
	if _sounds.has("wind"):
		_sounds.wind.loud = move_toward(_sounds.wind.loud, -80.0 if quiet else -19.0, delta * 40.0)


## The fighter warms up at the end of its strip, runs, lifts, and climbs away banking over the road; then the next one rolls out.
func _take_off(t: float) -> void:
	var run := maxf(t - 5.0, 0.0)
	var x := STRIP.position.x + 6.0 + 1.75 * run * run * (1.0 if run < 9.0 else 0.0) + (0.0 if run < 9.0 else 1.75 * 81.0 + 31.5 * (run - 9.0))
	var up := maxf(run - 7.6, 0.0)
	var y := 0.1 + 1.55 * up * up if up < 4.0 else 0.1 + 24.8 + 12.4 * (up - 4.0)
	var turn := 0.55 * smoothstep(2.0, 7.0, up)
	var bump := 0.03 * sin(t * 23.0) if up <= 0.0 else 0.0
	_flyer.visible = t < 21.0
	_flyer.position = Vector3(x, y + bump, 97.0 - 26.0 * turn * turn * up * 0.5)
	# The tail lifts as it gathers speed, the nose as it leaves the ground.
	_flyer.rotation = Vector3(0.12 * smoothstep(3.0, 6.0, run) - 0.42 * smoothstep(0.0, 1.6, up), PI * 0.5 + turn, turn * 1.1)
	_flyer_prop.rotation.z = t * (9.0 + 26.0 * smoothstep(0.0, 5.0, t))
