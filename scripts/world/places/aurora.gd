extends Place
## Northern Lights: a frozen lake under green fire. Log cabins with warm windows, a stave church, reindeer and
## sledges, fishing huts on the ice, tents round a fire and a sailing ship caught fast.

const LOG := [Color("#7a4e36"), Color("#6b432e"), Color("#875a40")]
const RED := Color("#b83a2c")
const GOLD := Color("#e0a63a")
const BLUE := Color("#3f6f9c")
const CREAM := Color("#d9d3c6")
const SNOW := [Color("#dfe7f2"), Color("#cdd9ea"), Color("#e6ecf5")]
const LAMP := Color("#ffce7a")
const ICE := -0.32
const LAKE := Vector2(56, 162)

var _herd: Array = []
var _fires: Array = []
var _skies: Array = []


static func look() -> Dictionary:
	return {"low": 0.2, "bank": 2.4, "snow": true, "strata": 0.4, "road": Color("#8a93a6"), "loam": Color("#dfe6f0"), "under": [Color("#8d95a8"), Color("#7b8398")], "ends": Color("#7b8398"),
		"wall": [Color("#8d95a8"), Color("#7b8398"), Color("#a3abbc")], "rail": "timber", "legs": "timber", "leg_col": Color("#6b432e"), "dust": Color("#dfe8f4"), "rut": Color("#8fa0bc"),
		"sky": {"night": [Color("#b8dce0"), 0.34, Color("#5c93a6"), 0.50, Color("#0f2030"), Color("#24506a")]}}


## Above nought on land, below it out on the lake.
static func shore(p: Vector2, t: Terrain) -> float:
	var d := (p - LAKE) / Vector2(106.0, 62.0)
	return pow(pow(absf(d.x), 2.6) + pow(absf(d.y), 2.6), 1.0 / 2.6) - 1.0 + t.fine(p) * 0.10 + t.roll(p) * 0.10


static func land(p: Vector2, t: Terrain) -> float:
	var h := smoothstep(20.0, 110.0, t.out(p)) * (20.0 + t.roll(p) * 18.0) + maxf(t.roll(p), 0.0) * 4.0 + t.fine(p) * 0.7
	h += smoothstep(100.0, 176.0, p.x) * smoothstep(125.0, 60.0, p.y) * smoothstep(-20.0, 40.0, p.y) * 7.0
	var wet := shore(p, t)
	var isle := smoothstep(20.0, 7.0, p.distance_to(Vector2(64, 162)))      # an islet with the tents on it
	return lerpf(lerpf(-1.4, h, smoothstep(0.0, 0.16, wet)), 0.6, isle)


func make() -> void:
	ground(_world.woodland(), func(_p: Vector2, _h: float, n: Vector3) -> Color:
		if n.y < 0.62:
			return [Color("#5d6478"), Color("#6b7287"), Color("#525a6e")][_rng.randi() % 3]
		return Color("#f0f4fa").darkened(_rng.randf() * 0.08))
	water(ICE, func(_p: Vector2) -> Color: return Color("#ffffff"), "lake_ice")
	water(0.16, func(_p: Vector2) -> Color: return Color("#ffffff"), "lake_ice", Rect2(150, 70, 110, 46))
	# Curtains of light over the fells and right across the lake.
	for q: Array in [[Vector3(-60, 9, 152), Vector3(210, 13, 170), 19.0, 1.7], [Vector3(-40, 12, 80), Vector3(150, 9, 82), 17.0, 1.5], [Vector3(-90, 14, 30), Vector3(60, 16, 26), 18.0, 1.5], [Vector3(60, 15, 24), Vector3(220, 20, 10), 20.0, 1.6], [Vector3(-60, 16, 236), Vector3(230, 18, 230), 26.0, 1.8], [Vector3(-40, 17, -34), Vector3(180, 20, -40), 24.0, 1.6]]:
		_skies.append(_sky(q[0], q[1], q[2], q[3]))
		var from: Vector3 = q[0]
		var to: Vector3 = q[1]
		for k in 9:      # and the green it throws on the snow
			var p := from.lerp(to, (k + 0.5) / 9.0)
			glows.append([Vector2(p.x, p.z), 26.0, ([Color("#1fd070"), Color("#20b89a"), Color("#30c878")][posmod(k + int(from.x), 3)] as Color) * 0.9])


func _sky(a: Vector3, c: Vector3, tall: float, power: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := a.distance_to(c)
	var n := int(long / 2.5)
	var side := (c - a).cross(Vector3.UP).normalized()
	var phase := a.x * 0.03 + a.z * 0.05
	var at := func(k: int) -> Vector3:
		var t := float(k) / n
		return a.lerp(c, t) + side * (sin(t * 9.0 + phase) * 9.0 + sin(t * 21.0 + phase * 2.0) * 3.0)
	for k in n:
		for r in 4:
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var up := (r + e.y) / 4.0
				st.set_uv(Vector2((k + e.x) * long / n + phase * 40.0, up))
				st.set_normal(side)
				st.add_vertex((at.call(k + e.x) as Vector3) + Vector3(0, up * tall, 0) + side * up * 5.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/aurora.gdshader")
	m.set_shader_parameter("power", power)
	_world.materials.append(m)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 10.0
	add_child(node)
	return node


func biomes() -> Array:
	return [
		{"tall": ["fir0", "fir1", "fir2"], "low": ["drift0", "drift1", "crag0", "berry"], "open": -0.32},
		{"tall": ["fir1", "fir0"], "low": ["drift1", "drift2", "crag1", "berry"], "open": -0.10},
		{"tall": ["fir2", "whitebirch", "fir0"], "low": ["drift0", "crag2", "berry", "drift1"], "open": -0.16},
	]


func biome_at(p: Vector2) -> Variant:
	if shore(p, _track.terrain) < 0.10:
		return {"tall": [], "low": ["floe", "drift2", "floe"], "open": 0.42} if shore(p, _track.terrain) < -0.12 else {}
	return null


func library(lib: Dictionary) -> void:
	lib["whitebirch"] = Folds.cloud_tree(760, 5.4, 2.6, [Color("#dfe7f2"), Color("#c9d6e8"), Color("#e8eef6")], Color("#cfc8bc"), 5, 0.6)
	lib["berry"] = Folds.clump(761, 0.8, 0.7, [Color("#7a4a4a"), RED, Color("#dfe7f2"), Color("#6a5548")])
	var f := PaperKit.Builder.new(1)
	for k in 4:
		var a := k * 1.7
		Folds.lathe(f, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5), Vector3(cos(a) * 0.5 * k * 0.6, 0, sin(a) * 0.5 * k * 0.6)), [[0.5, -0.2], [0.42, 0.4], [0.0, 1.0 + 0.2 * k]], [Color("#9cc4da"), Color("#c4deeb")], 5, 0.12)
	lib["floe"] = f.mesh()


func _logs(b: PaperKit.Builder, xf: Transform3D, w: float, h: float, d: float) -> void:
	var was := b.skin
	b.skin = PaperKit.BARK
	var rows := int(h / 0.5)
	for k in rows:
		var y := 0.25 + k * 0.5
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(0, y, s * d * 0.5), Vector3(w + 0.8, 0.46, 0.4), xf, LOG[k % 3])
			b.box(Vector3(s * w * 0.5, y + 0.12, 0), Vector3(0.4, 0.46, d + 0.8), xf, LOG[(k + 1) % 3])
	b.skin = was


## A log cabin deep in snow, its windows warm.
func _cabin(k: int) -> Mesh:
	var b := PaperKit.Builder.new(100 + k)
	var w := 7.0 + (k % 3) * 0.8
	var d := 5.4
	_logs(b, Folds.I, w, 2.9, d)
	Folds.gable(b, Folds.at(0, 2.8, 0), w, d, 2.6, SNOW, 0.9, 5, LOG[1])
	b.box(Vector3(0, 0.1, d * 0.5 + 1.1), Vector3(w, 0.3, 2.2), Folds.I, LOG[2])
	for x: float in [-w * 0.5 + 0.2, w * 0.5 - 0.2]:
		b.box(Vector3(x, 1.4, d * 0.5 + 2.0), Vector3(0.24, 2.8, 0.24), Folds.I, LOG[0])
	b.quad(Vector3(-w * 0.5 - 0.3, 2.5, d * 0.5 + 2.5), Vector3(w * 0.5 + 0.3, 2.5, d * 0.5 + 2.5), Vector3(w * 0.5 + 0.3, 3.1, d * 0.5), Vector3(-w * 0.5 - 0.3, 3.1, d * 0.5), Vector3(0, 0.96, 0.24), PaperKit.lin(SNOW[0]))
	for x: float in [-w * 0.3, w * 0.3]:
		Folds.window(b, Folds.at(x, 1.6, d * 0.5 + 0.22), 1.4, 1.1, RED if k % 2 == 0 else BLUE)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * (w * 0.5 + 0.22), 1.6, x * 0.5), Vector3(0.08, 0.9, 1.0), Folds.I, LAMP, Color(-1, 0, 0), true)
	Folds.door(b, Folds.at(0, 0.2, d * 0.5 + 0.22), 1.1, 2.1, RED if k % 2 else BLUE, CREAM)
	b.box(Vector3(w * 0.28, 5.0, -0.9), Vector3(0.9, 2.4, 0.9), Folds.I, Color("#8d95a8"))
	b.box(Vector3(w * 0.28, 6.3, -0.9), Vector3(1.1, 0.24, 1.1), Folds.I, SNOW[0])
	for q in 9:      # icicles, and lamps along the porch
		var x := -w * 0.5 + q * w / 8.0
		Folds.lathe(b, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 2.55, d * 0.5 + 2.45)), [[0.09, 0.0], [0.0, 0.5 + 0.25 * sin(q * 2.0)]], [Color("#c4deeb")], 5)
		if q % 2 == 1:
			b.box(Vector3(x, 2.5, d * 0.5 + 2.55), Vector3(0.2, 0.2, 0.2), Folds.I, [LAMP, Color("#ff8a6a"), Color("#8ad8ff")][q / 2 % 3], Color(-1, 0, 0), true)
	for q in 6:      # firewood
		Folds.bar(b, Vector3(-w * 0.5 - 1.6, 0.25 + (q / 3) * 0.42, -1.0 + (q % 3) * 0.45), Vector3(-w * 0.5 - 0.5, 0.25 + (q / 3) * 0.42, -1.0 + (q % 3) * 0.45), 0.2, 0.2, [LOG[q % 3]], 6)
	Folds.strut(b, Vector3(w * 0.5 - 0.6, 0.1, d * 0.5 + 0.7), Vector3(w * 0.5 - 1.1, 2.4, d * 0.5 + 0.4), 0.12, GOLD)
	Folds.strut(b, Vector3(w * 0.5 - 0.3, 0.1, d * 0.5 + 0.7), Vector3(w * 0.5 - 0.7, 2.4, d * 0.5 + 0.4), 0.12, GOLD)
	return b.mesh()


## A stave church: roof upon roof of black shingle under snow, dragon heads at the gables.
func _church() -> Mesh:
	var b := PaperKit.Builder.new(110)
	b.skin = PaperKit.PLANKS
	var tar := Color("#6a4434")
	var y := 0.0
	for q: Array in [[11.0, 8.6, 2.4, 2.4], [8.0, 6.0, 2.2, 2.2], [5.0, 4.0, 2.0, 2.2], [2.6, 2.6, 1.8, 3.6]]:
		b.box(Vector3(0, y + float(q[2]) * 0.5, 0), Vector3(q[0], q[2], q[1]), Folds.I, tar)
		var posts := int(float(q[0]) / 0.9)
		for k in posts + 1:
			b.box(Vector3(-float(q[0]) * 0.5 + k * float(q[0]) / posts, y + float(q[2]) * 0.5, float(q[1]) * 0.5 + 0.05), Vector3(0.2, q[2], 0.16), Folds.I, tar.lightened(0.12))
			if k < posts and k % 2 == 1 and q[2] > 1.9:
				b.box(Vector3(-float(q[0]) * 0.5 + (k + 0.5) * float(q[0]) / posts, y + float(q[2]) * 0.62, float(q[1]) * 0.5 + 0.06), Vector3(0.4, 0.7, 0.1), Folds.I, LAMP, Color(-1, 0, 0), true)
		if q[0] > 4.0:
			Folds.gable(b, Folds.at(0, y + float(q[2]), 0), q[0], q[1], q[3], SNOW, 0.8, 5, tar.lightened(0.08))
			for s: float in [-1.0, 1.0]:      # dragons
				var at := Vector3(s * (float(q[0]) * 0.5 + 0.7), y + float(q[2]) + float(q[3]) - 0.1, 0)
				Folds.strut(b, at, at + Vector3(s * 0.9, 1.0, 0), 0.24, GOLD)
				Folds.strut(b, at + Vector3(s * 0.9, 1.0, 0), at + Vector3(s * 1.7, 0.8, 0), 0.26, GOLD)
				Folds.strut(b, at + Vector3(s * 0.8, 1.0, 0), at + Vector3(s * 0.5, 1.6, 0), 0.12, RED)
		else:
			Folds.hip(b, Folds.at(0, y + float(q[2]), 0), float(q[0]) + 0.6, float(q[1]) + 0.6, 5.2, SNOW, 0.0, 6, 0.3)
		y += float(q[2]) + float(q[3]) * 0.45
	b.box(Vector3(0, y + 4.4, 0), Vector3(0.14, 1.6, 0.14), Folds.I, GOLD)
	b.box(Vector3(0, y + 4.7, 0), Vector3(0.8, 0.14, 0.14), Folds.I, GOLD)
	b.box(Vector3(0, 1.5, 5.4), Vector3(3.4, 3.0, 2.4), Folds.I, tar)
	Folds.gable(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 2.9, 5.4)), 2.6, 3.4, 1.9, SNOW, 0.5, 4, tar.lightened(0.08))
	b.box(Vector3(0, 1.2, 6.64), Vector3(1.4, 2.3, 0.1), Folds.I, LAMP, Color(-1, 0, 0), true)
	return b.mesh()


static func reindeer(b: PaperKit.Builder, xf: Transform3D, coat: Color, harness := true, step := 0.0) -> void:
	b.prism(PackedVector2Array([Vector2(-0.95, 1.05), Vector2(-0.9, 1.6), Vector2(0.7, 1.68), Vector2(0.95, 1.3), Vector2(0.7, 0.98)]), -0.3, 0.3, xf, coat)
	b.prism(PackedVector2Array([Vector2(0.6, 1.3), Vector2(0.75, 1.68), Vector2(1.3, 2.2), Vector2(1.45, 1.95), Vector2(1.0, 1.2)]), -0.17, 0.17, xf, CREAM)
	b.box(Vector3(0, 2.12, 1.62), Vector3(0.3, 0.32, 0.75), xf, coat.darkened(0.08))
	b.box(Vector3(0, 2.06, 2.02), Vector3(0.18, 0.18, 0.14), xf, Color("#33302f"))
	b.box(Vector3(0, 1.62, -1.0), Vector3(0.2, 0.26, 0.2), xf, CREAM)
	for s: float in [-0.2, 0.2]:
		for z: float in [-0.7, 0.62]:
			var swing := sin(step + z * 3.0 + s * 8.0) * 0.32 if step != 0.0 else 0.0
			Folds.strut(b, xf * Vector3(s, 1.1, z), xf * Vector3(s, 0.55, z + swing * 0.6), 0.17, coat)
			Folds.strut(b, xf * Vector3(s, 0.55, z + swing * 0.6), xf * Vector3(s, 0.0, z + swing), 0.12, coat.darkened(0.2))
		var root := Vector3(s * 0.5, 2.3, 1.35)      # antlers
		var mid := Vector3(s * 2.4, 2.95, 1.0)
		var tip := Vector3(s * 2.8, 3.55, 1.4)
		for e: Array in [[root, mid], [mid, tip], [mid, Vector3(s * 3.4, 3.2, 0.8)], [root.lerp(mid, 0.5), Vector3(s * 1.5, 3.05, 1.6)]]:
			Folds.strut(b, xf * (e[0] as Vector3), xf * (e[1] as Vector3), 0.08, Color("#c9b492"))
	if harness:
		b.box(Vector3(0, 1.45, 0.55), Vector3(0.66, 0.7, 0.14), xf, RED)
		b.box(Vector3(0, 1.68, -0.1), Vector3(0.64, 0.1, 0.7), xf, BLUE)


func _sledge(driver := true) -> Mesh:
	var b := PaperKit.Builder.new(112)
	b.skin = PaperKit.PLANKS
	for s: float in [-0.6, 0.6]:
		Folds.strut(b, Vector3(s, 0.12, -1.3), Vector3(s, 0.12, 1.2), 0.12, LOG[0])
		Folds.strut(b, Vector3(s, 0.12, 1.2), Vector3(s, 0.8, 1.7), 0.12, LOG[0])
		for z: float in [-0.9, 0.2]:
			Folds.strut(b, Vector3(s, 0.12, z), Vector3(s, 0.6, z), 0.1, LOG[1])
	b.box(Vector3(0, 0.65, -0.3), Vector3(1.4, 0.16, 2.2), Folds.I, RED)
	b.box(Vector3(0, 1.1, -1.35), Vector3(1.4, 0.9, 0.14), Folds.I, RED)
	for q: Array in [[-0.3, 0.98, 0.2, BLUE], [0.32, 0.93, 0.25, GOLD], [0.0, 1.0, -0.35, Color("#4f8a5a")]]:
		b.box(Vector3(q[0], q[1], q[2]), Vector3(0.55, 0.5, 0.55), Folds.I, q[3])
		b.box(Vector3(q[0], q[1], q[2]), Vector3(0.57, 0.52, 0.12), Folds.I, CREAM)
	if driver:
		Folds.person(b, Folds.at(0, 0.7, -0.95), BLUE, Color("#38425a"), Color("#e8bf98"), RED)
	return b.mesh()


## A hut on runners over a hole in the ice, someone on a stool outside with a line down.
func _fishing(k: int) -> Mesh:
	var b := PaperKit.Builder.new(113 + k)
	b.skin = PaperKit.PLANKS
	var paint: Color = [RED, BLUE, GOLD, Color("#4f8a5a")][k % 4]
	b.box(Vector3(0, 1.5, 0), Vector3(2.8, 2.4, 2.4), Folds.I, paint)
	for q in 5:
		b.box(Vector3(-1.2 + q * 0.6, 1.5, 1.22), Vector3(0.07, 2.4, 0.05), Folds.I, paint.darkened(0.2))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s, 0.15, 0), Vector3(0.2, 0.3, 3.2), Folds.I, LOG[0])
	Folds.gable(b, Folds.at(0, 2.7, 0), 2.8, 2.4, 1.1, SNOW, 0.4, 3, paint)
	Folds.window(b, Folds.at(0.6, 1.7, 1.24), 0.8, 0.7, CREAM)
	b.box(Vector3(0.9, 4.0, -0.4), Vector3(0.22, 1.5, 0.22), Folds.I, Color("#4a4f5e"))
	var hole := Vector3(-3.2, 0.02, 1.4)
	Folds.lathe(b, Transform3D(Basis(), hole), [[1.0, 0.0], [0.85, 0.16], [0.62, 0.05], [0.0, 0.02]], [SNOW[0], SNOW[1], Color("#17364e")], 12, 0.1)
	b.box(hole + Vector3(0, 0.3, -1.5), Vector3(0.6, 0.5, 0.6), Folds.I, LOG[2])
	Folds.person(b, Transform3D(Basis(), hole + Vector3(0, 0.1, -1.4)), paint.darkened(0.1), Color("#38425a"), Color("#e8bf98"), CREAM)
	Folds.strut(b, hole + Vector3(0.2, 1.1, -1.1), hole + Vector3(0.1, 1.5, 0.2), 0.05, GOLD)
	Folds.strut(b, hole + Vector3(0.1, 1.5, 0.2), hole + Vector3(0.05, 0.05, 0.1), 0.02, CREAM)
	for q in 3:
		b.box(hole + Vector3(1.3 + q * 0.3, 0.06, 0.1 * q), Vector3(0.16, 0.08, 0.6), Folds.I, Color("#8fb0c4"))
	b.box(hole + Vector3(-1.2, 0.35, -0.8), Vector3(0.3, 0.45, 0.3), Folds.I, LAMP, Color(-1, 0, 0), true)
	return b.mesh()


## A tall ship held fast in the ice, sails furled, lanterns lit.
func _ship() -> Mesh:
	var b := PaperKit.Builder.new(118)
	b.skin = PaperKit.PLANKS
	var rows := [[-7.5, 1.7, 3.6], [-6.0, 2.2, 2.9], [-2.0, 2.6, 1.7], [2.5, 2.5, 2.3], [6.0, 1.6, 2.7], [8.6, 0.12, 3.4]]
	for k in rows.size() - 1:
		var p: Array = rows[k]
		var q: Array = rows[k + 1]
		for s: float in [-1.0, 1.0]:
			for l in 4:
				var t0 := l / 4.0
				var t1 := (l + 1) / 4.0
				var a := Vector3(s * float(p[1]) * lerpf(0.55, 1.0, t0), lerpf(-0.5, p[2], t0), p[0])
				var c := Vector3(s * float(q[1]) * lerpf(0.55, 1.0, t0), lerpf(-0.5, q[2], t0), q[0])
				var d := Vector3(s * float(q[1]) * lerpf(0.55, 1.0, t1), lerpf(-0.5, q[2], t1), q[0])
				var e := Vector3(s * float(p[1]) * lerpf(0.55, 1.0, t1), lerpf(-0.5, p[2], t1), p[0])
				b.quad(a, c, d, e, Vector3(s, -0.2, 0.15).normalized(), PaperKit.lin([LOG[1], LOG[0], CREAM.darkened(0.1), RED][l]))
		b.quad(Vector3(-p[1], float(p[2]) - 0.35, p[0]), Vector3(p[1], float(p[2]) - 0.35, p[0]), Vector3(q[1], float(q[2]) - 0.35, q[0]), Vector3(-q[1], float(q[2]) - 0.35, q[0]), Vector3.UP, PaperKit.lin([SNOW[0], Color("#a5764a")][k % 2]))
	b.box(Vector3(0, 1.6, -7.5), Vector3(3.3, 3.8, 0.2), Folds.I, LOG[2])
	for x: float in [-0.9, 0.0, 0.9]:
		b.box(Vector3(x, 2.5, -7.63), Vector3(0.6, 0.7, 0.08), Folds.I, LAMP, Color(-1, 0, 0), true)
	b.box(Vector3(0, 3.6, -5.6), Vector3(3.2, 1.4, 2.6), Folds.I, LOG[0], SNOW[0])
	for z: Array in [[-4.0, 9.5], [0.5, 12.5], [4.6, 10.5]]:
		b.box(Vector3(0, float(z[1]) * 0.5 + 1.0, z[0]), Vector3(0.34, z[1], 0.34), Folds.I, GOLD.darkened(0.3))
		for q in 3:
			var y := 4.6 + q * float(z[1]) * 0.22
			var half := 3.4 - q * 0.7
			b.box(Vector3(0, y, z[0]), Vector3(half * 2.0, 0.2, 0.2), Folds.I, LOG[1])
			for r in 6:      # sails rolled up on the yards with snow on top
				b.box(Vector3(-half + (r + 0.5) * half / 3.0, y + 0.24, z[0]), Vector3(half / 3.2, 0.36, 0.46), Folds.I, CREAM if r % 2 else CREAM.darkened(0.08), SNOW[0])
		for s: float in [-1.0, 1.0]:
			for w in 3:
				Folds.strut(b, Vector3(s * 2.3, 2.4, float(z[0]) - 0.8 + w * 0.8), Vector3(0, 9.0 + float(z[1]) * 0.12, z[0]), 0.05, Color("#33302f"))
	Folds.strut(b, Vector3(0, 3.2, 8.2), Vector3(0, 5.0, 12.4), 0.26, GOLD.darkened(0.3))
	for q: Vector3 in [Vector3(0, 5.0, -7.4), Vector3(0, 14.2, 0.5), Vector3(0, 4.2, 8.4), Vector3(-2.3, 3.4, 1.5), Vector3(2.3, 3.4, 1.5)]:
		b.box(q, Vector3(0.44, 0.55, 0.44), Folds.I, LAMP, Color(-1, 0, 0), true)
	for k in 16:      # broken ice heaped against her sides
		var s := -1.0 if k % 2 else 1.0
		Folds.lathe(b, Transform3D(Basis(Vector3.UP, k) * Basis(Vector3.RIGHT, 0.6), Vector3(s * (2.4 + 0.4 * sin(k * 3.0)), -0.1, -7.0 + k * 0.95)), [[0.8, -0.2], [0.7, 0.4], [0.0, 1.5]], [Color("#9cc4da"), Color("#d0e4ee")], 5, 0.12)
	return b.mesh()


func _tent(k: int) -> Mesh:
	var b := PaperKit.Builder.new(120 + k)
	var n := 10
	for q in n:
		var a := TAU * q / n + 0.31
		var c := TAU * (q + 1) / n + 0.31
		var p := Vector3(cos(a), 0, sin(a)) * 2.7
		var e := Vector3(cos(c), 0, sin(c)) * 2.7
		var out := (p + e).normalized()
		var open := absf(wrapf((a + c) * 0.5 - PI * 0.5, -PI, PI)) < 0.32
		var col := PaperKit.lin(Color("#ffc070"), 0.0) if open else PaperKit.lin((Color("#cdbfa6") if q % 2 else Color("#bfae92")))
		b.quad(p, e, e * 0.12 + Vector3(0, 4.2, 0), p * 0.12 + Vector3(0, 4.2, 0), (out + Vector3(0, 0.6, 0)).normalized(), col)
		b.quad(p * 1.01 + Vector3(0, 0.5, 0) - p * 0.1, e * 1.01 + Vector3(0, 0.5, 0) - e * 0.1, e * 0.86 + Vector3(0, 0.9, 0), p * 0.86 + Vector3(0, 0.9, 0), (out + Vector3(0, 0.7, 0)).normalized(), PaperKit.lin([RED, BLUE][k % 2]))
		Folds.strut(b, p * 0.2 + Vector3(0, 3.8, 0), -p * 0.22 + Vector3(0, 5.2, 0), 0.09, LOG[0])
	return b.mesh()


func dress() -> void:
	for k in _track.def.cabins.size():
		var p := Vector2(_track.def.cabins[k][0], _track.def.cabins[k][1])
		put(_cabin(k), p, PI if p.y > 10.0 and p.y < 27.0 else 0.0, 5.6, 0.7)
		glow(Vector3(p.x, 2.6, p.y + (3.6 if p.y < 0.0 else -3.6)), 4.6, Color("#ffb45a"), 2.0)
	for g: Array in _track.def.igloos:
		var p := Vector2(g[0], g[1])
		put(scenery._igloo(g[2]), p, atan2(64.0 - p.x, 170.0 - p.y) if p.y > 100.0 else PI, float(g[2]) + 1.6, 0.6)
		glow(Vector3(p.x, _track.ground(p) + 1.4, p.y), 3.4, Color("#ffb45a"), 1.8)
	for m: Array in _track.def.snowmen:
		keep(Vector2(m[0], m[1] + m[2]), 1.6)
	put(_church(), Vector2(56, 32), PI, 8.5, 0.85)
	glow(Vector3(56, 4.0, 25), 8.0, Color("#ffb45a"), 1.7)
	put(_ship(), Vector2(92, 160), 1.2, 9.0, 1.0)
	glow(Vector3(92, 4.0, 160), 9.0, Color("#ffb45a"), 1.8)
	for q: Array in [[Vector2(64, 156), 0], [Vector2(57, 163), 1], [Vector2(70, 167), 1], [Vector2(-22, 96), 0], [Vector2(-34, 78), 1], [Vector2(146, 40), 0]]:
		put(_tent(q[1]), q[0], atan2(64.0 - q[0].x, 162.0 - q[0].y), 3.2, 0.7)
		glow(Vector3(q[0].x, _track.ground(q[0]) + 1.6, q[0].y), 4.0, Color("#ff9a4a"), 2.0)
	_fires.clear()
	for p: Vector2 in [Vector2(63.5, 162), Vector2(30, 18), Vector2(-27, 87)]:
		_campfire(p)
	for k in 7:
		var p: Vector2 = [Vector2(4, 146), Vector2(36, 166), Vector2(0, 184), Vector2(128, 178), Vector2(92, 132), Vector2(30, 152), Vector2(134, 142)][k]
		put(_fishing(k), p, k * 1.3, 4.2, 0.6)
		glow(Vector3(p.x, 1.4, p.y), 3.0, Color("#ffc26a"), 2.2)
	for q: Array in [[Vector2(42, 158), 4], [Vector2(-10, 40), 5], [Vector2(150, 70), 4], [Vector2(-70, 60), 5], [Vector2(140, 82), 3], [Vector2(24, 80), 5], [Vector2(70, 80), 4], [Vector2(232, 60), 4]]:      # herds, grazing
		for k in int(q[1]):
			var b := PaperKit.Builder.new(k)
			reindeer(b, Folds.I, [Color("#9a7a62"), Color("#b39a84"), Color("#7f6452")][k % 3], false)
			var a := k * 2.1
			put(b.mesh(), (q[0] as Vector2) + Vector2(cos(a), sin(a)) * (2.0 + k * 0.9), a * 1.7, 1.4, 0.5, 0.9 + 0.1 * (k % 3))
	for q: Array in [[Vector2(36, -9.8), 0.0], [Vector2(74, 9.8), 1.2], [Vector2(180, 206), 2.0]]:
		put(_sledge(false), q[0], q[1], 2.0, 0.5)
	for q: Array in [[8, 0], [70, 0], [-62, 27], [40, 54]]:
		_lights(q[0], q[1])
	trackside([[52, -10.6, 0.0], [110, -10.6, 0.0]], [[14, -9.6, 0.0, 4, 3.4, 0.0], [26, 9.4, PI, 3, 3.4, 0.0], [80, 218, PI, 3, 4.0, 0.0]])
	for h: Dictionary in _herd:
		h.node.queue_free()
	_herd.clear()
	for k in 2:      # sledges racing round the lake behind their reindeer
		var node := node_of(_sledge())
		add_child(node)
		var pair := PaperKit.Builder.new(130 + k)
		for q in 2:
			reindeer(pair, Folds.at(0, 0, 4.6 + q * 3.2), [Color("#b39a84"), Color("#8a6c56")][q], true, 1.0 + q)
		for s: float in [-0.4, 0.4]:
			Folds.strut(pair, Vector3(s, 0.8, 1.5), Vector3(s, 1.4, 8.0), 0.05, RED)
		var team := node_of(pair.mesh())
		node.add_child(team)
		_herd.append({"node": node, "team": team, "phase": k * PI})


func _campfire(p: Vector2) -> void:
	var b := PaperKit.Builder.new(125)
	for k in 7:
		var a := TAU * k / 7.0
		Folds.lathe(b, Folds.at(cos(a) * 0.9, 0, sin(a) * 0.9), [[0.3, -0.1], [0.24, 0.25], [0.0, 0.34]], [Color("#5d6478"), Color("#6b7287")], 6, 0.12)
		if k < 4:
			Folds.strut(b, Vector3(cos(a) * 0.7, 0.1, sin(a) * 0.7), Vector3(-cos(a) * 0.1, 0.8, -sin(a) * 0.1), 0.2, LOG[k % 3])
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		Folds.person(b, Folds.at(cos(a) * 2.5, 0, sin(a) * 2.5, atan2(-cos(a), -sin(a))), [RED, BLUE, GOLD, Color("#4f8a5a"), RED][k], Color("#38425a"), Color("#e8bf98"), [CREAM, GOLD, BLUE][k % 3])
	var node := node_of(b.mesh())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var side := Vector3(cos(k * PI / 3.0), 0, sin(k * PI / 3.0)) * 0.9
		for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(e)
			st.set_normal(Vector3.UP)
			st.add_vertex(side * (e.x * 2.0 - 1.0) + Vector3(0, 0.2 + e.y * 2.6, 0))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	m.set_shader_parameter("power", 0.9)
	var flame := MeshInstance3D.new()
	flame.mesh = st.commit()
	flame.material_override = m
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(flame)
	_fires.append(m)
	stand(node, p, 0.0, 3.4, 0.5)
	glow(Vector3(p.x, _track.ground(p) + 1.2, p.y), 7.0, Color("#ff8a3a"), 2.0)


func _lights(x: float, z: float) -> void:
	var b := PaperKit.Builder.new(126)
	for s: float in [-9.0, 9.0]:
		Folds.bar(b, Vector3(s, -0.3, 0), Vector3(s, 6.4, 0), 0.24, 0.18, [LOG[0], LOG[1]], 7)
		Folds.lathe(b, Folds.at(s, 6.3, 0), [[0.4, 0.0], [0.0, 0.5]], [SNOW[0]], 7)
	Folds.festoon(b, Vector3(-9, 6.2, 0), Vector3(9, 6.2, 0), 1.0, 11, [Color("#ffd27a"), Color("#8ad8ff"), Color("#ff8a7a")], 0.32)
	across(node_of(b.mesh()), x, z, 0.7)
	var i := _track.nearest(Vector2(x, z))
	glow(Vector3(_track.pts[i].x, _track.elev[i] + 5.0, _track.pts[i].y), 5.5, Color("#ffcf7a"), 1.7)


func loops(_kit_sfx: Sfx) -> Array:
	return [["wind", Sfx.loop("wind")]]


func move(delta: float, _car: Car, _entries: Array, _dark: float, quiet: bool) -> void:
	for k in _fires.size():
		_fires[k].set_shader_parameter("power", 0.85 + 0.15 * sin(_clock * 7.0 + k * 2.0))
	for h: Dictionary in _herd:
		var at := func(u: float) -> Vector2: return Vector2(64.0 + cos(u) * 50.0, 162.0 + sin(u) * 22.0)
		var u: float = -_clock * 0.17 + h.phase
		var p: Vector2 = at.call(u)
		var q: Vector2 = at.call(u - 0.02)
		var node: Node3D = h.node
		node.position = Vector3(p.x, maxf(_track.ground(p), ICE) + 0.05, p.y)
		node.rotation.y = atan2(q.x - p.x, q.y - p.y)
		h.team.position.y = absf(sin(_clock * 6.0 + h.phase)) * 0.22
	if _sounds.has("wind"):
		_sounds.wind.loud = move_toward(_sounds.wind.loud, -80.0 if quiet else -14.0, delta * 40.0)
