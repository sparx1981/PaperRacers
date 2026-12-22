class_name Breaker
extends Node3D
## Where the road runs beside deep water, a big sea now and then comes in, strikes the wall and falls across the road.

const LONG := 26.0
const RUN_IN := 1.7          # seconds the swell takes to arrive
const REST := 9.0            # and at least this long between two of them

var spots: Array = []        # {at, out, s, y}: the wall's foot, the way to the sea
var _track: Track
var _world: World
var _sheet: MeshInstance3D
var _swell: MeshInstance3D
var _wash: MeshInstance3D
var _spray: MeshInstance3D
var _water: ShaderMaterial
var _runoff: ShaderMaterial
var _drops: ShaderMaterial
var _burst: CPUParticles3D
var _mist: CPUParticles3D
var _spot := {}
var _age := 99.0
var _rest := 1.0
var _odds := 1.0            # the first is sure to come
var _struck := false
var _wet: Array = []
var _rng := RandomNumberGenerator.new()


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_rng.seed = 5
	_find()
	_water = _made("breaker")
	_runoff = _made("wash")
	_drops = _made("spray")
	_runoff.set_shader_parameter("wide", LONG * 1.25)
	# Four sheets, the furthest-flying first so the shorter ones lie on top of it.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 40
	var ny := 14
	for layer in 4:
		for i in nx:
			for j in ny:
				for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var uv := Vector2(float(i + q[0]) / nx, float(j + q[1]) / ny)
					st.set_uv(uv)
					st.set_uv2(Vector2(layer, 0))
					st.add_vertex(Vector3((uv.x - 0.5) * LONG, 0, 0))
	_sheet = _part(st.commit(), _water, 2)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := LONG * 1.25
	for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
		st.set_uv(Vector2(q[0] * w, q[1] * 15.0))
		st.add_vertex(Vector3((q[0] - 0.5) * w, 0.07, q[1] * 15.0))
	_wash = _part(st.commit(), _runoff, 1)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 170:      # folded diamonds
		var tint: Color = [Color("#f6fdfd"), Color("#c9edf0"), Color("#8fd3da")][k % 3]
		var home := Vector2(_rng.randf_range(-0.46, 0.46) * LONG, k + 1.0)
		for f: Array in [[-0.17, 1.0], [0.17, 0.8]]:
			for v: Vector3 in [Vector3(0, 0, -0.3), Vector3(f[0], 0.08, 0), Vector3(0, 0, 0.22)]:
				st.set_color(Color(tint.r * f[1], tint.g * f[1], tint.b * f[1]).srgb_to_linear())
				st.set_uv2(home)
				st.add_vertex(v)
	_spray = _part(st.commit(), _drops, 0)
	# The swell coming in: it steepens, and its crest leans over with foam streaming down the back.
	var sea := _made("water")
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [[-7.0, 0.0, "#2f8fa2"], [-5.0, 0.28, "#3a9bac"], [-3.4, 0.75, "#4cadb9"], [-2.1, 1.35, "#74c8cc"], [-1.1, 1.85, "#b9e6e6"], [-0.3, 2.12, "#f4fcfb"], [0.55, 2.15, "#ffffff"], [1.15, 1.92, "#e6f7f6"],
		[0.95, 1.55, "#2a8597"], [0.75, 1.0, "#1f7286"], [0.95, 0.45, "#277d90"], [1.6, 0.0, "#2f8fa2"]]
	var cols := 48
	for i in cols:
		for y in rows.size() - 1:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := float(i + q[0]) / cols
				var row: Array = rows[y + q[1]]
				var high := pow(maxf(sin(u * PI), 0.0), 0.7)
				var lobe := absf(sin(u * 24.0 + 0.6 * sin(u * 11.0)))      # the foam hangs in scallops
				var back := float(row[0]) + 0.6 * sin(u * 8.0)
				if y + q[1] in [3, 4]:
					back -= lobe * 1.1 * high
				elif y + q[1] in [6, 7]:
					back += lobe * 0.5 * high
				st.set_color(PaperKit.lin(Color(row[2])))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3((u - 0.5) * LONG * 1.2, float(row[1]) * high * (0.92 + 0.08 * sin(u * 31.0)), back))
	_swell = Neon.node(st.commit(), sea)
	add_child(_swell)
	_burst = world.puffs(90, 0.5, 1.2)
	_mist = world.puffs(26, 3.4, 1.5)
	for p: CPUParticles3D in [_burst, _mist]:
		p.one_shot = true
		p.explosiveness = 0.86
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(LONG * 0.36, 0.2, 0.4)
		p.direction = Vector3(0, 1, 0.42)
		p.spread = 20.0
		p.gravity = Vector3(0, -17, 0)
		p.color = Color(0.92, 0.97, 1.0, 0.9)
	_burst.initial_velocity_min = 8.0
	_burst.initial_velocity_max = 16.0
	_mist.initial_velocity_min = 5.0
	_mist.initial_velocity_max = 10.0
	_mist.gravity = Vector3(0, -8, 0)
	_mist.color = Color(0.85, 0.93, 0.97, 0.28)
	_swell.visible = false


func _made(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % kind)
	_world.materials.append(m)
	return m


func _part(mesh: Mesh, m: ShaderMaterial, order: int) -> MeshInstance3D:
	var node := Neon.node(mesh, m)
	node.custom_aabb = AABB(Vector3(-24, -3, -4), Vector3(48, 14, 24))
	node.sorting_offset = order * 6.0
	node.visible = false
	add_child(node)
	return node


## Stretches with open sea close beside a low road, well apart from one another.
func _find() -> void:
	var s := 40.0
	while s < _track.length - 20.0:
		var i := _track.index_at(s)
		for side: float in [1.0, -1.0]:
			var k := 0 if side > 0.0 else 1
			var edge: float = Track.WIDTH * 0.5 + _track.extra[k][i]
			var wall := -1.0
			for out in 7:
				if _deep(_track.pts[i] + _track.nrm[i] * side * (edge + out)):
					wall = edge + out
					break
			var clear := wall > 0.0 and _track.elev[i] < 1.2 and absf(_track.curvature(i)) < 0.03
			for e: float in [-9.0, 0.0, 9.0]:
				var j := _track.index_at(s + e)
				for out: float in [4.0, 8.0, 12.0]:
					clear = clear and _deep(_track.pts[j] + _track.nrm[i] * side * (wall + out)) and _track.clearance(_track.pts[j] + _track.nrm[i] * side * (wall + out)) > 8.0
				clear = clear and not _deep(_track.pts[j]) and absf(_track.elev[j] - _track.elev[i]) < 0.8
			if clear and not spots.any(func(o): return absf(wrapf(s - o.s, -_track.length * 0.5, _track.length * 0.5)) < 70.0):
				spots.append({"at": _track.pts[i] + _track.nrm[i] * side * (wall + 0.2), "out": _track.nrm[i] * side, "s": s, "y": _track.elev[i], "far": wall})
				break
		s += 6.0


func _deep(p: Vector2) -> bool:
	return _track.terrain.at(p) < -2.0


func _start(spot: Dictionary) -> void:
	_spot = spot
	_age = -RUN_IN
	_struck = false
	var turn := atan2(-spot.out.x, -spot.out.y)
	for n: Node3D in [_sheet, _wash, _spray, _swell]:
		n.position = Vector3(spot.at.x, spot.y, spot.at.y)
		n.rotation.y = turn
	for p: CPUParticles3D in [_burst, _mist]:
		p.position = Vector3(spot.at.x, spot.y, spot.at.y)
		p.rotation.y = turn
	var chance := _rng.randf() * 50.0
	var might := _rng.randf_range(0.95, 1.12)
	for m: ShaderMaterial in [_water, _runoff]:
		m.set_shader_parameter("seed", chance)
	for m: ShaderMaterial in [_water, _drops]:
		m.set_shader_parameter("power", might)
	_wet.clear()


## How far off the next one should be sent, by how fast the car is coming: so that it falls just in front of it.
func update(delta: float, car: Car, entries: Array, sfx: Sfx, quiet: bool) -> void:
	_rest -= delta
	_age += delta
	if _age > 5.4 and _rest <= 0.0:
		for spot: Dictionary in spots:
			var ahead := wrapf(float(spot.s) - car.s, -_track.length * 0.5, _track.length * 0.5)
			var due := ahead - maxf(car.speed(), 8.0) * (RUN_IN + 0.75)
			if ahead > 14.0 and due < 10.0 and due > -14.0:
				_rest = REST
				if _rng.randf() < _odds:
					_start(spot)
				_odds = 0.65
				break
	var coming := _age < 0.12
	_swell.visible = _age > -RUN_IN and _age < 0.12
	_sheet.visible = _age >= 0.0 and _age < 3.2
	_spray.visible = _sheet.visible
	_wash.visible = _age >= 0.6 and _age < 5.2
	if _swell.visible:
		var k := 1.0 + _age / RUN_IN
		var off := (1.0 - k) * 26.0 + 1.6
		_swell.position = Vector3(_spot.at.x + _spot.out.x * off, Terrain.SEA + 0.02, _spot.at.y + _spot.out.y * off)
		_swell.scale = Vector3(1, 0.45 + 1.35 * k * k, 1)
	if coming or _age > 5.3:
		return
	for m: ShaderMaterial in [_water, _runoff, _drops]:
		m.set_shader_parameter("age", _age)
	if not _struck:
		_struck = true
		for p: CPUParticles3D in [_burst, _mist]:
			p.restart()
			p.visible = false      # its first picture is a black spot, so that one is not shown
		if not quiet and sfx:
			var far := car.pos.distance_to(_spot.at)
			if far < 90.0:
				sfx.play("splash", lerpf(4.0, -16.0, far / 90.0), 0.62)
	elif not _mist.visible:
		_burst.visible = true
		_mist.visible = true
	if _age > 0.55 and _age < 1.9:       # anybody under it is pushed over by the weight of water
		for e: Dictionary in entries:
			var c: Car = e.car
			var rel: Vector2 = c.pos - _spot.at
			var along := absf(rel.dot((_spot.out as Vector2).orthogonal()))
			var across := -rel.dot(_spot.out)
			if along < LONG * 0.42 and across > 0.0 and across < 11.0 and not c.airborne and not _wet.has(c):
				_wet.append(c)
				c.vel -= (_spot.out as Vector2) * 1.8
				c.vel *= 0.96
				if c == car and not quiet and sfx:
					sfx.play("splash", 0.0, 1.05)
