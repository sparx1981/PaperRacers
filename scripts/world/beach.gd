class_name Beach
extends Node3D
## The seaside: promenade, sand, dunes and a sea whose edge runs up over the road, with a funfair on the pier.

const DECKS := [Rect2(135.0, 114.0, 63.0, 72.0), Rect2(88.0, 112.0, 33.0, 64.0)]     # the wide parts of the pier, outside the road and inside it
const DECK := 0.62
const LIGHTHOUSE := Vector2(-9, 204)
const FAIR := [["wheel", Vector2(160, 152)], ["helter", Vector2(181, 166)], ["swings", Vector2(172, 134)], ["carousel", Vector2(103, 146)]]
const SOUND_AT := Vector2(140, 150)

var glows: Array = []
var halos: Array = []
var fair: Funfair
var huts: Array = []            # [place, turn, tint]: rows of huts to scatter

var _track: Track
var _world: World
var _rng := RandomNumberGenerator.new()
var _wings: MultiMesh
var _gulls: Array = []
var _clock := 0.0
var _sounds := {}


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_rng.seed = 83
	_land()
	_sea()
	_surf()
	_decks()
	_breakwater()
	fair = Funfair.new()
	add_child(fair)
	fair.setup(track, world.mat)
	_flock()
	_hut_rows()
	for f: Array in FAIR:
		glows.append([f[1], 15.0, Color(1.0, 0.72, 0.42) * 0.85])
	for y in 8:                 # bulbs along the pier
		glows.append([Vector2(128, 92 + y * 13.0), 11.0, Color(1.0, 0.78, 0.48) * 0.55])
	for x in 5:
		glows.append([Vector2(118 - x * 10.0, 192), 10.0, Color(1.0, 0.78, 0.48) * 0.5])
	glows.append([LIGHTHOUSE, 22.0, Color(1.0, 0.9, 0.7) * 0.6])
	var ink := Chalk.new()
	ink.on_road(track)
	ink.finish(self)


## Paving and gardens, as against sand.
static func paved(p: Vector2) -> bool:
	return p.y < 27.0 + 1.5 * sin(p.x * 0.21)


static func lawn(p: Vector2) -> bool:
	return p.y < (-46.0 if p.x < 70.0 else -62.0)


static func on_deck(p: Vector2) -> bool:
	return (DECKS[0] as Rect2).has_point(p) or (DECKS[1] as Rect2).has_point(p)


func _add(b: PaperKit.Builder, mat: Material, shadows := true) -> void:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _land() -> void:
	var grass := [Color("#6f8c42"), Color("#7f9548"), Color("#64823d"), Color("#8c9550")]
	var slab := [Color("#b3a28d"), Color("#ac9a84"), Color("#bbab97"), Color("#b09a88")]
	var tone := FastNoiseLite.new()
	tone.seed = 3
	tone.frequency = 0.05
	_track.terrain.build_mesh(self, _world.sand(), func(at: Vector3, _n: Vector3) -> Color:
		var p := Vector2(at.x, at.z)
		var dim := _rng.randf() * 0.045
		if lawn(p):
			return PaperKit.lin((grass[_rng.randi() % 4] as Color).darkened(dim))
		if paved(p):
			return PaperKit.lin((slab[posmod(int(floorf(p.x / 6.0)) + int(floorf(p.y / 6.0)), 2)] as Color).darkened(dim * 0.3))
		var dry := Color("#cbb48e").lerp(Color("#bda27a"), clampf(tone.get_noise_2d(p.x, p.y) * 1.5 + 0.45, 0.0, 1.0))
		return PaperKit.lin(dry.lerp(Color("#94795a"), 1.0 - smoothstep(-2.8, -2.35, at.y))), Callable(), func(p: Vector2) -> bool: return not lawn(p) and not paved(p))


## Turquoise over the sand, blue further out.
func _sea() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	_world.materials.append(m)
	var b := PaperKit.Builder.new(4)
	var r := _track.terrain.area
	var tint := func(p: Vector2) -> Color:
		var off := p.y - 98.0
		var c := Color("#a6ebe2").lerp(Color("#74d2dc"), smoothstep(0.0, 34.0, off)).lerp(Color("#52b0d8"), smoothstep(30.0, 110.0, off))
		return PaperKit.lin(c)
	var cell := 9.0
	var x := r.position.x
	while x < r.end.x:
		var z := 60.0
		while z < r.end.y:
			var c := [Vector2(x, z), Vector2(x + cell, z), Vector2(x + cell, z + cell), Vector2(x, z + cell)]
			if c.any(func(q): return _track.terrain.at(q) < -2.8):
				b.quad4(Vector3(c[0].x, -3.0, c[0].y), Vector3(c[1].x, -3.0, c[1].y), Vector3(c[2].x, -3.0, c[2].y), Vector3(c[3].x, -3.0, c[3].y), Vector3.UP, tint.call(c[0]), tint.call(c[1]), tint.call(c[2]), tint.call(c[3]))
			z += cell
		x += cell
	_add(b, m, false)


## The strip where the waves come and go, over sand and road alike.
func _surf() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := _track.terrain.area
	var cell := 2.0
	var height := func(p: Vector2) -> float:
		var h := _track.terrain.at(p)
		var i := _track.nearest(p)
		if i >= 0:
			var lat := (p - _track.pts[i]).dot(_track.nrm[i])
			var over := p.distance_to(_track.pts[i])
			if over < Track.WIDTH * 0.5 + _track.extra[0 if lat >= 0.0 else 1][i] + 0.4:
				h = maxf(h, _track.elev[i] + 0.02)
		return h
	var x := r.position.x
	while x < r.end.x:
		var z := 74.0
		while z < 128.0:
			var c := [Vector2(x, z), Vector2(x + cell, z), Vector2(x + cell, z + cell), Vector2(x, z + cell)]
			var h := c.map(height)
			if h.any(func(v): return v < -2.6) and h.any(func(v): return v > -3.75):
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_uv2(Vector2(h[k], 0))
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(c[k].x, h[k], c[k].y))
			z += cell
		x += cell
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/surf.gdshader")
	_world.materials.append(m)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	add_child(node)


## The wide decks the funfair stands on, on legs in the sea.
func _decks() -> void:
	var b := PaperKit.Builder.new(6)
	var planks := [Color("#8a7059"), Color("#846a54"), Color("#90765e"), Color("#7d644e")]
	for r: Rect2 in DECKS:
		var n := int(r.size.y / 0.5)
		for k in n:      # boards half a metre wide, butted end to end at a different place in every row
			var z := r.position.y + k * 0.5
			var x := r.position.x
			var stop := x + 3.0 + fmod(k * 5.7, 9.0)
			var piece := k
			while x < r.end.x:
				stop = minf(stop, r.end.x)
				b.quad(Vector3(x, DECK, z), Vector3(stop - 0.05, DECK, z), Vector3(stop - 0.05, DECK, z + 0.46), Vector3(x, DECK, z + 0.46), Vector3.UP, PaperKit.lin(planks[(piece * 7 + piece / 3) % 4]))
				x = stop
				stop += 12.0
				piece += 5
		b.quad(Vector3(r.position.x, DECK - 0.03, r.position.y), Vector3(r.end.x, DECK - 0.03, r.position.y), Vector3(r.end.x, DECK - 0.03, r.end.y), Vector3(r.position.x, DECK - 0.03, r.end.y), Vector3.UP, PaperKit.lin(Color("#3f2f24")))
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for e in 4:
			var a: Vector2 = c[e]
			var z: Vector2 = c[(e + 1) % 4]
			var along := (z - a).normalized()
			var out := Vector3(along.y, 0, -along.x)
			var long := a.distance_to(z)
			b.quad(Vector3(a.x, DECK - 0.6, a.y), Vector3(z.x, DECK - 0.6, z.y), Vector3(z.x, DECK, z.y), Vector3(a.x, DECK, a.y), out, PaperKit.lin(Color("#6f4a2c")))
			var seaward := _track.clearance((a + z) * 0.5, true) > 9.0
			for k in int(long / 4.0) + 1:
				var p := a + along * minf(k * 4.0, long) - Vector2(out.x, out.z) * 0.3
				b.box(Vector3(p.x, -2.2, p.y), Vector3(0.5, 5.4, 0.5), Transform3D(), Color("#5a3b28"))
				if seaward:
					b.box(Vector3(p.x, DECK + 0.5, p.y), Vector3(0.16, 1.0, 0.16), Transform3D(), Color("#fbf5e6"))
					if k % 2 == 0:
						b.box(Vector3(p.x, DECK + 1.1, p.y), Vector3(0.3, 0.3, 0.3), Transform3D(), Color("#ffdf8a"), Color(-1, 0, 0), true)
			if seaward:
				for y: float in [0.45, 0.9]:
					var mid := (a + z) * 0.5 - Vector2(out.x, out.z) * 0.3
					b.box(Vector3(mid.x, DECK + y, mid.y), Vector3(maxf(absf(along.x) * long, 0.1), 0.1, maxf(absf(along.y) * long, 0.1)), Transform3D(), Color("#fbf5e6"))
	# Bulbs strung on poles down both sides of the pier road.
	var s := _track._nearest_s_of(Vector2(128, 88))
	var stop := _track._nearest_s_of(Vector2(90, 192))
	while s < stop:
		var i := _track.index_at(s)
		for side: float in [-1.0, 1.0]:
			var p := _track.pts[i] + _track.nrm[i] * side * (Track.WIDTH * 0.5 + 0.75)
			b.box(Vector3(p.x, _track.elev[i] + 1.7, p.y), Vector3(0.14, 3.4, 0.14), Transform3D(), Color("#fbf5e6"))
			b.box(Vector3(p.x, _track.elev[i] + 3.5, p.y), Vector3(0.36, 0.36, 0.36), Transform3D(), Color("#ffdf8a"), Color(-1, 0, 0), true)
		s += 9.0
	_add(b, _world.mat)


## Boulders heaped along both sides of the sea wall, and round the lighthouse.
func _breakwater() -> void:
	var stone := [Color("#8a847c"), Color("#77716a"), Color("#989188")]
	var spots: Array = []
	var s := _track._nearest_s_of(Vector2(43, 192))
	var stop := _track._nearest_s_of(Vector2(0, 116))
	while s < stop:
		var i := _track.index_at(s)
		for side: float in [-1.0, 1.0]:
			for row in 3:
				var p := _track.pts[i] + _track.nrm[i] * side * (Track.WIDTH * 0.5 + 1.9 + row * 1.5 + _rng.randf_range(-0.4, 0.4)) + _track.tang[i] * _rng.randf_range(-0.8, 0.8)
				if _track.clearance(p, true) > Track.WIDTH * 0.5 + 1.2:
					spots.append(Vector3(p.x, minf(_track.elev[i] - 1.1 - row * 0.8, -1.6 - row * 0.55), p.y))
		s += 1.9
	for k in 60:
		var a := _rng.randf() * TAU
		var p := LIGHTHOUSE + Vector2(cos(a), sin(a)) * _rng.randf_range(5.0, 8.5)
		if _track.clearance(p, true) > Track.WIDTH * 0.5 + 1.5:
			spots.append(Vector3(p.x, -2.2 + _rng.randf() * 0.7, p.y))
	for kind in 3:
		var mine: Array = []
		for k in spots.size():
			if k % 3 == kind:
				mine.append(spots[k])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = boulder(60 + kind, stone)
		mm.instance_count = mine.size()
		for k in mine.size():
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.45)), mine[k]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _world.mat
		add_child(node)
	var b := PaperKit.Builder.new(9)
	Harbour._drum(b, Vector3(LIGHTHOUSE.x, -5.0, LIGHTHOUSE.y), 5.2, 5.6, Color("#a49c90"), Color("#c4bcae"), 12)
	_add(b, _world.mat)


static func boulder(seed_v: int, cols: Array) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var top := Vector3(rng.randf_range(-0.2, 0.2), 0.95, rng.randf_range(-0.2, 0.2))
	var low: Array = []
	var high: Array = []
	for k in 6:
		var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / 6.0
		low.append(Vector3(cos(a) * rng.randf_range(0.95, 1.3), -0.5, sin(a) * rng.randf_range(0.8, 1.1)))
		high.append(Vector3(cos(a) * rng.randf_range(0.6, 0.85), rng.randf_range(0.5, 0.8), sin(a) * rng.randf_range(0.5, 0.75)))
	for k in 6:
		var n := (k + 1) % 6
		for f: Array in [[low[k], low[n], high[n]], [low[k], high[n], high[k]], [high[k], high[n], top]]:
			var nm: Vector3 = (f[1] - f[0]).cross(f[2] - f[0]).normalized()
			if nm.dot(f[0] + f[1] + f[2]) < 0.0:
				nm = -nm
			var ink := PaperKit.lin(cols[rng.randi() % cols.size()])
			b.tri3(f[0], f[1], f[2], nm, ink, ink, ink)
	return b.mesh()


## Rows of huts just inside the edge of the run-off, facing the road, where a car that strays will find them.
func _hut_rows() -> void:
	for run: Array in [[-62, 0, 12], [6, 0, 9], [116, -20, 10], [160, -20, 8], [214, 54, 4], [-104, 58, 6]]:
		var s := _track._nearest_s_of(Vector2(run[0], run[1]))
		for k in int(run[2]):
			var i := _track.index_at(s + k * 2.9)
			for side in [1, 0]:
				if _track.kind[side][i] != Track.OPEN or _track.extra[side][i] < 5.0:
					continue
				var way := 1.0 if side == 0 else -1.0
				var p: Vector2 = _track.pts[i] + _track.nrm[i] * way * (Track.WIDTH * 0.5 + _track.extra[side][i] - 1.0)
				var face := -_track.nrm[i] * way
				huts.append([Vector3(p.x, _track.elev[i], p.y), atan2(face.x, face.y), huts.size()])
				break


# --- what moves -------------------------------------------------------------------------------------------

func _flock() -> void:
	var b := PaperKit.Builder.new(12)
	var white := PaperKit.lin(Color("#fdfdfa"))
	var grey := PaperKit.lin(Color("#b9c2c8"))
	b.quad(Vector3(0, 0, -0.28), Vector3(0, 0, 0.32), Vector3(0.75, 0.05, 0.16), Vector3(0.75, 0.05, -0.14), Vector3.UP, white)
	b.tri3(Vector3(0.75, 0.05, 0.16), Vector3(0.75, 0.05, -0.14), Vector3(1.45, -0.06, -0.24), Vector3.UP, white, grey, grey)
	_wings = MultiMesh.new()
	_wings.transform_format = MultiMesh.TRANSFORM_3D
	_wings.mesh = b.mesh()
	_wings.instance_count = 16
	for k in 8:
		_gulls.append([[Vector2(0, 150), Vector2(128, 110), Vector2(60, 180), Vector2(-60, 70)][k % 4], 9.0 + 3.1 * k, 8.0 + (k * 37 % 7), k * 1.9, 0.35 + 0.05 * (k % 3)])       # round where, how wide, how high, phase, pace
	var node := MultiMeshInstance3D.new()
	node.multimesh = _wings
	var m := Harbour._plain(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, 0, -100), Vector3(500, 30, 400))
	add_child(node)


func sounds(sfx: Sfx) -> void:
	for spec: Array in [["waves", sfx.waves_loop()], ["organ", sfx.organ_loop()], ["wade", sfx.rain_loop()]]:
		var p := AudioStreamPlayer.new()
		p.stream = spec[1]
		p.volume_db = -80.0
		add_child(p)
		p.play()
		_sounds[spec[0]] = p


func show_halos(_on: bool) -> void:
	return


func update(delta: float, car: Car, quiet: bool) -> void:
	_clock += delta
	fair.update(delta)
	for k in _gulls.size():
		var g: Array = _gulls[k]
		var a: float = _clock * float(g[4]) * (1.0 if k % 2 == 0 else -1.0) + float(g[3])
		var way := 1.0 if k % 2 == 0 else -1.0
		var at: Vector3 = Vector3(g[0].x + cos(a) * float(g[1]), float(g[2]) + sin(_clock * 0.7 + k), g[0].y + sin(a) * float(g[1]))
		var turn := Basis(Vector3.UP, atan2(-sin(a) * way, cos(a) * way)) * Basis(Vector3.BACK, 0.3 * way)
		var beat := 0.45 * sin(_clock * 7.0 + k * 1.3) * smoothstep(-0.3, 0.5, sin(_clock * 0.6 + k * 2.0)) + 0.12
		_wings.set_instance_transform(k * 2, Transform3D(turn * Basis(Vector3.BACK, beat), at))
		_wings.set_instance_transform(k * 2 + 1, Transform3D(turn * Basis(Vector3.UP, PI) * Basis(Vector3.BACK, beat) * Basis.from_scale(Vector3(1, 1, -1)), at))
	if _sounds.is_empty():
		return
	var sea := clampf(1.0 - (92.0 - car.pos.y) / 95.0, 0.0, 1.0)
	(_sounds["waves"] as AudioStreamPlayer).volume_db = -80.0 if quiet else lerpf(-34.0, -14.0, sea)
	var near := clampf(1.0 - car.pos.distance_to(SOUND_AT) / 120.0, 0.0, 1.0)
	(_sounds["organ"] as AudioStreamPlayer).volume_db = -80.0 if quiet or near <= 0.0 else lerpf(-42.0, -13.0, sqrt(near))
	var wading := not car.airborne and _track.paving_at(car.s) == "wash" and car.speed() > 4.0
	var player := _sounds["wade"] as AudioStreamPlayer
	player.volume_db = -80.0 if quiet else move_toward(player.volume_db, -12.0 + minf(car.speed() / 6.0, 5.0) if wading else -60.0, delta * 160.0)
