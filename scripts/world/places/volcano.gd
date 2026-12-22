extends Place
## Volcano: a black cone smoking at sunset, three rivers of lava running down to the jumps, burnt trees, steam vents,
## falling ash, and rocks thrown out of the top now and then.

const CONE := Vector2(84, 94)
const TOP := 34.0
const ROCK := [Color("#6b5c5e"), Color("#5e5054"), Color("#776668"), Color("#524649")]
const HOT := Color("#ff6a1e")

var _bombs: Array = []       # [node, start, velocity, age, wait]
var _smoke: CPUParticles3D
var _steam: Array = []
var _ember_mat: ShaderMaterial


static func look() -> Dictionary:
	return {"low": 0.2, "splash": [Color("#ffdf7a"), Color("#f07a24"), Color("#ffd05a"), Color("#e8541c"), Color("#ffc24a"), Color("#d8401a")], "bank": 2.0, "ledges": true, "strata": 0.7, "patchy": 0.15, "road": Color("#9a8781"), "loam": Color("#75635e"), "under": [Color("#4a4044"), Color("#554a4d")], "ends": Color("#4a4044"), "mud": Color("#3f3431"),
		"wall": [Color("#6a5e60"), Color("#584c50"), Color("#7a6d6c")], "kerb": [Color("#e0641e"), Color("#d8ccc0")], "legs": "timber", "rut": Color("#1f1a1c"), "dust": Color("#6f6566"), "line": Color("#d8ccc0"),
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
			c = c.lerp(Color("#a19292"), 0.45 if _track.terrain.roll(p * 2.0) > 0.1 else 0.08)      # ash that has settled
		c = c.lerp(Color("#7a4636"), smoothstep(0.55, 0.95, h / TOP) * 0.6)
		var d := beside_river(p)
		return c.lerp(Color("#b5401c"), smoothstep(9.5, 5.0, d) * 0.55))
	_lava()
	_crater()
	_smoke = _world.puffs(26, 2.6, 5.0)
	_smoke.position = Vector3(CONE.x, TOP + 3.0, CONE.y)
	_smoke.color = Color("#6f6468")
	_smoke.emitting = true
	_smoke.local_coords = false
	_smoke.direction = Vector3(0.3, 1.0, 0.15)
	_smoke.initial_velocity_min = 3.0
	_smoke.initial_velocity_max = 5.5
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 4.0
	_smoke.gravity = Vector3(0.5, 0.6, 0)
	for k in 7:
		var b := PaperKit.Builder.new(k)
		Folds.lathe(b, Folds.I, [[0.0, -0.7], [0.7, -0.2], [0.8, 0.3], [0.0, 0.8]], [ROCK[0], Color("#ff7a2a"), ROCK[2]], 6, 0.2)
		var node := add(b, null, false)
		node.visible = false
		_bombs.append([node, Vector3.ZERO, Vector3.ZERO, 0.0, 1.0 + k * 0.9])


## The rivers, and the pool in the crater they come from.
func _lava() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lava.gdshader")
	_world.materials.append(m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
			if int(run) % 14 < 2 and not gap:
				glow(Vector3(p.x, y + 1.5, p.y), 6.0, HOT, 2.2)
			elif gap and i % 6 == 0:
				glow(Vector3(p.x, y + 2.0, p.y), 9.0, HOT, 2.4)
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var c: Array = rows[i + 1]
			for k in 6:
				var u0 := k / 3.0 - 1.0
				var u1 := (k + 1) / 3.0 - 1.0
				for q: Array in [[a, u0], [c, u0], [c, u1], [a, u0], [c, u1], [a, u1]]:
					var e: Array = q[0]
					var p: Vector2 = e[0] + e[1] * float(e[2]) * float(q[1])
					st.set_color(Color(1, 1, 1, clampf(0.25 + 0.55 * absf(q[1]) + (0.15 if e[3] <= floor_y + 0.05 else 0.0), 0.0, 1.0)))
					st.set_uv(Vector2(float(q[1]) * float(e[2]), e[4]))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(p.x, e[3], p.y))
	for k in 16:
		var a := TAU * k / 16.0
		var c := TAU * (k + 1) / 16.0
		for q: Vector2 in [Vector2.ZERO, Vector2(cos(a), sin(a)) * 8.4, Vector2(cos(c), sin(c)) * 8.4]:
			st.set_color(Color(1, 1, 1, 0.12))
			st.set_uv(q)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(CONE.x + q.x, TOP - 2.4, CONE.y + q.y))
	var raft := PaperKit.Builder.new(8)      # islands of black rock the lava parts round
	for r: Array in rivers():
		var line: Array = r[0]
		for k in 26:
			var t := _rng.randf()
			var p: Vector2 = (line[2] as Vector2).lerp(line[4], t) + (line[4] - line[2]).normalized().orthogonal() * _rng.randf_range(4.0, 12.0) * (1.0 if k % 2 else -1.0)
			if _track.clearance(p) < 9.0 or _track.ground(p) > float(r[1]) - 0.4:
				continue
			var big := _rng.randf_range(0.8, 2.4)
			Folds.lathe(raft, Folds.at(p.x, float(r[1]) - 0.3, p.y, k), [[big * 1.15, 0.0], [big, 0.5], [big * 0.55, 0.9 + big * 0.5], [0.0, 1.0 + big * 0.6]], [Color("#c2481e"), ROCK[k % 4], ROCK[(k + 1) % 4]], 6, 0.14)
	add(raft)
	var node := node_of(st.commit(), m)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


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
		{"tall": ["burnt0", "spike0", "burnt1"], "low": ["cinder0", "cinder1", "ember0", "shard", "cinder2", "scrub"], "open": 0.14},
		{"tall": ["spike0", "spike1"], "low": ["shard", "cinder1", "ember1", "cinder0", "crystal"], "open": 0.10},
		{"tall": ["burnt1", "burnt0"], "low": ["scrub", "cinder0", "bones", "cinder2", "shard"], "open": 0.05},
	]


func biome_at(p: Vector2) -> Variant:
	if beside_river(p) < 8.0 or p.distance_to(CONE) < 14.0:
		return {}
	return {"tall": ["spike1"], "low": ["shard", "ember0", "cinder1", "ember1"], "open": 0.2} if beside_river(p) < 15.0 else null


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
		var e := PaperKit.Builder.new(10 + k)
		for q in 6:      # a cracked lump still alight inside
			var a := TAU * q / 6.0
			e.box(Vector3(cos(a) * 0.5, 0.22, sin(a) * 0.5), Vector3(0.52, 0.55, 0.52), Folds.at(0, 0, 0, 0.0), ROCK[q % 4])
		e.box(Vector3(0, 0.22, 0), Vector3(0.62, 0.5, 0.62), Folds.at(0, 0, 0, 0.5), Color("#ff8a2e"), Color(-1, 0, 0), true)
		lib["ember%d" % k] = e.mesh()
	var sh := PaperKit.Builder.new(30)
	for q in 5:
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
		if q % 3 == 0:
			b.box(to, Vector3(0.12, 0.12, 0.12), Folds.I, Color("#ff7a2a"), Color(-1, 0, 0), true)
	return b.mesh()


func dress() -> void:
	put(_lab(), Vector2(20, -14), 0.0, 5.0, 0.7)
	put(_lab(), Vector2(150, 156), 2.4, 5.0, 0.7)
	for s: Array in [[Vector2(50, -11), 0.0], [Vector2(72, 11), 2.6], [Vector2(170, 50), -1.4], [Vector2(118, 172), 0.2], [Vector2(-24, 76), 1.4], [Vector2(-76, 130), PI * 0.5]]:
		put(_warning(), s[0], s[1], 1.4, 0.5)
	for p: Vector2 in [Vector2(-26, 30), Vector2(20, 60), Vector2(150, 40), Vector2(160, 120), Vector2(30, 160), Vector2(-40, 128), Vector2(128, 152), Vector2(4, 128)]:
		_vent(p)
	over_road(_ribs(), -12, 80)
	over_road(_ribs(), -36, 184)
	put(_truck(), Vector2(34, -13), 1.2, 3.0, 0.6)
	put(_truck(), Vector2(-66, 60), 0.4, 3.0, 0.6)
	trackside([[128, -10, 0.0], [204, 120, -PI * 0.5]], [[56, 10, PI, 3, -4.4, 0.0], [130, 12, PI, 3, 4.0, 0.0], [130, 172, 0.0, 3, 4.0, 0.0]])


## A steaming hole ringed with yellow.
func _vent(p: Vector2) -> void:
	var b := PaperKit.Builder.new(52)
	Folds.lathe(b, Folds.I, [[2.2, -0.3], [1.5, 0.6], [0.8, 1.0], [0.5, 0.5]], [ROCK[1], Color("#c9a63a"), Color("#e6cf6a"), Color("#2b2226")], 10, 0.12)
	if not put(b.mesh(), p, 0.0, 2.2, 0.5):
		return
	var s := _world.puffs(5, 1.1, 2.4)
	s.position = Vector3(p.x, _track.ground(p) + 1.0, p.y)
	s.color = Color("#cfc4b8")
	s.direction = Vector3(0.2, 1, 0)
	s.initial_velocity_min = 2.0
	s.initial_velocity_max = 3.2
	s.gravity = Vector3(0.4, 0.3, 0)
	s.emitting = true
	_steam.append(s)


## The watchers' station: a hut on legs with a dish, an aerial and a needle drawing the mountain's mood.
func _lab() -> Mesh:
	var b := PaperKit.Builder.new(53)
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


func loops(kit_sfx: Sfx) -> Array:
	return [["rumble", kit_sfx.rumble_loop()]]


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
					_sfx.play("boom", -20.0, _rng.randf_range(0.55, 0.8))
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
