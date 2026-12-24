extends Place
## The frozen shelf at the bottom of the world: up over the deck of a ship held fast in the ice, through a glacier that glows
## from within, from floe to floe across black water, and along a causeway where a whale leaps clean over the road.

const SEA := -1.3
const SNOW := [Color("#e9eef4"), Color("#dfe7ef"), Color("#f2f5f8"), Color("#d5dfea")]
const ICE := [Color("#9dc3cf"), Color("#b4d3da"), Color("#8cb6c5"), Color("#cfe4e8")]
const DEEP := [Color("#6d9fb0"), Color("#7dabb9"), Color("#6295a8")]
const WOOD := [Color("#6f5344"), Color("#7d5f4d"), Color("#62493c"), Color("#8a6b57")]
const ORANGE := Color("#d0572f")
const CREAM := Color("#e6dcc8")
const DARK := Color("#38404c")
const LAMP := Color("#ffd28a")
const SHIP := Vector2(121, 0)
const DECK := 4.5
const GLACIER := Vector2(256, 72)
const WHALE := Vector2(-130, 105.4)
const STATION := Vector2(4, -34)
const RINK := Vector2(110, 78)
const COLONY := Vector2(-30, 62)

var _cave: Burrow
var _ice: ShaderMaterial
var _prop: Node3D
var _dry: ShaderMaterial          # as card, with only a dusting of snow
var _bits: PaperKit.Builder       # what hangs in the cave, which is not of ice
var _whale: MultiMeshInstance3D
var _leap := -1.0                 # seconds since it left the water, less than nothing while it is under
var _side := 1.0
var _spray: Array = []            # [particles, where: 0 out of the water, 1 back in]
var _was := 0.0
var _pods: MultiMeshInstance3D
var _breath: Array = []
var _skaters: MultiMeshInstance3D
var _puck: Node3D
var _watch: Array = []            # [multimesh, [xform, own]...]
var _breaker: Node3D
var _balloon: Node3D
var _dish: Node3D


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 2.4, "sea": SEA, "open_sea": true, "snow": true, "strata": 0.3, "patchy": 0.0, "road": Color("#8b98ab"), "loam": Color("#dfe6f0"), "under": [Color("#86aec6"), Color("#7ba3bd")], "ends": Color("#7ba3bd"),
		"wall": [Color("#8fb9d0"), Color("#7dabc6"), Color("#a5c9dc")], "kerb": [Color("#c4482f"), Color("#e9eef4")], "rail": "timber", "legs": "timber", "leg_col": WOOD[2], "rut": Color("#8fa0bc"), "dust": Color("#dfe8f4"),
		"props": "iceblock", "mood": "snow", "horizon": Color("#ffd9c0"), "lamp_col": DARK, "lamp_glow": Color("#ffc890"),
		"sky": {"clear": [Color("#ffdcb8"), 0.86, Color("#c0d2ee"), 0.38, Color("#a4cbdc"), Color("#6a86c8")]}, "heaven": [Color("#6fa9cf"), Color("#f3d3c0"), Color("#c3d4e4"), Color("#fff4ea")],
		"paving": {
			"deck": {"cols": [Color("#8f7463"), Color("#84695a"), Color("#99806d")], "long": 0.8, "side": Color("#62493c"), "grip": 0.92, "card": true},
			"glass": {"cols": [Color("#8fb6cc"), Color("#84adc5"), Color("#9ac0d4")], "long": 3.0, "side": Color("#7ba3bd"), "joint": Color("#b9dcea"), "grip": 0.94}}}


## How far from the water's edge, less than nothing in it: open sea to the south and west, a bay full of floes, and the
## sound the whales come up in.
static func shore(p: Vector2, t: Terrain) -> float:
	var rag := t.roll(p * 1.3) * 7.0 + t.fine(p) * 2.5
	var d := minf(178.0 - p.y, p.x + 272.0)
	d = minf(d, maxf(maxf(4.0 - p.x, p.x - 178.0), 124.0 - p.y))
	d = minf(d, maxf(maxf(-186.0 - p.x, p.x + 74.0), 70.0 - p.y - 16.0 * smoothstep(60.0, 0.0, absf(p.x + 132.0))))
	return d + rag


static func land(p: Vector2, t: Terrain) -> float:
	var h := 0.45 + maxf(t.roll(p * 0.9), -0.2) * 2.2 + t.fine(p) * 0.25
	var inland := smoothstep(20.0, -30.0, p.y) + smoothstep(290.0, 330.0, p.x) * smoothstep(170.0, 120.0, p.y)
	h += smoothstep(16.0, 90.0, t.out(p)) * (13.0 + t.roll(p * 0.8) * 14.0) * minf(inland, 1.0)
	h = maxf(h, 13.5 * (1.0 - smoothstep(22.0, 62.0, (p - GLACIER).length() * (1.0 + 0.25 * t.fine(p * 0.6)))) + t.fine(p) * 0.8)
	h = maxf(h, 7.6 * smoothstep(-188.0, -210.0, p.x) * smoothstep(96.0, 60.0, p.y) * smoothstep(-34.0, -4.0, p.y) + t.fine(p) * 0.4)
	h = lerpf(0.0, h, smoothstep(16.0, 26.0, p.distance_to(RINK)))
	h = lerpf(0.4, h, smoothstep(20.0, 34.0, ((p - STATION) * Vector2(0.55, 1.4)).length()))
	h = lerpf(-0.1, h, smoothstep(26.0, 38.0, ((p - SHIP) * Vector2(1.6, 0.72)).length()))
	return lerpf(-3.8, h, smoothstep(0.0, 3.5, shore(p, t)))


func make() -> void:
	_ice = ShaderMaterial.new()
	_ice.shader = preload("res://shaders/glacier.gdshader")
	_ice.set_shader_parameter("relief", preload("res://assets/textures/relief_ice.png"))
	_world.materials.append(_ice)
	_dry = Boards.worn.duplicate()
	_dry.set_shader_parameter("winter", 0.22)
	_world.materials.append(_dry)
	_world._tarmac.set_shader_parameter("snow_tint", Color(0.36, 0.42, 0.53))      # swept, and darker than the snow beside it
	ground(_world.woodland(), func(p: Vector2, h: float, n: Vector3) -> Color:
		if n.y < 0.66 or h < SEA + 0.5:
			return ICE[_rng.randi() % 3]
		var c := Color("#eef2f7").darkened(_rng.randf() * 0.06)
		var rink := p.distance_to(RINK)
		return c.lerp(Color("#cfdfea"), 0.7 * smoothstep(0.10, 0.30, _track.terrain.roll(p * 1.9 + Vector2(40, 10)))) if rink > 18.0 else Color("#e2eaf2"))
	water(SEA, func(p: Vector2) -> Color: return Color("#6fa3b0").lerp(Color("#2f6480"), smoothstep(0.0, -14.0, shore(p, _track.terrain))))
	var b := PaperKit.Builder.new(3)
	_coast(b)
	_floes(b)
	_bergs(b)
	add(b, _ice)
	_nunataks()
	_bits = PaperKit.Builder.new(5)
	_cave = Burrow.new()
	add_child(_cave)
	_cave.dig(self, _track.def.tunnel, {"left": 7.6, "right": 7.6, "tall": 6.2, "each": 5.2, "open": 2.25, "mat": _ice, "wall": _cave_wall, "lid": _cave_lid})
	_cave_ends()
	add(_bits)
	_ship()
	_spindrift()


# --- ice ---------------------------------------------------------------------------------------------------------

## The land ends in a wall of ice standing in the sea, as high as the land behind it.
func _coast(b: PaperKit.Builder) -> void:
	var t := _track.terrain
	var r := t.area
	var step := 4.0
	var nx := int(r.size.x / step)
	var nz := int(r.size.y / step)
	var far := PackedFloat32Array()
	for j in nz + 1:
		for i in nx + 1:
			far.append(shore(r.position + Vector2(i, j) * step, t))
	var brow := func(p: Vector2) -> Array:      # the top of the wall at p, and the way inland
		var up := Vector2(shore(p + Vector2(1.5, 0), t) - shore(p - Vector2(1.5, 0), t), shore(p + Vector2(0, 1.5), t) - shore(p - Vector2(0, 1.5), t)).normalized()
		return [maxf(t.at(p + up * 5.5) + 0.12, 0.35) + 0.25 * sin(p.x * 0.9) * cos(p.y * 0.7), up]
	for j in nz:
		for i in nx:
			var c := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			var d := c.map(func(q: Vector2) -> float: return far[int(q.y) * (nx + 1) + int(q.x)])
			var cut: Array = []
			for k in 4:
				var e := (k + 1) % 4
				if (d[k] > 0.0) != (d[e] > 0.0):
					cut.append(r.position + (c[k] as Vector2).lerp(c[e], d[k] / (d[k] - d[e])) * step)
			if cut.size() < 2 or _track.clearance((cut[0] + cut[1]) * 0.5) < Track.WIDTH * 0.5 + 5.0:
				continue
			for q in range(0, cut.size() - 1, 2):
				_face(b, cut[q], cut[q + 1], brow)


func _face(b: PaperKit.Builder, p: Vector2, q: Vector2, brow: Callable) -> void:
	var one: Array = brow.call(p)
	var two: Array = brow.call(q)
	var rows := 2 if one[0] < 2.5 else 4
	var at := func(o: Vector2, how: Array, k: int) -> Vector3:
		var y := lerpf(SEA - 0.7, how[0], k / float(rows))
		var bulge := (0.5 * sin(o.x * 1.7 + k * 2.1) + 0.4 * cos(o.y * 1.3 + k)) * (0.0 if k == rows else 1.0) + (0.5 if k == 0 else 0.0)
		return Vector3(o.x - how[1].x * bulge, y, o.y - how[1].y * bulge)
	var out := Vector3(-one[1].x - two[1].x, 0.15, -one[1].y - two[1].y).normalized()
	for k in rows:
		var tone: Color = (DEEP[0] as Color).lerp(ICE[3], (k + 0.5) / rows).darkened(0.05 * (int(absf(p.x + p.y)) % 3))
		b.quad(at.call(p, one, k), at.call(q, two, k), at.call(q, two, k + 1), at.call(p, one, k + 1), out, PaperKit.lin(tone))
	var u: Vector3 = at.call(p, one, rows)
	var v: Vector3 = at.call(q, two, rows)
	var back := 5.5
	var w := Vector3(v.x + two[1].x * back, _track.terrain.at(q + two[1] * back) + 0.03, v.z + two[1].y * back)
	var x := Vector3(u.x + one[1].x * back, _track.terrain.at(p + one[1] * back) + 0.03, u.z + one[1].y * back)
	b.quad(u, v, w, x, Vector3.UP, PaperKit.lin(SNOW[0]))


## A plate of pack ice: a torn edge, blue below, with a drift of snow on it.
func _plate(b: PaperKit.Builder, c: Vector2, r: float, top: float, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 7
	var n := 7 + seed_v % 3
	var rim: Array = []
	for k in n:
		var a := TAU * (k + rng.randf_range(-0.28, 0.28)) / n
		rim.append(Vector2(cos(a), sin(a)) * r * rng.randf_range(0.78, 1.08))
	var lean := Vector2(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02))
	var at := func(o: Vector2, y: float) -> Vector3: return Vector3(c.x + o.x, y + o.dot(lean), c.y + o.y)
	for k in n:
		var p: Vector2 = rim[k]
		var q: Vector2 = rim[(k + 1) % n]
		var out := Vector3((p + q).x, 0.2, (p + q).y).normalized()
		b.quad(at.call(p * 1.06, SEA - 0.5), at.call(q * 1.06, SEA - 0.5), at.call(q, top - 0.16), at.call(p, top - 0.16), out, PaperKit.lin(ICE[(k + seed_v) % 3]))
		b.quad(at.call(p, top - 0.16), at.call(q, top - 0.16), at.call(q * 0.94, top), at.call(p * 0.94, top), (out + Vector3.UP).normalized(), PaperKit.lin(ICE[3]))
		b.quad(at.call(p * 0.94, top), at.call(q * 0.94, top), at.call(q * 0.55, top + 0.10), at.call(p * 0.55, top + 0.10), Vector3.UP, PaperKit.lin(SNOW[k % 2]))
		b.tri3(at.call(p * 0.55, top + 0.10), at.call(q * 0.55, top + 0.10), at.call(Vector2.ZERO, top + 0.16), Vector3.UP, PaperKit.lin(SNOW[2]), PaperKit.lin(SNOW[2]), PaperKit.lin(SNOW[0]))


func _floes(b: PaperKit.Builder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var laid: Array = []
	var try_ := func(c: Vector2, r: float, near: float) -> void:
		if shore(c, _track.terrain) > -r * 0.8 or _track.clearance(c) < near + r or laid.any(func(q: Array) -> bool: return c.distance_to(q[0]) < (r + q[1]) * 0.93):
			return
		laid.append([c, r])
		_plate(b, c, r, rng.randf_range(-0.85, -0.55), laid.size())
	for k in 90:      # packed round the road and the causeway
		try_.call(Vector2(rng.randf_range(0, 180), 150.0 + rng.randf_range(-26, 27)), rng.randf_range(2.6, 6.5), 7.0)
	for k in 60:
		try_.call(Vector2(rng.randf_range(-190, -72), rng.randf_range(60, 150)), rng.randf_range(2.0, 4.6), 16.0)
	for k in 110:      # and thinning out to sea
		try_.call(Vector2(rng.randf_range(-330, 330), rng.randf_range(168, 250)), rng.randf_range(2.6, 8.0), 10.0)


## Great bergs beyond, some flat as tables and one with a hole through it.
func _bergs(b: PaperKit.Builder) -> void:
	for q: Array in [[-60, 214, 22, 9, 16], [150, 222, 26, 10, 18], [250, 208, 16, 8, 14], [-190, 196, 20, 11, 15], [-304, 128, 18, 12, 20], [-318, 40, 22, 12, 20], [-300, -30, 16, 9, 18], [330, 214, 24, 12, 18]]:
		var p := Vector2(q[0], q[1])
		if shore(p, _track.terrain) > -4.0:
			continue
		Folds.crag(b, Folds.at(p.x, SEA - 1.0, p.y, p.x * 0.7), Vector3(q[2], q[3], q[4]), [ICE[1], ICE[3], ICE[0]], SNOW[0], int(absf(p.x)))
	for q: Array in [[46, 236, 13, 15], [-120, 236, 10, 12], [-286, 84, 11, 15], [206, 240, 9, 11], [-240, 176, 9, 12]]:
		_peak(b, Vector2(q[0], q[1]), q[2], q[3], int(q[0]))
	_arch(b, Vector2(-14, 200))


func _peak(b: PaperKit.Builder, c: Vector2, r: float, h: float, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var n := 8
	var rings: Array = []
	for q: Array in [[1.1, -1.0], [1.0, 0.12], [0.72, 0.42], [0.42, 0.72], [0.0, 1.0]]:
		var row: Array = []
		for k in n:
			var a := TAU * (k + 0.5 * (rings.size() % 2)) / n
			var wide := r * float(q[0]) * rng.randf_range(0.8, 1.15)
			row.append(Vector3(c.x + cos(a) * wide + r * 0.2 * float(q[1]), SEA + h * float(q[1]) * rng.randf_range(0.9, 1.1), c.y + sin(a) * wide))
		rings.append(row)
	for r_ in rings.size() - 1:
		for k in n:
			var e := (k + 1) % n
			var v := [rings[r_][k], rings[r_][e], rings[r_ + 1][e], rings[r_ + 1][k]]
			var nn: Vector3 = ((v[3] - v[0]) as Vector3).cross(v[1] - v[0]).normalized()
			var out := Vector3(v[0].x - c.x, 0, v[0].z - c.y)
			nn = nn if nn.dot(out) > 0.0 else -nn
			b.quad(v[0], v[1], v[2], v[3], nn, PaperKit.lin((ICE[(k + r_) % 4] as Color).lerp(SNOW[0], 0.75 if nn.y > 0.55 or r_ > 1 and k % 2 else 0.15)))


## A berg the sea has worn a gate in.
func _arch(b: PaperKit.Builder, c: Vector2) -> void:
	var n := 12
	var at := func(k: int, out: int, side: float) -> Vector3:
		var a := PI * k / n
		var far := Vector2(cos(a) * 15.0, sin(a) * 13.0) if out else Vector2(cos(a) * 7.5, sin(a) * 7.6)
		far *= 1.0 + 0.08 * sin(k * 2.7 + out)
		return Vector3(c.x + far.x, SEA - 0.6 + maxf(far.y, 0.0), c.y + side * (5.0 - 1.6 * sin(a) * out + 0.6 * sin(k * 1.9)))
	for k in n:
		for s: float in [-1.0, 1.0]:
			b.quad(at.call(k, 0, s), at.call(k + 1, 0, s), at.call(k + 1, 1, s), at.call(k, 1, s), Vector3(0, 0.2, s).normalized(), PaperKit.lin(ICE[(k + int(s > 0.0)) % 4]))
		var mid := PI * (k + 0.5) / n
		b.quad(at.call(k, 1, -1.0), at.call(k + 1, 1, -1.0), at.call(k + 1, 1, 1.0), at.call(k, 1, 1.0), Vector3(cos(mid), sin(mid), 0), PaperKit.lin((SNOW[k % 3] as Color) if absf(mid - PI * 0.5) < 1.0 else ICE[3]))
		b.quad(at.call(k, 0, -1.0), at.call(k + 1, 0, -1.0), at.call(k + 1, 0, 1.0), at.call(k, 0, 1.0), Vector3(-cos(mid), -sin(mid), 0), PaperKit.lin(DEEP[k % 3]))


## Black teeth of rock standing out of the ice, a long way off beyond the first straight: bare where they are steep, snow on every ledge.
func _nunataks() -> void:
	var b := PaperKit.Builder.new(14)
	for q: Array in [[410, -30, 60, 46], [450, 60, 70, 34], [380, -110, 52, 38], [300, -150, 46, 30], [470, 150, 60, 30], [180, -168, 50, 26], [60, -176, 44, 30], [-80, -170, 54, 27], [-200, -150, 48, 31]]:
		var n := 14
		var rng := RandomNumberGenerator.new()
		rng.seed = int(q[0]) + 500
		var ribs: Array = []      # ridges and gullies, the same all the way up
		for k in n:
			ribs.append(rng.randf_range(1.08, 1.28) if k % 2 == 0 else rng.randf_range(0.66, 0.84))
		var lean := Vector2(rng.randf_range(-0.16, 0.16), rng.randf_range(-0.16, 0.16)) * float(q[2])
		var rows: Array = []
		for w: Array in [[1.0, -0.1], [0.80, 0.15], [0.70, 0.30], [0.50, 0.44], [0.42, 0.62], [0.24, 0.74], [0.13, 0.92], [0.0, 1.0]]:
			var row: Array = []
			for k in n:
				var a := TAU * k / n + 0.12 * sin(k * 2.1 + float(w[1]) * 5.0)
				var wide := float(q[2]) * float(w[0]) * lerpf(ribs[k], 1.0, float(w[1]) * 0.35) * rng.randf_range(0.94, 1.06)
				row.append(Vector3(q[0] + cos(a) * wide + lean.x * float(w[1]), float(q[3]) * (float(w[1]) + (0.05 if k % 2 == 0 else -0.03) * minf(float(w[0]) * 3.0, 1.0)), q[1] + sin(a) * wide + lean.y * float(w[1])))
			rows.append(row)
		for r in rows.size() - 1:
			for k in n:
				var v := [rows[r][k], rows[r][(k + 1) % n], rows[r + 1][(k + 1) % n], rows[r + 1][k]]
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					var nn: Vector3 = ((v[t[1]] - v[t[0]]) as Vector3).cross(v[t[2]] - v[t[0]])
					if nn.length() < 0.01:
						continue
					nn = nn.normalized() * (1.0 if nn.y > 0.0 else -1.0)
					var bare := nn.y < (0.74 if r > 0 else 0.0)
					b.skin = PaperKit.ROCK if bare else PaperKit.CARD
					var tone: Color = [Color("#6a7488"), Color("#5d677c"), Color("#78829a")][(k + r * 2) % 3] if bare else (SNOW[(k + r) % 3] as Color).darkened(0.03 * (k % 2))
					b.tri3(v[t[0]], v[t[1]], v[t[2]], nn, PaperKit.lin(tone), PaperKit.lin(tone), PaperKit.lin(tone))
	add(b, null, false)


func _spindrift() -> void:
	var spots: Array = []
	for q: Array in [[-206, 24, 8.1], [-176, 12, 5.6], [180, -10, 1.0], [-92, 112, 0.0], [-20, -14, 0.4], [66, 12, 0.2], [214, 134, 0.4], [-222, 90, 4.0]]:
		spots.append([Vector3(q[0], float(q[2]) + 0.5, q[1]), 1.5, 9, 1.0])
	plume(spots, [Color("#f4f6f8"), Color("#eceff4")], {"life": 4.2, "way": Vector3(21, 1.6, 5), "scatter": 3.4, "grow": 2.4, "shade": Vector3(0.90, 0.93, 0.97), "squash": 0.4})


# --- the cave ----------------------------------------------------------------------------------------------------

func _cave_wall(b: PaperKit.Builder, xf: Transform3D, long: float, k: int, side: float) -> void:
	var pane := k % 5 == 2      # a smooth clear pane, with something frozen behind it
	var rows := [-0.5, 1.3, 2.9, 4.5, 6.6]
	var at := func(c: int, r: int) -> Vector3:
		var g := k * 3 + c
		var deep := 0.75 * absf(sin(g * 1.9 + r * 2.3 + side)) + 0.35 * sin(g * 0.7 + r)
		if pane and c > 0 and c < 3 or r == 0:
			deep *= 0.15
		return xf * Vector3(maxf(deep, -0.1) + (0.55 * pow(r / 4.0, 2.0)), rows[r], -long * 0.5 + long * c / 3.0)
	for c in 3:
		for r in 4:
			var v := [at.call(c, r), at.call(c + 1, r), at.call(c + 1, r + 1), at.call(c, r + 1)]
			var n: Vector3 = ((v[1] - v[0]) as Vector3).cross(v[3] - v[0]).normalized()
			n = n if n.dot(xf.basis.x) > 0.0 else -n
			var tone: Color = (DEEP[(c + k) % 3] as Color).lerp(ICE[(c + r + k) % 4], 0.2 + 0.2 * r)
			b.quad(v[0], v[1], v[2], v[3], n, PaperKit.lin(tone))
	if pane:
		_frozen(b, xf * Folds.at(0.62, 0.4, 0), (k / 5) * 2 + int(side > 0.0))
	else:
		for q in 3:      # crystals at the foot of the wall
			var lean := Basis(Vector3.UP, q * 2.1 + k) * Basis(Vector3.RIGHT, 0.35 + 0.15 * q)
			var tall := 1.5 - 0.35 * q + 0.4 * sin(k * 2.3)
			Folds.lathe(b, xf * Transform3D(lean, Vector3(0.45, -0.1, -long * 0.3 + q * 0.55 + sin(k * 3.0))), [[0.24, 0.0], [0.28, tall * 0.7], [0.0, tall]], [ICE[1], ICE[3]], 6, 0.12)
	if (k + int(side > 0.0)) % 2 == 0:      # lamps on a line, left by the people from the station
		var hook := xf * Vector3(1.05, 4.1, 0)
		_bits.box(hook, Vector3(0.34, 0.5, 0.34), Folds.I, LAMP, Color(-1, 0, 0), true)
		_bits.box(hook + Vector3(0, 0.34, 0), Vector3(0.46, 0.14, 0.46), Folds.I, ORANGE)
		Folds.strut(_bits, xf * Vector3(1.05, 4.6, -long), xf * Vector3(1.05, 4.5, 0), 0.05, DARK)
		Folds.strut(_bits, xf * Vector3(1.05, 4.5, 0), xf * Vector3(1.05, 4.6, long), 0.05, DARK)
		glow(hook, 1.4, Color("#ffb86a"), 1.8)
		lantern(hook, 3.0, Color("#ff9a3c"))


## What the ice has kept: a mammoth, a whale, a rally car that never made it home, a great fish. Cut from dark blue card.
func _frozen(b: PaperKit.Builder, xf: Transform3D, what: int) -> void:
	var ink := Color("#33647c")
	var part := func(pts: Array) -> void:      # flat on the wall, seen from the road: x along it, y up
		var c := Vector2.ZERO
		for p: Vector2 in pts:
			c += p / pts.size()
		for k in pts.size():
			var p: Vector2 = pts[k]
			var q: Vector2 = pts[(k + 1) % pts.size()]
			b.tri3(xf * Vector3(0, c.y, c.x), xf * Vector3(0, p.y, p.x), xf * Vector3(0, q.y, q.x), xf.basis.x, PaperKit.lin(ink), PaperKit.lin(ink.lightened(0.05)), PaperKit.lin(ink.lightened(0.05)))
	match what % 4:
		0:
			part.call([Vector2(-1.7, 1.1), Vector2(-1.5, 2.2), Vector2(-0.6, 2.7), Vector2(0.4, 3.1), Vector2(1.0, 2.7), Vector2(0.9, 1.4), Vector2(0.0, 1.0)])
			part.call([Vector2(0.7, 2.9), Vector2(1.3, 3.5), Vector2(1.9, 3.1), Vector2(1.9, 2.0), Vector2(1.2, 1.7)])
			for x: float in [-1.5, -0.8, 0.2, 0.7]:
				part.call([Vector2(x - 0.24, 1.4), Vector2(x + 0.24, 1.4), Vector2(x + 0.22, 0.0), Vector2(x - 0.22, 0.0)])
			part.call([Vector2(1.7, 2.3), Vector2(2.0, 2.2), Vector2(2.05, 0.7), Vector2(1.85, 0.6)])
			part.call([Vector2(1.5, 1.9), Vector2(2.4, 1.2), Vector2(2.5, 1.9), Vector2(2.3, 1.5)])
		1:
			part.call([Vector2(-2.1, 0.6), Vector2(-2.1, 1.3), Vector2(-1.1, 1.45), Vector2(-0.6, 2.2), Vector2(0.8, 2.2), Vector2(1.3, 1.45), Vector2(2.1, 1.25), Vector2(2.1, 0.6)])
			for x: float in [-1.3, 1.3]:
				part.call(range(9).map(func(k: int) -> Vector2: return Vector2(x + cos(TAU * k / 9.0) * 0.48, 0.55 + sin(TAU * k / 9.0) * 0.48)))
			part.call([Vector2(-2.2, 1.9), Vector2(-1.5, 2.0), Vector2(-1.5, 1.8), Vector2(-2.2, 1.7)])
		2:
			part.call([Vector2(-1.6, 1.6), Vector2(-0.6, 2.5), Vector2(0.8, 2.4), Vector2(2.0, 1.7), Vector2(0.9, 1.0), Vector2(-0.6, 0.9)])
			part.call([Vector2(-1.4, 1.6), Vector2(-2.4, 2.6), Vector2(-2.1, 1.6), Vector2(-2.4, 0.7)])
			part.call([Vector2(-0.3, 2.4), Vector2(0.1, 3.2), Vector2(0.7, 2.4)])
		_:
			part.call([Vector2(-0.9, 0.0), Vector2(-1.1, 1.8), Vector2(-0.6, 2.6), Vector2(0.6, 2.6), Vector2(1.1, 1.8), Vector2(0.9, 0.0)])      # a yeti
			part.call(range(9).map(func(k: int) -> Vector2: return Vector2(cos(TAU * k / 9.0) * 0.7, 2.9 + sin(TAU * k / 9.0) * 0.6)))
			for s: float in [-1.0, 1.0]:
				part.call([Vector2(s * 0.8, 2.4), Vector2(s * 1.3, 2.6), Vector2(s * 2.1, 3.6), Vector2(s * 1.8, 3.8), Vector2(s * 1.0, 2.9)])


func _cave_lid(b: PaperKit.Builder, wide: float, long: float, k: int) -> void:
	var across := 5
	var down := 3
	var top := func(q: int, r: int) -> Vector3:
		var x := -0.8 + (wide + 0.82) * q / across
		var bump := 0.0 if r == 0 or r == down else 0.4 * sin(q * 2.3 + r * 1.7 + k * 2.1)
		return Vector3(x, 0.75 + 2.5 * sin(minf((x + 0.8) / (wide + 0.8), 1.0) * PI * 0.5) + bump, -long * 0.5 + long * r / down)
	var under := func(q: int, r: int) -> Vector3:
		var p: Vector3 = top.call(q, r)
		return Vector3(p.x, p.y - 0.9 - (0.0 if r == 0 or r == down else 0.5 * absf(sin(q * 1.7 + r + k))), p.z)
	for q in across:
		for r in down:
			for low: bool in [false, true]:
				var f := under if low else top
				var a: Vector3 = f.call(q, r)
				var c: Vector3 = f.call(q + 1, r)
				var d: Vector3 = f.call(q + 1, r + 1)
				var e: Vector3 = f.call(q, r + 1)
				var n := (e - a).cross(c - a).normalized()
				n = n if (n.y > 0.0) != low else -n
				b.quad(a, c, d, e, n, PaperKit.lin((SNOW[(q + r + k) % 3] as Color) if not low else (ICE[(q + r * 2 + k) % 4] as Color).lerp(DEEP[r], 0.25)))
		for r: int in [0, down]:
			b.quad(top.call(q, r), top.call(q + 1, r), under.call(q + 1, r), under.call(q, r), Vector3(0, 0, -1.0 if r == 0 else 1.0), PaperKit.lin(ICE[3]))
	for q in 7:      # icicles
		var x := 0.8 + (wide - 1.2) * fposmod(q * 0.37 + k * 0.21, 1.0)
		var long_ := 0.6 + 0.8 * absf(sin(q * 2.9 + k))
		var root := 0.75 + 2.5 * sin((x + 0.8) / (wide + 0.8) * PI * 0.5) - 1.0
		Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, root, long * (fposmod(q * 0.61, 1.0) - 0.5) * 0.9)), [[0.17, 0.0], [0.09, long_ * 0.6], [0.0, long_]], [ICE[3], ICE[1]], 5, 0.1)


## Ice heaped round each mouth, hung with icicles.
func _cave_ends() -> void:
	var b := PaperKit.Builder.new(6)
	for which in 2:
		var xf := _cave.mouth(which, 0.4)
		for k in 9:
			var a := PI * (k + 0.5) / 9.0
			var tall := 3.6 + 1.6 * absf(sin(k * 1.9 + which))
			Folds.crag(b, xf * Folds.at(cos(a) * 11.0, sin(a) * 9.4 - 1.8, -1.4, k * 1.3), Vector3(4.4, tall, 3.8), [ICE[1], ICE[0], ICE[3]], SNOW[0], 60 + k + which * 9)
		for k in 15:
			var x := -7.0 + k
			var up := 6.2 + 2.3 * sqrt(maxf(1.0 - x * x / 58.0, 0.0))
			var long := 0.9 + 1.3 * absf(sin(k * 2.1 + which))
			Folds.lathe(b, xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, up, 0.7)), [[0.26, -0.3], [0.13, long * 0.6], [0.0, long]], [ICE[3], ICE[1]], 5, 0.1)
		if which == 0:
			_bits.skin = PaperKit.PLANKS
			_bits.box(Vector3(0, 10.4, 1.1), Vector3(12.6, 1.9, 0.24), xf, WOOD[1], SNOW[0])
			_bits.skin = PaperKit.CARD
			Folds.letters(_bits, xf * Folds.at(0, 10.35, 1.24), "THE DEEP FREEZE", 1.15, Color("#d9f0fa"), 0.1)
			for s: float in [-5.2, 5.2]:
				Folds.strut(_bits, xf * Vector3(s, 8.6, 0.9), xf * Vector3(s, 11.4, 0.9), 0.3, WOOD[2])
	add(b, _ice)


# --- the ship ----------------------------------------------------------------------------------------------------

## The Origami, three masts and eighty metres, held in the ice these hundred years. She lies across the road, bow to the
## south; the road climbs the drift against her side, crosses her waist and goes down the other side.
func _ship() -> void:
	var b := PaperKit.Builder.new(118)
	b.wear = 0.5
	b.skin = PaperKit.PLANKS
	var xf := Folds.at(SHIP.x, 0.0, SHIP.y)
	# Along her length: half her beam at the rail, the height of the deck, the height of the rail.
	var ribs := [[-41.0, 6.4, 8.4, 10.6], [-36.0, 8.0, 8.2, 10.0], [-24.0, 9.6, 7.8, 9.2], [-23.9, 9.6, DECK, 7.4], [-15.0, 10.4, DECK, 5.9], [-7.4, 10.6, DECK, 5.6], [7.4, 10.5, DECK, 5.6], [16.0, 10.0, DECK, 5.9],
		[21.9, 9.2, DECK, 6.6], [22.0, 9.2, 6.6, 8.0], [30.0, 6.8, 7.2, 8.8], [36.0, 3.6, 7.8, 9.6], [40.0, 0.25, 8.2, 10.4]]
	var bands := [[-1.2, 0.72], [0.8, 0.88], [2.4, 0.97], [3.3, 1.0], [DECK, 1.0]]
	var paint := [WOOD[2], WOOD[0], CREAM.darkened(0.16), WOOD[1]]
	var skin := func(k: int, r: int, s: float) -> Vector3:
		var z: float = ribs[k][0]
		var half: float = ribs[k][1]
		return Vector3(s * half * float(bands[r][1]) if absf(z) < 34.0 else s * half * (float(bands[r][1]) - 0.25 * (1.0 - r / 4.0)), bands[r][0], z - (0.6 * (4 - r) if z > 30.0 else 0.0))
	for k in ribs.size() - 1:
		var p: Array = ribs[k]
		var q: Array = ribs[k + 1]
		for s: float in [-1.0, 1.0]:
			for r in 4:
				var v := [skin.call(k, r, s), skin.call(k + 1, r, s), skin.call(k + 1, r + 1, s), skin.call(k, r + 1, s)]
				b.quad(xf * v[0], xf * v[1], xf * v[2], xf * v[3], Vector3(s, -0.1, clampf((float(p[1]) - float(q[1])) / maxf(float(q[0]) - float(p[0]), 0.1), -1.0, 1.0)).normalized(), PaperKit.lin((paint[r] as Color).darkened(0.05 * (k % 2))))
			if absf((float(p[0]) + float(q[0])) * 0.5) > 7.0 and float(q[0]) - float(p[0]) > 0.5:      # bulwarks, but where the road goes through
				var a := Vector3(s * float(p[1]), DECK, p[0])
				var c := Vector3(s * float(q[1]), DECK, q[0])
				var a1 := Vector3(a.x, p[3], a.z)
				var c1 := Vector3(c.x, q[3], c.z)
				var out := Vector3(s, 0, 0)
				b.quad(xf * a, xf * c, xf * c1, xf * a1, out, PaperKit.lin(ORANGE.darkened(0.25) if k % 2 else ORANGE.darkened(0.32)))
				b.quad(xf * (a - out * 0.3), xf * (c - out * 0.3), xf * (c1 - out * 0.3), xf * (a1 - out * 0.3), -out, PaperKit.lin(WOOD[1]))
				Folds.strut(b, xf * a1, xf * c1, 0.42, WOOD[3])
		if float(q[0]) - float(p[0]) > 0.5:      # decks, in planks
			var strips := 6
			for r in strips:
				var u0 := -1.0 + 2.0 * r / strips
				var u1 := -1.0 + 2.0 * (r + 1) / strips
				b.quad(xf * Vector3(u0 * float(p[1]), p[2], p[0]), xf * Vector3(u1 * float(p[1]), p[2], p[0]), xf * Vector3(u1 * float(q[1]), q[2], q[0]), xf * Vector3(u0 * float(q[1]), q[2], q[0]), Vector3.UP, PaperKit.lin([Color("#9a8270"), Color("#8f7766"), Color("#a48c79")][r % 3]))
		else:      # the step up to the castles, with doors and stairs in it
			var lo := minf(p[2], q[2])
			var hi := maxf(p[2], q[2])
			var face := 1.0 if p[2] > q[2] else -1.0
			b.box(Vector3(0, (lo + hi) * 0.5, p[0]), Vector3(float(p[1]) * 2.0, hi - lo, 0.3), xf, WOOD[3])
			for x: float in [-3.2, 3.2]:
				Folds.door(b, xf * Folds.at(x, lo, float(p[0]) + face * 0.2, 0.0 if face > 0.0 else PI), 1.4, minf(hi - lo - 0.2, 2.2), WOOD[2], CREAM.darkened(0.1))
			for s: float in [-1.0, 1.0]:
				for st in 5:
					b.box(Vector3(s * (float(p[1]) - 2.2), lo + (hi - lo) * (st + 0.5) / 5.0, float(p[0]) + face * (0.3 + 0.42 * (4 - st))), Vector3(1.8, 0.2, 0.5), xf, WOOD[0])
			Folds.strut(b, xf * Vector3(-float(p[1]) + 0.4, hi + 1.0, p[0]), xf * Vector3(float(p[1]) - 0.4, hi + 1.0, p[0]), 0.2, WOOD[3])
			for x in 9:
				Folds.strut(b, xf * Vector3(-float(p[1]) * 0.9 + x * float(p[1]) * 0.225, hi, p[0]), xf * Vector3(-float(p[1]) * 0.9 + x * float(p[1]) * 0.225, hi + 1.0, p[0]), 0.12, WOOD[0])
	# The stern: a gallery of windows, lit, and her name.
	b.box(Vector3(0, 5.2, -41.1), Vector3(12.6, 10.6, 0.4), xf, WOOD[0])
	for r in 2:
		for x in 5:
			b.box(Vector3(-4.6 + x * 2.3, 6.2 + r * 2.2, -41.34), Vector3(1.5, 1.4, 0.12), xf, LAMP, Color(-1, 0, 0), true)
			b.box(Vector3(-4.6 + x * 2.3, 6.2 + r * 2.2, -41.42), Vector3(0.12, 1.5, 0.1), xf, CREAM.darkened(0.1))
	b.box(Vector3(0, 3.9, -41.4), Vector3(11.0, 1.5, 0.2), xf, ORANGE.darkened(0.3))
	Folds.letters(b, xf * Folds.at(0, 3.9, -41.52, PI), "ORIGAMI", 1.15, Color("#e2b75a"), 0.1)
	for s: float in [-1.0, 1.0]:      # her name again at the waist, either side of the road
		Folds.letters(b, xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 10.75, 5.15, -s * 13.0 if s > 0.0 else 13.0)), "ORIGAMI", 0.95, Color("#e2b75a"), 0.1)
		for z: float in [-33.0, -29.0, -19.5, -11.0, 11.0, 18.5]:      # gun ports
			var half := lerpf(10.4, 8.6, clampf((absf(z) - 12.0) / 22.0, 0.0, 1.0))
			b.box(Vector3(s * (half + 0.05), 2.85, z), Vector3(0.4, 1.0, 1.2), xf, DARK)
			b.box(Vector3(s * (half + 0.5), 3.5, z), Vector3(1.0, 0.12, 1.3), xf, ORANGE.darkened(0.2))
		for z: float in [-26.0, 25.0]:      # boats on their davits
			b.skin = PaperKit.CARD
			var at := xf * Folds.at(s * 10.8, 8.6, z, 0.0)
			for q in 2:
				Folds.strut(b, at * Vector3(-s * 1.6, -0.6, -1.6 + q * 3.2), at * Vector3(0, 2.4, -1.6 + q * 3.2), 0.16, DARK)
			Folds.lathe(b, at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.8, 1.0, 0.7)), Vector3(0, 0.5, -2.4)), [[0.0, 0.0], [0.9, 0.9], [1.05, 2.4], [0.9, 3.9], [0.0, 4.8]], [CREAM, ORANGE], 8, 0.05)
			b.skin = PaperKit.PLANKS
	# Hatches, coils of rope, barrels and the wheel.
	for z: float in [-19.0, 18.6]:
		b.box(Vector3(0, DECK + 0.3, z), Vector3(4.4, 0.7, 3.4), xf, WOOD[1], WOOD[3])
		for q in 5:
			b.box(Vector3(-1.8 + q * 0.9, DECK + 0.68, z), Vector3(0.14, 0.1, 3.2), xf, DARK)
	for q in 9:
		Folds.lathe(b, xf * Folds.at(-8.2 + (q % 3) * 0.9, DECK, -20.8 + (q / 3) * 0.95 if q < 6 else -14.0, q), [[0.36, 0.0], [0.46, 0.55], [0.36, 1.1], [0.0, 1.1]], [WOOD[3], WOOD[1]], 9, 0.08)
	Folds.strut(b, xf * Vector3(0, 7.9, -30.5), xf * Vector3(0, 9.4, -30.5), 0.3, WOOD[1])
	for q in 8:
		var a := TAU * q / 8.0
		Folds.strut(b, xf * Vector3(0, 9.4, -30.1), xf * Vector3(cos(a) * 1.25, 9.4 + sin(a) * 1.25, -30.1), 0.1, WOOD[3])
		Folds.strut(b, xf * Vector3(cos(a) * 0.95, 9.4 + sin(a) * 0.95, -30.1), xf * Vector3(cos(a + TAU / 8.0) * 0.95, 9.4 + sin(a + TAU / 8.0) * 0.95, -30.1), 0.14, WOOD[2])
	# The foremast went by the board long ago, and lies out over the bow.
	Folds.bar(b, xf * Vector3(1.4, DECK, 25.5), xf * Vector3(1.6, 10.2, 25.9), 0.62, 0.5, [WOOD[1], WOOD[3]], 8)
	Folds.bar(b, xf * Vector3(2.2, 9.7, 27.6), xf * Vector3(7.8, 0.6, 47.0), 0.5, 0.24, [WOOD[1], WOOD[3]], 8)
	Folds.strut(b, xf * Vector3(1.6, 3.4, 36.0), xf * Vector3(10.6, 6.2, 39.8), 0.26, WOOD[0])
	Folds.bar(b, xf * Vector3(0, 9.4, 38.0), xf * Vector3(0, 14.0, 52.0), 0.5, 0.16, [WOOD[1], ORANGE.darkened(0.2)], 7)      # bowsprit
	b.skin = PaperKit.CARD
	for q: Vector3 in [Vector3(-6.0, 12.2, -40.6), Vector3(6.0, 12.2, -40.6), Vector3(-9.9, 7.4, -9.0), Vector3(9.9, 7.4, -9.0), Vector3(-9.9, 7.4, 9.0), Vector3(9.9, 7.4, 9.0)]:
		Folds.strut(b, xf * (q - Vector3(0, 1.9, 0)), xf * (q - Vector3(0, 0.3, 0)), 0.14, DARK)
		b.box(q, Vector3(0.5, 0.64, 0.5), xf, LAMP, Color(-1, 0, 0), true)
		b.box(q + Vector3(0, 0.42, 0), Vector3(0.66, 0.18, 0.66), xf, DARK)
		glow(xf * q, 1.9, Color("#ffb45a"), 4.0)
	add(b, _dry)
	var c := PaperKit.Builder.new(119)      # ice against her sides, and icicles all along her rails
	for k in 26:
		var s := -1.0 if k % 2 else 1.0
		var z := -40.0 + (k / 2) * 6.6
		if absf(z) < 11.5:
			continue
		Folds.crag(c, xf * Folds.at(s * (9.6 + 1.4 * absf(sin(k * 2.0)) - maxf(absf(z) - 26.0, 0.0) * 0.26), -0.6, z, k * 0.8), Vector3(4.2 + 1.2 * sin(k * 1.3), 2.2 + 1.3 * absf(sin(k * 3.1)), 4.4), [ICE[0], ICE[1], ICE[3]], SNOW[k % 3], 200 + k)
	for s: float in [-1.0, 1.0]:
		for k in 44:
			var z := -38.0 + k * 1.55
			if absf(z) < 8.0 or z > 29.0:
				continue
			var half := 10.5 - maxf(absf(z) - 9.0, 0.0) * 0.075
			var up := 5.3 if absf(z) < 20.0 else 7.4
			Folds.lathe(c, xf * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(s * (half + 0.1), up, z)), [[0.17, 0.0], [0.08, 0.5], [0.0, 0.7 + 0.7 * absf(sin(k * 2.7))]], [ICE[3], ICE[1]], 5, 0.1)
	add(c, _ice)


## A mast that stands up out of the deck as you come: yards, torn sails, shrouds and a crow's nest.
func _mast(tall: float, wide: float, seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.wear = 0.4
	b.skin = PaperKit.PLANKS
	Folds.bar(b, Vector3.ZERO, Vector3(0, tall, 0), 0.62, 0.2, [WOOD[1], WOOD[3]], 8)
	b.skin = PaperKit.CARD
	var rows := 3
	for r in rows:
		var y := tall * (0.34 + 0.24 * r)
		var half := wide * (1.0 - 0.24 * r)
		Folds.bar(b, Vector3(-half, y, 0.5), Vector3(half, y, 0.5), 0.2, 0.2, [WOOD[2]], 6)
		var drop := tall * 0.19
		var strips := 8
		b.skin = PaperKit.CANVAS
		for k in strips:      # each sail in strips, some torn short, all of them stiff with frost
			var x0 := -half * 0.92 + k * half * 1.84 / strips
			var x1 := x0 + half * 1.84 / strips
			var cut := 1.0 - 0.75 * maxf(sin(k * 2.7 + r * 1.9 + seed_v), 0.0) * (0.4 if k > 1 and k < 6 else 1.0)
			var belly := func(x: float, t: float) -> Vector3: return Vector3(x * (1.0 + 0.08 * t), y - drop * t, 0.7 + 1.7 * sin(minf(t, 1.0) * PI * 0.75) * (1.0 - pow(absf(x) / half, 2.0) * 0.5))
			var tone := (Color("#d6cfc0") if (k + r) % 2 else Color("#cbc3b3")).darkened(0.04 * r)
			for q in 3:
				var t0 := cut * q / 3.0
				var t1 := cut * (q + 1) / 3.0
				var v := [belly.call(x0, t0), belly.call(x1, t0), belly.call(x1, t1 - (0.06 if q == 2 else 0.0)), belly.call(x0, t1)]
				b.quad(v[0], v[1], v[2], v[3], Vector3(0, 0.15, 0.98), PaperKit.lin(tone))
				b.quad(v[0] - Vector3(0, 0, 0.05), v[1] - Vector3(0, 0, 0.05), v[2] - Vector3(0, 0, 0.05), v[3] - Vector3(0, 0, 0.05), Vector3(0, -0.15, -0.98), PaperKit.lin(tone.darkened(0.14)))
	b.skin = PaperKit.CARD
	for s: float in [-1.0, 1.0]:      # shrouds
		for k in 4:
			Folds.strut(b, Vector3(s * 9.6, 1.2, -2.4 + k * 1.3), Vector3(s * 0.3, tall * 0.62, 0), 0.07, DARK)
		for k in 7:
			var t := 0.08 + k * 0.11
			Folds.strut(b, Vector3(s * lerpf(9.6, 0.3, t), lerpf(1.2, tall * 0.62, t), lerpf(-2.4, 0.0, t)), Vector3(s * lerpf(9.6, 0.3, t), lerpf(1.2, tall * 0.62, t), lerpf(1.5, 0.0, t)), 0.05, DARK)
	Folds.lathe(b, Folds.at(0, tall * 0.62, 0), [[0.9, 0.0], [1.25, 0.2], [1.3, 1.1], [1.1, 1.1], [1.0, 0.25], [0.0, 0.2]], [WOOD[3], WOOD[0], CREAM, WOOD[1], WOOD[2]], 9, 0.08)
	Folds.lathe(b, Folds.at(0, tall, 0), [[0.24, 0.0], [0.3, 0.2], [0.0, 0.5]], [Color("#e2b75a")], 7)
	for k in 3:      # her flag
		b.quad(Vector3(0.1 + k * 1.2, tall - 0.3 + 0.2 * sin(k * 1.4), 0.12 * k), Vector3(1.3 + k * 1.2, tall - 0.3 + 0.2 * sin(k * 1.4 + 1.4), 0.12 * k + 0.12), Vector3(1.3 + k * 1.2, tall - 1.8 + 0.2 * sin(k * 1.4 + 1.4), 0.12 * k + 0.12), Vector3(0.1 + k * 1.2, tall - 1.8 + 0.2 * sin(k * 1.4), 0.12 * k), Vector3(0, 0.1, 1), PaperKit.lin([ORANGE, CREAM, ORANGE][k]))
	return b.mesh()


# --- the station -------------------------------------------------------------------------------------------------

## A pod on hydraulic legs, bright enough to find in a blizzard: ribbed panels, rows of lit windows, a number, a door with a stair to
## it, and everything that is bolted to the roof of a house at the end of the world.
func _pod(k: int, long := 9.0) -> Mesh:
	var b := PaperKit.Builder.new(130 + k)
	b.wear = 0.25
	var paint: Color = [ORANGE, Color("#3f7396"), Color("#d9a441"), ORANGE][k % 4]
	var grey := Color("#8d9aa8")
	var cut := [Vector2(-2.5, 0.9), Vector2(2.5, 0.9), Vector2(3.3, 1.9), Vector2(3.3, 3.3), Vector2(2.3, 4.6), Vector2(-2.3, 4.6), Vector2(-3.3, 3.3), Vector2(-3.3, 1.9)]
	var ring := func(grow: float) -> PackedVector2Array: return PackedVector2Array(cut.map(func(q: Vector2) -> Vector2: return (q - Vector2(0, 2.7)) * grow + Vector2(0, 4.2)))
	var lie := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)      # a prism runs along x; the pod runs along z
	var bands := 6
	for q in bands:
		b.prism(ring.call(1.0), -long * 0.5 + long * q / bands + 0.06, -long * 0.5 + long * (q + 1) / bands - 0.06, lie, paint if q % 2 == 0 else paint.lightened(0.07))
	for q in bands + 1:      # a frame over every joint
		var z := -long * 0.5 + long * q / bands
		b.prism(ring.call(1.05), z - 0.09, z + 0.09, lie, paint.darkened(0.10) if q in [0, bands] else paint.darkened(0.28))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 3.33, 3.62, 0), Vector3(0.05, 0.34, long - 0.2), Folds.I, CREAM)      # a white line down the side
		for z: float in [-long * 0.34, long * 0.34]:
			Folds.bar(b, Vector3(s * 1.7, -0.2, z), Vector3(s * 1.7, 1.5, z), 0.2, 0.2, [Color("#c3ccd4")], 7)
			Folds.bar(b, Vector3(s * 1.7, 1.2, z), Vector3(s * 1.7, 2.7, z), 0.32, 0.32, [grey, paint.darkened(0.2)], 7)
			b.box(Vector3(s * 1.7, 0.1, z), Vector3(1.6, 0.26, 1.6), Folds.I, DARK, SNOW[1])
			Folds.strut(b, Vector3(s * 1.7, 0.5, z), Vector3(s * 0.3, 2.4, z), 0.14, grey)
			Folds.strut(b, Vector3(s * 1.7, 0.5, z), Vector3(s * 1.7, 2.4, z * 0.55), 0.14, grey)
		for q in 5:
			var z := -long * 0.36 + q * long * 0.18
			var xf := Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 3.32, 4.28, z))
			var lit := (q + k + int(s)) % 4 != 0
			b.box(Vector3.ZERO, Vector3(1.08, 0.94, 0.12), xf, CREAM)
			b.box(Vector3(0, 0, 0.05), Vector3(0.86, 0.72, 0.1), xf, LAMP if lit else Color("#33404c"), Color(-1, 0, 0), lit)
			b.box(Vector3(0, 0, 0.11), Vector3(0.07, 0.72, 0.03), xf, CREAM)
			b.box(Vector3(0, -0.5, 0.1), Vector3(1.2, 0.09, 0.2), xf, SNOW[0])
		var end := Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, 0, s * (long * 0.5 + 0.1)))
		b.prism(ring.call(0.93), -0.02, 0.05, end * lie, CREAM)
		for e: float in [-1.0, 1.0]:
			b.box(Vector3(e * 2.25, 4.0, 0.1), Vector3(1.0, 0.9, 0.12), end, paint.darkened(0.25))
			b.box(Vector3(e * 2.25, 4.0, 0.16), Vector3(0.78, 0.68, 0.06), end, LAMP, Color(-1, 0, 0), true)
		b.box(Vector3(0, 5.75, 0.09), Vector3(3.4, 0.5, 0.1), end, paint)
		b.box(Vector3(0, 3.7, 0), Vector3(1.6, 2.2, 0.14), end, paint.darkened(0.1))
		b.box(Vector3(0, 3.7, 0.06), Vector3(1.24, 1.9, 0.1), end, paint.darkened(0.35))
		b.box(Vector3(0, 4.2, 0.12), Vector3(0.6, 0.5, 0.06), end, LAMP, Color(-1, 0, 0), true)
		b.box(Vector3(0, 5.05, 0.4), Vector3(2.0, 0.14, 0.9), end, grey, SNOW[0])
		b.box(Vector3(0, 2.5, 0.7), Vector3(2.4, 0.14, 1.4), end, grey, SNOW[2])
		for e: float in [-1.0, 1.0]:
			for q in 3:
				Folds.strut(b, end * Vector3(e * 1.15, 2.5, 0.1 + q * 0.62), end * Vector3(e * 1.15, 3.6, 0.1 + q * 0.62), 0.07, Color("#e2b75a"))
			Folds.strut(b, end * Vector3(e * 1.15, 3.6, 0.0), end * Vector3(e * 1.15, 3.6, 1.4), 0.08, Color("#e2b75a"))
			Folds.strut(b, end * Vector3(e * 0.62, 2.5, 1.4), end * Vector3(e * 0.62, 0.0, 3.0), 0.12, grey)
			Folds.letters(b, end * Folds.at(e * 1.3, 5.75, 0.17), str(k + 1), 0.42, CREAM, 0.05)
		for q in 7:
			b.box(Vector3(0, 2.25 - q * 0.34, 1.55 + q * 0.22), Vector3(1.3, 0.07, 0.28), end, grey, SNOW[1])
	b.box(Vector3(0, 6.2, 0), Vector3(4.2, 0.24, long * 0.94), Folds.I, SNOW[2], SNOW[0])
	for q in 2:
		Folds.lathe(b, Folds.at(-1.0 + q * 2.0, 6.3, long * 0.2 - q * 2.0), [[0.35, 0.0], [0.35, 0.7], [0.55, 0.75], [0.0, 1.1]], [Color("#a8b2bc"), grey], 8)
	b.box(Vector3(0.9, 6.7, long * 0.24), Vector3(1.6, 0.8, 1.4), Folds.I, grey, SNOW[1])      # the air plant, with its fan
	Folds.lathe(b, Folds.at(0.9, 7.1, long * 0.24), [[0.52, 0.0], [0.52, 0.16], [0.42, 0.16], [0.42, 0.04], [0.0, 0.04]], [DARK, grey, DARK, DARK], 10, 0.03)
	Folds.strut(b, Vector3(-1.5, 6.2, -long * 0.32), Vector3(-1.5, 9.6, -long * 0.32), 0.1, DARK)
	for q in 3:
		Folds.strut(b, Vector3(-2.2 + q * 0.12, 8.2 + q * 0.6, -long * 0.32), Vector3(-0.8 - q * 0.12, 8.2 + q * 0.6, -long * 0.32), 0.06, DARK)
	if k % 2 == 0:      # a dish for calling home
		Folds.lathe(b, Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.9), Vector3(1.2, 7.0, -long * 0.26)), [[0.0, 0.0], [0.7, 0.16], [1.05, 0.46], [0.66, 0.24], [0.0, 0.1]], [CREAM.darkened(0.1), CREAM.darkened(0.1), CREAM, CREAM], 11, 0.05)
		Folds.strut(b, Vector3(1.2, 6.2, -long * 0.26), Vector3(1.2, 7.0, -long * 0.26), 0.16, DARK)
	else:      # sun panels, for the half of the year there is any
		for q in 2:
			b.box(Vector3(0.6, 6.9, -long * 0.32 + q * 1.5), Vector3(1.9, 0.08, 1.3), Transform3D(Basis(Vector3.BACK, 0.0), Vector3.ZERO), Color("#2c4a70"), Color("#3f6390"))
	b.hearths.append([Vector3(0, 7.4, long * 0.2), 0.6])
	return b.mesh()


## The dome with the telescope in it, half open.
func _dome() -> Mesh:
	var b := PaperKit.Builder.new(136)
	b.wear = 0.2
	Folds.lathe(b, Folds.I, [[3.8, -0.2], [3.8, 2.4], [4.1, 2.5], [4.1, 2.9]], [CREAM, CREAM.darkened(0.08), ORANGE], 14, 0.04)
	for r in 5:
		var a0 := PI * 0.5 * r / 5.0
		var a1 := PI * 0.5 * (r + 1) / 5.0
		for k in 16:
			if k in [4, 5] and r < 4:
				continue
			var t0 := TAU * k / 16.0
			var t1 := TAU * (k + 1) / 16.0
			var p := func(t: float, a: float) -> Vector3: return Vector3(cos(t) * cos(a) * 4.0, 2.9 + sin(a) * 3.8, sin(t) * cos(a) * 4.0)
			b.quad(p.call(t0, a0), p.call(t1, a0), p.call(t1, a1), p.call(t0, a1), (p.call((t0 + t1) * 0.5, (a0 + a1) * 0.5) - Vector3(0, 2.9, 0)).normalized(), PaperKit.lin((SNOW[1] as Color).darkened(0.07 * (k % 2) + 0.12)))
	Folds.bar(b, Vector3(0, 3.4, 0.4), Vector3(-0.6, 6.4, 4.4), 0.7, 0.85, [DARK, Color("#8d9aa8")], 9)
	Folds.door(b, Folds.at(0, 0, 3.84), 1.4, 2.2, ORANGE, DARK)
	return b.mesh()


## The pole itself, striped like a barber's, in a ring of flags, with the sign everybody has their photograph taken by.
func _pole() -> Mesh:
	var b := PaperKit.Builder.new(137)
	for k in 6:
		Folds.lathe(b, Folds.at(0, k * 0.5, 0), [[0.24, 0.0], [0.24, 0.5]], [Color("#c4382c") if k % 2 == 0 else Color("#f2f2ee")], 9, 0.03)
	Folds.lathe(b, Folds.at(0, 3.35, 0), [[0.0, -0.45], [0.4, -0.2], [0.45, 0.05], [0.0, 0.5]], [Color("#c9d6e0"), Color("#e6eef4")], 10, 0.05)
	var flags := [[Color("#c4382c"), Color("#f2f2ee")], [Color("#2f5f9a"), Color("#f2f2ee")], [Color("#3f8a5a"), Color("#e2b75a")], [Color("#2f5f9a"), Color("#e2b75a")], [Color("#c4382c"), Color("#2f5f9a")], [Color("#f2f2ee"), Color("#c4382c")]]
	for k in 12:
		var a := TAU * k / 12.0
		var at := Vector3(cos(a), 0, sin(a)) * 6.0
		Folds.strut(b, at - Vector3(0, 0.3, 0), at + Vector3(0, 4.2, 0), 0.1, Color("#a8b2bc"))
		for q in 3:
			var x := 0.05 + q * 0.62
			var w := func(o: float) -> float: return 0.1 * sin(o * 3.0 + k)
			b.quad(at + Vector3(x, 3.2, w.call(x)), at + Vector3(x + 0.62, 3.2, w.call(x + 0.62)), at + Vector3(x + 0.62, 4.15, w.call(x + 0.62)), at + Vector3(x, 4.15, w.call(x)), Vector3(0, 0, 1), PaperKit.lin(flags[k % 6][1 if q == 1 else 0]))
			b.quad(at + Vector3(x, 3.2, w.call(x) - 0.03), at + Vector3(x + 0.62, 3.2, w.call(x + 0.62) - 0.03), at + Vector3(x + 0.62, 4.15, w.call(x + 0.62) - 0.03), at + Vector3(x, 4.15, w.call(x) - 0.03), Vector3(0, 0, -1), PaperKit.lin(flags[k % 6][1 if q == 1 else 0]))
	b.skin = PaperKit.PLANKS
	b.box(Vector3(2.6, 1.7, 1.4), Vector3(4.2, 1.5, 0.16), Folds.I, WOOD[1], SNOW[0])
	for x: float in [0.9, 4.3]:
		b.box(Vector3(x, 0.8, 1.32), Vector3(0.2, 2.0, 0.2), Folds.I, WOOD[2])
	b.skin = PaperKit.CARD
	Folds.letters(b, Folds.at(2.6, 1.7, 1.5), "90 SOUTH", 0.62, Color("#f2f2ee"), 0.06)
	for k in 3:
		_explorer(b, Folds.at(-1.6 - k * 1.1, 0, 1.0 + 0.4 * k, 0.4 - 0.3 * k), k, ["wave", "cheer", "phone"][k])
	return b.mesh()


static func _explorer(b: PaperKit.Builder, xf: Transform3D, k: int, pose := "wave", sit := false) -> void:
	Folds.person(b, xf, [ORANGE, Color("#3f7396"), Color("#d9a441"), Color("#b8382c")][posmod(k, 4)], [DARK, Color("#4a5a70")][posmod(k, 2)], Folk.SKINS[posmod(k * 2 + 1, 5)], [CREAM, ORANGE, Color("#3f7396")][posmod(k, 3)], {"pose": pose, "sit": sit, "hat": "wool"})


## A little red aeroplane on skis, its engine kept running so that it does not freeze.
func _plane() -> Node3D:
	var b := PaperKit.Builder.new(138)
	b.wear = 0.2
	b.add_mesh(preload("res://assets/models/statues/plane.res"), Folds.at(0, 0.3, 0))
	for s: float in [-1.0, 1.0]:      # pegged down at the wing tips, a drum of fuel under each
		Folds.strut(b, Vector3(s * 5.0, 4.1, 2.6), Vector3(s * 5.9, 0.0, 2.2), 0.05, DARK)
		Folds.lathe(b, Folds.at(s * 4.4, 0, 0.4 - s, s), [[0.42, -0.1], [0.45, 0.4], [0.42, 0.42], [0.45, 0.9], [0.42, 1.2], [0.0, 1.2]], [Color("#d9a441"), DARK, Color("#d9a441"), Color("#d9a441"), DARK], 10, 0.04)
	var node := node_of(b.mesh(), _dry)
	var p := PaperKit.Builder.new(139)
	Folds.lathe(p, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[0.3, -0.1], [0.3, 0.15], [0.16, 0.45], [0.0, 0.55]], [CREAM], 9, 0.04)
	for k in 3:
		var turn := Transform3D(Basis(Vector3.BACK, TAU * k / 3.0), Vector3(0, 0, 0.12))
		p.prism(PackedVector2Array([Vector2(-0.12, 0.2), Vector2(0.12, 0.2), Vector2(0.21, 1.0), Vector2(0.15, 1.75), Vector2(-0.12, 1.75), Vector2(-0.2, 1.0)]), -0.05, 0.05, turn * Transform3D(Basis(Vector3.UP, 0.35 - PI * 0.5), Vector3.ZERO), DARK)
		p.box(Vector3(0.01, 1.62, 0), Vector3(0.28, 0.26, 0.12), turn * Transform3D(Basis(Vector3.UP, 0.35), Vector3.ZERO), Color("#e2b75a"))
	_prop = node_of(p.mesh())
	_prop.position = Vector3(0, 2.95, 6.2)
	node.add_child(_prop)
	return node


func _mast_wire() -> Mesh:
	var b := PaperKit.Builder.new(139)
	for k in 9:
		var w := 0.62 - k * 0.05
		for s in 4:
			var a := Vector3([1, 1, -1, -1][s] * w, k * 1.5, [1, -1, -1, 1][s] * w)
			var c := Vector3([1, 1, -1, -1][s] * (w - 0.05), k * 1.5 + 1.5, [1, -1, -1, 1][s] * (w - 0.05))
			Folds.strut(b, a, c, 0.1, ORANGE if k % 2 else CREAM)
			Folds.strut(b, a, Vector3([1, -1, -1, 1][s] * (w - 0.05), c.y, [-1, -1, 1, 1][s] * (w - 0.05)), 0.06, ORANGE if k % 2 else CREAM)
	for a: float in [0.4, 2.5, 4.6]:
		Folds.strut(b, Vector3(0, 11.0, 0), Vector3(cos(a) * 6.0, 0, sin(a) * 6.0), 0.04, DARK)
	b.box(Vector3(0, 13.8, 0), Vector3(0.4, 0.5, 0.4), Folds.I, Color("#ff5a3c"), Color(-1, 0, 0), true)
	return b.mesh()


func _tent(k: int) -> Mesh:
	var b := PaperKit.Builder.new(140 + k)
	var paint: Color = [Color("#d9a441"), ORANGE, Color("#3f7396")][k % 3]
	var n := 4
	b.skin = PaperKit.CANVAS
	for q in n:      # a pyramid tent, with its skirt weighed down
		var a := TAU * (q + 0.5) / n
		var c := TAU * (q + 1.5) / n
		var p := Vector3(cos(a), 0, sin(a)) * 2.4
		var e := Vector3(cos(c), 0, sin(c)) * 2.4
		var out := (p + e).normalized()
		b.quad(p, e, e * 0.06 + Vector3(0, 3.4, 0), p * 0.06 + Vector3(0, 3.4, 0), (out + Vector3(0, 0.45, 0)).normalized(), PaperKit.lin(paint.darkened(0.08 * (q % 2))))
		b.quad(p * 1.25, e * 1.25, e, p, (out * 0.3 + Vector3.UP).normalized(), PaperKit.lin(SNOW[q % 2]))
		Folds.strut(b, p * 1.02, Vector3(0, 3.5, 0) - p * 0.08, 0.1, DARK)
	b.skin = PaperKit.CARD
	var flap := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)      # a round way in, with its sleeve tied open, and lamplight inside
	for q in 2:
		var face := Transform3D(Basis(Vector3.UP, q * PI), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -0.46), Vector3(0, 0.95, 1.28))
		Folds.lathe(b, face * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[0.62, 0.0], [0.70, 0.34], [0.52, 0.34], [0.5, 0.05]], [paint.darkened(0.12), DARK, DARK], 10, 0.04)
		b.box(Vector3(0, 0, 0.06), Vector3(0.8, 0.8, 0.04), face, LAMP.darkened(0.2) if q == 0 else DARK, Color(-1, 0, 0), q == 0)
	for q in 3:
		b.box(Vector3(2.7 + 0.35 * q, 0.2, 0.9 - 0.7 * q), Vector3(0.6, 0.4, 0.9), flap * Folds.at(0, 0, 0, 0.4 * q), [ORANGE, Color("#5f6d78"), WOOD[1]][q], SNOW[q])
	return b.mesh()


## An icebreaker keeping the channel open, red below and white above.
func _icebreaker() -> Mesh:
	var b := PaperKit.Builder.new(145)
	b.wear = 0.45
	var rows := [[-17.0, 4.6, 3.6], [-14.0, 5.2, 3.5], [0.0, 5.4, 3.6], [9.0, 5.0, 4.2], [15.0, 3.2, 5.0], [19.5, 0.2, 5.8]]
	for k in rows.size() - 1:
		var p: Array = rows[k]
		var q: Array = rows[k + 1]
		for s: float in [-1.0, 1.0]:
			for l in 3:
				var t := [0.0, 0.42, 0.86, 1.0]
				var a := func(o: Array, u: float) -> Vector3: return Vector3(s * float(o[1]) * lerpf(0.7, 1.0, u), lerpf(-1.4, o[2], u), float(o[0]) - (2.6 * (1.0 - u) if float(o[0]) > 12.0 else 0.0))
				b.quad(a.call(p, t[l]), a.call(q, t[l]), a.call(q, t[l + 1]), a.call(p, t[l + 1]), Vector3(s, 0.05, 0.25 if k > 2 else 0.0).normalized(), PaperKit.lin([Color("#8f2f26"), Color("#b83c2c"), CREAM][l].darkened(0.04 * (k % 2))))
		b.quad(Vector3(-p[1], float(p[2]) - 0.7, p[0]), Vector3(p[1], float(p[2]) - 0.7, p[0]), Vector3(q[1], float(q[2]) - 0.7, q[0]), Vector3(-q[1], float(q[2]) - 0.7, q[0]), Vector3.UP, PaperKit.lin(Color("#7d8a80")))
	b.box(Vector3(0, 1.2, -17.05), Vector3(9.0, 4.6, 0.2), Folds.I, Color("#b83c2c"))
	for q: Array in [[3.0, 8.6, 13.0, -5.0, 2.9], [2.6, 7.6, 9.0, -4.0, 5.7], [2.4, 9.4, 4.0, -1.2, 8.2]]:
		b.box(Vector3(0, float(q[4]) + float(q[0]) * 0.5, q[3]), Vector3(q[1], q[0], q[2]), Folds.I, Color("#dcd6ca"), SNOW[1])
		for k in 5:
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * (float(q[1]) * 0.5 + 0.03), float(q[4]) + float(q[0]) * 0.6, float(q[3]) + (k - 2) * float(q[2]) * 0.18), Vector3(0.08, 0.7, float(q[2]) * 0.11), Folds.I, LAMP if (k + int(s)) % 3 else Color("#33404c"), Color(-1, 0, 0), (k + int(s)) % 3 != 0)
		for k in 6:
			b.box(Vector3((k - 2.5) * float(q[1]) * 0.155, float(q[4]) + float(q[0]) * 0.62, float(q[3]) + float(q[2]) * 0.5 + 0.03), Vector3(float(q[1]) * 0.12, 0.8, 0.08), Folds.I, Color("#33404c"))
	b.box(Vector3(0, 10.4, -6.6), Vector3(2.8, 3.6, 2.6), Folds.I, ORANGE, DARK)
	b.box(Vector3(0, 11.2, -6.6), Vector3(2.86, 0.7, 2.66), Folds.I, CREAM)
	b.hearths.append([Vector3(0, 12.4, -6.6), 1.0])
	Folds.strut(b, Vector3(0, 10.4, -1.2), Vector3(0, 16.0, -1.6), 0.24, CREAM)
	b.box(Vector3(0, 13.6, -1.4), Vector3(3.4, 0.16, 0.2), Folds.I, CREAM)
	b.box(Vector3(0, 14.8, -1.2), Vector3(2.4, 0.5, 0.24), Folds.I, DARK)
	Folds.strut(b, Vector3(0, 3.4, 8.0), Vector3(0, 9.6, 8.6), 0.4, Color("#d9a441"))      # crane on the foredeck
	Folds.strut(b, Vector3(0, 9.4, 8.6), Vector3(2.6, 7.4, 15.0), 0.26, Color("#d9a441"))
	for k in 4:
		b.box(Vector3(-2.4 + (k % 2) * 2.6, 3.9 + (k / 2) * 0.0, 5.6 + (k / 2) * 1.8), Vector3(2.4, 1.5, 1.6), Folds.I, [Color("#3f7396"), ORANGE, Color("#d9a441"), Color("#4f8a6a")][k])
	Folds.lathe(b, Folds.at(0, 3.0, -13.6), [[4.2, 0.0], [4.2, 0.2], [0.0, 0.22]], [Color("#5f6d78"), Color("#6f7d88")], 12, 0.02)
	b.box(Vector3(0, 3.25, -13.6), Vector3(0.4, 0.03, 2.6), Folds.I, CREAM)
	for s: float in [-0.9, 0.9]:
		b.box(Vector3(s, 3.25, -13.6), Vector3(0.4, 0.03, 2.6), Folds.I, CREAM)
	return b.mesh()


# --- setting out -------------------------------------------------------------------------------------------------

func biomes() -> Array:
	return [
		{"tall": ["serac0", "serac1"], "low": ["drift0", "slab0", "drift1", "stone0"], "open": 0.10, "share": 0.30},
		{"tall": ["serac1", "stone1"], "low": ["drift1", "drift0", "slab1"], "open": 0.02, "share": 0.24},
		{"tall": ["serac0"], "low": ["drift0", "stone0", "slab0"], "open": 0.16, "share": 0.26}]


func biome_at(p: Vector2) -> Variant:
	if shore(p, _track.terrain) < 5.0 or p.distance_to(RINK) < 17.0:
		return {}
	return null


func library(lib: Dictionary) -> void:
	for k in 2:
		var b := PaperKit.Builder.new(150 + k)
		for q in 5 - k:      # blades of ice standing on end
			var a := q * 1.9 + k
			var h := (3.6 - 0.55 * q) * (1.0 + 0.2 * k)
			Folds.lathe(b, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.14 + 0.09 * q), Vector3(cos(a) * 0.55 * q * 0.7, -0.3, sin(a) * 0.55 * q * 0.7)), [[0.95 - 0.1 * q, 0.0], [0.8 - 0.08 * q, h * 0.55], [0.42, h * 0.86], [0.0, h]], [ICE[(q + k) % 3], ICE[1], SNOW[0]], 6, 0.12)
		lib["serac%d" % k] = b.mesh()
		var c := PaperKit.Builder.new(152 + k)
		for q in 3:      # broken plates pushed up against each other
			c.box(Vector3(0, 0.35 + 0.3 * q, 0), Vector3(2.4 - 0.5 * q, 0.34, 1.7 - 0.2 * q), Transform3D(Basis(Vector3.UP, q * 1.1 + k) * Basis(Vector3.BACK, 0.35 - 0.3 * q), Vector3(0.4 * q - 0.4, 0, 0.3 * q)), ICE[(q + k) % 3], SNOW[q])
		lib["slab%d" % k] = c.mesh()
		lib["stone%d" % k] = Folds.rock(154 + k, 1.1 + 0.7 * k, 0.9 + 0.9 * k, [Color("#7384a4"), Color("#667799")], [Color("#4f6288"), Color("#5a6d92"), Color("#465a80")])


func dress() -> void:
	keep(SHIP, 13.0)
	for z in 5:
		for s: float in [-1.0, 1.0]:
			keep(SHIP + Vector2(0, s * (12.0 + z * 8.0)), 12.0)
	keep(WHALE, 30.0)
	stand(node_of(_mast(25.0, 7.6, 160), _dry), SHIP + Vector2(0, -13.5), 0.0, 0.0, 0.95, DECK)
	stand(node_of(_mast(18.0, 5.6, 163), _dry), SHIP + Vector2(0, -34.5), 0.0, 0.0, 0.85, 8.0)
	var line := PaperKit.Builder.new(164)      # flags across the road from the mast to the stump
	Folds.bunting(line, Vector3(0, 0, 0), Vector3(0, -8.0, 38.5), 2.2, 22, [ORANGE, CREAM, Color("#3f7396"), Color("#d9a441")])
	stand(node_of(line.mesh()), SHIP + Vector2(0.4, -13.0), 0.0, 0.0, 0.5, DECK + 13.6)
	# The station, in a row beside the first straight.
	for q: Array in [[-22, -25, 0.0, 0], [-10.5, -25, 0.0, 1], [1, -25, 0.0, 2], [12.5, -25, 0.0, 3]]:
		put(node_of(_pod(q[3]), _dry), STATION + Vector2(q[0] + 6.0, q[1] + 24.0), PI * 0.5 + q[2], 5.0, 0.9)
	put(node_of(_dome(), _dry), Vector2(36, -26), 0.3, 5.0, 0.9)
	put(_pole(), Vector2(62, -21), 0.0, 7.0, 0.9)
	put(_mast_wire(), Vector2(-26, -40), 0.0, 3.0, 1.0)
	put(_mast_wire(), Vector2(-216, 6), 0.0, 3.0, 1.0)
	put(_plane(), Vector2(-52, -24), 1.9, 7.0, 0.7)
	for q: Array in [[-70, 26, 0], [-62, 32, 1], [-76, 34, 2], [-182, -14, 1], [-190, -8, 0], [166, 40, 2], [174, 46, 0]]:
		put(_tent(q[2]), Vector2(q[0], q[1]), q[0], 3.0, 0.8)
	_play()
	_pack()
	_dive()
	if _breaker == null:
		_breaker = node_of(_icebreaker(), _dry)
		add_child(_breaker)
	trackside([[-46, -10.0, 0.0], [66, -10.2, 0.0], [196, 160, PI], [-60, 124, 2.4]], [[-20, 12.2, PI, 3, 3.2, 0.0], [44, 11.8, PI, 3, 3.2, 0.0], [18, 137.6, 0.0, 3, 3.2, 0.0]])


## Penguins at ice hockey, watched by the rest of the colony.
func _play() -> void:
	var b := PaperKit.Builder.new(170)
	var n := 28
	for k in n:
		var a := TAU * k / n
		var c := TAU * (k + 1) / n
		var p := func(t: float, r: float, y: float) -> Vector3: return Vector3(cos(t) * r * 1.35, y, sin(t) * r)
		b.tri3(Vector3(0, 0.14, 0), p.call(a, 9.6, 0.14), p.call(c, 9.6, 0.14), Vector3.UP, PaperKit.lin(ICE[3]), PaperKit.lin(ICE[1]), PaperKit.lin(ICE[1]))
		b.quad(p.call(a, 9.6, 0.1), p.call(c, 9.6, 0.1), p.call(c, 9.9, 0.7), p.call(a, 9.9, 0.7), Vector3(-cos(a), 0.4, -sin(a)).normalized(), PaperKit.lin(SNOW[1]))
		b.quad(p.call(a, 9.9, 0.7), p.call(c, 9.9, 0.7), p.call(c, 11.4, 0.0), p.call(a, 11.4, 0.0), Vector3(cos(a), 1.2, sin(a)).normalized(), PaperKit.lin(SNOW[k % 2]))
	var ice := node_of(b.mesh(), _ice)
	stand(ice, RINK, 0.0, 16.0, 0.0, 0.0)
	var g := PaperKit.Builder.new(171)
	for s: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.UP, -s * PI * 0.5), Vector3(s * 10.4, 0.15, 0))
		for x: float in [-1.3, 1.3]:
			Folds.strut(g, xf * Vector3(x, 0, 0), xf * Vector3(x, 1.5, 0), 0.14, Color("#c4382c"))
			Folds.strut(g, xf * Vector3(x, 1.5, 0), xf * Vector3(x, 0, -1.0), 0.1, Color("#c4382c"))
		Folds.strut(g, xf * Vector3(-1.3, 1.5, 0), xf * Vector3(1.3, 1.5, 0), 0.14, Color("#c4382c"))
		for k in 6:
			Folds.strut(g, xf * Vector3(-1.1 + k * 0.44, 1.48, 0), xf * Vector3(-1.1 + k * 0.44, 0, -1.0), 0.04, CREAM)
		for q: float in [0.35, 0.8, 1.2]:
			Folds.strut(g, xf * Vector3(-1.25, q, -1.0 + q * 0.67), xf * Vector3(1.25, q, -1.0 + q * 0.67), 0.04, CREAM)
	g.box(Vector3(0, 0.17, 0), Vector3(0.16, 0.02, 18.6), Folds.I, Color("#c4382c"))
	for s: float in [-5.0, 5.0]:
		g.box(Vector3(s, 0.17, 0), Vector3(0.14, 0.02, 16.4), Folds.I, Color("#3f6fa8"))
	put(node_of(g.mesh(), _dry), RINK, 0.0, 0.0, 0.4)
	if _skaters:
		_skaters.queue_free()
	_skaters = Herd.still("penguin", 11, "", Herd.skin("penguin", _world.materials), 20.0)
	_skaters.position = Vector3(RINK.x, 0.15, RINK.y)
	add_child(_skaters)
	if _puck == null:
		var p := PaperKit.Builder.new(172)
		Folds.lathe(p, Folds.I, [[0.3, 0.0], [0.3, 0.18], [0.0, 0.18]], [DARK], 9, 0.02)
		_puck = node_of(p.mesh())
		add_child(_puck)


## Rows of penguins wherever there is something to see: by the rink, along the start, on the ship and on the floes.
func _pack() -> void:
	for w: Array in _watch:
		(w[0] as Node3D).queue_free()
	_watch.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var skin := Herd.skin("penguin", _world.materials)
	var rows: Array = []
	var ring: Array = []
	for k in 22:
		var a := TAU * k / 22.0 + 0.1
		ring.append([Vector2(RINK.x + cos(a) * 16.6, RINK.y + sin(a) * 12.8), 0.0, RINK])
	rows.append(ring)
	var aboard: Array = []      # lined up along the rails either side of the road, and the captain at the wheel
	for k in 7:
		aboard.append([SHIP + Vector2(-7.5 + k * 2.5, -9.4 - 0.5 * (k % 2)), DECK, SHIP + Vector2(-7.5 + k * 2.5, 0)])
		aboard.append([SHIP + Vector2(-7.5 + k * 2.5, 9.6 + 0.5 * (k % 2)), DECK, SHIP + Vector2(-7.5 + k * 2.5, 0)])
	aboard.append([SHIP + Vector2(0, -32.0), 7.9, SHIP])
	rows.append(aboard)
	for q: Array in [[118, 150, 14.4], [66, 150, 13.6], [-70, 100, 13.0], [160, 150, 13.0]]:
		var one: Array = []
		for k in 9:
			var at := Vector2(q[0], q[1]) + Vector2(-8.0 + k * 2.0 + rng.randf() * 0.6, (-1.0 if k % 3 else 1.0) * 0.0 - float(q[2]) + rng.randf_range(-1.2, 1.2))
			if _track.ground(at) > SEA + 0.3 and _track.clearance(at) > 9.0:
				one.append([at, null, Vector2(q[0], q[1])])
		if not one.is_empty():
			rows.append(one)
	var crowd: Array = []
	for k in 40:
		var a := rng.randf() * TAU
		var at := COLONY + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * 15.0
		if _track.clearance(at) > 10.0 and shore(at, _track.terrain) > 2.0:
			crowd.append([at, null, at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))])
	rows.append(crowd)
	for row: Array in rows:
		var node := Herd.still("penguin", row.size(), "", skin, 40.0)
		var c := Vector2.ZERO
		for p: Array in row:
			c += (p[0] as Vector2) / row.size()
		node.position = Vector3(c.x, 0, c.y)
		add_child(node)
		var each: Array = []
		for p: Array in row:
			var at: Vector2 = p[0]
			var face: Vector2 = (p[2] as Vector2) - at
			var y: float = p[1] if p[1] != null else _track.ground(at)
			each.append([Transform3D(Basis(Vector3.UP, atan2(face.x, face.y)).scaled(Vector3.ONE * rng.randf_range(1.35, 1.8)), Vector3(at.x - c.x, y, at.y - c.y)), rng.randf() * TAU])
		_watch.append([node, each, c])


func _dive() -> void:
	if _whale:
		return
	var skin := Herd.skin("whale", _world.materials)
	_whale = Herd.still("whale", 1, "", skin, 40.0)
	_whale.position = Vector3(WHALE.x, 0, WHALE.y)
	add_child(_whale)
	_whale.visible = false
	for k in 2:
		var p := _world.puffs(150, 0.75, 1.5)
		p.one_shot = true
		p.explosiveness = 0.86
		p.emitting = false
		p.color = Color(1.5, 1.7, 1.85, 0.95)
		p.direction = Vector3.UP
		p.spread = 34.0
		p.initial_velocity_min = 7.0
		p.initial_velocity_max = 15.0
		p.gravity = Vector3(0, -15.0, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 2.6
		_spray.append(p)
	_pods = Herd.still("whale", 3, "", skin, 400.0)      # more of them farther out, coming up to breathe
	add_child(_pods)
	for k in 3:
		var p := _world.puffs(36, 0.9, 1.7)
		p.color = Color(1.4, 1.55, 1.7, 0.85)
		p.direction = Vector3.UP
		p.spread = 8.0
		p.initial_velocity_min = 7.0
		p.initial_velocity_max = 10.0
		p.gravity = Vector3(0, -7.0, 0)
		p.emitting = false
		_breath.append(p)


func new_race() -> void:
	_leap = -1.0
	if _whale:
		_whale.visible = false


func loops(_kit: Sfx) -> Array:
	return [["waves", Sfx.loop("waves")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	if is_instance_valid(_prop):
		_prop.rotate_z(delta * 16.0)
	_cave.chased = chased
	_cave.update(delta, car)
	near_sound("waves", car, Vector2(clampf(car.pos.x, 0, 180), 172) if car.pos.x > -30.0 else WHALE, 70.0, -13.0, quiet, delta)
	_jump(delta, car, quiet)
	if _breaker:
		var t := _clock * 0.045
		_breaker.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.10 * sin(t * 2.0)) * Basis(Vector3.BACK, 0.02 * sin(_clock * 0.8)), Vector3(84.0 + sin(t) * 34.0, SEA + 0.15 * sin(_clock * 0.6), 199.0))
	for k in 3:
		var t := fposmod(_clock * 0.16 + k * 0.37, 1.0)
		var home: Vector2 = [Vector2(-150, 168), Vector2(6, 226), Vector2(214, 196)][k]
		var u := (t - 0.3) / 0.3
		var up := sin(clampf(u, 0.0, 1.0) * PI)
		Herd.pose(_pods, k, Transform3D(Basis(Vector3.UP, PI * 0.5 + k) * Basis(Vector3.RIGHT, lerpf(-0.35, 0.45, clampf(u, 0.0, 1.0))).scaled(Vector3.ONE * 1.3), Vector3(home.x + u * 7.0 * cos(k), SEA - 3.6 + 3.1 * up, home.y - u * 7.0 * sin(k))), _clock * 2.0, 0.6, 0.0)
		(_breath[k] as CPUParticles3D).position = Vector3(home.x + u * 7.0 * cos(k), SEA + 1.0, home.y - u * 7.0 * sin(k))
		(_breath[k] as CPUParticles3D).emitting = u > 0.25 and u < 0.5
	for w: Array in _watch:
		if car.pos.distance_to(w[2]) > 95.0:
			continue
		var k := 0
		for p: Array in w[1]:      # they shuffle, and hop about when a car comes by
			var own: float = p[1]
			var near := smoothstep(34.0, 12.0, car.pos.distance_to(w[2]))
			var hop := maxf(sin(_clock * 7.0 + own * 3.0), 0.0) * 0.34 * near
			var xf: Transform3D = p[0]
			Herd.pose(w[0], k, Transform3D(xf.basis * Basis(Vector3.UP, 0.3 * sin(_clock * 0.7 + own)) * Basis(Vector3.BACK, 0.10 * sin(_clock * 3.0 + own)), xf.origin + Vector3(0, hop, 0)), _clock * 5.0 + own, near * 0.5, 0.0)
			k += 1
	if _skaters and car.pos.distance_to(RINK) < 110.0:
		var ball := Vector2(sin(_clock * 0.9) * 8.6 + sin(_clock * 2.3) * 2.0, cos(_clock * 1.3) * 6.0)
		_puck.position = Vector3(RINK.x + ball.x, 0.16, RINK.y + ball.y)
		for k in 11:
			var post := Vector2(-9.4 if k == 0 else 9.4, 0) if k < 2 else Vector2(sin(k * 2.4) * 6.0, cos(k * 1.7) * 5.0)
			var chase := 0.12 if k < 2 else 0.35 + 0.3 * absf(sin(k * 1.3))
			var lag := _clock - 0.35 * (k % 4)
			var target := Vector2(sin(lag * 0.9) * 8.6 + sin(lag * 2.3) * 2.0, cos(lag * 1.3) * 6.0)
			var p := post.lerp(target, chase) + Vector2(sin(_clock * 0.8 + k * 2.0), cos(_clock * 0.7 + k * 3.0)) * (0.5 if k < 2 else 1.6)
			var to := ball - p
			Herd.pose(_skaters, k, Transform3D(Basis(Vector3.UP, atan2(to.x, to.y)) * Basis(Vector3.BACK, 0.16 * sin(_clock * 2.4 + k)).scaled(Vector3.ONE * 1.5), Vector3(p.x, 0, p.y)), _clock * 6.0 + k, 0.5, 0.0)


## It waits beside the causeway, and leaves the water so that it is over the road just ahead of you as you get there.
func _jump(delta: float, car: Car, quiet: bool) -> void:
	const LONG := 2.5      # seconds out of the water
	var s := s_near(WHALE.x, WHALE.y)
	var ahead := wrapf(s - car.s, -_track.length * 0.5, _track.length * 0.5)
	if _leap < 0.0 and ahead > 0.0 and car.speed() > 6.0 and ahead < car.speed() * (LONG * 0.5 + 0.35) + 4.0:
		_leap = 0.0
		_side = -_side
		_whale.visible = true
		_burst(0, -1.0, quiet)
	if _leap < 0.0:
		return
	_leap += delta
	var t := _leap / LONG
	var over := _track.nrm[_track.index_at(s)] * _side
	var far := lerpf(-17.5, 17.5, t)
	var high := SEA - 1.6 + 44.0 * t * (1.0 - t)
	var climb := atan2(44.0 * (1.0 - 2.0 * t), 35.0)
	_whale.transform = Transform3D(Basis(), Vector3(WHALE.x, 0, WHALE.y))
	Herd.pose(_whale, 0, Transform3D(Basis(Vector3.UP, atan2(over.x, over.y)) * Basis(Vector3.RIGHT, -climb) * Basis(Vector3.BACK, 0.5 * sin(t * PI)).scaled(Vector3.ONE * 1.45), Vector3(over.x * far, high, over.y * far)), _leap * 5.0, 0.8, 0.0)
	if t > 0.93 and _was <= 0.93:
		_burst(1, 1.0, quiet)
	_was = t
	if t > 1.12:
		_whale.visible = false
	if ahead < -40.0 or ahead > 120.0:
		_leap = -1.0
		_was = 0.0
		_whale.visible = false


func _burst(which: int, way: float, quiet: bool) -> void:
	var over := _track.nrm[_track.index_at(s_near(WHALE.x, WHALE.y))] * _side
	var p: CPUParticles3D = _spray[which]
	p.position = Vector3(WHALE.x + over.x * way * 16.0, SEA + 0.4, WHALE.y + over.y * way * 16.0)
	p.restart()
	p.emitting = true
	if not quiet and _sfx:
		_sfx.play("splash", 1.0, 0.72)
