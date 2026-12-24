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
var _clock := 0.0
var _edge: ShaderMaterial       # the strip where the waves come and go
static var _swell := 0.0        # the time it goes by
var _sounds := {}
var _sharks: Array = []         # [node, middle, how wide a circle, where on it]


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_rng.seed = 83
	_land()
	_sea()
	_surf()
	_shelves()
	_decks()
	_breakwater()
	fair = Funfair.new()
	add_child(fair)
	fair.setup(track, world.mat)
	_hut_rows()
	for k in 2:                 # sharks going round, one off the breakwater and one by the pier
		var fish := Scenery.place_mesh(preload("res://assets/models/statues/shark.res"), world.mat, Folds.I)
		add_child(fish)
		_sharks.append([fish, [Vector2(21, 137), Vector2(76, 142)][k], [8.0, 6.5][k], k * 2.0])
	for f: Array in FAIR:
		glows.append([f[1], 15.0, Color(1.0, 0.72, 0.42) * 0.85])
	for y in 8:                 # bulbs along the pier
		glows.append([Vector2(128, 92 + y * 13.0), 11.0, Color(1.0, 0.78, 0.48) * 0.55])
	for x in 5:
		glows.append([Vector2(118 - x * 10.0, 192), 10.0, Color(1.0, 0.78, 0.48) * 0.5])
	glows.append([LIGHTHOUSE, 22.0, Color(1.0, 0.9, 0.7) * 0.6])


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
		return PaperKit.lin(dry.lerp(Color("#94795a"), 1.0 - smoothstep(-2.8, -2.35, at.y))), Callable(), func(p: Vector2) -> bool: return not paved(p))


## Turquoise over the sand, blue further out.
func _sea() -> void:
	var m := _world.sea(-3.0)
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


## How high the water stands at p just now where the waves run up. The same sum as in surf.gdshader.
static func level(p: Vector2) -> float:
	var t := _swell * 0.95
	return -2.86 + 0.13 * sin(t + p.x * 0.045 + 0.7 * sin(p.x * 0.11)) + 0.05 * sin(t * 1.9 + p.x * 0.17 + p.y * 0.2)


## The road and its run-off stand a little above the sand where the waves reach them. There the sand slopes gently away from their
## edge, now farther out and now less, or the water would stop in a line as straight as the road's.
func _shelf(i: int, p: Vector2, out: float) -> float:
	var k := _washed(i)
	if k <= 0.0:
		return -99.0
	if p.y < _track.pts[i].y:      # towards the dunes it only has to reach them
		return lerpf(_track.elev[i] - 0.004, -3.06, smoothstep(0.0, 12.0 * k + 0.5, out))
	var wide := (8.5 + 2.6 * sin(p.x * 0.23) + 1.4 * sin(p.x * 0.57 + p.y * 0.4)) * k + 0.5
	return lerpf(_track.elev[i] - 0.004, -3.45, smoothstep(0.0, wide, out))


## 1 where the waves run over the road, less and less within thirty metres of there.
func _washed(i: int) -> float:
	var s := i * _track.length / _track.pts.size()
	for d in 16:
		if _track.paving_at(s + d * 2.0) == "wash" or _track.paving_at(s - d * 2.0) == "wash":
			return 1.0 - d / 16.0
	return 0.0


func _shelves() -> void:
	var b := PaperKit.Builder.new(5)
	var n := _track.pts.size()
	for side in 2:
		var way := 1.0 if side == 0 else -1.0
		var last: Array = []
		for step in n + 2:
			var i := step % n
			if step % 2:
				continue
			var row: Array = []
			for w in 9:
				var out := w * 1.5
				var p: Vector2 = _track.pts[i] + _track.nrm[i] * way * (Track.WIDTH * 0.5 + _track.extra[side][i] + out)
				var y := _shelf(i, p, out)
				if y < -50.0:
					row.clear()
					break
				row.append(Vector3(p.x, y, p.y))
			if not row.is_empty() and not last.is_empty():
				for w in 8:
					if row[w].y < -3.44 and last[w].y < -3.44:
						break
					var near := smoothstep(0.55, 1.0, _washed(i))
					var tone := func(k: float) -> Color: return PaperKit.lin(Color("#cdb596").lerp(Color("#a0825a"), near).lerp(Color("#c09a62"), k))
					var c0: Color = tone.call(w / 8.0)
					var c1: Color = tone.call((w + 1) / 8.0)
					b.quad4(last[w], row[w], row[w + 1], last[w + 1], Vector3.UP, c0, c0, c1, c1)
			last = row
	_add(b, _world._gravel, false)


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
			var out: float = p.distance_to(_track.pts[i]) - Track.WIDTH * 0.5 - _track.extra[0 if lat >= 0.0 else 1][i] - 0.4
			if out < 0.0:
				h = maxf(h, _track.elev[i] + 0.02)
			elif out < 14.0:
				h = maxf(h, _shelf(i, p, out))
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
	m.set_shader_parameter("relief", preload("res://assets/textures/relief_water.png"))
	_edge = m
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
	b.skin = PaperKit.PLANKS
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
	b.skin = PaperKit.BLOCKS
	Harbour._drum(b, Vector3(LIGHTHOUSE.x, -5.0, LIGHTHOUSE.y), 5.2, 5.6, Color("#a49c90"), Color("#c4bcae"), 12)
	_add(b, _world.mat)


static func boulder(seed_v: int, cols: Array) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	b.skin = PaperKit.ROCK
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

func sounds(sfx: Sfx) -> void:
	for spec: Array in [["waves", Sfx.loop("waves")], ["organ", Sfx.loop("fair")], ["wade", Sfx.loop("wade")]]:
		var p := LoopPlayer.new(spec[1])
		add_child(p)
		p.play()
		_sounds[spec[0]] = p


func show_halos(_on: bool) -> void:
	return


func update(delta: float, car: Car, quiet: bool) -> void:
	_clock += delta
	_swell = fposmod(_clock, 6600.0)
	_edge.set_shader_parameter("clock", _swell)
	fair.update(delta)
	for q: Array in _sharks:
		var a: float = _clock * 0.38 + q[3]
		var fish: Node3D = q[0]
		fish.position = Vector3(q[1].x + cos(a) * q[2], Terrain.SEA - 0.95 + 0.22 * sin(_clock * 0.9 + q[3]), q[1].y + sin(a) * q[2])
		fish.rotation = Vector3(0.0, -a + 0.09 * sin(_clock * 3.2), 0.05 * sin(_clock * 1.3))
	if _sounds.is_empty():
		return
	var sea := clampf(1.0 - (92.0 - car.pos.y) / 95.0, 0.0, 1.0)
	(_sounds["waves"] as LoopPlayer).loud = -80.0 if quiet else lerpf(-34.0, -14.0, sea)
	var near := clampf(1.0 - car.pos.distance_to(SOUND_AT) / 120.0, 0.0, 1.0)
	(_sounds["organ"] as LoopPlayer).loud = -80.0 if quiet or near <= 0.0 else lerpf(-42.0, -13.0, sqrt(near))
	var wading := not car.airborne and _track.awash(car.s) and car.speed() > 4.0
	var player := _sounds["wade"] as LoopPlayer
	player.loud = -80.0 if quiet else move_toward(player.loud, -12.0 + minf(car.speed() / 6.0, 5.0) if wading else -60.0, delta * 160.0)
