class_name World
extends Node3D
## Road, kerbs, walls, ground, jump water and light for one circuit.

var track: Track
var mat: ShaderMaterial


func build(trk: Track, paper: ShaderMaterial) -> void:
	track = trk
	mat = paper
	_light()
	_ground()
	_road()
	_water()
	_start_line()


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color("#ffe2bb")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 170.0
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8ccbd0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff0da")
	env.ambient_light_energy = 0.38
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _add(b: PaperKit.Builder, shadows := true) -> void:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _flat(b: PaperKit.Builder, a: Vector3, c: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	var nn := (c - a).cross(e - a).normalized()
	if nn.y < 0.0:
		nn = -nn
	b.quad(a, c, d, e, nn, PaperKit.lin(col))


func _ground() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.04
	var b := PaperKit.Builder.new(1)
	var cell := 5.0
	var cols := [Color("#66863a"), Color("#789343"), Color("#8c9646"), Color("#9c8842")]
	var tone := func(p: Vector2) -> Color:
		var k := clampf((noise.get_noise_2d(p.x, p.y) + 0.45) * 1.1, 0.0, 0.999) * (cols.size() - 1)
		return PaperKit.lin((cols[int(k)] as Color).lerp(cols[int(k) + 1], k - floorf(k)))
	for gx in range(-30, 46):
		for gz in range(-26, 48):
			var p := Vector2(gx, gz) * cell
			var q := p + Vector2(cell, cell)
			b.quad4(Vector3(p.x, -0.04, p.y), Vector3(q.x, -0.04, p.y), Vector3(q.x, -0.04, q.y), Vector3(p.x, -0.04, q.y), Vector3.UP,
				tone.call(p), tone.call(Vector2(q.x, p.y)), tone.call(q), tone.call(Vector2(p.x, q.y)))
	# Fallen leaves and grass flecks: printed flat, never animated.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var flecks := [Color("#c8502f"), Color("#e0902f"), Color("#e7c23c"), Color("#5f7f2f"), Color("#a9302a")]
	var placed := 0
	while placed < 4500:
		var p := Vector2(rng.randf_range(-80, 170), rng.randf_range(-40, 175))
		if track.clearance(p) < Track.WIDTH * 0.5 + 0.8:
			continue
		placed += 1
		var u := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 0.55)
		var w := u.orthogonal() * 0.5
		_flat(b, Vector3(p.x - u.x, -0.02, p.y - u.y), Vector3(p.x - w.x, -0.02, p.y - w.y), Vector3(p.x + u.x, -0.02, p.y + u.y),
			Vector3(p.x + w.x, -0.02, p.y + w.y), flecks[rng.randi() % flecks.size()])
	_add(b, false)


func _v(i: int, lat: float, yy: float) -> Vector3:
	var p := track.pts[i] + track.nrm[i] * lat
	return Vector3(p.x, yy, p.y)


func _road() -> void:
	var road := PaperKit.Builder.new(2)
	var wall := PaperKit.Builder.new(3)
	var n := track.pts.size()
	var half := Track.WIDTH * 0.5
	for i in n:
		var j := (i + 1) % n
		var s0 := i * track.length / n
		var s1 := (i + 1) * track.length / n
		var mid := (s0 + s1) * 0.5
		if track.in_gap(mid):
			continue
		var h0 := track.height(s0) + 0.02
		var h1 := h0 if track.in_gap(s1) else track.height(s1) + 0.02
		if track.in_gap(s0):
			h0 = h1
		var tar := Color("#6d6b73") if int(mid / 6.0) % 2 == 0 else Color("#69676f")
		_flat(road, _v(i, -half + 0.9, h0), _v(j, -half + 0.9, h1), _v(j, half - 0.9, h1), _v(i, half - 0.9, h0), tar)
		if mid > Track.JUMP_LIP - 2.2 and mid <= Track.JUMP_LIP:   # orange stripes at the jump lip
			_flat(road, _v(i, -half + 0.9, h0 + 0.02), _v(j, -half + 0.9, h1 + 0.02), _v(j, half - 0.9, h1 + 0.02), _v(i, half - 0.9, h0 + 0.02), Color("#e8862c"))
		var kerb := Color("#c4302b") if int(mid / 2.0) % 2 == 0 else Color("#f4ede0")
		for side: float in [-1.0, 1.0]:
			var inner := side * (half - 0.9)
			var edge := side * half
			var outer := side * (half + 0.45)
			_flat(road, _v(i, inner, h0 + 0.03), _v(j, inner, h1 + 0.03), _v(j, edge, h1 + 0.05), _v(i, edge, h0 + 0.05), kerb)
			# Low grey card wall, then the embankment down to the ground.
			var inward := Vector3(track.nrm[i].x, 0, track.nrm[i].y) * -side
			wall.quad(_v(i, edge, h0), _v(j, edge, h1), _v(j, edge, h1 + 0.65), _v(i, edge, h0 + 0.65), inward, PaperKit.lin(Color("#8d8a86")))
			_flat(wall, _v(i, edge, h0 + 0.65), _v(j, edge, h1 + 0.65), _v(j, outer, h1 + 0.65), _v(i, outer, h0 + 0.65), Color("#c9c4ba"))
			wall.quad(_v(i, outer, -0.05), _v(j, outer, -0.05), _v(j, outer, h1 + 0.65), _v(i, outer, h0 + 0.65), -inward, PaperKit.lin(Color("#77706a")))
	# End faces of the two road slabs at the jump.
	for s: float in [Track.JUMP_LIP - 0.05, Track.JUMP_LIP + Track.JUMP_GAP + 0.3]:
		var i := track.index_at(s)
		var dir := Vector3(track.tang[i].x, 0, track.tang[i].y) * (1.0 if s <= Track.JUMP_LIP else -1.0)
		var top := track.height(s)
		wall.quad(_v(i, -half, -0.05), _v(i, half, -0.05), _v(i, half, top + 0.03), _v(i, -half, top + 0.03), dir, PaperKit.lin(Color("#3b3734")))
	_add(road, false)
	_add(wall)


func _water() -> void:
	var b := PaperKit.Builder.new(4)
	var a := Track.JUMP_LIP - 0.2
	var z := Track.JUMP_LIP + Track.JUMP_GAP + 0.4
	var i := track.index_at(a)
	var j := track.index_at(z)
	_flat(b, _v(i, -16, Track.WATER_Y), _v(j, -16, Track.WATER_Y), _v(j, 16, Track.WATER_Y), _v(i, 16, Track.WATER_Y), Color("#3fa9b4"))
	for k in 14:
		var s := lerpf(a, z, fposmod(k * 0.37, 1.0))
		var lat := -13.0 + fposmod(k * 7.3, 26.0)
		var q := track.index_at(s)
		_flat(b, _v(q, lat, 0.05), _v(q, lat + 2.0, 0.05), _v((q + 1) % track.pts.size(), lat + 2.0, 0.05), _v((q + 1) % track.pts.size(), lat, 0.05), Color("#d8f0ee"))
	_add(b, false)


func _start_line() -> void:
	var b := PaperKit.Builder.new(6)
	var half := Track.WIDTH * 0.5 - 0.9
	for row in 2:
		var i := track.index_at(Track.START_S + 2.5 + row * 1.0)
		var j := track.index_at(Track.START_S + 3.5 + row * 1.0)
		var cells := 10
		for c in cells:
			var a := -half + c * half * 2.0 / cells
			var d := a + half * 2.0 / cells
			_flat(b, _v(i, a, 0.06), _v(j, a, 0.06), _v(j, d, 0.06), _v(i, d, 0.06), Color("#f4ede0") if (c + row) % 2 == 0 else Color("#242226"))
	_add(b, false)
