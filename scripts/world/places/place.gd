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
var smash: Array = []       # [kind, place, turn]: furniture the cars can go through, see smash_kit.gd. `make` fills it
var laps := 3               # how many the race has, for what waits until the last one
var chased := false         # the camera is a low one, that drives in under roofs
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
var _lit: Array = []        # [place, reach, colour] of lanterns in tunnels
var _lantern_glow: MeshInstance3D
var _first := [0, 0]        # how many lights there were before the pop-ups
var _sounds := {}
var _sfx: Sfx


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
	_light_lanterns()
	_first = [_halo_list.size(), glows.size()]
	_light_halos()


## Everything that pops up, and the lights that go with it. Done again if the scenery is built anew.
func furnish() -> void:
	_halo_list.resize(_first[0])
	glows.resize(_first[1])
	dress()
	if _track.def.theme in ["fair", "lakes", "airfield"]:
		balloons(34.0 if _track.def.theme == "fair" else 85.0)
	_workers()
	_light_halos()


## Whoever is busy in the fields, on the slopes or about the hangars.
func _workers() -> void:
	match _track.def.theme:
		"lakes":
			scenery.rounds([[Vector2(188, 86), 0.0], [Vector2(192, 78), 0.0], [Vector2(118, 42), 0.0], [Vector2(-26, 84), 0.0], [Vector2(-44, 78), 0.0]], 11.0, 6.0, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
				return Works.tractor(card, Color("#2f6fa8"), "cart", loop, 2.6, ground))
			scenery.rounds([[Vector2(-50, 78), 0.0], [Vector2(-32, 102), 0.0], [Vector2(4, 216), 0.0], [Vector2(238, 42), 0.0], [Vector2(-68, -18), 0.0]], 12.0, 6.5, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
				return Works.tractor(card, Color("#3f8a4a"), "sprayer", loop, 2.2, ground, 6.0))
		"hill":
			scenery.rounds([[Vector2(16, -19), 0.0], [Vector2(-8, -19), 0.0], [Vector2(-20, -19), 0.0], [Vector2(46, -19), 0.0], [Vector2(-32, 36), 0.0]], 10.0, 5.0, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
				return Works.tractor(card, Color("#c8402f"), "bales", loop, 2.6, ground), 0.3)
		"blossom":
			scenery.rounds([[Vector2(18, -17), 0.0], [Vector2(6, -17), 0.0], [Vector2(-12, 103), 0.0], [Vector2(-24, 103), 0.0], [Vector2(-30, 91), 0.0]], 9.0, 5.0, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
				return Works.tractor(card, Color("#e07a34"), "cart", loop, 2.2, ground))
		"aurora":
			scenery.rounds([[Vector2(118, -18), 0.0], [Vector2(-14, -18), 0.0], [Vector2(34, 72), 0.0], [Vector2(184, 66), 0.0], [Vector2(112, 18), 0.0]], 10.0, 5.2, func(loop: PackedVector2Array, ground: Callable, card: Material) -> Rig:
				return Works.groomer(card, Color("#d8402f"), loop, 2.4, ground), 0.35)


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


## How the grass grows, see Meadow.sow. By itself it covers whatever land was painted green.
func grass() -> Variant:
	return _track.look.get("grass", {})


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
	for fan: SmokeFan in _smokes:
		fan.update(delta)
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


## A lantern somewhere dark, that shines by day as well.
func lantern(at: Vector3, r: float, col: Color) -> void:
	_lit.append([at, r, col])


func show_lanterns(on: bool) -> void:
	if _lantern_glow:
		_lantern_glow.visible = on


func _light_lanterns() -> void:
	if _lit.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h: Array in _lit:
		st.set_color(h[2])
		st.set_uv2(Vector2(h[1], 0.0))
		_card(st, h[0], -1.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lantern.gdshader")
	_lantern_glow = _drift(st, m)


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
	m.material_override = mat if mat else Boards.skin(m.mesh, _mat)
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if under:
		under.add_child(m)
	return m


## The ground, in one material, painted by `paint(p: Vector2, height, normal) -> Color`.
func ground(mat: Material, paint: Callable, soft: Variant = true) -> void:
	_track.terrain.build_mesh(self, mat, func(at: Vector3, n: Vector3) -> Color:
		var c: Color = paint.call(Vector2(at.x, at.z), at.y, n)
		return PaperKit.lin(c.darkened(_rng.randf() * 0.05)), Callable(), soft)


## Water wherever the land lies below `level`, tinted by `tint(p) -> Color`.
func water(level: float, tint: Callable, shader := "water", within := Rect2()) -> ShaderMaterial:
	var m: ShaderMaterial
	if shader == "water":
		m = _world.sea(level)
	else:
		m = ShaderMaterial.new()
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
	var m := _world.sea(level, out.normalized() * -1.6)
	m.set_shader_parameter("sunk", 0.85)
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
func curtain(a: Vector3, c: Vector3, throw: Vector3, foot: float, tint := Color("#8fd6e6"), solid := 0.95, pool := true) -> ShaderMaterial:
	return Waterfall.add(self, _world, a, c, throw, foot, tint, solid, pool)


## Fires that never go out, all in one mesh: [[foot, width, height], ...].
func blaze(spots: Array) -> MeshInstance3D:
	var node := Blaze.of(spots)
	add_child(node)
	return node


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
	m.set_shader_parameter("sheet", Weather.PUFFS)
	for key: String in how:
		m.set_shader_parameter(key, how[key])
	_world.materials.append(m)
	return _drift(st, m)


func _card(st: SurfaceTool, at: Vector3, low := 0.0) -> void:
	st.set_normal(Vector3.UP)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(Vector2(lerpf(low, 1.0, c.x), lerpf(low, 1.0, c.y)))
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
func put(mesh: Variant, p: Vector2, yaw := 0.0, clear := 3.0, flap := 0.6, size := 1.0, mat: Material = null) -> bool:
	var need := Track.WIDTH * 0.5 + minf(clear, 6.0) * 0.75 + 0.6
	var wish := p
	for step in 9:      # shuffled back from the road if it stands too near
		var i := _track.nearest(p)
		if i < 0 or _track.clearance(p) >= need:
			break
		p += (p - _track.pts[i]).normalized()
	if _track.clearance(p) < need:      # between two roads: the nearest open ground instead
		p = _open_ground(wish, need, clear)
		if p == Vector2.INF:
			if OS.has_feature("editor"):
				print("%s: no room at %s" % [_track.id, wish.round()])
			return false
	if clear >= 4.0 and _climb(p, clear * 0.8) > 2.6:      # or half of it would be inside the hill
		var level := _open_ground(p, need, clear)
		if OS.has_environment("WHERE"):
			print("%s: too steep at %s (%.1f), now at %s (%.1f)" % [_track.id, p.round(), _climb(p, clear * 0.8), level.round(), _climb(level, clear * 0.8) if level != Vector2.INF else 0.0])
		if level != Vector2.INF:
			p = level
	if mesh is Node3D:
		mesh.scale *= size
		scenery._stand(mesh, p, yaw, scenery._floor(p, flap * 3.0), flap)
	else:
		scenery._place({"mesh": mesh}, mat if mat else scenery_mat, p, yaw, size, flap)
	scenery._keep_clear.append([p, clear])
	return true


## How much the ground rises and falls within r of p.
func _climb(p: Vector2, r: float) -> float:
	if not _track.terrain:
		return 0.0
	var low := _track.ground(p)
	var high := low
	for k in 8:
		var h := _track.ground(p + Vector2.from_angle(TAU * k / 8.0) * r)
		low = minf(low, h)
		high = maxf(high, h)
	return high - low


func _open_ground(from: Vector2, need: float, clear: float) -> Vector2:
	for ring in 12:
		var r := 4.0 + ring * 3.0
		for k in 14:
			var q := from + Vector2.from_angle(TAU * k / 14.0 + ring) * r
			if _track.clearance(q) < need + 0.5 or _track.over_water(q) or (_track.terrain and (_track.terrain.normal(q).y < 0.93 or absf(_track.ground(q) - _track.ground(from)) > 5.0 or _climb(q, clear * 0.8) > 1.8)):
				continue
			if scenery._keep_clear.all(func(c: Array) -> bool: return q.distance_to(c[0]) > float(c[1]) * 0.8 + clear * 0.8):
				return q
	return Vector2.INF


var scenery_mat: Material


## Stand a ready-made node (one with moving parts) at p and a height.
func stand(node: Node3D, p: Vector2, yaw := 0.0, clear := 3.0, flap := 0.8, y: Variant = null) -> void:
	scenery._stand(node, p, yaw, float(y) if y != null else scenery._floor(p, clear * 0.6), flap)
	if clear > 0.0:
		scenery._keep_clear.append([p, clear])


func node_of(mesh: Mesh, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat else Boards.skin(mesh, _mat)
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
func beside(mesh: Variant, s: float, left: bool, off: float, clear := 3.0, flap := 0.6, size := 1.0, turn := 0.0) -> bool:
	var i := _track.index_at(s)
	var out := _track.nrm[i] * (1.0 if left else -1.0)
	var p: Vector2 = _track.pts[i] + out * (Track.WIDTH * 0.5 + _track.extra[0 if left else 1][i] + _track.soft[0 if left else 1][i] + off)
	if mesh is Node3D:
		if _track.clearance(p) < Track.WIDTH * 0.5 + 1.0:
			mesh.free()
			return false
		stand(mesh, p, atan2(-out.x, -out.y) + turn, clear, flap)
		return true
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


var _smokes: Array = []      # SmokeFan

## People with coloured smoke beside the road: [where, which way they face, colour]. It blows away behind them.
func smoke_fans(list: Array) -> void:
	for q: Array in list:
		var fan := SmokeFan.new(_smokes.size(), q[2], -Vector2(0, 1).rotated(-float(q[1])))
		stand(fan, q[0], q[1], 0.8, 0.5)
		_smokes.append(fan)


## Bunches of balloons along the lap. See balloons.gd.
func balloons(gap := 70.0, more: Array = [], cols: Array = Balloons.COLS) -> void:
	var all := Balloons.new()
	add_child(all)
	all.along(_track, gap, cols, func(p: Vector2) -> bool: return scenery._keep_clear.any(func(k): return p.distance_to(k[0]) < float(k[1]) * 0.8 + 0.4))
	for q: Array in more:      # [where, how many]
		all.bunch(Vector3(q[0].x, _track.ground(q[0]), q[0].y), q[1], cols)
	all.raise_all(_world.materials, _mat)


func _small(v: Dictionary, p: Vector2, yaw: float, clear := 1.6) -> void:
	if _track.clearance(p) > Track.WIDTH * 0.5 + 1.0 and not scenery._in_gorge(p):
		scenery._place(v, scenery_mat, p, yaw, 1.0, 0.5)
		scenery._keep_clear.append([p, clear])


# --- people and vehicles shared between levels --------------------------------------------------------------

var _crowd_rng := RandomNumberGenerator.new()


## Rows of plank seats on a scaffold with people on them, their backs along z = 0 and climbing toward -z.
func bleacher(rows: int, wide: float, seed_v: int, seat: Color, team: Color) -> Node3D:
	_crowd_rng.seed = 700 + seed_v
	var b := PaperKit.Builder.new(seed_v)
	var folk: Array = []
	for r in rows:
		var y := 0.7 + r * 0.62
		var z := -(r + 0.5) * 0.95
		b.box(Vector3(0, y - 0.06, z + 0.1), Vector3(wide, 0.12, 0.72), Folds.I, seat if r % 2 == 0 else seat.lightened(0.1))
		b.box(Vector3(0, y - 0.35, z + 0.44), Vector3(wide, 0.46, 0.06), Folds.I, seat.darkened(0.25))
		var x := -wide * 0.5 + 0.4
		while x < wide * 0.5 - 0.2:
			if _crowd_rng.randf() < 0.86:
				Crowd.add(folk, Transform3D(Basis(), Vector3(x + _crowd_rng.randf_range(-0.05, 0.05), y - 0.26, z + 0.04)), _crowd_rng, team)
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
	node.add_child(Crowd.node(Crowd.gather(folk)))
	return node


## One of the printed-card vehicles and stands, with its advert.
func kit(kind: String, seed_v: int, show := false) -> Node3D:
	if kind in ["lorry", "van", "camera", "monster"]:
		return Works.arena(kind, seed_v, _mat, _world.prints, show)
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
