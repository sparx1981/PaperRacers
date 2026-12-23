class_name Harbour
extends Node3D
## The docks: concrete quays standing in the sea, the cargo ship the road runs along, the crane that carries a
## container over the road as you drive under it, the lighthouse, and the pieces only found here.

const BOX := Vector3(12.2, 2.6, 2.5)      # a shipping container: long, high, wide
const PAINT := [Color("#b5432f"), Color("#2f6f8f"), Color("#d08a2c"), Color("#3f7d56"), Color("#7a4a78"), Color("#c9bfa8")]
const STEEL := Color("#5f6f78")
const YELLOW := Color("#e0a526")
const DARK := Color("#33363c")

var breaker: Breaker
var _track: Track
var _world: World
var _rng := RandomNumberGenerator.new()
var _trolley: Node3D          # runs along the crane's beam
var _load: Node3D             # the container, swinging below it
var _blot: MeshInstance3D     # its shadow on the road
var _from := 1.0              # which side of the road the load is coming from
var _hold := 1.0              # where it is: 1 on that side, -1 over on the other
var _swing := 0.0
var _swing_v := 0.0
var _beam: Node3D
var _blinks: Array = []       # warning lamps
var _clock := 0.0


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_rng.seed = 41
	_quays()
	_sea()
	_ship()
	_gantry()
	_lamp_beam()
	breaker = Breaker.new()
	add_child(breaker)
	breaker.build(world, track)


func _add(b: PaperKit.Builder, mat: Material, shadows := true, under: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(m)
	return m


static func _plain(col: Color, clear := false, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if clear:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Slabs of concrete, with stone walls down to the water, a painted edge, bollards and old tyres hung as fenders.
func _quays() -> void:
	var land := PaperKit.Builder.new(1)
	var wall := PaperKit.Builder.new(2)
	var rects := _track.terrain.quays
	var tones := [Color("#8b8983"), Color("#807f7b"), Color("#949088"), Color("#87857d")]
	for k in rects.size():
		var r: Rect2 = rects[k]
		var nx := maxi(int(r.size.x / 7.0), 1)
		var nz := maxi(int(r.size.y / 7.0), 1)
		var cell := Vector2(r.size.x / nx, r.size.y / nz)
		for i in nx:
			for j in nz:
				var p := r.position + Vector2(i, j) * cell
				var q := p + cell
				var col := PaperKit.lin((tones[_rng.randi() % 4] as Color).darkened(_rng.randf() * 0.05))
				var y := Terrain.QUAY
				land.quad(Vector3(p.x, y, p.y), Vector3(q.x, y, p.y), Vector3(q.x, y, q.y), Vector3(p.x, y, q.y), Vector3.UP, col)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for e in 4:
			var a: Vector2 = c[e]
			var z: Vector2 = c[(e + 1) % 4]
			var along := (z - a).normalized()
			var out := Vector2(along.y, -along.x)
			var n := int(a.distance_to(z) / 3.0)
			for i in n:
				var u := a.lerp(z, float(i) / n)
				var v := a.lerp(z, float(i + 1) / n)
				var mid := (u + v) * 0.5
				if _track.terrain.at(mid + out * 0.6) > -1.0:
					continue
				var face := Vector3(out.x, 0, out.y)
				for row in 3:
					var y0 := lerpf(Terrain.SEA - 0.6, Terrain.QUAY, row / 3.0)
					var y1 := lerpf(Terrain.SEA - 0.6, Terrain.QUAY, (row + 1) / 3.0)
					var stone: Color = [Color("#4b5a4c"), Color("#77736b"), Color("#8a857a")][row]
					wall.quad(Vector3(u.x, y0, u.y), Vector3(v.x, y0, v.y), Vector3(v.x, y1, v.y), Vector3(u.x, y1, u.y), face, PaperKit.lin(stone.darkened(0.1 * ((i + row) % 2))))
				var lip := Terrain.QUAY + 0.03
				var back := -out * 0.55
				wall.quad(Vector3(u.x, lip, u.y), Vector3(v.x, lip, v.y), Vector3(v.x + back.x, lip, v.y + back.y), Vector3(u.x + back.x, lip, u.y + back.y), Vector3.UP, PaperKit.lin(YELLOW if i % 2 == 0 else Color("#e9e1cf")))
				if _track.clearance(mid) < Track.WIDTH * 0.5 + 1.6:
					continue
				if i % 3 == 1:
					var at := mid - out * 1.1
					_drum(wall, Vector3(at.x, Terrain.QUAY, at.y), 0.28, 0.5, DARK)
					_drum(wall, Vector3(at.x, Terrain.QUAY + 0.5, at.y), 0.42, 0.18, DARK.lightened(0.15))
				elif i % 3 == 2:
					wall.box(Vector3(mid.x + out.x * 0.2, -1.2, mid.y + out.y * 0.2), Vector3(0.4 + absf(along.x) * 0.9, 1.2, 0.4 + absf(along.y) * 0.9), Transform3D(), Color("#25262a"))
	_add(land, _world.concrete(), false)
	_add(wall, _world.mat, false)


static func _drum(b: PaperKit.Builder, at: Vector3, r: float, h: float, col: Color, top := Color(-1, 0, 0), sides := 8) -> void:
	var lid := PaperKit.lin(col.lightened(0.12) if top.r < 0.0 else top)
	for k in sides:
		var p := Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides)) * r
		var q := Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides)) * r
		var up := Vector3(0, h, 0)
		b.quad(at + p, at + q, at + q + up, at + p + up, (p + q).normalized(), PaperKit.lin(col.darkened(0.08 * (k % 2))))
		b.tri3(at + up, at + p + up, at + q + up, Vector3.UP, lid, lid, lid)


func _sea() -> void:
	var wm := _world.sea(Terrain.SEA, Vector2.ZERO, func(p: Vector2) -> float: return -0.2 if _track.terrain.at(p) > -1.0 else -6.0)
	var b := PaperKit.Builder.new(4)
	var r := _track.terrain.area
	var y := Terrain.SEA
	b.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), Vector3.UP, PaperKit.lin(Color("#3f9dac")))
	_add(b, wm, false)


## Where the tall floodlights stand: spread over the quays, well back from the road.
static func masts(track: Track) -> Array:
	var out: Array = []
	for q in track.terrain.quays:
		var nx := maxi(roundi(q.size.x / 27.0), 1)
		var nz := maxi(roundi(q.size.y / 25.0), 1)
		for i in nx:
			for j in nz:
				var p := q.position + (Vector2(i, j) + Vector2(0.5, 0.5)) * q.size / Vector2(nx, nz)
				if track.clearance(p) > Track.WIDTH * 0.5 + 5.0 and not track.def.sheds.any(func(d): return p.distance_to(Vector2(d[0], d[1])) < float(d[2]) * 0.5 + 2.0):
					out.append(p)
	return out


# --- the ship --------------------------------------------------------------------------------------

## Half the ship's width at x: straight sides, drawn in at the bow to just wider than the road.
func _beam_at(x: float) -> float:
	var s := _track.terrain.ship
	return lerpf(7.4, s.size.y * 0.5, sqrt(clampf((x - s.position.x) / 26.0, 0.0, 1.0)))


func _ship() -> void:
	var s := _track.terrain.ship
	var mid := s.get_center().y
	var deck := _track.terrain.ship_y
	var b := PaperKit.Builder.new(7)
	var plates := PaperKit.Builder.new(8)
	var n := 26
	for k in n:
		var x0 := lerpf(s.position.x, s.end.x, float(k) / n)
		var x1 := lerpf(s.position.x, s.end.x, float(k + 1) / n)
		var w0 := _beam_at(x0)
		var w1 := _beam_at(x1)
		for side: float in [-1.0, 1.0]:
			var face := Vector3(-(w1 - w0), 0, side * (x1 - x0)).normalized()
			# Red below the waterline, a white line, dark blue above, each band leaning in toward the keel.
			for band: Array in [[-3.4, -2.1, 0.86, 0.9, Color("#a5372b")], [-2.1, -1.8, 0.9, 0.91, Color("#efe7d6")], [-1.8, deck - 0.5, 0.91, 1.0, Color("#27496b")], [deck - 0.5, deck + 0.75, 1.0, 1.0, Color("#efe7d6")]]:
				var col: Color = band[4]
				b.quad(Vector3(x0, band[0], mid + side * w0 * band[2]), Vector3(x1, band[0], mid + side * w1 * band[2]), Vector3(x1, band[1], mid + side * w1 * band[3]), Vector3(x0, band[1], mid + side * w0 * band[3]), face, PaperKit.lin(col.darkened(0.07 * (k % 2))))
			var y := deck + 0.75
			b.quad(Vector3(x0, deck, mid + side * (w0 - 0.35)), Vector3(x1, deck, mid + side * (w1 - 0.35)), Vector3(x1, y, mid + side * (w1 - 0.35)), Vector3(x0, y, mid + side * (w0 - 0.35)), -face, PaperKit.lin(Color("#cfc6b2")))
			b.quad(Vector3(x0, y, mid + side * w0), Vector3(x1, y, mid + side * w1), Vector3(x1, y, mid + side * (w1 - 0.35)), Vector3(x0, y, mid + side * (w0 - 0.35)), Vector3.UP, PaperKit.lin(Color("#b4432f")))
			var green := Color("#5c7a6d") if k % 2 == 0 else Color("#557266")
			plates.quad(Vector3(x0, deck, mid), Vector3(x1, deck, mid), Vector3(x1, deck, mid + side * w1), Vector3(x0, deck, mid + side * w0), Vector3.UP, PaperKit.lin(green))
	for end: Array in [[s.position.x, -1.0], [s.end.x, 1.0]]:
		var w := _beam_at(end[0])
		for band: Array in [[-3.4, -2.1, Color("#a5372b")], [-2.1, deck, Color("#27496b")]]:
			b.quad(Vector3(end[0], band[0], mid - w * 0.95), Vector3(end[0], band[0], mid + w * 0.95), Vector3(end[0], band[1], mid + w), Vector3(end[0], band[1], mid - w), Vector3(end[1], 0, 0), PaperKit.lin(band[2]))
	# Mooring ropes to the quay.
	for z: float in [s.position.y + 1.5, s.end.y - 1.5]:
		b.quad(Vector3(s.end.x - 0.3, deck + 0.7, z), Vector3(s.end.x - 0.3, deck + 0.85, z), Vector3(s.end.x + 7.5, 0.35, z + 1.0), Vector3(s.end.x + 7.5, 0.2, z + 1.0), Vector3(0, 0.7, 0.7), PaperKit.lin(Color("#c9b28a")))
	_add(b, _world.mat)
	_add(plates, _world.concrete(), false)
	for side: float in [-1.0, 1.0]:      # her name, either side of the bow
		var x := s.position.x + 30.0
		var z := mid + side * (_beam_at(x) + 0.06)
		var name_plate := sign_board(12, 11.0, 3.4, false)
		name_plate.position = Vector3(x, deck - 2.4, z)
		name_plate.rotation = Vector3(0.12, 0.0 if side > 0.0 else PI, 0)
		add_child(name_plate)


# --- the crane that moves ----------------------------------------------------------------------------

func _gantry() -> void:
	var at := Vector2(_track.def.gantry[0], _track.def.gantry[1])
	var b := PaperKit.Builder.new(9)
	var top := 13.5
	for x: float in [-5.0, 5.0]:
		for z: float in [-12.5, 12.5]:
			b.box(Vector3(x, top * 0.5, z), Vector3(1.0, top, 1.0), Transform3D(), YELLOW)
			b.box(Vector3(x, 0.45, z), Vector3(2.6, 0.9, 1.5), Transform3D(), DARK)
			for k in 3:    # warning stripes at the foot
				b.box(Vector3(x, 1.4 + k * 0.9, z), Vector3(1.04, 0.42, 1.04), Transform3D(), DARK)
		b.box(Vector3(x, top, -3.0), Vector3(0.9, 1.1, 42.0), Transform3D(), YELLOW)
		for k in 9:
			b.box(Vector3(x, top + 0.75, -22.0 + k * 4.6), Vector3(0.3, 0.5, 2.3), Transform3D(), Color("#c78d1d"))
	for z: float in [-12.5, 12.5]:
		b.box(Vector3(0, top - 1.6, z), Vector3(10.0, 0.7, 0.7), Transform3D(), Color("#c78d1d"))
	b.box(Vector3(5.6, top - 1.8, 9.0), Vector3(2.0, 2.2, 2.4), Transform3D(), Color("#efe7d6"))      # the driver's cab
	b.box(Vector3(5.6, top - 1.6, 7.75), Vector3(1.7, 1.2, 0.1), Transform3D(), Color("#ffd98a"), Color(-1, 0, 0), true)
	var frame := Node3D.new()
	frame.position = Vector3(at.x, Terrain.QUAY, at.y)
	add_child(frame)
	_add(b, _world.mat, true, frame)
	for z: float in [-23.5, 17.5]:
		for x: float in [-5.0, 5.0]:
			_blink(frame, Vector3(x, top + 1.0, z), z * 0.1)
	_trolley = Node3D.new()
	frame.add_child(_trolley)
	var t := PaperKit.Builder.new(10)
	t.box(Vector3(0, top + 0.9, 0), Vector3(11.0, 0.7, 3.0), Transform3D(), DARK)
	_add(t, _world.mat, true, _trolley)
	_load = Node3D.new()
	_load.position.y = top
	_trolley.add_child(_load)
	var c := PaperKit.Builder.new(11)
	for x: float in [-0.9, 0.9]:
		for z: float in [-2.2, 2.2]:
			c.box(Vector3(x, -2.6, z), Vector3(0.1, 5.2, 0.1), Transform3D(), DARK)
	c.box(Vector3(0, -5.2, 0), Vector3(2.3, 0.35, 6.4), Transform3D(), YELLOW)
	c.add_mesh(container(0), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -5.4 - BOX.y, 0)))
	_add(c, _world.mat, true, _load)
	var shade := PaperKit.Builder.new(12)
	shade.quad(Vector3(-1.5, 0, -6.4), Vector3(1.5, 0, -6.4), Vector3(1.5, 0, 6.4), Vector3(-1.5, 0, 6.4), Vector3.UP, Color.WHITE)
	_blot = _add(shade, _plain(Color(0, 0, 0.04, 0.34), true), false, frame)
	_blot.position.y = 0.30


func _blink(parent: Node3D, at: Vector3, phase: float) -> void:
	var m := MeshInstance3D.new()
	var ball := BoxMesh.new()
	ball.size = Vector3(0.5, 0.5, 0.5)
	m.mesh = ball
	m.material_override = _plain(Color("#ff4030"))
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	_blinks.append([m, phase])


## The load sets off as the car comes near, so that it is over the road when the car is, and swings as it goes.
func update(delta: float, car: Car, night: bool) -> void:
	_clock += delta
	for k: Array in _blinks:
		(k[0] as Node3D).visible = fposmod(_clock + float(k[1]), 1.3) < 0.75
	_beam.visible = night
	_beam.rotation.y = _clock * 0.7
	var ahead := wrapf(_track._nearest_s_of(Vector2(_track.def.gantry[0], _track.def.gantry[1])) - car.s, -_track.length * 0.5, _track.length * 0.5)
	if ahead > 120.0 or ahead < -90.0:
		if _hold < 0.0:      # the next one goes back the other way
			_from = -_from
			_hold = 1.0
	else:
		_hold = minf(_hold, clampf(ahead / 50.0, -1.0, 1.0))
	var want := _from * _hold * 14.0 - 1.0
	var was := _trolley.position.z
	_trolley.position.z = lerpf(was, want, 1.0 - exp(-3.5 * delta))
	var push := (_trolley.position.z - was) / maxf(delta, 0.001)
	_swing_v += (-_swing * 5.0 - push * 0.035 - _swing_v * 0.7) * delta
	_swing = clampf(_swing + _swing_v * delta, -0.35, 0.35)
	_load.rotation.x = -_swing
	_load.rotation.y = 0.05 * sin(_clock * 0.8)
	_blot.position.z = _trolley.position.z + sin(_swing) * 7.0


# --- the lighthouse ------------------------------------------------------------------------------------

func _lamp_beam() -> void:
	var at := Vector2(_track.def.lighthouse[0], _track.def.lighthouse[1])
	var tower := Models.make("lighthouse", 13.0, 0.6)
	tower.position = Vector3(at.x, Terrain.SEA, at.y)
	add_child(tower)
	_beam = Node3D.new()
	_beam.position = Vector3(at.x, 14.2, at.y)
	add_child(_beam)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for way: float in [1.0, -1.0]:
		for tilt: Array in [[Vector3(0, 0, 3.4), Vector3(0, 0, -3.4)], [Vector3(0, 1.6, 0), Vector3(0, -1.6, 0)]]:
			for v: Array in [[Vector3(way * 0.8, 0, 0), 0.30], [Vector3(way * 46.0, -7.0, 0) + tilt[0], 0.0], [Vector3(way * 46.0, -7.0, 0) + tilt[1], 0.0]]:
				st.set_color(Color(1.0, 0.9, 0.62, v[1]))
				st.add_vertex(v[0])
	var glow := _plain(Color.WHITE, true, true)
	glow.vertex_color_use_as_albedo = true
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = glow
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.add_child(m)


# --- pieces that unfold --------------------------------------------------------------------------------

## One picture off the sign sheet, w by h metres, facing +z. Neon shines; lettering is only paint.
static func sign_board(n: int, w: float, h: float, neon := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := Vector2(n % 4, n / 4)
	for k: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
		st.set_uv((cell + Vector2(0.5 + 0.49 * k[0], 0.5 - 0.49 * k[1])) / 4.0)
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(k[0] * w * 0.5, k[1] * h * 0.5, 0))
	var mat := _plain(Color.WHITE, true)
	mat.albedo_texture = preload("res://assets/textures/signs.png")
	if not neon:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat.roughness = 1.0
		mat.albedo_color = Color(0.95, 0.92, 0.86, 0.9)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A container of folded card along x, standing on the ground: pleated sides, a ribbed roof, doors at one end.
static func container(tint: int) -> Mesh:
	var b := PaperKit.Builder.new(200 + tint)
	_container(b, tint, Vector3.ZERO)
	return b.mesh()


static func _container(b: PaperKit.Builder, tint: int, at: Vector3) -> void:
	var col: Color = PAINT[tint % PAINT.size()]
	var h := BOX * 0.5
	var pleats := 14
	for k in pleats:
		var x0 := lerpf(-h.x + 0.2, h.x - 0.2, float(k) / pleats)
		var x1 := lerpf(-h.x + 0.2, h.x - 0.2, float(k + 1) / pleats)
		var shade := PaperKit.lin(col.darkened(0.16 if k % 2 == 0 else 0.0))
		for side: float in [-1.0, 1.0]:
			b.quad(at + Vector3(x0, 0.12, side * h.z), at + Vector3(x1, 0.12, side * h.z), at + Vector3(x1, BOX.y - 0.12, side * h.z), at + Vector3(x0, BOX.y - 0.12, side * h.z), Vector3(0, 0, side), shade)
		b.quad(at + Vector3(x0, BOX.y, -h.z), at + Vector3(x1, BOX.y, -h.z), at + Vector3(x1, BOX.y, h.z), at + Vector3(x0, BOX.y, h.z), Vector3.UP, PaperKit.lin(col.lightened(0.12 if k % 2 == 0 else 0.02)))
	var frame := col.darkened(0.32)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(at + Vector3(x * (h.x - 0.1), h.y, z * (h.z - 0.08)), Vector3(0.24, BOX.y, 0.22), Transform3D(), frame)
		b.quad(at + Vector3(x * (h.x - 0.05), 0.1, -h.z), at + Vector3(x * (h.x - 0.05), 0.1, h.z), at + Vector3(x * (h.x - 0.05), BOX.y, h.z), at + Vector3(x * (h.x - 0.05), BOX.y, -h.z), Vector3(x, 0, 0), PaperKit.lin(col.darkened(0.08)))
	for z: float in [-1.0, 1.0]:
		for y: float in [0.09, BOX.y - 0.06]:
			b.box(at + Vector3(0, y, z * h.z), Vector3(BOX.x - 0.2, 0.18, 0.1), Transform3D(), frame)
	for z: float in [-0.6, -0.2, 0.2, 0.6]:       # the bars on the doors
		b.box(at + Vector3(h.x + 0.02, h.y, z * h.z), Vector3(0.08, BOX.y - 0.4, 0.07), Transform3D(), Color("#cfc9bb"))


## `high` containers on top of one another, not quite square to each other.
static func stack(seed_v: int, high: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	for k in high:
		_container(b, rng.randi() % PAINT.size(), Vector3(rng.randf_range(-0.25, 0.25), k * BOX.y, rng.randf_range(-0.08, 0.08)))
	return b.mesh()


## A brick warehouse along x with a pleated tin roof, big doors on its front (+z) and lit windows.
static func shed(seed_v: int, long: float) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var wide := 9.5
	var eave := 4.4
	var ridge := 6.6
	var brick: Color = [Color("#9a4e3a"), Color("#7d5a4a"), Color("#a86a48"), Color("#6f5f63")][seed_v % 4]
	var x := long * 0.5
	var z := wide * 0.5
	for side: float in [-1.0, 1.0]:
		b.skin = PaperKit.BRICK
		for row in 4:
			var y0 := lerpf(0.0, eave, row / 4.0)
			var y1 := lerpf(0.0, eave, (row + 1) / 4.0)
			var bays := int(long / 2.4)
			for k in bays:
				var a := lerpf(-x, x, float(k) / bays)
				var c := lerpf(-x, x, float(k + 1) / bays)
				b.quad(Vector3(a, y0, side * z), Vector3(c, y0, side * z), Vector3(c, y1, side * z), Vector3(a, y1, side * z), Vector3(0, 0, side), PaperKit.lin(brick.darkened(rng.randf() * 0.14)))
		# Gable ends.
		var dark := PaperKit.lin(brick.darkened(0.12))
		b.quad(Vector3(side * x, 0, -z), Vector3(side * x, 0, z), Vector3(side * x, eave, z), Vector3(side * x, eave, -z), Vector3(side, 0, 0), dark)
		b.tri3(Vector3(side * x, eave, -z), Vector3(side * x, eave, z), Vector3(side * x, ridge, 0), Vector3(side, 0, 0), dark, dark, dark)
		b.skin = PaperKit.CARD
		b.box(Vector3(side * (x + 0.03), 3.6, 0), Vector3(0.08, 1.2, 1.8), Transform3D(), Color("#ffce7a"), Color(-1, 0, 0), true)
		# The roof, in pleats.
		var tin: Color = [Color("#56707c"), Color("#6b7a72"), Color("#8a5442")][seed_v % 3]
		var pleats := int(long / 1.1)
		b.skin = PaperKit.TIN
		var n := Vector3(0, z, side * (ridge - eave)).normalized()
		for k in pleats:
			var a := lerpf(-x - 0.5, x + 0.5, float(k) / pleats)
			var c := lerpf(-x - 0.5, x + 0.5, float(k + 1) / pleats)
			b.quad(Vector3(a, eave - 0.25, side * (z + 0.6)), Vector3(c, eave - 0.25, side * (z + 0.6)), Vector3(c, ridge, 0), Vector3(a, ridge, 0), n, PaperKit.lin(tin.lightened(0.10) if k % 2 == 0 else tin.darkened(0.06)))
		b.skin = PaperKit.CARD
		for k in int(long / 6.0):     # skylights, lit from inside
			var a := -x + 3.0 + k * 6.0
			var p0 := Vector3(0, lerpf(eave, ridge, 0.35) + 0.07, side * z * 0.65)
			var p1 := Vector3(0, lerpf(eave, ridge, 0.72) + 0.07, side * z * 0.28)
			b.quad(Vector3(a, p0.y, p0.z), Vector3(a + 1.7, p0.y, p0.z), Vector3(a + 1.7, p1.y, p1.z), Vector3(a, p1.y, p1.z), n, PaperKit.lin(Color("#ffd488"), 0.0 if (k + seed_v) % 3 != 0 else 1.0))
	b.box(Vector3(0, ridge, 0), Vector3(long + 1.0, 0.16, 0.5), Transform3D(), Color("#39444b"))
	var doors := int(long / 7.0)
	b.skin = PaperKit.PLANKS
	for k in doors:
		var a := lerpf(-x, x, (k + 0.5) / doors)
		b.box(Vector3(a, 1.6, z + 0.05), Vector3(3.4, 3.2, 0.12), Transform3D(), [Color("#3d6f86"), Color("#c0803a"), Color("#4c7a58")][(k + seed_v) % 3])
		for bar in 3:
			b.box(Vector3(a, 0.6 + bar * 1.0, z + 0.13), Vector3(3.3, 0.1, 0.06), Transform3D(), DARK)
		b.box(Vector3(a, 3.65, z + 0.3), Vector3(0.7, 0.2, 0.5), Transform3D(), Color("#ffe0a0"), Color(-1, 0, 0), true)
		if k < doors - 1:
			b.box(Vector3(a + long / doors * 0.5, 2.7, z + 0.05), Vector3(1.4, 1.1, 0.1), Transform3D(), Color("#ffcf7d"), Color(-1, 0, 0), true)
	b.skin = PaperKit.BRICK
	b.box(Vector3(-x + 2.0, ridge + 0.3, -1.6), Vector3(0.9, 2.2, 0.9), Transform3D(), brick.darkened(0.2))
	return b.mesh()


## A tall crane with its arm out over the water (+z).
static func jib(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var paint: Color = [Color("#3f7f93"), Color("#c25a34"), Color("#d5a02c")][seed_v % 3]
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.9, 1.9]:
			_strut(b, Vector3(x, 0, z), Vector3(x * 0.45, 9.0, z * 0.45), 0.34, paint)
	for y: float in [2.6, 5.4]:
		var r := 1.9 - y * 0.115
		for k in 4:
			var p := Vector3(1, 0, 1).rotated(Vector3.UP, k * PI * 0.5) * r
			var q := Vector3(1, 0, 1).rotated(Vector3.UP, (k + 1) * PI * 0.5) * r
			_strut(b, p + Vector3(0, y, 0), q + Vector3(0, y + 1.9, 0), 0.18, paint.darkened(0.2))
	b.box(Vector3(0, 9.9, -0.6), Vector3(2.8, 2.0, 3.6), Transform3D(), paint.lightened(0.1))
	b.box(Vector3(0, 10.1, 1.24), Vector3(2.2, 1.0, 0.1), Transform3D(), Color("#ffd98a"), Color(-1, 0, 0), true)
	b.box(Vector3(0, 9.8, -3.2), Vector3(2.4, 1.6, 1.8), Transform3D(), DARK)
	var tip := Vector3(0, 17.0, 13.0)
	for x: float in [-0.8, 0.8]:
		_strut(b, Vector3(x, 10.4, 0.6), tip + Vector3(x * 0.3, 0, 0), 0.26, paint)
	for k in 6:
		var from := Vector3(-0.8, 10.4, 0.6).lerp(tip - Vector3(0.24, 0, 0), k / 6.0)
		var to := Vector3(0.8, 10.4, 0.6).lerp(tip + Vector3(0.24, 0, 0), (k + 0.8) / 6.0)
		_strut(b, from, to, 0.14, paint.darkened(0.2))
	_strut(b, Vector3(0, 13.6, -1.6), tip, 0.1, DARK)
	_strut(b, Vector3(0, 10.8, -2.4), Vector3(0, 13.6, -1.6), 0.24, paint)
	_strut(b, tip, tip - Vector3(0, 8.5, 0), 0.09, DARK)
	b.box(tip - Vector3(0, 8.9, 0), Vector3(0.6, 0.9, 0.3), Transform3D(), YELLOW)
	b.box(tip + Vector3(0, 0.4, 0), Vector3(0.45, 0.45, 0.45), Transform3D(), Color("#ff5a40"), Color(-1, 0, 0), true)
	return b.mesh()


static func _strut(b: PaperKit.Builder, a: Vector3, c: Vector3, thick: float, col: Color) -> void:
	var up := (c - a).normalized()
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized() * thick * 0.5
	var z := up.cross(x)
	for k in 4:
		var p := x.rotated(up, k * PI * 0.5) + z.rotated(up, k * PI * 0.5)
		var q := x.rotated(up, (k + 1) * PI * 0.5) + z.rotated(up, (k + 1) * PI * 0.5)
		b.quad(a + p, a + q, c + q, c + p, (p + q).normalized(), PaperKit.lin(col.darkened(0.1 * (k % 2))))


## The ship's bridge: white decks with lit windows, the funnel behind and a mast on top. It faces -x.
static func bridge() -> Mesh:
	var b := PaperKit.Builder.new(77)
	var white := Color("#efe8d8")
	var z := 6.6
	for deck: Array in [[0.0, 2.5, 8.5, z], [2.5, 2.3, 7.0, z - 0.7], [4.8, 2.2, 5.4, z + 0.4]]:
		var y: float = deck[0]
		b.box(Vector3(0, y + float(deck[1]) * 0.5, 0), Vector3(deck[2], deck[1], deck[3]), Transform3D(), white, Color("#8fa39a"))
		b.box(Vector3(0, y + float(deck[1]) - 0.08, 0), Vector3(float(deck[2]) + 0.4, 0.16, float(deck[3]) + 0.4), Transform3D(), Color("#c9c0ac"))
		var panes := 4
		for k in panes:
			var at := lerpf(-float(deck[3]) * 0.5, float(deck[3]) * 0.5, (k + 0.5) / panes)
			b.box(Vector3(-float(deck[2]) * 0.5 - 0.03, y + float(deck[1]) * 0.55, at), Vector3(0.08, 1.0, 1.1), Transform3D(), Color("#ffd98a"), Color(-1, 0, 0), true)
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(lerpf(-float(deck[2]) * 0.5, float(deck[2]) * 0.5, (k + 0.5) / panes), y + float(deck[1]) * 0.55, side * (float(deck[3]) * 0.5 + 0.03)), Vector3(0.9, 0.9, 0.08), Transform3D(), Color("#ffce7a"), Color(-1, 0, 0), k != 2)
	_drum(b, Vector3(1.6, 7.0, 0), 1.0, 1.5, Color("#c4432f"), Color("#26272c"), 10)
	_drum(b, Vector3(1.6, 7.5, 0), 1.03, 0.45, white, white, 10)
	b.box(Vector3(-1.4, 7.9, 0), Vector3(0.16, 1.8, 0.16), Transform3D(), DARK)
	b.box(Vector3(-1.4, 8.2, 0), Vector3(0.12, 0.12, 2.0), Transform3D(), DARK)
	for side: float in [-1.0, 1.0]:       # lifeboats
		b.box(Vector3(1.8, 3.2, side * (z * 0.5 + 0.7)), Vector3(3.4, 0.8, 1.1), Transform3D(), Color("#e0702c"), Color("#f0e4cf"))
	return b.mesh()


## Small things left about on the quay.
static func clutter(kind: String, seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	match kind:
		"barrel":
			for k in 1 + seed_v % 3:
				var at := Vector3(0.62 * cos(k * 2.1), 0, 0.62 * sin(k * 2.1)) * (0.0 if seed_v % 3 == 0 else 1.0)
				var col: Color = [Color("#2f6f8f"), Color("#b5432f"), Color("#d08a2c")][rng.randi() % 3]
				_drum(b, at, 0.42, 0.5, col)
				_drum(b, at + Vector3(0, 0.5, 0), 0.45, 0.08, col.darkened(0.3))
				_drum(b, at + Vector3(0, 0.58, 0), 0.42, 0.55, col)
		"pallet":
			for k in 1 + seed_v % 3:
				var y := k * 0.3
				for s in 5:
					b.box(Vector3(-0.8 + s * 0.4, y + 0.26, 0), Vector3(0.3, 0.07, 1.5), Transform3D(Basis(Vector3.UP, 0.12 * k), Vector3.ZERO), Color("#c49a62") if s % 2 == 0 else Color("#b08550"))
				for s: float in [-0.6, 0.0, 0.6]:
					b.box(Vector3(0, y + 0.12, s), Vector3(1.8, 0.2, 0.14), Transform3D(Basis(Vector3.UP, 0.12 * k), Vector3.ZERO), Color("#8f6a3e"))
			if seed_v % 2 == 0:
				b.box(Vector3(0, 0.9 + 0.3 * (seed_v % 3), 0), Vector3(1.2, 1.0, 1.1), Transform3D(), Color("#c99a62"), Color("#dcb27c"))
		"ropes":
			for y in 3:
				for k in 10:
					var a := TAU * k / 10.0
					var c := TAU * (k + 1) / 10.0
					var r := 0.8 - y * 0.1
					_strut(b, Vector3(cos(a) * r, 0.12 + y * 0.2, sin(a) * r), Vector3(cos(c) * r, 0.12 + y * 0.2, sin(c) * r), 0.2, Color("#cfb27c") if (k + y) % 2 == 0 else Color("#a88a58"))
		"pots":      # lobster pots
			for k in 4:
				var at := Vector3(-0.6 + 1.2 * (k % 2) + 0.3 * (k / 2), 0.35 + 0.0, -0.5 + (k / 2) * 1.0)
				b.box(at, Vector3(1.0, 0.62, 0.8), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3.ZERO), Color("#4d7a72") if k % 2 == 0 else Color("#a5673a"), Color("#29343a"))
			_drum(b, Vector3(0, 0.66, 0), 0.26, 0.3, Color("#e2662e"))
		"cones":
			for k in 3:
				var at := Vector3(-0.9 + k * 0.9, 0, 0.3 * sin(k * 2.0))
				b.box(at + Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.6), Transform3D(), DARK)
				for ring: Array in [[0.0, 0.24, 0.17, Color("#e8622a")], [0.34, 0.17, 0.11, Color("#f4ede0")], [0.6, 0.11, 0.04, Color("#e8622a")]]:
					for f in 6:
						var p := Vector3(cos(TAU * f / 6.0), 0, sin(TAU * f / 6.0))
						var q := Vector3(cos(TAU * (f + 1) / 6.0), 0, sin(TAU * (f + 1) / 6.0))
						var lo := at + Vector3(0, 0.1 + float(ring[0]), 0)
						b.quad(lo + p * ring[1], lo + q * ring[1], lo + q * ring[2] + Vector3(0, 0.32, 0), lo + p * ring[2] + Vector3(0, 0.32, 0), (p + q).normalized(), PaperKit.lin(ring[3]))
	return b.mesh()
