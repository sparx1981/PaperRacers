class_name Place
extends Node3D
## One themed level: the shape of its land, its colours, what grows there, its landmarks and whatever moves.
## Each level is a script of its own that fills these in. `look` and `land` are asked for while the track is
## still being laid out, so they are static.
##
## look() may hold:
##   low       how far the land lies below the road's surface
##   bank      how steeply the land may fall away beside the road (metres down for each metre out)
##   ledges    true where rock wears into steps
##   sea       height of the water, where there is any
##   snow      true where snow lies whatever the weather
##   road, loam, under [2], ends, mud, boards [n], kerb [2], wall [3], line: colours of the road and its edges
##   rail      "timber", "stone", "rope", "steel" or "lacquer": the sides of bridges. rail_cols [3]
##   legs      "timber", "none", "stone" or "steel": what holds the bridges up. leg_col
##   paving    {name: {"cols": [...], "long": metres each, "side": colour, "grip": 0 to 1}}
##   rut, strata   the ground's own material
##   sky       {weather: a row like Weather.SKIES}
##   dusk      three rows like Weather.DUSK, for a level that starts at sunset
##   fall      what drifts down in clear weather: {"speed", "size", "sway", "ink", "share"}
##   lamps     false where no lamp posts stand; lamp_col, lamp_glow otherwise
##   dust, props, shade

var glows: Array = []       # [Vector2, radius, Color]: light on the ground after dark
var scenery: Scenery
var _track: Track
var _world: World
var _mat: ShaderMaterial    # plain card
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _halos: MeshInstance3D
var _halo_list: Array = []  # [place, radius, colour]
var _halos_on := false
var _halo_mat: ShaderMaterial
var _first := [0, 0]        # how many lights there were before the pop-ups
var _sounds := {}
var _sfx: Sfx
var _grass_box: Node3D
var _grass_mat: ShaderMaterial


static func look() -> Dictionary:
	return {}


## The wild land at p, before the road is laid. `t` lends its noise.
static func land(p: Vector2, t: Terrain) -> float:
	return t.roll(p) * 3.0


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_mat = world.mat
	_rng.seed = 5
	make()
	_first = [_halo_list.size(), glows.size()]
	_light_halos()


## Everything that pops up, and the lights that go with it. Done again if the scenery is built anew.
func furnish() -> void:
	_halo_list.resize(_first[0])
	glows.resize(_first[1])
	dress()
	_light_halos()


# --- for each level to fill in ---------------------------------------------------------------------------

## The land and whatever stands there for good.
func make() -> void:
	pass


## The kinds of country, chosen by region; or one for the exact spot from biome_at.
func biomes() -> Array:
	return Scenery.FOREST


## A biome for this very spot, {} for bare ground, or null to go by region.
func biome_at(_p: Vector2) -> Variant:
	return null


## How far apart plants stand, next to usual.
func spacing() -> float:
	return 1.2


## Add this level's own plants and clutter to the library of meshes.
func library(_lib: Dictionary) -> void:
	pass


## Stand up the landmarks.
func dress() -> void:
	pass


func move(_delta: float, _car: Car, _entries: Array, _dark: float, _quiet: bool) -> void:
	pass


## [[name, stream], ...] of looped sounds; `move` sets how loud they are.
func loops(_sfx_kit: Sfx) -> Array:
	return []


func new_race() -> void:
	pass


# --- shared --------------------------------------------------------------------------------------------------

func update(delta: float, car: Car, entries: Array, dark: float, quiet: bool) -> void:
	_clock += delta
	if _grass_mat:
		_grass_mat.set_shader_parameter("car", Vector3(car.pos.x, car.y, car.pos.y))
	move(delta, car, entries, dark, quiet)


func sounds(sfx: Sfx) -> void:
	_sfx = sfx
	for spec: Array in loops(sfx):
		var p := LoopPlayer.new(spec[1])
		add_child(p)
		p.play()
		_sounds[spec[0]] = p


## Fade a loop by how near the car is to a place.
func near_sound(name: String, car: Car, at: Vector2, reach: float, loud: float, quiet: bool, delta: float) -> void:
	if not _sounds.has(name):
		return
	var want := -80.0 if quiet else lerpf(-60.0, loud, sqrt(clampf(1.0 - car.pos.distance_to(at) / reach, 0.0, 1.0)))
	var p: LoopPlayer = _sounds[name]
	p.loud = move_toward(p.loud, want, delta * 60.0)


func show_halos(on: bool) -> void:
	_halos_on = on
	if _halos:
		_halos.visible = on


## A soft glow that hangs in the air after dark, and lights the ground below it.
func glow(at: Vector3, r: float, col: Color, ground := 1.6) -> void:
	_halo_list.append([at, r, col])
	if ground > 0.0:
		glows.append([Vector2(at.x, at.z), r * ground, col])


func _light_halos() -> void:
	if _halos:
		_halos.queue_free()
		_halos = null
	if _halo_list.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h: Array in _halo_list:
		var r: float = h[1]
		st.set_color(Color(h[2], 0.15))
		st.set_uv2(Vector2.ZERO)
		st.set_normal(Vector3.UP)
		var tilt := Basis(Vector3.RIGHT, -PI * 0.5)      # flat, to be seen from above
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_uv(c * 1.7)
			st.add_vertex(h[0] + tilt * Vector3(c.x, c.y, 0) * r)
	if _halo_mat == null:
		_halo_mat = ShaderMaterial.new()
		_halo_mat.shader = preload("res://shaders/halo.gdshader")
		_world.materials.append(_halo_mat)
	_halos = MeshInstance3D.new()
	_halos.visible = _halos_on
	_halos.mesh = st.commit()
	_halos.material_override = _halo_mat
	_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halos)


func add(b: PaperKit.Builder, mat: Material = null, shadows := true, under: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat if mat else _mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if under:
		under.add_child(m)
	return m


## The ground, in one material, painted by `paint(p: Vector2, height, normal) -> Color`.
func ground(mat: Material, paint: Callable, soft := false) -> void:
	_track.terrain.build_mesh(self, mat, func(at: Vector3, n: Vector3) -> Color:
		var c: Color = paint.call(Vector2(at.x, at.z), at.y, n)
		return PaperKit.lin(c.darkened(_rng.randf() * 0.05)), Callable(), (func(_p: Vector2) -> bool: return true) if soft else Callable())


## Water wherever the land lies below `level`, tinted by `tint(p) -> Color`.
func water(level: float, tint: Callable, shader := "water", within := Rect2()) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	_world.materials.append(m)
	var b := PaperKit.Builder.new(4)
	var r := _track.terrain.area if within.size == Vector2.ZERO else within
	var cell := 6.0
	var x := r.position.x
	while x < r.end.x:
		var z := r.position.y
		while z < r.end.y:
			var c := [Vector2(x, z), Vector2(x + cell, z), Vector2(x + cell, z + cell), Vector2(x, z + cell)]
			if c.any(func(q): return _track.terrain.at(q) < level + 0.25) or _track.terrain.at(Vector2(x, z) + Vector2.ONE * cell * 0.5) < level + 0.25:
				var v := c.map(func(q): return Vector3(q.x, level, q.y))
				b.quad4(v[0], v[1], v[2], v[3], Vector3.UP, PaperKit.lin(tint.call(c[0])), PaperKit.lin(tint.call(c[1])), PaperKit.lin(tint.call(c[2])), PaperKit.lin(tint.call(c[3])))
			z += cell
		x += cell
	add(b, m, false)
	return m


## A point beside or on the road at lap distance s, in the world.
func edge(s: float, lat: float, y := 0.0) -> Vector3:
	var p := _track.pos_at(s, lat)
	return Vector3(p.x, _track.deck(s) + y, p.y)


## Turned to lie along the road at s: +z runs with the traffic and +x is its left.
func along(s: float, lat := 0.0, y := 0.0) -> Transform3D:
	var t := _track.tang[_track.index_at(s)]
	return Transform3D(Basis(Vector3.UP, atan2(t.x, t.y)), edge(s, lat, y))


## A drystone wall over the land from point to point: rough stones, no two courses quite level.
func field_wall(b: PaperKit.Builder, line: Array, h := 0.9, cols := [Color("#9a9184"), Color("#857d72"), Color("#aaa193")]) -> void:
	for k in line.size() - 1:
		var a: Vector2 = line[k]
		var c: Vector2 = line[k + 1]
		var n := maxi(int(a.distance_to(c) / 1.6), 1)
		var side := (c - a).normalized().orthogonal() * 0.28
		for i in n:
			var p := a.lerp(c, float(i) / n)
			var q := a.lerp(c, float(i + 1) / n)
			if _track.clearance((p + q) * 0.5) < Track.WIDTH * 0.5 + 1.6 or scenery_gorge((p + q) * 0.5):
				continue
			var y0 := _track.ground(p)
			var y1 := _track.ground(q)
			var t0 := y0 + h * (0.92 + 0.16 * sin(p.x * 3.1 + p.y * 2.3))
			var t1 := y1 + h * (0.92 + 0.16 * sin(q.x * 3.1 + q.y * 2.3))
			for s: float in [-1.0, 1.0]:
				var o := Vector3(side.x, 0, side.y) * s
				b.quad(Vector3(p.x, y0 - 0.4, p.y) + o, Vector3(q.x, y1 - 0.4, q.y) + o, Vector3(q.x, t1, q.y) + o, Vector3(p.x, t0, p.y) + o, o.normalized(), PaperKit.lin(cols[i % 2]))
			var o1 := Vector3(side.x, 0, side.y) * 1.25
			b.quad(Vector3(p.x, t0 + 0.04, p.y) - o1, Vector3(q.x, t1 + 0.04, q.y) - o1, Vector3(q.x, t1 + 0.04, q.y) + o1, Vector3(p.x, t0 + 0.04, p.y) + o1, Vector3.UP, PaperKit.lin(cols[2] if i % 3 else cols[0]))


func scenery_gorge(p: Vector2) -> bool:
	return _track.terrain.in_gorge(p)


## A flat strip of water along the bottom of a gorge, between a and c, both ways as far as the land will hold it.
func stream(a: Vector2, c: Vector2, out: Vector2, far: float, level: float, tint: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	_world.materials.append(m)
	var mid := (a + c) * 0.5
	var back := 0.0
	while back > -70.0 and absf(_track.ground(mid + out * (back - 3.0)) - level) < 0.9:
		back -= 3.0
	# The banks wander, with a rim of shingle and boulders along them.
	var b := PaperKit.Builder.new(6)
	var banks := PaperKit.Builder.new(7)
	var wide := (c - a) * 0.5
	var steps := maxi(int((far - back) / 3.0), 1)
	var bank := func(k: int, s: float) -> Vector2:
		var u := lerpf(far, back, float(k) / steps)
		return mid + out * u + wide * s * (1.0 if k == 0 else 0.92 + 0.2 * sin(u * 0.31 + s * 1.7) + 0.1 * sin(u * 0.83 + s))
	for k in steps:
		var v := [bank.call(k, -1.0), bank.call(k, 1.0), bank.call(k + 1, 1.0), bank.call(k + 1, -1.0)]
		var w := v.map(func(e): return Vector3(e.x, level, e.y))
		b.quad(w[0], w[1], w[2], w[3], Vector3.UP, PaperKit.lin(tint))
		for s: float in [-1.0, 1.0]:
			var p: Vector2 = v[0] if s < 0.0 else v[1]
			var q: Vector2 = v[3] if s < 0.0 else v[2]
			var o := wide.normalized() * s * (1.1 + 0.5 * sin(k * 2.1 + s))
			var e := wide.normalized() * s * (1.1 + 0.5 * sin((k + 1) * 2.1 + s))
			banks.quad(Vector3(p.x, level + 0.05, p.y), Vector3(q.x, level + 0.05, q.y), Vector3(q.x + e.x, level + 0.09, q.y + e.y), Vector3(p.x + o.x, level + 0.09, p.y + o.y), Vector3.UP, PaperKit.lin([Color("#a39a86"), Color("#948b78"), Color("#b0a792")][k % 3]))
			if (k * 5 + int(s)) % 3 == 0:
				var r := 0.5 + 0.4 * absf(sin(k * 1.9 + s))
				Folds.lathe(banks, Folds.at(p.x, level, p.y, k), [[r, -0.2], [r * 0.9, r * 0.5], [0.0, r * 0.9]], [Color("#7f786c"), Color("#9a9184")], 6, 0.14)
	add(b, m, false)
	add(banks, null, false)


## Falling water between two top points, spilling out by `throw` and down to `foot`, in its own material.
func curtain(a: Vector3, c: Vector3, throw: Vector3, foot: float, tint := Color("#8fd6e6"), solid := 0.95) -> ShaderMaterial:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := a.distance_to(c)
	var rows := 10
	var n := maxi(int(wide / 1.5), 1)
	var at := func(u: float, v: float) -> Vector3:
		var p := a.lerp(c, u)
		var fall := p.y - foot
		return p + throw * sqrt(v) + Vector3(0, -fall * v, 0)
	for r in rows:
		for k in n:
			var u0 := float(k) / n
			var u1 := float(k + 1) / n
			var v0 := float(r) / rows
			var v1 := float(r + 1) / rows
			for q: Array in [[u0, v0], [u1, v0], [u1, v1], [u0, v0], [u1, v1], [u0, v1]]:
				var edge_soft := 1.0 - 0.7 * pow(absf(q[0] * 2.0 - 1.0), 8.0)
				st.set_color(Color(tint, solid * edge_soft))
				st.set_uv(Vector2(q[0] * wide, q[1] * (a.y - foot + throw.length())))
				st.set_normal(Vector3.UP)
				st.add_vertex(at.call(q[0], q[1]))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/curtain.gdshader")
	_world.materials.append(m)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return m


## Fires that never go out, all in one mesh: [[foot, width, height], ...]. Three flames to a fire.
func blaze(spots: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in spots:
		for k in 3:
			var size: float = [1.0, 0.72, 0.6][k]
			var a := k * 2.4 + float(f[1])
			var foot: Vector3 = f[0] + (Vector3(cos(a), 0, sin(a)) * float(f[1]) * 0.3 if k else Vector3.ZERO)
			st.set_color(Color(_rng.randf(), 0, 0))
			st.set_uv2(Vector2(float(f[1]), float(f[2])) * size)
			_card(st, foot)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blaze.gdshader")
	return _drift(st, m)


## Puffs, sparks or spouts, all in one mesh: [[place, first size, how many, phase], ...]. `how` sets the shader.
func plume(spots: Array, cols: Array, how: Dictionary) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in spots:
		for k in int(f[2]):
			st.set_color(Color(cols[k % cols.size()], clampf(float(f[3]) if f.size() > 3 else 1.0, 0.05, 1.0)))
			st.set_uv2(Vector2(float(f[1]) * _rng.randf_range(0.7, 1.3), (k + _rng.randf()) / float(f[2])))
			_card(st, f[0])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/plume.gdshader")
	for key: String in how:
		m.set_shader_parameter(key, how[key])
	_world.materials.append(m)
	return _drift(st, m)


## Grass over the land beside the road. `tone(p) -> Color`, or a colour with no alpha where none should grow.
## `gap` is metres between tufts and `reach` how far from the road it goes.
func meadow(gap: float, reach: float, tone: Callable) -> void:
	if _grass_box:
		_grass_box.queue_free()
		_grass_box = null
	if scenery.quality == "low":
		return
	if scenery.quality == "medium":
		gap *= 1.35
	_grass_box = Node3D.new()
	add_child(_grass_box)
	if _grass_mat == null:
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = preload("res://shaders/grass.gdshader")
		_world.materials.append(_grass_mat)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a := k * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * (0.08 + 0.05 * k)
		var tip := foot * 1.9 + Vector3(0, 0.62 + 0.34 * sin(k * 2.7) * 0.6 + 0.12, 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.085
		for q: Array in [[foot - side, 0.0], [foot + side, 0.0], [tip, 1.0]]:
			st.set_uv(Vector2(0.5, q[1]))
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0] - Vector3(0, 0.05, 0))
	var tuft := st.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var patches := {}
	var area := _track.terrain.area
	var z := area.position.y
	while z < area.end.y:
		var x := area.position.x
		while x < area.end.x:
			var p := Vector2(x + rng.randf_range(-0.5, 0.5) * gap, z + rng.randf_range(-0.5, 0.5) * gap)
			x += gap
			var near := _track.clearance(p)
			if near < Track.WIDTH * 0.5 + 1.0 or near > reach:
				continue
			var c: Color = tone.call(p)
			if c.a <= 0.0:
				continue
			var key := Vector2i((p / 28.0).floor())
			if not patches.has(key):
				patches[key] = []
			var size := rng.randf_range(0.9, 1.65) * c.a
			var lin := PaperKit.lin(c.darkened(rng.randf() * 0.16))
			lin.a = rng.randf()
			patches[key].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size, size)), Vector3(p.x, _track.ground(p), p.y)), lin])
		z += gap
	for key: Vector2i in patches:
		var list: Array = patches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = tuft
		mm.instance_count = list.size()
		for k in list.size():
			mm.set_instance_transform(k, list[k][0])
			mm.set_instance_color(k, list[k][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _grass_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grass_box.add_child(node)


func _card(st: SurfaceTool, at: Vector3) -> void:
	st.set_normal(Vector3.UP)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(c)
		st.add_vertex(at)


func _drift(st: SurfaceTool, m: ShaderMaterial) -> MeshInstance3D:
	var node := node_of(st.commit(), m)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 30.0
	add_child(node)
	return node


func s_near(x: float, z: float) -> float:
	return _track._nearest_s_of(Vector2(x, z))


# --- landmarks that pop up --------------------------------------------------------------------------------

## Stand a mesh at p, unfolding with the rest. False if it would be on the road.
func put(mesh: Mesh, p: Vector2, yaw := 0.0, clear := 3.0, flap := 0.6, size := 1.0, mat: Material = null) -> bool:
	var need := Track.WIDTH * 0.5 + minf(clear, 6.0) * 0.75 + 0.6
	for step in 9:      # shuffled back from the road if it stands too near
		var i := _track.nearest(p)
		if i < 0 or _track.clearance(p) >= need:
			break
		p += (p - _track.pts[i]).normalized()
	if _track.clearance(p) < need:
		if OS.has_feature("editor"):
			print("%s: no room at %s" % [_track.id, p.round()])
		return false
	scenery._place({"mesh": mesh}, mat if mat else scenery_mat, p, yaw, size, flap)
	scenery._keep_clear.append([p, clear])
	return true

var scenery_mat: Material


## Stand a ready-made node (one with moving parts) at p and a height.
func stand(node: Node3D, p: Vector2, yaw := 0.0, clear := 3.0, flap := 0.8, y: Variant = null) -> void:
	scenery._stand(node, p, yaw, float(y) if y != null else scenery._floor(p, clear * 0.6), flap)
	if clear > 0.0:
		scenery._keep_clear.append([p, clear])


func node_of(mesh: Mesh, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat else _mat
	return m


## Keep plants off a patch of ground.
func keep(p: Vector2, r: float) -> void:
	scenery._keep_clear.append([p, r])


## Something arched over the road at the spot nearest (x, z), facing the traffic.
func over_road(mesh: Mesh, x: float, z: float, flap := 0.9, sink := 0.3) -> void:
	var i := _track.nearest(Vector2(x, z))
	var node := node_of(mesh)
	scenery._stand(node, _track.pts[i], atan2(-_track.tang[i].x, -_track.tang[i].y), _track.elev[i] - sink, flap)
	scenery._keep_clear.append([_track.pts[i], 12.0])


## Beside the road at lap distance s, `off` metres beyond its edge, facing it.
func beside(mesh: Mesh, s: float, left: bool, off: float, clear := 3.0, flap := 0.6, size := 1.0, turn := 0.0) -> bool:
	var i := _track.index_at(s)
	var out := _track.nrm[i] * (1.0 if left else -1.0)
	var p: Vector2 = _track.pts[i] + out * (Track.WIDTH * 0.5 + _track.extra[0 if left else 1][i] + _track.soft[0 if left else 1][i] + off)
	return put(mesh, p, atan2(-out.x, -out.y) + turn, clear, flap, size)


## The usual trackside things: flags by the start and at the jumps, spectators, boards.
func trackside(boards: Array = [], crowds: Array = []) -> void:
	var pal := scenery._palette(3)
	for k in 6:
		_small(scenery._variant("flag", pal, k), Vector2(8 + k * 9.0, -8.2), 0.0)
	for jump: Dictionary in _track.jumps:
		for k in 4:
			var at := _track.index_at(jump.lip - 13.0 + k * (jump.gap + 26.0) / 3.0)
			for side: float in [-1.0, 1.0]:
				_small(scenery._variant("flag", pal, k), _track.pts[at] + _track.nrm[at] * side * (7.6 + _track.extra[0 if side > 0.0 else 1][at]), 0.0 if side > 0.0 else PI)
	for c: Array in crowds:       # [x, z, turn, how many, step x, step z]
		for k in int(c[3]):
			_small(scenery._variant("spectators", pal, 30 + k * 3), Vector2(c[0] + k * float(c[4]), c[1] + k * float(c[5])), c[2])
	for c: Array in boards:       # [x, z, turn]
		_small(scenery._variant("board", pal, int(absf(c[0] + c[1]))), Vector2(c[0], c[1]), c[2], 2.4)


func _small(v: Dictionary, p: Vector2, yaw: float, clear := 1.6) -> void:
	if _track.clearance(p) > Track.WIDTH * 0.5 + 1.0 and not scenery._in_gorge(p):
		scenery._place(v, scenery_mat, p, yaw, 1.0, 0.5)
		scenery._keep_clear.append([p, clear])


# --- people and vehicles shared between levels --------------------------------------------------------------

var _crowd: ShaderMaterial
var _crowd_rng := RandomNumberGenerator.new()


## The watching crowd's own material, which has them jump up as cars come by.
func crowd() -> ShaderMaterial:
	if not _crowd:
		_crowd = ShaderMaterial.new()
		_crowd.shader = preload("res://shaders/crowd.gdshader")
		_world.materials.append(_crowd)
	return _crowd


## Rows of plank seats on a scaffold with people on them, their backs along z = 0 and climbing toward -z.
func bleacher(rows: int, wide: float, seed_v: int, seat: Color, team: Color) -> Node3D:
	_crowd_rng.seed = 700 + seed_v
	var b := PaperKit.Builder.new(seed_v)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		var y := 0.7 + r * 0.62
		var z := -(r + 0.5) * 0.95
		b.box(Vector3(0, y - 0.06, z + 0.1), Vector3(wide, 0.12, 0.72), Folds.I, seat if r % 2 == 0 else seat.lightened(0.1))
		b.box(Vector3(0, y - 0.35, z + 0.44), Vector3(wide, 0.46, 0.06), Folds.I, seat.darkened(0.25))
		var x := -wide * 0.5 + 0.4
		while x < wide * 0.5 - 0.2:
			if _crowd_rng.randf() < 0.86:
				Stadium._person(st, Vector3(x + _crowd_rng.randf_range(-0.05, 0.05), y, z), _crowd_rng, team)
			x += 0.72
	var deep := rows * 0.95
	var tall := 0.7 + rows * 0.62
	for k in 4:
		var x := -wide * 0.5 + 0.15 + k * (wide - 0.3) / 3.0
		b.box(Vector3(x, tall * 0.5, -deep), Vector3(0.12, tall + 1.0, 0.12), Folds.I, Color("#5d6873"))
		Folds.strut(b, Vector3(x, 0.1, 0), Vector3(x, tall - 0.6, -deep), 0.1, Color("#5d6873"))
	b.box(Vector3(0, tall + 0.45, -deep), Vector3(wide, 0.08, 0.08), Folds.I, Color("#c9ced2"))
	b.box(Vector3(0, 0.45, 0.06), Vector3(wide, 0.8, 0.08), Folds.I, team)
	b.box(Vector3(0, 0.45, 0.11), Vector3(wide, 0.12, 0.03), Folds.I, Color("#efe6d4"))
	var node := node_of(b.mesh())
	var people := node_of(st.commit(), crowd())
	people.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(people)
	return node


## One of the printed-card vehicles and stands, with its advert.
func kit(kind: String, seed_v: int) -> Node3D:
	var made := ArenaKit.make(kind, seed_v)
	var node := node_of(made["mesh"])
	if made.get("poster"):
		node.add_child(Neon.node(made["poster"], _world.prints))
	return node


## Stand a node across the road at the spot nearest (x, z).
func across(node: Node3D, x: float, z: float, flap := 0.9, sink := 0.3) -> void:
	var i := _track.nearest(Vector2(x, z))
	scenery._stand(node, _track.pts[i], atan2(-_track.tang[i].x, -_track.tang[i].y), _track.elev[i] - sink, flap)
	scenery._keep_clear.append([_track.pts[i], 11.0])
