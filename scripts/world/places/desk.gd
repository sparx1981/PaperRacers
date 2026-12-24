extends Place
## The Desk: the last race, all over the table everything here was made on. Books for hills, rulers for ramps, a
## cutting mat, giant scissors under the big leap, spilt glue, a steaming mug and half-made paper cars.

const PAPER := Color("#dcd6c8")
const RED := Color("#cf402e")
const BLUE := Color("#2f76ac")
const GOLD := Color("#e8b030")
const GREEN := Color("#3f9a62")
const PURPLE := Color("#7a52a4")
const PINK := Color("#dc6a94")
const WOOD := Color("#d8a868")
const STEEL := Color("#b4bec6")
const DARK := Color("#34313a")
const CRAYONS := [RED, BLUE, GOLD, GREEN, PURPLE, Color("#e8782a"), PINK, Color("#38a4a0")]
const MAT := Rect2(-34, 62, 40, 32)
const TABLE := Rect2(-92, -48, 296, 262)

var _steam: CPUParticles3D
var _crane: Node3D
var _wings: Array = []
var _clockwork: Node3D


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 0.7, "road": Color("#66636a"), "loam": Color("#c4a274"), "under": [Color("#cbbd9f"), Color("#bcae90")], "ends": Color("#a8402e"),
		"wall": [Color("#b8402e"), Color("#d8cdb4"), Color("#2f5f86")], "rail": "steel", "rail_cols": [RED, PAPER, GOLD], "legs": "none", "kerb": [BLUE, PAPER], "dust": Color("#d8cbb4"), "lamps": false, "props": "crate",
		"paving": {
			"ruler": {"cols": [Color("#e0b45c"), Color("#dcae54")], "long": 1.0, "joint": Color("#5a4326"), "card": true, "grip": 1.0},
			"book": {"cols": [Color("#a83a2c"), Color("#a23628")], "long": 12.0, "joint": GOLD, "card": true, "grip": 1.0},
			"mat": {"cols": [Color("#3f7d64"), Color("#3a765e")], "long": 5.0, "joint": Color("#a9c48c"), "card": true, "grip": 1.0}},
		"indoors": true, "sky": {"clear": [Color("#ffecd2"), 0.98, Color("#ffeedd"), 0.40, Color("#4a3a34"), Color("#7a4a34")]}}


static func land(p: Vector2, _t: Terrain) -> float:
	var in_x := minf(p.x - TABLE.position.x, TABLE.end.x - p.x)
	var in_z := minf(p.y - TABLE.position.y, TABLE.end.y - p.y)
	return -0.05 if minf(in_x, in_z) > 0.0 else -38.0


func make() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/desk.gdshader")
	m.set_shader_parameter("mat_area", Vector4(MAT.position.x, MAT.position.y, MAT.size.x, MAT.size.y))
	m.set_shader_parameter("leak", _mat.get_shader_parameter("leak"))
	_world.materials.append(m)
	ground(m, func(p: Vector2, h: float, _n: Vector3) -> Color:
		if h < -20.0:      # the carpet, a long way down
			var tile := posmod(int(floorf(p.x / 16.0)) + int(floorf(p.y / 16.0)), 2)
			return Color([Color("#5c4650"), Color("#6b525a")][tile], 0.5)
		if h > 0.9:      # up on the books
			return Color([Color("#a83a2c"), Color("#2f5f86"), Color("#4a7a4c")][posmod(int(floorf(p.y / 46.0)), 3)], 0.5)
		return Color("#ad8459"), false)
	# The table's rim, a rounded lip of lighter wood.
	var b := PaperKit.Builder.new(3)
	for s: Array in [[Vector3(TABLE.get_center().x, -0.6, TABLE.position.y), Vector3(TABLE.size.x, 1.5, 3.0)], [Vector3(TABLE.get_center().x, -0.6, TABLE.end.y), Vector3(TABLE.size.x, 1.5, 3.0)], [Vector3(TABLE.position.x, -0.6, TABLE.get_center().y), Vector3(3.0, 1.5, TABLE.size.y + 3.0)], [Vector3(TABLE.end.x, -0.6, TABLE.get_center().y), Vector3(3.0, 1.5, TABLE.size.y + 3.0)]]:
		b.box(s[0], s[1], Folds.I, Color("#9a6638"), Color("#b98350"))
	_scissors(b)
	_glue(b)
	_papers(b)
	add(b)
	_crane = Node3D.new()
	add_child(_crane)
	var body := PaperKit.Builder.new(5)
	var fold := func(k: PaperKit.Builder, p: Vector3, q: Vector3, r: Vector3, col: Color) -> void:
		var n := (q - p).cross(r - p).normalized()
		n = n if n.y >= 0.0 else -n
		var ink := PaperKit.lin(col)
		k.tri3(p, q, r, n, ink, ink, ink)
		k.tri3(p, r, q, -n, ink, ink, ink)
	var pink := Color("#e07a96")
	for s: float in [-1.0, 1.0]:
		fold.call(body, Vector3(0, -0.5, 0), Vector3(s * 0.6, 0.3, 0.9), Vector3(s * 0.6, 0.3, -0.9), pink)
		fold.call(body, Vector3(0, -0.4, 0.5), Vector3(s * 0.25, 0.4, 0.8), Vector3(0, 2.0, 2.8), pink.lightened(0.15))
		fold.call(body, Vector3(0, -0.4, -0.5), Vector3(s * 0.25, 0.4, -0.8), Vector3(0, 1.5, -3.2), pink.darkened(0.08))
	fold.call(body, Vector3(0.12, 2.0, 2.7), Vector3(-0.12, 2.0, 2.7), Vector3(0, 1.6, 3.8), pink.darkened(0.2))
	_crane.add_child(node_of(body.mesh()))
	for s: float in [-1.0, 1.0]:
		var w := PaperKit.Builder.new(6)
		fold.call(w, Vector3(0, 0.2, 1.0), Vector3(0, 0.2, -1.0), Vector3(s * 4.2, 0.5, -0.5), PAPER)
		fold.call(w, Vector3(0, 0.24, 0.6), Vector3(0, 0.24, -0.6), Vector3(s * 2.9, 0.5, -0.35), pink.lightened(0.2))
		var node := node_of(w.mesh())
		_crane.add_child(node)
		_wings.append(node)
	_crane.scale = Vector3.ONE * 1.5
	_steam = _world.puffs(14, 3.4, 4.0)
	_steam.color = Color(0.96, 0.93, 0.88, 0.5)
	_steam.position = Vector3(38, 13.0, 30)
	_steam.direction = Vector3.UP
	_steam.spread = 12.0
	_steam.initial_velocity_min = 1.4
	_steam.initial_velocity_max = 2.6
	_steam.gravity = Vector3(0.3, 0.5, 0)
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = 3.0
	_steam.emitting = true


## Giant scissors, open under the last great leap.
func _scissors(b: PaperKit.Builder) -> void:
	var j: Dictionary = _track.jumps[1]
	var mid := _track.pos_at(j.lip + j.gap * 0.5)
	var xf := Transform3D(Basis(), Vector3(mid.x, 0.3, mid.y))
	for s: float in [-1.0, 1.0]:
		var turn := xf * Transform3D(Basis(Vector3.UP, s * 0.17), Vector3(0, 0.7 + s * 0.35, 0))
		var edge := PaperKit.lin(STEEL.lightened(0.25))
		var flat := PaperKit.lin(STEEL if s > 0.0 else STEEL.darkened(0.08))
		# The blade, ground down to its edge, pointing away beyond the road.
		var pts := [Vector3(-1.7, 0, 2.0), Vector3(1.7, 0, 2.0), Vector3(1.3, 0, -20.0), Vector3(s * -0.4, 0, -29.0)]
		b.quad(turn * pts[0], turn * pts[1], turn * pts[2], turn * pts[3], Vector3.UP, flat)
		b.quad(turn * (pts[0] + Vector3(0.1 if s > 0.0 else 2.4, 0.03, 0)), turn * (pts[0] + Vector3(1.0 if s > 0.0 else 3.3, 0.03, 0)), turn * (pts[3] + Vector3(0.3, 0.03, 1.0)), turn * (pts[3] + Vector3(-0.1, 0.03, 0.4)), Vector3.UP, edge)
		for e: Array in [[pts[0], pts[3]], [pts[1], pts[2]]]:
			b.quad(turn * (e[0] as Vector3), turn * (e[1] as Vector3), turn * (e[1] - Vector3(0, 0.6, 0)), turn * (e[0] - Vector3(0, 0.6, 0)), Vector3(signf(e[0].x), 0, 0), PaperKit.lin(STEEL.darkened(0.25)))
		# The shank and the big red loop.
		var c := turn * Vector3(s * 4.4, 0, 16.0)
		Folds.strut(b, turn * Vector3(0, -0.2, 1.0), turn * Vector3(s * 1.6, -0.1, 9.4), 1.9, RED)
		var n := 20
		for k in n:
			var a := TAU * k / n
			var e := TAU * (k + 1) / n
			Folds.strut(b, c + turn.basis * Vector3(cos(a) * 3.9, 0, sin(a) * 6.4), c + turn.basis * Vector3(cos(e) * 3.9, 0, sin(e) * 6.4), 1.5, RED if k % 2 else RED.lightened(0.05))
	Folds.lathe(b, xf * Folds.at(0, 1.0, 0), [[1.5, 0.0], [1.4, 0.45], [0.0, 0.6]], [GOLD.darkened(0.2), GOLD], 14, 0.03)
	b.box(Vector3(0, 1.62, 0), Vector3(2.1, 0.08, 0.36), xf * Folds.at(0, 0, 0, 0.6), DARK)


## A bottle of glue on its side and the puddle it has let out.
func _glue(b: PaperKit.Builder) -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(104, 3.6, 27))
	Folds.lathe(b, xf, [[0.0, -11.0], [3.5, -10.8], [3.7, -9.5], [3.7, 1.0], [3.4, 2.8], [1.7, 4.2], [1.7, 5.4]], [Color("#e6e0d2"), Color("#d8d2c4"), Color("#e2dccd"), Color("#e6e0d2"), Color("#dcd6c8"), Color("#e2dccd")], 18, 0.02)
	Folds.lathe(b, xf, [[3.76, -7.5], [3.76, -1.0]], [BLUE], 18, 0.0)
	Folds.lathe(b, xf, [[3.8, -5.6], [3.8, -3.0]], [GOLD], 18, 0.0)
	Folds.lathe(b, xf, [[2.1, 5.2], [2.0, 6.4], [0.9, 8.6], [0.45, 10.2], [0.0, 10.3]], [Color("#e8782a"), Color("#f08a3a"), Color("#e8782a")], 14, 0.06)
	var spill := xf * Vector3(0, 12.0, 0)
	var n := 34
	for ring: Array in [[1.0, 0.03, 0.88, 0.32], [0.88, 0.32, 0.0, 0.36]]:
		for k in n:
			var a := TAU * k / n
			var c := TAU * (k + 1) / n
			var r := func(t: float) -> float: return 6.2 + 1.5 * sin(t * 3.0) + 0.9 * sin(t * 5.0 + 1.0)
			var u: Vector3 = Vector3(cos(a), 0, sin(a)) * r.call(a)
			var v: Vector3 = Vector3(cos(c), 0, sin(c)) * r.call(c)
			var at := Vector3(spill.x, 0, spill.z)
			b.quad(at + u * ring[0] + Vector3(0, ring[1], 0), at + v * ring[0] + Vector3(0, ring[1], 0), at + v * ring[2] + Vector3(0, ring[3], 0), at + u * ring[2] + Vector3(0, ring[3], 0), ((u + v).normalized() * (1.0 if ring[2] > 0.0 else 0.0) + Vector3(0, 1, 0)).normalized(), PaperKit.lin(Color("#e4e0d6") if ring[2] > 0.0 else Color("#d2cdc0")))
	for q: Array in [[Vector3(-2.2, 0.4, -1.8), 1.0], [Vector3(-3.0, 0.4, -0.4), 0.5], [Vector3(1.8, 0.4, 2.4), 0.6]]:      # its shine
		b.box(Vector3(spill.x, 0, spill.z) + q[0], Vector3(1.8, 0.03, 0.5) * float(q[1]), Folds.at(0, 0, 0, 0.0), Color("#ffffff"))


## Sheets lying about: plans of a car to cut out, squared paper, a drawing of the track itself.
func _papers(b: PaperKit.Builder) -> void:
	for q: Array in [[Vector2(20, 26), 0.2, Vector2(26, 19), "plan"], [Vector2(136, 34), -0.25, Vector2(22, 17), "grid"], [Vector2(102, 86), 0.14, Vector2(30, 21), "plan"], [Vector2(-70, 92), 0.1, Vector2(24, 32), "track"], [Vector2(178, 88), -0.12, Vector2(24, 32), "grid"], [Vector2(20, 140), 0.08, Vector2(34, 23), "track"], [Vector2(70, -30), 0.05, Vector2(34, 19), "grid"], [Vector2(-10, -30), -0.08, Vector2(30, 19), "plan"], [Vector2(130, 144), 0.0, Vector2(30, 20), "plan"], [Vector2(60, 194), 0.1, Vector2(36, 24), "track"]]:
		var p: Vector2 = q[0]
		var size: Vector2 = q[2]
		if _track.ground(p) > 0.4:
			continue
		var xf := Folds.at(p.x, 0.02, p.y, q[1])
		var sheet: Color = {"plan": Color("#dcd6c8"), "grid": Color("#d2dade"), "track": Color("#4f86ae")}[q[3]]
		b.box(Vector3(0, 0.03, 0), Vector3(size.x, 0.1, size.y), xf, sheet.darkened(0.12), sheet)
		var ink: Color = Color("#8fb2c8") if q[3] == "grid" else Color("#e4e8ea") if q[3] == "track" else Color("#6a6670")
		var line := func(u: Vector2, v: Vector2, wide: float, col: Color) -> void:
			var way := (v - u).normalized()
			var side := Vector2(-way.y, way.x) * wide * 0.5
			var pts := [u - side, v - side, v + side, u + side].map(func(e: Vector2) -> Vector3: return xf * Vector3(e.x, 0.12, e.y))
			b.quad(pts[0], pts[1], pts[2], pts[3], Vector3.UP, PaperKit.lin(col))
		match q[3]:
			"grid":
				var x := -size.x * 0.5 + 2.0
				while x < size.x * 0.5 - 0.5:
					line.call(Vector2(x, -size.y * 0.5), Vector2(x, size.y * 0.5), 0.09, ink)
					x += 2.0
				var y := -size.y * 0.5 + 2.0
				while y < size.y * 0.5 - 0.5:
					line.call(Vector2(-size.x * 0.5, y), Vector2(size.x * 0.5, y), 0.09, ink)
					y += 2.0
				line.call(Vector2(-size.x * 0.4, -size.y * 0.5), Vector2(-size.x * 0.4, size.y * 0.5), 0.16, Color("#d87a7a"))
			"plan":      # a car waiting to be cut out and folded
				var shape := [Vector2(-9, 2), Vector2(-9, -0.6), Vector2(-5.4, -1.2), Vector2(-3.2, -4.4), Vector2(3.0, -4.4), Vector2(5.2, -1.2), Vector2(9, -0.4), Vector2(9, 2), Vector2(-9, 2)]
				for k in 8:
					line.call(shape[k], shape[k + 1], 0.24, ink)
				for e: Array in [[Vector2(-2.6, -3.6), Vector2(-4.0, -1.4)], [Vector2(-4.0, -1.4), Vector2(4.0, -1.4)], [Vector2(4.0, -1.4), Vector2(2.4, -3.6)], [Vector2(0, -3.8), Vector2(0, 2)]]:
					line.call(e[0], e[1], 0.12, BLUE)
				for c: float in [-5.0, 5.0]:
					for k in 14:
						var a := TAU * k / 14.0
						var d := TAU * (k + 1) / 14.0
						line.call(Vector2(c + cos(a) * 1.8, 2.4 + sin(a) * 1.8), Vector2(c + cos(d) * 1.8, 2.4 + sin(d) * 1.8), 0.2, ink)
				for k in 12:      # cut here
					line.call(Vector2(-10.6 + k * 1.8, 6.2), Vector2(-9.6 + k * 1.8, 6.2), 0.16, RED)
					line.call(Vector2(-10.6 + k * 1.8, -6.4), Vector2(-9.6 + k * 1.8, -6.4), 0.16, RED)
			"track":      # this very lap, on blue
				var r := _track.bounds
				var fit := minf((size.x - 3.0) / r.size.x, (size.y - 3.0) / r.size.y)
				var n := 90
				for k in n:
					var u := (_track.pos_at(_track.length * k / n) - r.get_center()) * fit
					var v := (_track.pos_at(_track.length * (k + 1) / n) - r.get_center()) * fit
					line.call(u, v, 0.55, ink)


# --- things on the table -----------------------------------------------------------------------------------

## A pencil lying along x, `long` metres of it, sharpened at +x.
static func pencil(b: PaperKit.Builder, xf: Transform3D, long: float, r: float, col: Color, rubber := true) -> void:
	var turn := xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-long * 0.5, r * 0.87, 0))
	var n := 6
	Folds.lathe(b, turn, [[r, 0.0], [r, long - r * 4.0]], [col], n, 0.16)
	Folds.lathe(b, turn, [[r, long - r * 4.0], [r * 0.32, long - r * 0.9]], [WOOD], n * 2, 0.05)
	Folds.lathe(b, turn, [[r * 0.32, long - r * 0.9], [0.0, long]], [col.darkened(0.3) if rubber == false else DARK], n * 2, 0.05)
	if rubber:
		Folds.lathe(b, turn, [[r * 1.06, -r * 1.3], [r * 1.06, 0.1]], [GOLD.darkened(0.1)], 12, 0.05)
		for k in 3:
			Folds.lathe(b, turn, [[r * 1.12, -r * 1.1 + k * r * 0.4], [r * 1.12, -r * 0.95 + k * r * 0.4]], [GOLD.darkened(0.25)], 12, 0.0)
		Folds.lathe(b, turn, [[0.0, -r * 2.9], [r * 0.85, -r * 2.7], [r * 0.98, -r * 2.2], [r * 0.98, -r * 1.3]], [PINK, PINK.lightened(0.06), PINK], 12, 0.03)


static func crayon(b: PaperKit.Builder, xf: Transform3D, long: float, r: float, col: Color) -> void:
	var turn := xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-long * 0.5, r, 0))
	Folds.lathe(b, turn, [[0.0, 0.0], [r * 0.95, 0.05], [r * 0.95, long * 0.12], [r, long * 0.12], [r, long * 0.78], [r * 0.95, long * 0.78], [r * 0.95, long * 0.84], [r * 0.3, long * 0.98], [0.0, long]], [col, col, col.lightened(0.2), col.lightened(0.25), col, col, col.lightened(0.1), col], 12, 0.03)
	for t: float in [0.16, 0.72]:
		Folds.lathe(b, turn, [[r * 1.02, long * t], [r * 1.02, long * (t + 0.025)]], [DARK], 12, 0.0)


## Books on end or in a pile, spines out.
func _books(k: int, count: int) -> Mesh:
	var b := PaperKit.Builder.new(140 + k)
	var y := 0.0
	for q in count:
		var tall := 1.5 + 0.35 * sin(q * 2.0 + k)
		var size := Vector2(13.0 - q * 1.1, 9.4 - q * 0.6)
		var xf := Folds.at(0.3 * sin(q * 3.0), y, 0.3 * cos(q * 2.0), 0.12 * sin(q * 4.0 + k))
		var cloth: Color = [Color("#a83a2c"), Color("#2f5f86"), Color("#4a7a4c"), Color("#7a4a86"), Color("#c98a2a")][(q + k) % 5]
		b.box(Vector3(0.1, tall * 0.5, 0), Vector3(size.x - 0.5, tall - 0.3, size.y - 0.6), xf, Color("#d2c4a4"))
		for l in 4:
			b.box(Vector3(0.1, 0.35 + l * (tall - 0.6) / 3.6, 0), Vector3(size.x - 0.44, 0.05, size.y - 0.54), xf, Color("#b5a684"))
		for s: float in [0.1, tall - 0.1]:
			b.box(Vector3(0, s, 0), Vector3(size.x, 0.2, size.y), xf, cloth, cloth.lightened(0.05))
		b.box(Vector3(-size.x * 0.5, tall * 0.5, 0), Vector3(0.3, tall, size.y), xf, cloth.darkened(0.08))
		for z: float in [-0.3, 0.3]:
			b.box(Vector3(-size.x * 0.5 - 0.02, tall * 0.5, z * size.y), Vector3(0.32, tall + 0.02, 0.3), xf, GOLD)
		if q == count - 1:      # a picture on the front
			b.box(Vector3(0.4, tall + 0.02, 0), Vector3(size.x * 0.72, 0.04, size.y * 0.72), xf, cloth.darkened(0.2), PAPER)
			b.box(Vector3(0.4, tall + 0.05, 0.6), Vector3(size.x * 0.42, 0.04, size.y * 0.16), xf, RED)
			b.box(Vector3(0.4, tall + 0.05, -0.5), Vector3(size.x * 0.24, 0.04, size.y * 0.14), xf, RED)
			for x: float in [-1.6, 2.0]:
				b.box(Vector3(x + 0.2, tall + 0.07, 1.5), Vector3(1.1, 0.04, 1.1), xf, DARK)
		y += tall
	return b.mesh()


## A roll of sticky tape on its edge: the road goes through the middle.
func _tape(col: Color) -> Mesh:
	var b := PaperKit.Builder.new(150)
	var n := 30
	for k in n:
		var a := TAU * k / n
		var c := TAU * (k + 1) / n
		var p := Vector3(cos(a), sin(a), 0)
		var q := Vector3(cos(c), sin(c), 0)
		var o := Vector3(0, 7.6, 0)
		var mid := (p + q).normalized()
		for z: float in [-1.0, 1.0]:
			b.quad(o + p * 10.4 + Vector3(0, 0, z * 2.6), o + q * 10.4 + Vector3(0, 0, z * 2.6), o + q * 11.2 + Vector3(0, 0, z * 2.6), o + p * 11.2 + Vector3(0, 0, z * 2.6), Vector3(0, 0, z), PaperKit.lin(Color("#b08a5a")))
			b.quad(o + p * 11.2 + Vector3(0, 0, z * 2.4), o + q * 11.2 + Vector3(0, 0, z * 2.4), o + q * 13.0 + Vector3(0, 0, z * 2.4), o + p * 13.0 + Vector3(0, 0, z * 2.4), Vector3(0, 0, z), PaperKit.lin(col.darkened(0.06 * (k % 2))))
			b.quad(o + p * 12.0 + Vector3(0, 0, z * 2.44), o + q * 12.0 + Vector3(0, 0, z * 2.44), o + q * 12.16 + Vector3(0, 0, z * 2.44), o + p * 12.16 + Vector3(0, 0, z * 2.44), Vector3(0, 0, z), PaperKit.lin(col.darkened(0.22)))
		b.quad(o + p * 13.0 - Vector3(0, 0, 2.4), o + q * 13.0 - Vector3(0, 0, 2.4), o + q * 13.0 + Vector3(0, 0, 2.4), o + p * 13.0 + Vector3(0, 0, 2.4), mid, PaperKit.lin(col.lightened(0.05 * (k % 2))))
		b.quad(o + p * 10.4 - Vector3(0, 0, 2.6), o + q * 10.4 - Vector3(0, 0, 2.6), o + q * 10.4 + Vector3(0, 0, 2.6), o + p * 10.4 + Vector3(0, 0, 2.6), -mid, PaperKit.lin(Color("#c49c68")))
		if k % 3 == 0:      # a pattern down the tape
			b.quad(o + p * 13.04 - Vector3(0, 0, 1.0), o + q * 13.04 - Vector3(0, 0, 1.0), o + q * 13.04 + Vector3(0, 0, 1.0), o + p * 13.04 + Vector3(0, 0, 1.0), mid, PaperKit.lin(PAPER))
	return b.mesh()


## Two pencils leaning together over the road, tied at the top.
func _gate() -> Mesh:
	var b := PaperKit.Builder.new(151)
	for s: float in [-1.0, 1.0]:
		var way := Vector3(-s * 9.6, 15.0, 0).normalized()
		var x := way
		var z := Vector3(0, 0, 1)
		pencil(b, Transform3D(Basis(x, z.cross(x), z), Vector3(s * 4.4, 7.4, s * 0.8)), 19.0, 0.9, [RED, BLUE][int(s > 0.0)])
	for k in 5:
		Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, 0.2 * (k - 2)), Vector3(0, 13.6 + k * 0.28, 0)), [[1.9, 0.0], [2.0, 0.15], [1.9, 0.3]], [GOLD, GOLD.darkened(0.1)], 12, 0.04)
	b.box(Vector3(0, 10.4, 0), Vector3(9.6, 2.8, 0.16), Folds.I, PAPER.darkened(0.1), PAPER)
	for k in 12:      # a chequered flag for the last race of all
		for y in 3:
			if (k + y) % 2 == 0:
				b.box(Vector3(-4.4 + k * 0.8, 9.6 + y * 0.8, 0.1), Vector3(0.8, 0.8, 0.05), Folds.I, DARK)
	return b.mesh()


func _mug() -> Mesh:
	var b := PaperKit.Builder.new(152)
	Folds.lathe(b, Folds.at(0, 0, 0), [[7.6, 0.0], [8.2, 0.3], [8.2, 0.5], [0.0, 0.5]], [Color("#a87848"), Color("#b98755"), Color("#a87848")], 20, 0.03)
	Folds.lathe(b, Folds.at(0, 0.5, 0), [[5.0, 0.0], [5.6, 0.6], [5.6, 3.6], [5.6, 6.8], [5.6, 9.6], [5.3, 9.8], [5.0, 9.6], [5.0, 8.2], [0.0, 8.2]], [BLUE, BLUE.lightened(0.06), PAPER, BLUE.lightened(0.06), PAPER, PAPER, BLUE.darkened(0.15), Color("#9c5a30")], 22, 0.03)
	for k in 9:
		var a0 := -1.2 + k * 0.27
		var a1 := a0 + 0.27
		Folds.strut(b, Vector3(5.4 + cos(a0) * 3.2, 5.4 + sin(a0) * 3.0, 0), Vector3(5.4 + cos(a1) * 3.2, 5.4 + sin(a1) * 3.0, 0), 1.0, BLUE)
	for k in 3:
		b.box(Vector3(-1.4 + k * 1.5, 8.74, 1.0 - k * 0.8), Vector3(1.5, 0.06, 0.36), Folds.at(0, 0, 0, 0.0), Color("#c98a52"))
	return b.mesh()


## A pot of pencils, brushes and a ruler, standing taller than a house.
func _pot(k: int) -> Mesh:
	var b := PaperKit.Builder.new(153 + k)
	var col: Color = [GREEN, PURPLE, RED][k % 3]
	Folds.lathe(b, Folds.I, [[4.4, 0.0], [4.8, 0.3], [4.8, 3.0], [4.8, 5.4], [4.8, 8.6], [4.4, 8.6], [4.4, 7.6], [0.0, 7.4]], [col.darkened(0.1), col, col.lightened(0.25), col, col.darkened(0.12), col.darkened(0.3), DARK], 18, 0.04)
	for q in 7:
		var a := TAU * q / 7.0 + k
		var lean := Vector3(cos(a) * 0.32, 1.0, sin(a) * 0.32).normalized()
		var z := lean.cross(Vector3.RIGHT).normalized()
		var xf := Transform3D(Basis(lean, z.cross(lean), z), Vector3(cos(a) * 3.0, 10.0, sin(a) * 3.0))
		if q % 3 == 2:      # a brush
			Folds.lathe(b, xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-7, 0, 0)), [[0.4, 0.0], [0.5, 10.0], [0.6, 11.0], [0.6, 12.4], [0.8, 13.4], [0.0, 16.0]], [WOOD, WOOD, STEEL, CRAYONS[(q + k) % 8], CRAYONS[(q + k) % 8]], 9, 0.05)
		else:
			pencil(b, xf, 16.0 + (q % 3), 0.65, CRAYONS[(q * 3 + k) % 8])
	return b.mesh()


## A desk lamp bending over the table with its bulb lit.
func _lamp() -> Mesh:
	var b := PaperKit.Builder.new(156)
	Folds.lathe(b, Folds.I, [[6.4, 0.0], [6.2, 1.0], [2.0, 1.8], [0.0, 2.0]], [GREEN.darkened(0.1), GREEN, GREEN.darkened(0.1)], 20, 0.04)
	Folds.strut(b, Vector3(0, 1.8, 0), Vector3(-5.0, 14.0, 0), 0.8, STEEL)
	Folds.strut(b, Vector3(-5.0, 14.0, 0), Vector3(6.0, 22.0, 2.0), 0.8, STEEL)
	Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-5.0, 14.0, -0.8)), [[1.3, 0.0], [1.3, 1.6], [0.0, 1.7]], [GOLD], 12)
	var head := Transform3D(Basis(Vector3.BACK, 0.5), Vector3(7.6, 19.4, 2.4))
	Folds.lathe(b, head, [[5.6, 0.0], [4.4, 2.2], [2.0, 3.8], [1.4, 5.0], [0.0, 5.2]], [GREEN, GREEN.lightened(0.08), GREEN, GREEN.darkened(0.1)], 18, 0.05)
	Folds.lathe(b, head * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.6, 0)), [[2.2, 0.0], [1.9, 1.4], [0.0, 2.2]], [Color("#ffe6a8")], 12)
	return b.mesh()


func _spool(col: Color) -> Mesh:
	var b := PaperKit.Builder.new(157)
	Folds.lathe(b, Folds.I, [[3.2, 0.0], [3.2, 0.7], [2.0, 1.0]], [WOOD, WOOD.lightened(0.08)], 16, 0.04)
	var rings: Array = []
	var cols: Array = []
	for k in 12:
		rings.append([2.5 + 0.16 * (k % 2), 1.0 + k * 0.42])
		cols.append(col if k % 2 == 0 else col.lightened(0.1))
	Folds.lathe(b, Folds.I, rings, cols, 16, 0.02)
	Folds.lathe(b, Folds.I, [[2.0, 5.6], [3.2, 5.9], [3.2, 6.6], [0.7, 6.6], [0.7, 5.8], [0.0, 5.8]], [WOOD, WOOD.lightened(0.08), WOOD.lightened(0.14), DARK, DARK], 16, 0.04)
	for k in 9:      # the loose end trailing over the table
		var u := k / 9.0
		var v := (k + 1) / 9.0
		Folds.strut(b, Vector3(2.6 + u * 9.0, maxf(2.6 - u * 9.0, 0.12), 2.0 * sin(u * 7.0)), Vector3(2.6 + v * 9.0, maxf(2.6 - v * 9.0, 0.12), 2.0 * sin(v * 7.0)), 0.16, col)
	return b.mesh()


func _dice(k: int) -> Mesh:
	var b := PaperKit.Builder.new(158 + k)
	var c: Color = [RED, PAPER, BLUE][k % 3]
	var dot: Color = PAPER if k % 3 != 1 else DARK
	b.box(Vector3(0, 1.9, 0), Vector3(3.8, 3.8, 3.8), Folds.I, c, c.lightened(0.06))
	var spots := {1: [[0, 0]], 3: [[-1, -1], [0, 0], [1, 1]], 5: [[-1, -1], [1, 1], [0, 0], [1, -1], [-1, 1]], 6: [[-1, -1], [1, 1], [-1, 0], [1, 0], [1, -1], [-1, 1]]}
	var n := 0
	for face: Array in [[Basis(), [1, 5, 6, 3][k % 4]], [Basis(Vector3.RIGHT, PI * 0.5), 5], [Basis(Vector3.BACK, PI * 0.5), 3], [Basis(Vector3.BACK, -PI * 0.5), 6], [Basis(Vector3.RIGHT, -PI * 0.5), 1]]:
		for s: Array in spots[face[1]]:
			Folds.lathe(b, Transform3D(face[0], Vector3(0, 1.9, 0)) * Folds.at(s[0] * 1.0, 1.91, s[1] * 1.0), [[0.42, 0.0], [0.0, 0.03]], [dot], 10, 0.0)
		n += 1
	return b.mesh()


## A half-made paper car, its tabs still sticking out, beside the sheet it came from.
func _model(k: int) -> Mesh:
	var b := PaperKit.Builder.new(161 + k)
	var c: Color = CRAYONS[(k * 3 + 1) % 8]
	b.prism(PackedVector2Array([Vector2(-6.0, 1.2), Vector2(-6.0, 3.0), Vector2(-3.8, 3.4), Vector2(-2.4, 5.4), Vector2(1.8, 5.4), Vector2(3.4, 3.4), Vector2(6.0, 2.9), Vector2(6.0, 1.2)]), -2.6, 2.6, Folds.I, c)
	b.prism(PackedVector2Array([Vector2(-3.2, 3.6), Vector2(-2.2, 5.0), Vector2(1.6, 5.0), Vector2(2.7, 3.6)]), -2.66, 2.66, Folds.I, Color("#8fb4c8"))
	b.box(Vector3(0, 2.4, 0), Vector3(5.3, 0.3, 12.1), Folds.I, PAPER)
	for z: float in [-3.8, 3.8]:
		for s: float in [-1.0, 1.0] if not (k % 2 == 0 and z > 0.0) else [-1.0]:
			ArenaKit.wheel(b, Vector3(s * 2.7, 1.3, z), 1.3, 0.7, PAPER)
		if k % 2 == 0 and z > 0.0:      # one wheel still to go on
			ArenaKit.wheel(b, Vector3(5.6, 0.9, z + 1.0), 1.3, 0.7, PAPER)
	for x: float in [-1.6, 1.6]:
		b.box(Vector3(x, 2.4, 6.02), Vector3(1.0, 0.7, 0.1), Folds.I, Color("#ffe9a8"))
		b.box(Vector3(x, 3.0, -6.6), Vector3(1.4, 0.08, 1.3), Folds.at(0, 0, 0), PAPER)
	b.box(Vector3(0, 5.45, -0.3), Vector3(1.4, 0.06, 4.2), Folds.I, PAPER)
	b.box(Vector3(0, 3.35, 4.7), Vector3(1.4, 0.14, 2.6), Transform3D(Basis(Vector3.RIGHT, 0.19), Vector3(0, 0.75, 0.55)), PAPER)
	return b.mesh()


func _stapler() -> Mesh:
	var b := PaperKit.Builder.new(166)
	b.box(Vector3(0, 0.5, 0), Vector3(3.4, 0.9, 17.0), Folds.I, DARK)
	b.box(Vector3(0, 1.1, 6.4), Vector3(2.2, 0.2, 2.6), Folds.I, STEEL)
	var up := Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 2.0, -6.0))
	b.box(Vector3(0, 0.5, 6.4), Vector3(2.4, 1.2, 15.0), up, STEEL)
	b.prism(PackedVector2Array([Vector2(-2.4, 0.8), Vector2(-2.4, 2.8), Vector2(0.5, 3.7), Vector2(11.0, 2.9), Vector2(14.6, 1.9), Vector2(14.6, 0.9)]), -1.6, 1.6, up, RED)
	b.box(Vector3(0, 2.0, -6.6), Vector3(3.6, 3.0, 2.0), Folds.I, RED.darkened(0.1))
	return b.mesh()


func _notes(k: int) -> Mesh:      # a block of sticky notes with a doodle on top
	var b := PaperKit.Builder.new(167 + k)
	var c: Color = [Color("#ecd05a"), Color("#f09ab4"), Color("#8fd0c0")][k % 3]
	for q in 5:
		b.box(Vector3(0, 0.25 + q * 0.42, 0), Vector3(7.4, 0.4, 7.4), Folds.at(0.06 * sin(q * 3.0), 0, 0, 0.02 * sin(q * 5.0)), c.darkened(0.05 * (q % 2)), c)
	b.quad(Vector3(-3.7, 2.2, 1.8), Vector3(3.7, 2.2, 1.8), Vector3(3.7, 3.2, 3.9), Vector3(-3.7, 3.2, 3.9), Vector3(0, 0.9, -0.4), PaperKit.lin(c.lightened(0.08)))
	var pts := [[Vector2(-2.4, -1.6), Vector2(2.2, -1.8)], [Vector2(-2.4, -0.4), Vector2(1.4, -0.6)], [Vector2(-2.4, 0.8), Vector2(0.4, 0.7)]]
	for p: Array in pts:
		Folds.strut(b, Vector3(p[0].x, 2.2, p[0].y), Vector3(p[1].x, 2.2, p[1].y), 0.12, DARK)
	return b.mesh()


func _clockface() -> Node3D:      # a wrist watch laid down, still going
	var b := PaperKit.Builder.new(170)
	Folds.lathe(b, Folds.I, [[5.6, 0.0], [6.0, 0.6], [6.0, 1.3], [5.4, 1.7], [5.0, 1.4], [0.0, 1.4]], [GOLD.darkened(0.15), GOLD, GOLD.lightened(0.1), GOLD.darkened(0.2), PAPER], 26, 0.03)
	for k in 12:
		var a := TAU * k / 12.0
		b.box(Vector3(0, 1.45, 4.1), Vector3(0.3 if k % 3 else 0.55, 0.08, 1.0), Folds.at(0, 0, 0, a), DARK)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			b.box(Vector3(0, 0.5 + 0.1 * k, s * (6.6 + k * 2.3)), Vector3(4.6 - k * 0.2, 0.5, 2.2), Folds.I, Color("#7a4a30").lightened(0.05 * (k % 2)))
	b.box(Vector3(6.4, 0.9, 0), Vector3(1.0, 0.8, 0.8), Folds.I, GOLD)
	Folds.strut(b, Vector3(0, 1.62, 0), Vector3(2.2, 1.62, -1.8), 0.34, DARK)
	Folds.strut(b, Vector3(0, 1.7, 0), Vector3(-0.8, 1.7, -4.0), 0.24, DARK)
	var node := node_of(b.mesh())
	var h := PaperKit.Builder.new(171)
	h.box(Vector3(0, 1.8, 1.6), Vector3(0.12, 0.08, 5.2), Folds.I, RED)
	Folds.lathe(h, Folds.at(0, 1.72, 0), [[0.34, 0.0], [0.0, 0.2]], [RED], 8)
	_clockwork = node_of(h.mesh())
	node.add_child(_clockwork)
	return node


func biomes() -> Array:
	return [
		{"tall": ["origami0", "ptree0"], "low": ["button0", "clip", "crumb", "pin", "confetti", "button1"], "open": 0.40},
		{"tall": ["ptree1", "origami1"], "low": ["shavings", "confetti", "button2", "sharpener", "clip2", "crumple"], "open": 0.42},
		{"tall": ["ptree0", "origami2"], "low": ["pin", "crumple", "confetti", "bead", "button0", "eraser"], "open": 0.42},
	]


func biome_at(p: Vector2) -> Variant:
	if not TABLE.grow(-6.0).has_point(p):
		return {}
	if _track.ground(p) > 0.9:      # not much lies about on the books
		return {"tall": [], "low": ["confetti", "clip", "button1", "pin"], "open": 0.56}
	return null


func library(lib: Dictionary) -> void:
	for k in 3:
		var b := PaperKit.Builder.new(k)
		var c: Color = [RED, GREEN, GOLD][k]
		Folds.lathe(b, Folds.at(0, 0.02, 0), [[0.95, 0.0], [1.0, 0.18], [0.84, 0.3], [0.74, 0.18], [0.0, 0.18]], [c.darkened(0.1), c, c.lightened(0.08), c.darkened(0.06)], 14, 0.03)
		for q in 4:
			var a := TAU * (q + 0.5) / 4.0
			Folds.lathe(b, Folds.at(cos(a) * 0.28, 0.19, sin(a) * 0.28), [[0.13, 0.0], [0.0, 0.01]], [DARK], 7, 0.0)
		lib["button%d" % k] = b.mesh()
	for k in 2:
		var b := PaperKit.Builder.new(5)
		var c: Color = [STEEL, BLUE][k]
		var path := [Vector2(-0.5, 0.9), Vector2(-0.5, -1.2), Vector2(0.5, -1.2), Vector2(0.5, 1.4), Vector2(-0.28, 1.4), Vector2(-0.28, -0.7), Vector2(0.26, -0.7), Vector2(0.26, 0.9)]
		for q in 7:
			Folds.strut(b, Vector3(path[q].x, 0.12, path[q].y), Vector3(path[q + 1].x, 0.12, path[q + 1].y), 0.13, c)
		lib["clip" if k == 0 else "clip2"] = b.mesh()
	var pin := PaperKit.Builder.new(6)
	Folds.strut(pin, Vector3.ZERO, Vector3(0.25, 0.9, 0.1), 0.07, STEEL)
	Folds.lathe(pin, Transform3D(Basis(Vector3.BACK, -0.27), Vector3(0.22, 0.8, 0.1)), [[0.42, 0.0], [0.42, 0.12], [0.2, 0.25], [0.2, 0.7], [0.36, 0.85], [0.0, 0.95]], [RED, RED.lightened(0.08), RED, RED.lightened(0.08), RED.lightened(0.12)], 9, 0.04)
	lib["pin"] = pin.mesh()
	var co := PaperKit.Builder.new(7)
	for k in 11:
		var a := k * 2.4
		co.box(Vector3(cos(a), 0.04, sin(a)) * Vector3(0.24 * k * 0.6, 1, 0.24 * k * 0.6), Vector3(0.4, 0.04, 0.26), Folds.at(0, 0, 0, 0.0) if k % 2 else Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO), CRAYONS[k % 8])
	lib["confetti"] = co.mesh()
	lib["crumb"] = lib["confetti"]
	lib["crumple"] = Folds.rock(780, 1.0, 1.2, [PAPER, PAPER.darkened(0.05)], [PAPER, PAPER.darkened(0.08), Color("#c8d0d4")], PaperKit.CARD)
	var sh := PaperKit.Builder.new(8)
	for k in 3:      # pencil shavings, curled
		var at := Vector3(cos(k * 2.0) * 0.6 * k, 0, sin(k * 2.0) * 0.6 * k)
		for q in 7:
			var a := q * 0.55 + k
			var c := a + 0.55
			var up := 0.10 + q * 0.05
			sh.quad(at + Vector3(cos(a) * 0.28, up, sin(a) * 0.28), at + Vector3(cos(c) * 0.28, up + 0.05, sin(c) * 0.28), at + Vector3(cos(c) * 0.62, up + 0.32, sin(c) * 0.62), at + Vector3(cos(a) * 0.62, up + 0.27, sin(a) * 0.62), Vector3(0, 1, 0), PaperKit.lin(WOOD.darkened(0.05 * (q % 2))))
			sh.box(at + Vector3(cos(a) * 0.64, up + 0.3, sin(a) * 0.64), Vector3(0.22, 0.06, 0.22), Folds.I, [RED, BLUE, GOLD][k])
	lib["shavings"] = sh.mesh()
	var sp := PaperKit.Builder.new(9)
	sp.prism(PackedVector2Array([Vector2(-1.1, 0.0), Vector2(-1.1, 1.3), Vector2(1.1, 0.95), Vector2(1.1, 0.0)]), -0.7, 0.7, Folds.I, STEEL)
	sp.box(Vector3(0, 1.18, -0.1), Vector3(0.7, 0.08, 1.9), Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3.ZERO), STEEL.lightened(0.2))
	Folds.lathe(sp, Folds.at(0, 1.24, 0), [[0.2, 0.0], [0.0, 0.1]], [DARK], 8)
	lib["sharpener"] = sp.mesh()
	var er := PaperKit.Builder.new(10)
	er.box(Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 2.6), Folds.I, PAPER)
	er.box(Vector3(0, 0.45, -0.35), Vector3(1.36, 0.96, 1.7), Folds.I, BLUE)
	er.box(Vector3(0, 0.45, -0.35), Vector3(1.38, 0.98, 0.5), Folds.I, PAPER.darkened(0.03))
	lib["eraser"] = er.mesh()
	var be := PaperKit.Builder.new(11)
	for k in 5:
		Folds.lathe(be, Folds.at(cos(k * 1.4) * 0.5 * (k % 3), 0, sin(k * 1.4) * 0.5 * (k % 3) + 0.2 * k), [[0.1, 0.0], [0.3, 0.12], [0.3, 0.34], [0.1, 0.46]], [CRAYONS[k], CRAYONS[k].lightened(0.1), CRAYONS[k]], 8, 0.05)
	lib["bead"] = be.mesh()
	for k in 2:      # cut-out trees slotted together
		var b := PaperKit.Builder.new(12)
		for t in 2:
			var turn := Basis(Vector3.UP, t * PI * 0.5)
			for l in 3:
				var w := 1.9 - l * 0.5
				var y := 0.7 + l * 1.05
				var c := PaperKit.lin([GREEN, Color("#8ab04a")][k].darkened(0.07 * (l % 2)))
				for s: float in [-1.0, 1.0]:
					b.tri3(turn * Vector3(-w, y, 0), turn * Vector3(w, y, 0), turn * Vector3(0, y + 1.7, 0), turn * Vector3(0, 0.3, s).normalized(), c, c, c)
			b.box(Vector3(0, 0.35, 0), Vector3(0.5, 0.8, 0.06), Transform3D(turn, Vector3.ZERO), WOOD.darkened(0.2))
		lib["ptree%d" % k] = b.mesh()
	for k in 3:      # cranes, boats and frogs
		var b := PaperKit.Builder.new(13)
		var c: Color = [PINK, BLUE, GREEN][k]
		var f := func(p: Vector3, q: Vector3, r: Vector3, d: float) -> void:
			var n := (q - p).cross(r - p).normalized()
			n = n if n.y >= 0.0 else -n
			var ink := PaperKit.lin(c.darkened(d))
			b.tri3(p, q, r, n, ink, ink, ink)
			b.tri3(p, r, q, -n, ink, ink, ink)
		for s: float in [-1.0, 1.0]:
			match k:
				0:
					f.call(Vector3(0, 0.0, 0.4), Vector3(0, 0.0, -0.4), Vector3(s * 0.4, 0.9, 0), 0.0)
					f.call(Vector3(0, 0.5, 0.6), Vector3(0, 0.5, -0.6), Vector3(s * 2.0, 1.7, -0.2), -0.1)
					f.call(Vector3(s * 0.12, 0.3, 0.3), Vector3(0, 0.7, 0.4), Vector3(0, 1.9, 1.5), 0.08)
					f.call(Vector3(s * 0.12, 0.3, -0.3), Vector3(0, 0.7, -0.4), Vector3(0, 1.5, -1.6), 0.12)
				1:
					f.call(Vector3(s * 0.6, 0.0, -0.8), Vector3(s * 0.6, 0.0, 0.8), Vector3(s * 0.9, 0.9, 0), 0.05)
					f.call(Vector3(s * 0.6, 0.0, 0.8), Vector3(s * 0.9, 0.9, 0), Vector3(0, 1.0, 1.9), 0.0)
					f.call(Vector3(s * 0.6, 0.0, -0.8), Vector3(s * 0.9, 0.9, 0), Vector3(0, 1.0, -1.9), 0.08)
					f.call(Vector3(0, 0.3, -0.9), Vector3(0, 0.3, 0.9), Vector3(s * 0.04, 2.0, 0), -0.12)
				2:
					f.call(Vector3(0, 0.9, 0.2), Vector3(s * 0.9, 0.1, 0.9), Vector3(0, 0.3, 1.5), 0.0)
					f.call(Vector3(0, 0.9, 0.2), Vector3(s * 0.9, 0.1, 0.9), Vector3(s * 1.0, 0.1, -0.7), 0.1)
					f.call(Vector3(0, 0.9, 0.2), Vector3(s * 1.0, 0.1, -0.7), Vector3(0, 0.3, -1.2), 0.04)
					b.box(Vector3(s * 0.35, 0.8, 0.9), Vector3(0.26, 0.3, 0.26), Folds.I, PAPER)
					b.box(Vector3(s * 0.35, 0.92, 0.99), Vector3(0.12, 0.12, 0.12), Folds.I, DARK)
		lib["origami%d" % k] = b.mesh()


func dress() -> void:
	keep(Vector2(104, 27), 10.0)
	keep(Vector2(114, 40), 8.0)
	keep(_track.pos_at(_track.jumps[1].lip + _track.jumps[1].gap * 0.5), 14.0)
	put(_mug(), Vector2(38, 30), 0.7, 9.0, 1.0)
	put(_lamp(), Vector2(178, 40), 2.6, 7.0, 1.0)
	glow(Vector3(170, 14.0, 44), 9.0, Color("#ffd890"), 0.0)
	for q: Array in [[Vector2(-24, 24), 0], [Vector2(176, 134), 1], [Vector2(-70, 40), 2], [Vector2(120, -34), 1], [Vector2(36, 86), 2]]:
		put(_pot(q[1]), q[0], 0.0, 6.0, 1.0)
	for q: Array in [[Vector2(-66, 142), 0.4, 0, 4], [Vector2(182, 176), -0.3, 1, 5], [Vector2(40, -32), 0.15, 2, 3], [Vector2(176, -24), -0.4, 3, 4], [Vector2(-72, -22), 0.5, 4, 5], [Vector2(24, 196), 0.1, 1, 3], [Vector2(134, 196), -0.2, 0, 4], [Vector2(92, 40), 0.6, 2, 2]]:
		put(_books(q[2], q[3]), q[0], q[1], 8.5, 0.8)
	for q: Array in [[Vector2(66, 26), 0.35, 27.0, 1.2, 0], [Vector2(124, 82), -0.3, 24.0, 1.1, 1], [Vector2(-14, 143), 0.5, 26.0, 1.2, 2], [Vector2(182, 14), 1.3, 26.0, 1.2, 4], [Vector2(-76, 8), 1.7, 28.0, 1.3, 3], [Vector2(96, -34), 0.1, 28.0, 1.2, 5], [Vector2(80, 192), -0.2, 28.0, 1.2, 0], [Vector2(-60, 176), 0.9, 24.0, 1.2, 1]]:
		var b := PaperKit.Builder.new(180)
		pencil(b, Folds.I, q[2], q[3], CRAYONS[q[4]])
		put(b.mesh(), q[0], q[1], 7.0, 0.7)
	for k in 9:      # crayons spilt from their box
		var b := PaperKit.Builder.new(190 + k)
		crayon(b, Folds.I, 9.0, 0.75, CRAYONS[k % 8])
		put(b.mesh(), Vector2(108, 72) + Vector2(cos(k * 2.3), sin(k * 2.3)) * (3.0 + k * 1.3), k * 1.1, 3.0, 0.6)
	for q: Array in [[Vector2(-26, 78), 1.0, 0], [Vector2(-6, 84), -0.6, 1], [Vector2(24, 36), 0.4, 2], [Vector2(100, 92), 2.0, 3], [Vector2(40, 142), 0.8, 5]]:
		put(_model(q[2]), q[0], q[1], 5.0, 0.7, 0.86)
	for q: Array in [["toycar", Vector2(136, 20), -1.0, 5.4], ["toycar", Vector2(-74, 104), 0.3, 5.4], ["duck", Vector2(18, 123), 0.9, 4.6], ["jack", Vector2(63, 42), 0.5, 4.4], ["top", Vector2(-14, 125), 0.0, 3.4], ["yarn", Vector2(182, 93), 0.6, 4.0], ["duck", Vector2(-34, -24), -0.6, 4.6], ["yarn", Vector2(150, 190), 1.6, 4.0]]:
		put(load("res://assets/models/statues/%s.res" % q[0]), q[1], q[2], q[3], 0.7)
	for q: Array in [[Vector2(88, 72), RED], [Vector2(-22, 38), BLUE], [Vector2(34, 72), PURPLE], [Vector2(142, 88), GOLD], [Vector2(180, 108), GREEN], [Vector2(6, 146), PINK], [Vector2(-70, 66), RED]]:
		put(_spool(q[1]), q[0], q[0].x * 0.3, 4.4, 0.7)
	for q: Array in [[Vector2(46, 76), 0], [Vector2(50, 70), 1], [Vector2(6, 40), 2], [Vector2(118, 40), 0], [Vector2(172, 74), 1], [Vector2(70, 144), 2], [Vector2(-66, 122), 1]]:
		put(_dice(q[1]), q[0], q[0].y * 0.7, 3.2, 0.6)
	put(_stapler(), Vector2(136, 70), 1.2, 7.0, 0.8)
	put(_stapler(), Vector2(-20, -30), 1.5, 7.0, 0.8)
	for q: Array in [[Vector2(86, 88), 0], [Vector2(150, 40), 1], [Vector2(-4, 26), 2], [Vector2(-74, 156), 0], [Vector2(48, 142), 1], [Vector2(184, 60), 2]]:
		put(_notes(q[1]), q[0], 0.3 + q[1], 5.2, 0.6)
	stand(_clockface(), Vector2(38, 128), 0.5, 8.0, 0.8)
	over_road(_tape(Color("#4fa8a0")), 44, 0, 1.0, 0.0)
	over_road(_tape(PINK), 14, 166, 1.0, 0.0)
	over_road(_gate(), 126, 0, 1.0)
	over_road(_gate(), -46, 27, 1.0)
	over_road(_gate(), 16, 80, 1.0)
	for q: Array in [[0, 0], [96, 0], [156, 40], [62, 70], [40, 166], [-46, 118]]:
		var b := PaperKit.Builder.new(181)
		for s: float in [-9.4, 9.4]:
			pencil(b, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s, 3.4, 0)), 8.0, 0.4, CRAYONS[int(s > 0.0) + int(q[0]) % 5])
		Folds.bunting(b, Vector3(-9.4, 6.8, 0), Vector3(9.4, 6.8, 0), 1.1, 12, [RED, BLUE, GOLD, GREEN, PINK])
		over_road(b.mesh(), q[0], q[1], 0.8)
	trackside([[22, -11.5, 0.0], [66, -11.5, 0.0]], [[12, -9.8, 0.0, 4, 4.0, 0.0], [90, 10.0, PI, 3, 4.0, 0.0], [20, 175.6, PI, 3, 4.0, 0.0]])


func move(_delta: float, _car: Car, _entries: Array, _dark: float, _quiet: bool) -> void:
	if _clockwork:
		_clockwork.rotation.y = -floorf(_clock) * TAU / 60.0 - TAU / 60.0 * smoothstep(0.0, 0.12, fmod(_clock, 1.0))
	var at := func(u: float) -> Vector3: return Vector3(56.0 + cos(u) * 90.0, 15.0 + 2.5 * sin(u * 4.0), 82.0 + sin(u * 2.0) * 66.0)
	var u := _clock * 0.13
	var p: Vector3 = at.call(u)
	var q: Vector3 = at.call(u + 0.02)
	_crane.position = p
	_crane.rotation.y = atan2(q.x - p.x, q.z - p.z)
	for k in _wings.size():
		_wings[k].rotation.z = (1.0 if k == 1 else -1.0) * (0.25 + 0.55 * sin(_clock * 5.0))
