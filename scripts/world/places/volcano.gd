extends Place
## Volcano: a black cone smoking at sunset, three rivers of magma running down to the jumps with fires along their
## banks, spouts and sparks, cracks alight in the ground, steam vents, air that shivers with the heat, trees still
## burning, cliffs of basalt columns with magma pouring off them, and rocks thrown out of the top now and then.

const CONE := Vector2(84, 94)
const TOP := 34.0
const CAMPS := [Vector2(66, -15), Vector2(-30, 118), Vector2(232, 112)]      # the scientists' tents: no cracks near them
const ROCK := [Color("#6b5c5e"), Color("#5e5054"), Color("#776668"), Color("#524649")]
const BLACK := [Color("#3a3034"), Color("#4a3f43"), Color("#5b4f53")]
const HOT := Color("#ff6a1e")
const GLOW := Color("#ff5a16")

var pools: Array = []        # places in the lava near enough to the road to be worth a bubble
var _bombs: Array = []       # [node, start, velocity, age, wait]
var _lava_mat: ShaderMaterial
var _fires: Array = []       # [foot, width, height]
var _sparks: Array = []
var _spouts: Array = []
var _steam: Array = []
var _jets: Array = []        # steam from the vents, which are set up afresh with the scenery
var _jet_node: MeshInstance3D
var _haze_rows: Array = []   # [middle, side, half width, height, first of a run]
var _haze: MeshInstance3D
var _shut: Array = []        # [middle, radius]: no plants here


static func look() -> Dictionary:
	return {"dusk": [[Color("#ffc08a"), 1.12, Color("#cfc4d4"), 0.52, Color("#c9704a"), Color("#6a4048")], [Color("#ffa87c"), 0.66, Color("#b4a4ba"), 0.58, Color("#7a3f3c"), Color("#5e3440")], [Color("#f0a890"), 0.44, Color("#a094ac"), 0.56, Color("#33181c"), Color("#50303c")]],
		"low": 0.2, "splash": [Color("#ffdf7a"), Color("#f07a24"), Color("#ffd05a"), Color("#e8541c"), Color("#ffc24a"), Color("#d8401a")], "bank": 2.0, "ledges": true, "strata": 0.7, "patchy": 0.15, "road": Color("#9a8781"), "loam": Color("#75635e"), "under": [Color("#4a4044"), Color("#554a4d")], "ends": Color("#4a4044"), "mud": Color("#3f3431"),
		"wall": [Color("#6a5e60"), Color("#584c50"), Color("#7a6d6c")], "kerb": [Color("#e0641e"), Color("#d8ccc0")], "legs": "timber", "rut": Color("#1f1a1c"), "dust": Color("#a4938c"), "heaven": [Color("#3c2a34"), Color("#d8703c"), Color("#2c2024"), Color("#7a5a56")], "line": Color("#d8ccc0"),
		"fall": {"speed": 1.5, "size": Vector2(0.13, 0.13), "sway": 0.8, "ink": Color(0.30, 0.27, 0.29, 0.85), "share": 0.55}}


static func rivers() -> Array:      # from the crater down to each gap: points, and how high the lava stands at the end
	return [[[CONE, Vector2(86, 62), Vector2(95.5, 34), Vector2(95.5, 0), Vector2(95.5, -62)], -1.4],
		[[CONE, Vector2(124, 96), Vector2(152, 86), Vector2(188, 84), Vector2(262, 84)], 3.0],
		[[CONE, Vector2(84, 128), Vector2(81, 152), Vector2(81, 184), Vector2(81, 256)], 10.0]]


static func beside_river(p: Vector2) -> float:
	var best := 999.0
	for r: Array in rivers():
		var line: Array = r[0]
		for k in line.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1]).distance_to(p))
	return best


static func land(p: Vector2, t: Terrain) -> float:
	var h := lerpf(-0.4, 11.0, smoothstep(10.0, 190.0, p.y)) + smoothstep(120.0, 190.0, p.x) * 2.0 * smoothstep(180.0, 60.0, p.y)
	h += t.roll(p) * 5.0 + t.fine(p) * 1.4 + smoothstep(16.0, 90.0, t.out(p)) * (6.0 + t.roll(p) * 12.0)
	var away := p.distance_to(CONE) + t.fine(p) * 5.0
	var cone := TOP * pow(clampf(1.0 - (away - 9.0) / 56.0, 0.0, 1.0), 1.35)
	if away < 9.0:
		cone = TOP - 6.0 * (1.0 - away / 9.0) - 1.0
	h = maxf(h, cone + h * 0.45)
	var d := beside_river(p)
	if d < 9.0 and away > 9.0:
		h -= 1.7 * smoothstep(8.5, 4.5, d)
	return h


func make() -> void:
	ground(_world.sand(), func(p: Vector2, h: float, n: Vector3) -> Color:
		var c: Color = ROCK[_rng.randi() % 4]
		if n.y > 0.8:
			c = c.lerp(Color("#a89a94"), 0.12 + 0.5 * smoothstep(-0.05, 0.3, _track.terrain.roll(p * 2.0)))      # ash that has settled
		c = c.lerp(Color("#7a4636"), smoothstep(0.55, 0.95, h / TOP) * 0.6)
		var d := beside_river(p)
		return c.lerp(Color("#b5401c"), smoothstep(9.5, 5.0, d) * 0.55))
	_lava()
	_crater()
	_falls()
	_cracks()
	_torches()
	_burning_trees()
	blaze(_fires)
	plume(_sparks, [Color.WHITE], {"hot": 1.0, "life": 3.6, "way": Vector3(2.2, 8.0, 0.8), "scatter": 2.6, "grow": 0.35})
	plume(_spouts, [Color.WHITE], {"hot": 1.0, "life": 1.7, "way": Vector3(0, 13.0, 0), "scatter": 1.5, "grow": 0.5, "weight": 9.5, "burst": 4.6})
	plume([[Vector3(CONE.x, TOP + 1.0, CONE.y), 3.6, 44]], [Color("#5d5358"), Color("#6e6468"), Color("#4b4348")], {"life": 9.0, "way": Vector3(9, 22, 4), "scatter": 5.0, "grow": 2.6})
	for k in 7:
		var b := PaperKit.Builder.new(k)
		Folds.lathe(b, Folds.I, [[0.0, -0.7], [0.7, -0.2], [0.8, 0.3], [0.0, 0.8]], [ROCK[0], Color("#ff7a2a"), ROCK[2]], 6, 0.2)
		var node := add(b, null, false)
		node.visible = false
		_bombs.append([node, Vector3.ZERO, Vector3.ZERO, 0.0, 1.0 + k * 0.9])


## The rivers, and the pool in the crater they come from.
func _lava() -> void:
	_lava_mat = ShaderMaterial.new()
	_lava_mat.shader = preload("res://shaders/lava.gdshader")
	_lava_mat.set_shader_parameter("crust", preload("res://assets/textures/relief_crust.png"))
	_world.materials.append(_lava_mat)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var banks := PaperKit.Builder.new(8)
	for r: Array in rivers():
		var line: Array = r[0]
		var floor_y: float = r[1]
		var pts: Array = []
		for k in line.size() - 1:
			var n := int((line[k + 1] as Vector2).distance_to(line[k]) / 2.0)
			for i in n:
				pts.append(Curve_point(line, k, float(i) / n))
		var rows: Array = []
		var run := 0.0
		var y := TOP - 2.0
		for i in pts.size():
			var p: Vector2 = pts[i]
			if i > 0:
				run += p.distance_to(pts[i - 1])
			if p.distance_to(CONE) < 7.0:
				continue
			var way: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var side := Vector2(-way.y, way.x)
			var low := _track.ground(p)
			for s: float in [-3.0, 3.0]:
				low = maxf(low, _track.ground(p + side * s) - 0.5)
			y = clampf(low + 0.55, floor_y, y)      # it never runs uphill
			var gap := y <= floor_y + 0.05
			var wide := lerpf(4.4, 5.6, smoothstep(10.0, 50.0, run)) if not gap else 15.0
			rows.append([p, side, wide, y, run])
			if _track.clearance(p) < 46.0:
				for go in 2:
					pools.append(Vector3(p.x, y - 0.1, p.y) + Vector3(side.x, 0, side.y) * _rng.randf_range(-0.7, 0.7) * wide)
			if int(run) % 14 < 2 and not gap:
				glow(Vector3(p.x, y + 1.5, p.y), 6.0, HOT, 2.2)
			elif gap and i % 6 == 0:
				glow(Vector3(p.x, y + 2.0, p.y), 9.0, HOT, 2.4)
			_shore(banks, p, side, wide, y, i)
			if gap and _track.clearance(p) < 60.0:
				_haze_rows.append([p, side, wide, y + 1.6, _haze_rows.is_empty() or (_haze_rows[-1][0] as Vector2).distance_to(p) > 6.0])
				if i % 2 == 0:
					_sparks.append([Vector3(p.x, y, p.y) + Vector3(side.x, 0, side.y) * _rng.randf_range(-9.0, 9.0), 0.13, 5])
				if i % 6 == 2 and _track.clearance(p) > 11.0:
					_spouts.append([Vector3(p.x, y - 0.2, p.y) + Vector3(side.x, 0, side.y) * _rng.randf_range(-6.0, 6.0), 0.42, 30, _rng.randf()])
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var c: Array = rows[i + 1]
			for k in 6:
				var u0 := k / 3.0 - 1.0
				var u1 := (k + 1) / 3.0 - 1.0
				for q: Array in [[a, u0], [c, u0], [c, u1], [a, u0], [c, u1], [a, u1]]:
					var e: Array = q[0]
					var p: Vector2 = e[0] + e[1] * float(e[2]) * float(q[1])
					_hot(st, Vector3(p.x, e[3], p.y), 0.32 + 0.42 * absf(q[1]) + (0.06 if e[3] <= floor_y + 0.05 else 0.0), Vector2(float(q[1]) * float(e[2]), e[4]))
	for k in 16:
		var a := TAU * k / 16.0
		var c := TAU * (k + 1) / 16.0
		for q: Vector2 in [Vector2.ZERO, Vector2(cos(a), sin(a)) * 8.4, Vector2(cos(c), sin(c)) * 8.4]:
			_hot(st, Vector3(CONE.x + q.x, TOP - 2.4, CONE.y + q.y), 0.18, q)
	for r: Array in rivers():      # plates of cooled crust, and stacks of black rock the magma parts round
		var line: Array = r[0]
		for k in 34:
			var p: Vector2 = (line[2] as Vector2).lerp(line[4], _rng.randf()) + (line[4] - line[2]).normalized().orthogonal() * _rng.randf_range(3.0, 12.0) * (1.0 if k % 2 else -1.0)
			var y := float(r[1])
			if _track.clearance(p) < 9.5 or _track.ground(p) > y - 0.4:
				continue
			var big := _rng.randf_range(0.8, 2.2)
			if k % 3:
				Folds.lathe(banks, Folds.at(p.x, y, p.y, k), [[big * 1.12, -0.2], [big * 1.08, 0.06], [big, 0.3], [big * 0.72, 0.42], [0.0, 0.48]], [GLOW, BLACK[0], BLACK[k % 3], BLACK[(k + 1) % 3]], 7, 0.16)
				for q in 4:
					var o := Vector2(big * 0.45, 0).rotated(q * 1.7 + k)
					Folds.lathe(banks, Folds.at(p.x + o.x, y + 0.25, p.y + o.y, q), [[big * 0.32, 0.0], [big * 0.26, 0.28 + 0.1 * q], [0.0, 0.36 + 0.1 * q]], [BLACK[q % 3], BLACK[2]], 5, 0.2)
			else:
				_columns(banks, Vector3(p.x, y - 0.4, p.y), 9, 0.42 + big * 0.1, 1.2 + big, k)
			if k % 4 == 0:
				_fires.append([Vector3(p.x, y + 0.4, p.y), 1.5, 2.4])
	add(banks, null, false)
	var node := node_of(st.commit(), _lava_mat)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _hot(st: SurfaceTool, at: Vector3, crust: float, uv: Vector2) -> void:
	st.set_color(Color(1, 1, 1, clampf(crust, 0.0, 1.0)))
	st.set_uv(uv)
	st.set_normal(Vector3.UP)
	st.add_vertex(at)


## Scorched slabs where the magma meets the land, still glowing at the foot, with a fire here and there.
func _shore(b: PaperKit.Builder, p: Vector2, side: Vector2, wide: float, y: float, i: int) -> void:
	var was := b.skin
	b.skin = PaperKit.ROCK
	for s: float in [-1.0, 1.0]:
		var far := 1.5
		while far < wide + 3.0 and _track.ground(p + side * s * far) < y - 0.05:
			far += 0.5
		var at := p + side * s * (far + _rng.randf_range(-0.2, 0.5))
		if far >= wide + 3.0 or _track.clearance(at) < 9.0:
			continue
		var big := _rng.randf_range(0.7, 1.5)
		Folds.lathe(b, Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.BACK, _rng.randf_range(-0.25, 0.25)), Vector3(at.x, y - 0.1, at.y)), [[big * 1.1, -0.3], [big, 0.14], [big * 0.85, 0.45], [big * 0.45, 0.62 + big * 0.3], [0.0, 0.7 + big * 0.34]], [GLOW, Color("#3d1f1a"), BLACK[i % 3], BLACK[(i + 1) % 3]], 6, 0.16)
		if (i + int(s)) % 7 == 0:
			_fires.append([Vector3(at.x, y + 0.45, at.y), _rng.randf_range(1.2, 1.9), _rng.randf_range(2.0, 3.4)])
		elif (i + int(s)) % 7 == 3:
			_steam.append([Vector3(at.x, y + 0.3, at.y), 0.5, 5])
	b.skin = was


## Six-sided columns of basalt packed together, tall in the middle, with their tops worn paler.
func _columns(b: PaperKit.Builder, foot: Vector3, n: int, r: float, h: float, seed_v: int, notch := false) -> void:
	var was := b.skin
	b.skin = PaperKit.ROCK
	for k in n:
		var a := k * 2.39996
		var far := sqrt(float(k)) * r * 1.02
		var tall := h * (1.0 - 0.55 * sqrt(float(k) / n)) * (0.85 + 0.3 * absf(sin(k * 5.1 + seed_v)))
		if notch and sin(a) > 0.0:
			tall *= 0.35
		var at := foot + Vector3(cos(a) * far * 1.25, 0, sin(a) * far)
		Folds.lathe(b, Transform3D(Basis(Vector3.BACK, 0.03 * sin(k + seed_v)), at), [[r * 0.62, 0.0], [r * 0.6, tall * 0.45], [r * 0.64, tall * 0.47], [r * 0.6, tall - 0.12], [r * 0.5, tall], [0.0, tall + 0.03]], [BLACK[k % 3], Color("#57494b"), BLACK[(k + 1) % 3], Color("#83767a"), Color("#74686b")], 6, 0.14)
	b.skin = was


## Magma pouring off a cliff of columns into a pool.
func _falls() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := PaperKit.Builder.new(11)
	for f: Array in [[Vector2(36, 26), 0.0], [Vector2(176, 50), 1.2], [Vector2(24, 176), PI], [Vector2(4, 104), 0.4], [Vector2(120, 230), PI], [Vector2(-90, 76), 1.5]]:
		var p: Vector2 = f[0]
		if _track.clearance(p) < 14.0:
			continue
		var y := _track.ground(p)
		for k in 8:
			y = maxf(y, _track.ground(p + Vector2(3.4, 0).rotated(k * TAU / 8.0)))
		y += 0.12
		var xf := Transform3D(Basis(Vector3.UP, f[1]), Vector3(p.x, y, p.y))
		for k in 5:
			_columns(b, xf * Vector3(-4.6 + k * 2.3, -2.0, -4.6 - 0.8 * cos((k - 2) * 1.1)), 12, 0.95, 9.0 - 1.4 * absf(k - 2.0) if k != 2 else 6.6, k * 7)
		for k in 18:
			var a := TAU * k / 18.0
			var c := TAU * (k + 1) / 18.0
			for q: Array in [[0.0, 0.0], [a, 3.9 + 0.5 * sin(a * 3.0)], [c, 3.9 + 0.5 * sin(c * 3.0)]]:
				_hot(st, xf * Vector3(cos(q[0]) * q[1], 0, sin(q[0]) * q[1]), 0.2 if q[1] == 0.0 else 0.8, Vector2(cos(q[0]), sin(q[0])) * q[1])
			var big := 0.6 + 0.3 * absf(sin(k * 2.7))
			Folds.lathe(b, xf * Folds.at(cos(a) * 4.2, -0.4, sin(a) * 4.2, k), [[big * 1.2, 0.0], [big, 0.5], [big * 0.5, 0.8 + big * 0.4], [0.0, 0.9 + big * 0.4]], [GLOW, BLACK[k % 3], BLACK[(k + 1) % 3]], 6, 0.16)
		var steps := [Vector3(0, 4.9, -5.2), Vector3(0, 5.0, -3.7), Vector3(0, 4.5, -3.1), Vector3(0, 2.6, -2.7), Vector3(0, 0.05, -2.4)]
		var run := 0.0
		for k in steps.size() - 1:
			var long: float = (steps[k] as Vector3).distance_to(steps[k + 1])
			for u: float in [-1.0, 0.0]:
				for q: Array in [[k, u], [k, u + 1.0], [k + 1, u + 1.0], [k, u], [k + 1, u + 1.0], [k + 1, u]]:
					var w := 1.0 + 0.14 * int(q[0])
					_hot(st, xf * (steps[q[0]] + Vector3(q[1] * w, 0, -0.35 * absf(q[1]))), 0.12 + 0.5 * absf(q[1]), Vector2(q[1] * w * 1.6, (run + (long if q[0] > k else 0.0)) * 0.7 + p.x))
			run += long
		for k in 3:
			_fires.append([xf * Vector3(cos(k * 2.0 + 0.5) * 4.3, 0.5, sin(k * 2.0 + 0.5) * 4.3), 1.5, 2.6])
		_steam.append([xf * Vector3(0, 0.3, -2.0), 0.9, 8])
		_sparks.append([xf * Vector3.ZERO, 0.12, 8])
		glow(xf * Vector3(0, 2.0, 0), 8.0, HOT, 2.2)
		_shut.append([p, 8.0])
	add(b)
	var node := node_of(st.commit(), _lava_mat)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Splits in the ground with fire at the bottom of them.
func _cracks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := 0
	for tries in 400:
		if made >= 34:
			break
		var p := _track.pts[_rng.randi() % _track.pts.size()] + Vector2(_rng.randf_range(11.0, 26.0), 0).rotated(_rng.randf() * TAU)
		if _track.clearance(p) < 10.0 or CAMPS.any(func(c: Vector2) -> bool: return c.distance_to(p) < 13.0) or beside_river(p) < 12.0 or _track.terrain.in_gorge(p):
			continue
		made += 1
		var a := _rng.randf() * TAU
		_split(st, p, a, _rng.randf_range(0.5, 0.8), 8)
		_split(st, p, a + PI + _rng.randf_range(-0.5, 0.5), _rng.randf_range(0.4, 0.7), 6)
		_split(st, p, a + _rng.randf_range(1.0, 2.0), 0.4, 5)
		glow(Vector3(p.x, _track.ground(p) + 0.8, p.y), 3.2, HOT, 2.0)
		if made % 3 == 0:
			_fires.append([Vector3(p.x, _track.ground(p), p.y), 1.3, 2.2])
		elif made % 3 == 1:
			_steam.append([Vector3(p.x, _track.ground(p), p.y), 0.5, 6])
		_shut.append([p, 1.6])
	made = 0
	for tries in 900:      # and dark ones, long cold
		if made >= 110:
			break
		var p := _track.pts[_rng.randi() % _track.pts.size()] + Vector2(_rng.randf_range(9.0, 30.0), 0).rotated(_rng.randf() * TAU)
		if _track.clearance(p) < 9.5 or CAMPS.any(func(c: Vector2) -> bool: return c.distance_to(p) < 13.0) or beside_river(p) < 9.0 or _track.terrain.in_gorge(p):
			continue
		made += 1
		var a := _rng.randf() * TAU
		for k in 3:
			_split(st, p, a + k * 2.1 + _rng.randf_range(-0.4, 0.4), _rng.randf_range(0.16, 0.3), 7, 1.1)
	var node := node_of(st.commit(), _lava_mat)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _split(st: SurfaceTool, p: Vector2, a: float, wide: float, n: int, cold := 0.0) -> void:
	var last := [p, Vector2(cos(a), sin(a)).orthogonal() * wide]
	for k in n:
		a += _rng.randf_range(-0.6, 0.6)
		var q: Vector2 = last[0] + Vector2(cos(a), sin(a)) * 1.1
		if _track.clearance(q) < 8.4:
			return
		var next := [q, Vector2(cos(a), sin(a)).orthogonal() * wide * (1.0 - float(k + 1) / n) * _rng.randf_range(0.7, 1.2)]
		for u: float in [-1.0, 0.0]:
			for c: Array in [[last, u], [next, u], [next, u + 1.0], [last, u], [next, u + 1.0], [last, u + 1.0]]:
				var at: Vector2 = c[0][0] + c[0][1] * float(c[1])
				_hot(st, Vector3(at.x, _track.ground(at) + 0.09, at.y), cold if c[1] == 0.0 else 1.1, at * 0.8)
		last = next


## Iron fire-baskets each side of every take-off and landing.
func _torches() -> void:
	var b := PaperKit.Builder.new(12)
	var iron := Color("#3a3234")
	for jump: Dictionary in _track.jumps:
		for off: float in [-0.8, -9.0, float(jump.gap) + 2.0]:
			var i := _track.index_at(jump.lip + off)
			for s: float in [-1.0, 1.0]:
				var p := _track.pts[i] + _track.nrm[i] * s * (Track.WIDTH * 0.5 + 1.7)
				var top := maxf(_track.deck(jump.lip + off), _track.ground(p)) + 1.0
				var foot := minf(_track.ground(p), top - 1.2) - 0.4
				b.box(Vector3(p.x, (top + foot) * 0.5, p.y), Vector3(0.34, top - foot, 0.34), Folds.I, iron)
				var at := Folds.at(p.x, top, p.y)
				Folds.lathe(b, at, [[0.3, -0.35], [0.75, 0.0], [0.95, 0.5], [0.82, 0.5], [0.5, 0.15], [0.0, 0.12]], [iron, Color("#4d4244"), Color("#6a5a55"), Color("#2a2224"), GLOW], 8, 0.14)
				for k in 8:
					b.box(Vector3(cos(k * TAU / 8.0) * 0.92, 0.62, sin(k * TAU / 8.0) * 0.92), Vector3(0.1, 0.42, 0.1), at, Color("#57494b"))
				_fires.append([Vector3(p.x, top + 0.2, p.y), 1.9, 3.6 if off != -0.8 else 5.0])
				_sparks.append([Vector3(p.x, top + 1.0, p.y), 0.1, 4])
				glow(Vector3(p.x, top + 1.2, p.y), 4.5, HOT, 2.2)
	add(b)


func _burning_trees() -> void:
	var made := 0
	for tries in 400:
		if made >= 16:
			break
		var i := _rng.randi() % _track.pts.size()
		var p := _track.pts[i] + _track.nrm[i] * _rng.randf_range(11.0, 20.0) * (1.0 if tries % 2 else -1.0)
		if _track.clearance(p) < 10.5 or beside_river(p) < 11.0 or _shut.any(func(q): return (q[0] as Vector2).distance_to(p) < float(q[1]) + 3.0):
			continue
		var y := _track.ground(p) - 0.1
		var node := node_of(_burnt(made % 2))
		var turn := Basis(Vector3.UP, made * 1.9).scaled(Vector3.ONE * 1.25)
		node.transform = Transform3D(turn, Vector3(p.x, y, p.y))
		add_child(node)
		for f: Array in [[Vector3(0.2, 2.2, 0), 1.3, 2.4], [Vector3(0.2, 4.2, 0), 1.1, 2.3], [Vector3(1.1, 3.0, 0.4), 0.8, 1.5], [Vector3(-0.9, 3.6, -0.5), 0.8, 1.5], [Vector3(0, 0, 0.3), 1.6, 1.7]]:
			_fires.append([node.transform * (f[0] as Vector3), f[1], f[2]])
		_sparks.append([Vector3(p.x, y + 4.0, p.y), 0.1, 5])
		glow(Vector3(p.x, y + 3.0, p.y), 5.5, HOT, 2.0)
		_shut.append([p, 3.0])
		made += 1


static func Curve_point(line: Array, k: int, t: float) -> Vector2:
	var a: Vector2 = line[maxi(k - 1, 0)]
	var b: Vector2 = line[k]
	var c: Vector2 = line[k + 1]
	var d: Vector2 = line[mini(k + 2, line.size() - 1)]
	return b.cubic_interpolate(c, a, d, t) if k > 0 and k < 2 else b.lerp(c, t)


func _crater() -> void:
	var b := PaperKit.Builder.new(9)
	for k in 18:      # broken teeth of rock round the rim
		var a := TAU * k / 18.0
		var p := CONE + Vector2(cos(a), sin(a)) * 9.6
		if beside_river(p) < 5.0:
			continue
		var y := _track.ground(p)
		Folds.lathe(b, Transform3D(Basis(Vector3.UP, a * 3.0) * Basis(Vector3.BACK, 0.15 * sin(k * 2.0)), Vector3(p.x, y - 1.0, p.y)), [[2.0, 0.0], [1.6, 1.8], [0.7, 3.2 + sin(k * 3.0)], [0.0, 3.6 + sin(k * 3.0)]], [ROCK[k % 4], ROCK[(k + 1) % 4], Color("#8a3f2a")], 5, 0.16)
	add(b)
	glow(Vector3(CONE.x, TOP + 4.0, CONE.y), 26.0, HOT, 2.0)


func biomes() -> Array:
	return [
		{"tall": ["burnt0", "spike0", "burnt1"], "low": ["cinder0", "ropes0", "ember0", "shard", "log", "scrub", "cinder1", "fern"], "open": 0.06},
		{"tall": ["pipes0", "spike1", "pipes1"], "low": ["shard", "ropes1", "ember1", "cinder0", "crystal", "ropes0"], "open": 0.04},
		{"tall": ["burnt1", "burnt0"], "low": ["scrub", "log", "fern", "cinder0", "bones", "cinder2", "ropes1", "scrub"], "open": 0.0},
	]


func biome_at(p: Vector2) -> Variant:
	if beside_river(p) < 8.0 or p.distance_to(CONE) < 14.0:
		return {}
	return {"tall": ["pipes1", "spike1"], "low": ["shard", "ember0", "ropes0", "ember1", "ropes1"], "open": 0.1} if beside_river(p) < 15.0 else null


func library(lib: Dictionary) -> void:
	for k in 3:
		lib["cinder%d" % k] = Folds.heap(300 + k, 0.7 + 0.4 * k, 0.5 + 0.3 * k, ROCK)
	for k in 2:
		lib["burnt%d" % k] = _burnt(k)
		var s := PaperKit.Builder.new(k)
		for q in 4:      # leaning spines of black glass
			var a := q * 1.7
			Folds.lathe(s, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12 + 0.12 * q), Vector3(cos(a) * 0.6 * minf(q, 1), -0.2, sin(a) * 0.6 * minf(q, 1))), [[0.8 - q * 0.12, 0.0], [0.62 - q * 0.1, 1.6 + k], [0.0, 3.6 + k * 1.4 - q * 0.6]], [ROCK[q % 4], Color("#6b5d66")], 5, 0.18)
		lib["spike%d" % k] = s.mesh()
		# A boulder split by the heat, still alight inside, with chips of it lying round.
		var e := PaperKit.Builder.new(10 + k)
		Folds.hewn(e, 340 + k * 7, Vector3(0.95, 0.85 + 0.25 * k, 0.85), [-0.32, 0.12, 0.55, 0.95, 1.30, PI * 0.5], [ROCK[2]], [BLACK[0], BLACK[1], BLACK[2]], PaperKit.ROCK, 9, 0.05)
		for q in 5:
			var a := q * 1.35 + k
			e.box(Vector3.ZERO, Vector3(0.24, 0.16, 0.30) * (0.7 + 0.2 * (q % 3)), Transform3D(Basis.from_euler(Vector3(0.3 * q, a, 0.2)), Vector3(cos(a), 0.05, sin(a)) * Vector3(1.25, 1.0, 1.15)), BLACK[q % 3])
		lib["ember%d" % k] = e.mesh()
		var pi := PaperKit.Builder.new(20 + k)
		_columns(pi, Vector3(0, -0.3, 0), 13 + k * 5, 0.62, 3.2 + k * 1.4, k * 5)
		lib["pipes%d" % k] = pi.mesh()
		var ro := PaperKit.Builder.new(24 + k)
		for q in 5:      # lava set in folds like rope
			var arc := 1.5 - q * 0.26
			var prev := Vector3.ZERO
			for i in 9:
				var a := PI * i / 8.0
				var at := Vector3(cos(a) * arc, 0.10 + 0.05 * q, sin(a) * arc * 0.75 + q * 0.16 + 0.06 * sin(i * 2.0 + q + k))
				if i > 0:
					Folds.bar(ro, prev, at, 0.17, 0.17, [BLACK[q % 3], BLACK[(q + 1) % 3], BLACK[1]], 6, false)
				prev = at
		lib["ropes%d" % k] = ro.mesh()
	var lo := PaperKit.Builder.new(28)
	var char_ := [Color("#2b2426"), Color("#3d3331"), Color("#4a3c37")]
	Folds.bar(lo, Vector3(-1.5, 0.26, 0), Vector3(1.4, 0.34, 0.3), 0.30, 0.22, char_, 8)
	for q in 4:
		Folds.bar(lo, Vector3(-0.8 + q * 0.55, 0.4, 0.1), Vector3(-0.6 + q * 0.6, 0.75 + 0.1 * (q % 2), 0.55 if q % 2 else -0.4), 0.09, 0.03, char_, 5)
	for q in 5:
		lo.box(Vector3(-1.1 + q * 0.5, 0.53 + 0.01 * q, 0.05 + 0.04 * q), Vector3(0.22, 0.05, 0.12), Folds.at(0, 0, 0, 0.0), Color("#ff6a1e"), Color(-1, 0, 0), true)
	lib["log"] = lo.mesh()
	var fe := PaperKit.Builder.new(29)
	Folds.fronds(fe, Folds.I, 29, 9, 1.1, 0.26, 0.6, [Color("#7d6a34"), Color("#8f5e30"), Color("#5e5d36")])
	lib["fern"] = fe.mesh()
	var sh := PaperKit.Builder.new(30)
	for q in 9:
		var a := q * 1.3
		Folds.lathe(sh, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5), Vector3(cos(a) * 0.3, 0, sin(a) * 0.3)), [[0.24, -0.1], [0.2, 0.6], [0.0, 1.1 + 0.2 * (q % 2)]], [Color("#2e2830"), Color("#74667a")], 4, 0.2)
	lib["shard"] = sh.mesh()
	var cr := PaperKit.Builder.new(31)
	for q in 5:
		var a := q * 1.4
		Folds.lathe(cr, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35), Vector3(cos(a) * 0.25, 0, sin(a) * 0.25)), [[0.2, -0.1], [0.24, 0.8], [0.0, 1.25 + 0.2 * (q % 3)]], [Color("#d8482e"), Color("#ff9a4e")], 5, 0.2)
	lib["crystal"] = cr.mesh()
	lib["scrub"] = Folds.clump(32, 0.7, 0.5, [Color("#7a6a3a"), Color("#8a5a34"), Color("#5f5a38")])
	var bo := PaperKit.Builder.new(33)
	bo.box(Vector3(0, 0.45, 1.1), Vector3(0.7, 0.6, 1.0), Folds.I, Color("#d8cbb4"))
	bo.box(Vector3(0, 0.32, 1.75), Vector3(0.5, 0.35, 0.5), Folds.I, Color("#d8cbb4"))
	for x: float in [-0.2, 0.2]:
		bo.box(Vector3(x, 0.55, 1.55), Vector3(0.18, 0.2, 0.2), Folds.I, Color("#2e2830"))
		Folds.strut(bo, Vector3(x * 1.5, 0.65, 0.9), Vector3(x * 4.2, 1.0, 1.3), 0.13, Color("#c4b69c"))
	for q in 5:
		for s: float in [-1.0, 1.0]:
			Folds.strut(bo, Vector3(0, 0.75, 0.3 - q * 0.42), Vector3(s * 0.6, 0.5, 0.25 - q * 0.42), 0.09, Color("#d8cbb4"))
			Folds.strut(bo, Vector3(s * 0.6, 0.5, 0.25 - q * 0.42), Vector3(s * 0.45, 0.0, 0.25 - q * 0.42), 0.09, Color("#c4b69c"))
	lib["bones"] = bo.mesh()


func _burnt(k: int) -> Mesh:
	var b := PaperKit.Builder.new(40 + k)
	b.skin = PaperKit.BARK
	var bark := [Color("#2f2829"), Color("#453a38")]
	Folds.bar(b, Vector3.ZERO, Vector3(0.3, 2.4, 0.1), 0.34, 0.22, bark, 6, false)
	Folds.bar(b, Vector3(0.3, 2.4, 0.1), Vector3(0.1, 4.6 + k, -0.2), 0.22, 0.07, bark, 5, false)
	for q in 7:
		var a := q * 2.1 + k
		var y := 1.8 + q * 0.42
		var from := Vector3(0.25, y, 0)
		var to := from + Vector3(cos(a), 0.7, sin(a)) * (1.7 - q * 0.14)
		Folds.bar(b, from, to, 0.11, 0.05, bark, 4, false)
		Folds.bar(b, from.lerp(to, 0.6), from.lerp(to, 0.6) + Vector3(cos(a + 1.0), 0.9, sin(a + 1.0)) * 0.7, 0.06, 0.02, bark, 4, false)
		Folds.bar(b, from.lerp(to, 0.8), from.lerp(to, 0.8) + Vector3(cos(a - 0.9), 0.6, sin(a - 0.9)) * 0.55, 0.05, 0.015, bark, 4, false)
	for q in 5:      # roots
		var a := q * 1.3 + k
		Folds.bar(b, Vector3(cos(a) * 0.15, 0.35, sin(a) * 0.15), Vector3(cos(a) * 0.95, -0.12, sin(a) * 0.95), 0.17, 0.06, bark, 5, false)
	return b.mesh()


func dress() -> void:
	for q: Array in _shut:
		keep(q[0], q[1])
	put(_lab(), Vector2(20, -14), 0.0, 5.0, 0.7)
	put(_lab(), Vector2(150, 156), 2.4, 5.0, 0.7)
	put(_camp(), CAMPS[0], 0.3, 4.5, 0.6)
	put(_camp(), CAMPS[1], 2.0, 4.5, 0.6)
	put(_camp(), CAMPS[2], -1.5, 4.5, 0.6)
	for k in 9:
		var at: Vector2 = [Vector2(4, 12), Vector2(134, -12), Vector2(190, 122), Vector2(120, 192), Vector2(-4, 220), Vector2(-92, 134), Vector2(-46, 84), Vector2(2, 74), Vector2(-76, 22)][k]
		put(_probe(), at, k * 1.3, 1.6, 0.5)
	for s: Array in [[Vector2(50, -11), 0.0], [Vector2(72, 11), 2.6], [Vector2(198, 56), -1.4], [Vector2(118, 194), 0.2], [Vector2(2, 86), 1.4], [Vector2(-90, 146), PI * 0.5]]:
		put(_warning(), s[0], s[1], 1.4, 0.5)
	_jets.clear()
	for p: Vector2 in [Vector2(-26, 30), Vector2(20, 60), Vector2(150, 40), Vector2(194, 134), Vector2(30, 170), Vector2(-40, 128), Vector2(128, 152), Vector2(4, 118), Vector2(-20, 13), Vector2(8, -13), Vector2(122, 13), Vector2(226, 62), Vector2(192, 100), Vector2(178, 212), Vector2(20, 220), Vector2(-62, 204), Vector2(-92, 108), Vector2(0, 90), Vector2(-46, 82), Vector2(-76, 42)]:
		_vent(p)
	if _jet_node:
		_jet_node.queue_free()
	_jet_node = plume(_steam + _jets, [Color("#d8cec4"), Color("#c4b8b0"), Color("#e6ddd2")], {"life": 3.4, "way": Vector3(1.8, 8.5, 0.6), "scatter": 0.7, "grow": 3.0})
	over_road(_ribs(), -37, 64)
	over_road(_ribs(), -60, 181)
	put(_truck(), Vector2(34, -13), 1.2, 3.0, 0.6)
	put(_truck(), Vector2(-78, 64), 0.4, 3.0, 0.6)
	_shimmer()
	trackside([[128, -10, 0.0], [226, 132, -PI * 0.5]], [[56, 10, PI, 3, -4.4, 0.0], [130, 12, PI, 3, 4.0, 0.0], [130, 194, 0.0, 3, 4.0, 0.0]])


## Hot air over the rivers where the road leaps them. It redraws what is behind it, so only on High.
func _shimmer() -> void:
	if _haze:
		_haze.queue_free()
		_haze = null
	if scenery.quality != "high":
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _haze_rows.size() - 1:
		var a: Array = _haze_rows[i]
		var c: Array = _haze_rows[i + 1]
		if c[4]:
			continue
		for k in 4:
			var u0 := k / 2.0 - 1.0
			for q: Array in [[a, u0], [c, u0], [c, u0 + 0.5], [a, u0], [c, u0 + 0.5], [a, u0 + 0.5]]:
				var p: Vector2 = q[0][0] + q[0][1] * float(q[0][2]) * 1.25 * float(q[1])
				_hot(st, Vector3(p.x, maxf(q[0][3], _track.ground(p) + 0.6), p.y), 1.0 - absf(q[1]), p)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/haze.gdshader")
	m.render_priority = -20      # before anything else that is see-through
	_haze = node_of(st.commit(), m)
	_haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_haze)


## A steaming hole in crusts of sulphur, with smaller ones round it.
func _vent(p: Vector2) -> void:
	var b := PaperKit.Builder.new(52 + int(p.x))
	var sulphur := [Color("#c9a63a"), Color("#e6cf6a"), Color("#d8b848")]
	for k in 4:
		var o := Vector2(0, 0) if k == 0 else Vector2(1.9 + 0.3 * k, 0).rotated(k * 2.1 + p.x)
		var r := 1.0 if k == 0 else 0.4 + 0.08 * k
		Folds.lathe(b, Folds.at(o.x, 0, o.y, k), [[2.2 * r, -0.3], [1.9 * r, 0.16], [1.5 * r, 0.5 * r + 0.1], [1.15 * r, 1.0 * r], [0.8 * r, 1.35 * r], [0.58 * r, 1.3 * r], [0.45 * r, 0.6 * r], [0.0, 0.5 * r]], [BLACK[1], ROCK[1], sulphur[0], sulphur[1], sulphur[2], Color("#8a5a2a"), Color("#1e1618")], 11, 0.12)
	for k in 14:
		var a := k * 2.4
		var far := 1.7 + 0.13 * k
		Folds.lathe(b, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.4), Vector3(cos(a) * far, -0.05, sin(a) * far)), [[0.17, 0.0], [0.13, 0.3], [0.0, 0.5]], [sulphur[k % 3], sulphur[1]], 4, 0.2)
	if not put(b.mesh(), p, 0.0, 2.6, 0.5):
		return
	var y := _track.ground(p)
	_jets.append([Vector3(p.x, y + 0.9, p.y), 0.62, 12])
	for k in [1, 2]:
		var o := Vector2(1.9 + 0.3 * k, 0).rotated(k * 2.1 + p.x)
		_jets.append([Vector3(p.x + o.x, y + 0.4, p.y + o.y), 0.36, 6])


## The watchers' station: a hut on legs with a dish, an aerial and a needle drawing the mountain's mood.
func _lab() -> Mesh:
	var b := PaperKit.Builder.new(53)
	b.skin = PaperKit.TIN
	var pale := Color("#d8ccc0")
	for x: float in [-2.6, 2.6]:
		for z: float in [-1.5, 1.5]:
			b.box(Vector3(x, 0.5, z), Vector3(0.25, 1.6, 0.25), Folds.I, Color("#5d6873"))
	b.box(Vector3(0, 1.25, 0), Vector3(6.4, 0.2, 4.2), Folds.I, Color("#8a8f94"))
	b.box(Vector3(-0.3, 2.5, -0.3), Vector3(5.2, 2.4, 3.2), Folds.I, Color("#e0641e"), pale)
	b.box(Vector3(-0.3, 3.0, -0.3), Vector3(5.24, 0.4, 3.24), Folds.I, pale)
	for x: float in [-1.7, 1.3]:
		Folds.window(b, Folds.at(x, 2.5, 1.3), 1.3, 0.9, pale)
	Folds.door(b, Folds.at(-0.2, 1.35, 1.3), 0.9, 1.8, Color("#5d6873"), pale)
	for k in 4:
		b.box(Vector3(-0.2, 1.1 - k * 0.3, 2.3 + k * 0.35), Vector3(1.3, 0.12, 0.4), Folds.I, Color("#8a8f94"))
	var dish := Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(-1.6, 4.4, -0.4))
	Folds.lathe(b, dish * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), [[0.2, 0.0], [0.8, 0.2], [1.2, 0.55]], [pale, pale.darkened(0.08)], 12, 0.08)
	Folds.strut(b, Vector3(1.6, 3.7, -0.8), Vector3(1.6, 8.0, -0.8), 0.12, Color("#c9ced2"))
	for k in 4:
		b.box(Vector3(1.6, 5.4 + k * 0.7, -0.8), Vector3(1.4 - k * 0.25, 0.07, 0.07), Folds.I, Color("#c9ced2"))
	b.box(Vector3(1.6, 8.1, -0.8), Vector3(0.3, 0.3, 0.3), Folds.I, Color("#ff4a30"), Color(-1, 0, 0), true)
	return b.mesh()


## A field camp: two domed tents, a worktable under a lamp, crates, gas bottles and a flag.
func _camp() -> Mesh:
	var b := PaperKit.Builder.new(57)
	var orange := Color("#e0641e")
	var pale := Color("#e6dccf")
	for t: Array in [[-2.4, 0.4, 0.3, orange], [1.5, -1.5, -0.5, Color("#d8a02c")]]:
		var at := Folds.at(t[0], 0.0, t[1], t[2])
		b.skin = PaperKit.CANVAS
		Folds.lathe(b, at, [[1.75, -0.1], [1.7, 0.35], [1.4, 1.0], [0.8, 1.5], [0.0, 1.7]], [(t[3] as Color).darkened(0.2), t[3], t[3], (t[3] as Color).lightened(0.15)], 12, 0.12)
		b.skin = PaperKit.CARD
		for k in 6:
			var a := PI * k / 6.0
			Folds.strut(b, at * Vector3(cos(a) * 1.42, 1.02, sin(a) * 1.42), at * Vector3(0, 1.74, 0), 0.07, pale)
			Folds.strut(b, at * Vector3(-cos(a) * 1.42, 1.02, -sin(a) * 1.42), at * Vector3(0, 1.74, 0), 0.07, pale)
		b.box(Vector3(0, 0.55, 1.62), Vector3(0.9, 1.1, 0.14), at, Color("#2e2830"))
		b.box(Vector3(0.52, 0.55, 1.68), Vector3(0.14, 1.15, 0.14), at, pale)
		b.box(Vector3(-0.52, 0.55, 1.68), Vector3(0.14, 1.15, 0.14), at, pale)
	b.skin = PaperKit.PLANKS
	b.box(Vector3(1.6, 0.82, 1.6), Vector3(1.9, 0.08, 0.9), Folds.I, Color("#a98a63"))
	b.skin = PaperKit.CARD
	for x: float in [0.75, 2.45]:
		for z: float in [1.25, 1.95]:
			b.box(Vector3(x, 0.4, z), Vector3(0.08, 0.84, 0.08), Folds.I, Color("#5d6873"))
	b.box(Vector3(1.2, 1.0, 1.55), Vector3(0.5, 0.3, 0.36), Folds.I, Color("#5d6873"), Color("#39434d"))
	b.box(Vector3(1.2, 1.02, 1.74), Vector3(0.4, 0.2, 0.02), Folds.I, Color("#8ff0c0"), Color(-1, 0, 0), true)
	b.box(Vector3(2.0, 0.88, 1.6), Vector3(0.6, 0.02, 0.5), Folds.at(0, 0, 0, 0.0), pale)
	b.box(Vector3(2.75, 1.2, 1.6), Vector3(0.09, 2.4, 0.09), Folds.I, Color("#5d6873"))
	b.box(Vector3(2.45, 2.35, 1.6), Vector3(0.62, 0.12, 0.26), Folds.I, Color("#ffe9b8"), Color(-1, 0, 0), true)
	for k in 5:
		Folds.block(b, Folds.at(-0.4 + (k % 3) * 0.75, 0.3 + (0.6 if k > 2 else 0.0), 2.5, 0.1 * k), Vector3(0.68, 0.56, 0.6), [Color("#8a6a48"), Color("#5f7a5a"), Color("#d8ccc0")][k % 3], k)
	for k in 3:
		Folds.lathe(b, Folds.at(-3.6 + k * 0.42, 0, 2.2), [[0.18, 0.0], [0.18, 0.95], [0.1, 1.1], [0.05, 1.25], [0.0, 1.25]], [[Color("#c8372a"), Color("#d8ccc0"), Color("#3f7fae")][k], Color("#c9ced2")], 8, 0.08)
	b.box(Vector3(-4.2, 1.6, 0.4), Vector3(0.09, 3.4, 0.09), Folds.I, pale)
	b.skin = PaperKit.CANVAS
	b.box(Vector3(-3.65, 3.0, 0.4), Vector3(1.0, 0.6, 0.04), Folds.I, orange)
	b.skin = PaperKit.CARD
	return b.mesh()


## A measuring station: a box and a solar panel on three legs, with a whirling-cup wind gauge.
func _probe() -> Mesh:
	var b := PaperKit.Builder.new(58)
	var steel := Color("#c9ced2")
	for k in 3:
		var a := TAU * k / 3.0
		Folds.strut(b, Vector3(cos(a) * 0.9, -0.1, sin(a) * 0.9), Vector3(0, 1.5, 0), 0.09, steel)
		b.box(Vector3(cos(a) * 0.9, 0.02, sin(a) * 0.9), Vector3(0.28, 0.08, 0.28), Folds.I, Color("#5d6873"))
	b.box(Vector3(0, 1.6, 0), Vector3(0.7, 0.55, 0.5), Folds.I, Color("#e0641e"), Color("#e6dccf"))
	b.box(Vector3(0, 1.62, 0.26), Vector3(0.4, 0.26, 0.03), Folds.I, Color("#8ff0c0"), Color(-1, 0, 0), true)
	var panel := Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 2.25, -0.25))
	b.box(Vector3.ZERO, Vector3(1.5, 0.07, 1.0), panel, steel)
	for k in 6:
		b.box(Vector3(-0.48 + (k % 3) * 0.48, 0.05, -0.23 + 0.46 * int(k / 3.0)), Vector3(0.43, 0.04, 0.41), panel, Color("#2c4a78"))
	b.box(Vector3(0.3, 2.6, 0.1), Vector3(0.05, 1.6, 0.05), Folds.I, steel)
	for k in 3:
		var a := TAU * k / 3.0
		Folds.strut(b, Vector3(0.3, 3.4, 0.1), Vector3(0.3 + cos(a) * 0.4, 3.4, 0.1 + sin(a) * 0.4), 0.04, steel)
		b.box(Vector3(0.3 + cos(a) * 0.42, 3.4, 0.1 + sin(a) * 0.42), Vector3(0.16, 0.16, 0.16), Folds.I, Color("#c8372a"))
	return b.mesh()


func _warning() -> Mesh:
	var b := PaperKit.Builder.new(54)
	b.box(Vector3(0, 1.0, 0), Vector3(0.16, 2.2, 0.16), Folds.I, Color("#5d6873"))
	for z: float in [0.1, -0.1]:
		for q: Array in [[1.15, Color("#26242a"), 0.0], [0.95, Color("#f2b52c"), 0.03]]:
			var c := PaperKit.lin(q[1])
			var f := signf(z)
			b.tri3(Vector3(-q[0], 1.95 - q[0] * 0.5, z + q[2] * f), Vector3(q[0], 1.95 - q[0] * 0.5, z + q[2] * f), Vector3(0, 1.95 + q[0] * 1.1, z + q[2] * f), Vector3(0, 0, f), c, c, c)
		b.box(Vector3(0, 2.15, z * 1.5), Vector3(0.18, 0.7, 0.03), Folds.I, Color("#26242a"))
		b.box(Vector3(0, 1.66, z * 1.5), Vector3(0.18, 0.18, 0.03), Folds.I, Color("#26242a"))
	return b.mesh()


## Huge black ribs of rock arching over the road.
func _ribs() -> Mesh:
	var b := PaperKit.Builder.new(55)
	for r in 3:
		var z := -5.0 + r * 5.0
		var last := Vector3.ZERO
		for k in 11:
			var a := PI * k / 10.0
			var p := Vector3(-cos(a) * (9.4 + 0.5 * sin(r * 2.0)), -0.6 + sin(a) * (8.6 + r % 2), z + 0.6 * sin(a * 3.0 + r))
			if k > 0:
				var fat := 0.95 - 0.35 * sin(a)
				Folds.bar(b, last, p, fat, fat * 0.96, [ROCK[k % 4], ROCK[(k + 1) % 4], ROCK[2]], 6, false)
				if k % 3 == 1:
					Folds.lathe(b, Transform3D(Basis(Vector3.BACK, a - PI * 0.5), p), [[0.35, 0.3], [0.0, 1.9]], [Color("#6b5d66")], 4, 0.2)
			last = p
		b.box(Vector3(0, 8.0 + r % 2, z), Vector3(0.7, 0.3, 0.5), Folds.I, Color("#ff8a2e"), Color(-1, 0, 0), true)
	return b.mesh()


## The watchers' six-wheeled truck.
func _truck() -> Mesh:
	var b := PaperKit.Builder.new(56)
	b.wear = 0.6
	var paint := Color("#d8ccc0")
	b.box(Vector3(0, 1.0, 0), Vector3(1.9, 0.3, 5.0), Folds.I, Color("#33302f"))
	b.box(Vector3(0, 1.9, -0.8), Vector3(2.1, 1.6, 3.3), Folds.I, Color("#e0641e"), paint)
	b.box(Vector3(0, 1.8, 1.6), Vector3(2.0, 1.4, 1.4), Folds.I, paint)
	b.box(Vector3(0, 2.05, 2.32), Vector3(1.7, 0.6, 0.06), Folds.I, Color("#33465a"))
	b.box(Vector3(0, 1.3, 2.5), Vector3(1.9, 0.6, 0.6), Folds.I, paint)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 1.02, 2.05, 1.7), Vector3(0.05, 0.55, 0.8), Folds.I, Color("#33465a"))
		for z: float in [-1.8, -0.6, 1.8]:
			ArenaKit.wheel(b, Vector3(s * 1.0, 0.62, z), 0.62, 0.42)
		b.box(Vector3(s * 0.7, 1.35, 2.82), Vector3(0.28, 0.28, 0.05), Folds.I, Color("#ffe9b8"), Color(-1, 0, 0), true)
	for k in 3:
		b.box(Vector3(-0.6 + k * 0.6, 2.85, -0.8), Vector3(0.45, 0.35, 1.6), Folds.I, [Color("#8a6a48"), Color("#5f7a5a"), Color("#5d6873")][k])
	return b.mesh()


func loops(_kit_sfx: Sfx) -> Array:
	return [["rumble", Sfx.loop("volcano")]]


func move(delta: float, car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for q: Array in _bombs:
		var node: MeshInstance3D = q[0]
		if q[4] > 0.0:
			q[4] -= delta
			node.visible = false
			if q[4] <= 0.0:
				q[3] = 0.0
				q[1] = Vector3(CONE.x, TOP, CONE.y)
				var a := _rng.randf() * TAU
				q[2] = Vector3(cos(a) * _rng.randf_range(3.0, 7.5), _rng.randf_range(15.0, 23.0), sin(a) * _rng.randf_range(3.0, 7.5))
				if _sfx and not quiet and car.pos.distance_to(CONE) < 110.0 and _rng.randf() < 0.5:
					_sfx.play("eruption", -16.0, _rng.randf_range(0.8, 1.05))
			continue
		q[3] += delta
		var t: float = q[3]
		var p: Vector3 = q[1] + q[2] * t + Vector3(0, -6.5 * t * t, 0)
		node.visible = true
		node.position = p
		node.rotation = Vector3(t * 5.0, t * 3.0, 0)
		if t > 1.0 and p.y < _track.ground(Vector2(p.x, p.z)):
			q[4] = _rng.randf_range(0.8, 4.5)
	near_sound("rumble", car, CONE, 190.0, -10.0, quiet, delta)
