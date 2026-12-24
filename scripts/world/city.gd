class_name City
extends Node3D
## The city and the way in and out of it: the bridge that folds open, the raised motorway, the road over the
## rooftops, the underpass with its folding lids, the railway on stilts, the police and the helicopter.
## It also works out where every building stands, so that none of them hides the road.

const PANEL := 5.0                       # metres of underpass under each lid
const CARS := 4                          # in the train
const CAR_LONG := 13.5
const DECK := 7.0                        # height of the railway
const STEEL := Color("#56606c")
const CONCRETE := Color("#a29f9b")
const STRIPE := Color("#e0a526")
const DARK := Color("#2f3138")

var walls: ShaderMaterial
var halo: ShaderMaterial
var lots: Array = []                     # {at, yaw, w, d, floors, style, way, seed, house, sign}
var signs: Array = []                    # the big ones on the roofs: [place, which]
var _boards := {}
var glows: Array = []                    # [place, radius, colour]: what the signs throw on the street
var halos: Array = []                    # the nodes that glow, which the settings can switch off

var _track: Track
var _world: World
var _rng := RandomNumberGenerator.new()
var _made := {}
var _used := {}
var _views := {}                         # Vector2i -> [road point, heading there or a little before, height]
var _facade: Tower.Kit
var _leaves: Array = []
var _open := 0.0
var _lamps: Array = []                   # [node, phase]: warning lamps on the bridge
var _lids: Array = []
var _train: Node3D
var _train_x := 9999.0
var _train_way := 0.0
var _patrol: Array = []                  # police cars: {node, lights, along, stop}
var _patrol_on := 0.0
var _heli: Helicopter
var _spot: MeshInstance3D
var _beam: MeshInstance3D
var _heli_at := Vector3(0, 40, 0)
var _heli_out := 1.0
var _clock := 0.0
var _flare: ShaderMaterial
var _sounds := {}


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_rng.seed = 23
	walls = ShaderMaterial.new()
	walls.shader = preload("res://shaders/city.gdshader")
	walls.set_shader_parameter("neon", preload("res://assets/textures/neon.png"))
	halo = ShaderMaterial.new()
	halo.shader = preload("res://shaders/halo.gdshader")
	_flare = ShaderMaterial.new()
	_flare.shader = preload("res://shaders/flare.gdshader")
	world.materials.append(walls)
	world.materials.append(halo)
	_land()
	_water()
	_streets()
	_bridge()
	_rooftops()
	_motorway()
	_underpass()
	_railway()
	_police()
	_helicopter()
	_plan()


func _add(b: PaperKit.Builder, mat: Material, shadows := true, under: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(m)
	return m


func _shine(kit: Tower.Kit, under: Node3D) -> void:
	halos.append(_add(kit, halo, false, under))


## Is this the built-up side of the river?
static func urban(p: Vector2) -> bool:
	return p.x > 106.0


## Gardens and lawns, before the towers begin.
static func suburb(p: Vector2) -> bool:
	return p.x > 104.0 and p.x < 163.0 and p.y < 36.0


# --- the land ------------------------------------------------------------------------------------------

func _land() -> void:
	var fields := [Color("#6d8a3a"), Color("#87973f"), Color("#a59a45"), Color("#b98f3e")]
	var lawns := [Color("#6f9440"), Color("#7da04a"), Color("#648a3c")]
	var slabs := [Color("#8b8784"), Color("#7f7c7b"), Color("#959089"), Color("#86807d")]
	var roll := FastNoiseLite.new()
	roll.seed = 5
	roll.frequency = 0.03
	var paint := func(at: Vector3, n: Vector3) -> Color:
		var p := Vector2(at.x, at.z)
		if n.y < 0.8 and _track.terrain.river(p) < 14.0:      # the river walls
			return PaperKit.lin(Color("#7a756c").darkened(_rng.randf() * 0.12))
		if suburb(p) and _track.clearance(p) > Track.WIDTH * 0.5 + 3.4:
			return PaperKit.lin((lawns[_rng.randi() % 3] as Color).darkened(_rng.randf() * 0.05))
		if urban(p):
			return PaperKit.lin((slabs[_rng.randi() % 4] as Color).darkened(_rng.randf() * 0.06))
		var k := clampf((roll.get_noise_2d(p.x, p.y) + 0.5) * 3.2, 0.0, 2.99)
		return PaperKit.lin((fields[int(k)] as Color).lerp(fields[int(k) + 1], k - floorf(k)).darkened(_rng.randf() * 0.07))
	_track.terrain.build_mesh(self, _world.woodland(), paint, func(p: Vector2) -> bool: return not urban(p) or suburb(p))
	_track.terrain.build_mesh(self, _world.concrete(), paint, func(p: Vector2) -> bool: return urban(p) and not suburb(p), false)


func _water() -> void:
	var m := _world.sea(-3.0)
	var r := _track.terrain.area
	var b := PaperKit.Builder.new(4)
	b.quad(Vector3(50, -3.0, r.position.y), Vector3(112, -3.0, r.position.y), Vector3(112, -3.0, r.end.y), Vector3(50, -3.0, r.end.y), Vector3.UP, PaperKit.lin(Color("#3f8fa6")))
	_add(b, m, false)


## Side streets, crossings and bays painted on the pavement.
func _streets() -> void:
	var tar := PaperKit.Builder.new(5)
	var ink := PaperKit.Builder.new(6)
	var d: Array = _track.def.police
	var y := -0.14
	for r: Rect2 in [Rect2(d[0] - 4.5, d[1], 9.0, d[3] - d[1] + 6.5), Rect2(179, 93, 9.0, 22), Rect2(179, 46, 9.0, 32), Rect2(140, 141, 8, 60)]:
		var n := int(r.size.y / 4.0)
		for k in n:
			var z0 := lerpf(r.position.y, r.end.y, float(k) / n)
			var z1 := lerpf(r.position.y, r.end.y, float(k + 1) / n)
			tar.quad(Vector3(r.position.x, y, z0), Vector3(r.end.x, y, z0), Vector3(r.end.x, y, z1), Vector3(r.position.x, y, z1), Vector3.UP, PaperKit.lin(Color("#4d4c54").darkened(0.05 * (k % 2))))
			if k % 2 == 0:
				var x := r.get_center().x
				ink.quad(Vector3(x - 0.12, y + 0.03, z0), Vector3(x + 0.12, y + 0.03, z0), Vector3(x + 0.12, y + 0.03, z1), Vector3(x - 0.12, y + 0.03, z1), Vector3.UP, PaperKit.lin(Color("#e8dfcc")))
		for k in 6:     # a crossing at the end
			var x := r.position.x + 0.7 + k * (r.size.x - 1.0) / 6.0
			ink.quad(Vector3(x, y + 0.03, r.end.y - 4.0), Vector3(x + 0.75, y + 0.03, r.end.y - 4.0), Vector3(x + 0.75, y + 0.03, r.end.y - 1.2), Vector3(x, y + 0.03, r.end.y - 1.2), Vector3.UP, PaperKit.lin(Color("#f0e8d8")))
	_add(tar, _world._tarmac, false)
	# Zebra crossings and arrows on the race road itself.
	for s: float in _crossings():
		var i := _track.index_at(s)
		for k in 8:
			var lat := lerpf(-4.4, 4.4, k / 7.0)
			var a := _at(s, lat - 0.32, 0.05)
			var c := _at(s + 3.2, lat - 0.32, 0.05)
			var e := _at(s + 3.2, lat + 0.32, 0.05)
			var g := _at(s, lat + 0.32, 0.05)
			ink.quad(a, c, e, g, Vector3.UP, PaperKit.lin(Color("#d9d1c2")))
	_add(ink, _world.mat, false)


func _crossings() -> Array:
	var out: Array = []
	for p: Vector2 in [Vector2(190, 40), Vector2(228, 40), Vector2(118, 108), Vector2(240, 130)]:
		out.append(_track._nearest_s_of(p))
	return out


func _at(s: float, lat: float, up: float) -> Vector3:
	var p := _track.pos_at(s + 0.02, lat)      # just past the point asked for, so rounding never picks the one before
	return Vector3(p.x, _track.deck(s) + up, p.y)


# --- the bridge that opens -----------------------------------------------------------------------------

func _bridge() -> void:
	var j: Dictionary = _track.jumps[0]
	var from := _at(j.lip, 0.0, 0.0)
	var to := _at(j.lip + j.gap + 0.3, 0.0, 0.0)
	var mid := (from + to) * 0.5
	var slope := Basis(Vector3.BACK, atan2(to.y - from.y, to.x - from.x))
	var long := from.distance_to(to)
	var wide := Track.WIDTH * 0.5 + 0.6
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = mid + Vector3(0, -0.05, side * wide)
		hinge.basis = slope
		add_child(hinge)
		var b := PaperKit.Builder.new(20)
		var n := 13
		for k in n:
			var x0 := lerpf(-long * 0.5, long * 0.5, float(k) / n)
			var x1 := lerpf(-long * 0.5, long * 0.5, float(k + 1) / n)
			var z0 := 0.0
			var z1 := -side * (wide - 0.06)
			b.quad(Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3.UP, PaperKit.lin(Color("#5b5a62").darkened(0.07 * (k % 2))))
			b.quad(Vector3(x0, 0.02, z1), Vector3(x1, 0.02, z1), Vector3(x1, 0.02, z1 + side * 0.45), Vector3(x0, 0.02, z1 + side * 0.45), Vector3.UP, PaperKit.lin(STRIPE if k % 2 == 0 else DARK))
			# Underneath: painted steel, creased into struts.
			b.skin = PaperKit.BRICK
			b.quad(Vector3(x0, -0.4, z0), Vector3(x1, -0.4, z0), Vector3(x1, -0.4, z1), Vector3(x0, -0.4, z1), Vector3.DOWN, PaperKit.lin(Color("#a5402f") if k % 2 == 0 else Color("#8c3527")))
			b.skin = PaperKit.CARD
			b.quad(Vector3(x0, -0.42, z0), Vector3(x0 + 0.35, -0.42, z0), Vector3(x1, -0.42, z1), Vector3(x1 - 0.35, -0.42, z1), Vector3.DOWN, PaperKit.lin(Color("#e9d8bf")))
			b.quad(Vector3(x0, -0.4, z1), Vector3(x1, -0.4, z1), Vector3(x1, 0.02, z1), Vector3(x0, 0.02, z1), Vector3(0, 0, -side), PaperKit.lin(Color("#d8ae74")))
		_add(b, _world.mat, true, hinge)
		_leaves.append([hinge, side, slope])
	# Stone piers either side of each bank, with a lamp on each and a watchman's cabin.
	var b := PaperKit.Builder.new(21)
	for end: Array in [[from.x - 1.5, from.y], [to.x + 1.5, to.y]]:
		for side: float in [-1.0, 1.0]:
			var z := side * (wide + 2.0)
			var top: float = end[1] + 4.6
			b.skin = PaperKit.BLOCKS
			b.box(Vector3(end[0], (top - 4.0) * 0.5, z), Vector3(2.4, top + 4.0, 2.4), Transform3D(), Color("#a59a88"))
			b.skin = PaperKit.CARD
			b.skin = PaperKit.GRANITE
			b.box(Vector3(end[0], top + 0.2, z), Vector3(3.0, 0.5, 3.0), Transform3D(), Color("#c9bfab"))
			b.skin = PaperKit.CARD
			b.skin = PaperKit.BRICK
			b.box(Vector3(end[0], top + 0.9, z), Vector3(1.5, 1.0, 1.5), Transform3D(), Color("#a5402f"))
			b.skin = PaperKit.CARD
			var lamp := MeshInstance3D.new()
			var ball := BoxMesh.new()
			ball.size = Vector3(0.7, 0.6, 0.7)
			lamp.mesh = ball
			lamp.material_override = Harbour._plain(Color("#ff4030"))
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamp.position = Vector3(end[0], top + 1.6, z)
			add_child(lamp)
			var glow := MeshInstance3D.new()
			glow.mesh = _disc(Color(1.0, 0.2, 0.1, 0.8))
			glow.material_override = _flare
			glow.scale = Vector3(3.0, 1, 3.0)
			glow.position.y = 0.5
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lamp.add_child(glow)
			_lamps.append([lamp, 0.0 if side > 0.0 else 0.5])
	_add(b, _world.mat)


## A round of soft light, 2 m across, lying flat, to be scaled.
func _disc(col: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		st.set_uv(Vector2(k[0], k[1]) * 0.5 + Vector2(0.5, 0.5))
		st.set_color(col)
		st.add_vertex(Vector3(k[0], 0, k[1]))
	return st.commit()


# --- the road over the rooftops ------------------------------------------------------------------------

## The road is carried by a row of buildings: their fronts show below it, with lit windows and signs.
func _rooftops() -> void:
	var b := Tower.Kit.new(30)
	var g := Tower.Kit.new(30)
	var trim := PaperKit.Builder.new(31)
	var n := _track.pts.size()
	var house := 11.0
	for i in n:
		var s := i * _track.length / n
		var s1 := (i + 1) * _track.length / n
		if not _track.on_card((s + s1) * 0.5) or _track.in_gap((s + s1) * 0.5):
			continue
		var h0 := _track.deck(s)
		var h1 := _track.deck(s1) if not _track.in_gap(s1) else h0
		if h0 < 0.25 and h1 < 0.25:
			continue
		var block := int(s / house)
		var paint: Color = Tower.WALLS[block % 4][(block * 3) % 4]
		for side in 2:
			var way := 1.0 if side == 0 else -1.0
			var j := (i + 1) % n
			var lat0: float = way * (Track.WIDTH * 0.5 + _track.extra[side][i] + 0.45)
			var lat1: float = way * (Track.WIDTH * 0.5 + _track.extra[side][j] + 0.45)
			var p0 := _track.pts[i] + _track.nrm[i] * lat0
			var p1 := _track.pts[j] + _track.nrm[j] * lat1
			var foot := -0.2
			var out := Vector3(_track.nrm[i].x, 0, _track.nrm[i].y) * way
			var u0 := s / 1.75
			var u1 := s1 / 1.75
			b.pane([Vector3(p0.x, foot, p0.y), Vector3(p1.x, foot, p1.y), Vector3(p1.x, h1, p1.y), Vector3(p0.x, h0, p0.y)], out, PaperKit.lin(paint if fposmod(s, house) > 0.5 else paint.darkened(0.4)),
				[Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, (h1 - foot) / Tower.FLOOR), Vector2(u0, (h0 - foot) / Tower.FLOOR)], Vector2(1, [0, 1, 2, 0][block % 4]))
			trim.quad(Vector3(p0.x, h0 - 0.35, p0.y) + out * 0.12, Vector3(p1.x, h1 - 0.35, p1.y) + out * 0.12, Vector3(p1.x, h1 + 0.02, p1.y) + out * 0.12, Vector3(p0.x, h0 + 0.02, p0.y) + out * 0.12, out, PaperKit.lin(paint.lightened(0.25)))
		if h0 > 6.0 and i % int(house / Track.STEP) == 4:       # its name, over the pavement
			var way := 1.0 if (i / int(house / Track.STEP)) % 2 == 0 else -1.0
			var q := _track.pts[i] + _track.nrm[i] * way * (Track.WIDTH * 0.5 + 1.5)
			var back := Vector3(-_track.tang[i].x, 0, -_track.tang[i].y)
			var which := _rng.randi() % 8
			b.sign(Vector3(q.x, 3.4, q.y), Vector3.UP.cross(back), Vector3.UP, 1.4, 5.0, which, 0.3, g)
			glows.append([q + _track.nrm[i] * way * 2.5, 8.0, Tower.SHEET[which]])
	# The two walls that face each other across the jump.
	var jump: Dictionary = _track.jumps[1]
	for end: Array in [[jump.lip - 0.05, 1.0], [jump.lip + jump.gap + 0.3, -1.0]]:
		var i := _track.index_at(end[0])
		var out := Vector3(_track.tang[i].x, 0, _track.tang[i].y) * float(end[1])
		var top := _track.height(end[0])
		var half := Track.WIDTH * 0.5 + 0.45
		var a := _track.pts[i] + _track.nrm[i] * half * float(end[1])
		b.wall(Vector3(a.x, -0.2, a.y), out.cross(Vector3.UP) * -1.0, half * 2.0, top + 0.2, Color("#9c6a58"), 0, int((top + 0.2) / Tower.FLOOR), 3.0)
	_add(b, walls)
	_shine(g, self)
	_add(trim, _world.mat, false)
	# Parking bays along the flat of the roof, and a car or two's worth of clutter painted on.
	var ink := PaperKit.Builder.new(32)
	var from := _track._nearest_s_of(Vector2(212, 84))
	var to := _track._nearest_s_of(Vector2(152, 84))
	var s := from
	while s < to:
		if not _track.in_gap(s) and not _track.in_gap(s + 1.0):
			for side: float in [-1.0, 1.0]:
				ink.quad(_at(s, side * 5.0, 0.055), _at(s + 0.18, side * 5.0, 0.055), _at(s + 0.18, side * 2.6, 0.055), _at(s, side * 2.6, 0.055), Vector3.UP, PaperKit.lin(Color("#e9e2d2")))
		s += 3.0
	_add(ink, _world.mat, false)


# --- the raised motorway -------------------------------------------------------------------------------

func _motorway() -> void:
	var b := PaperKit.Builder.new(40)
	var n := _track.pts.size()
	for i in range(0, n, 24):
		if _track.kind[0][i] != Track.RAIL:
			continue
		var p := _track.pts[i]
		var foot := _track.ground(p)
		var top := _track.elev[i] - 0.5
		if top - foot < 1.6 or _track.clearance(p, true) < Track.WIDTH * 0.5 + 1.6 or absf(p.y - float(_track.def.metro)) < 3.6:
			continue
		var turn := Transform3D(Basis(Vector3.UP, atan2(_track.tang[i].x, _track.tang[i].y)), Vector3(p.x, 0, p.y))
		b.skin = PaperKit.GRANITE
		b.box(Vector3(0, (top - 1.2 + foot - 1.0) * 0.5, 0), Vector3(2.8, top - 1.2 - foot + 1.0, 1.5), turn, CONCRETE.darkened(0.12))
		b.box(Vector3(0, top - 0.6, 0), Vector3(12.6, 1.2, 1.8), turn, CONCRETE)
		b.skin = PaperKit.CARD
		b.box(Vector3(0, foot + 0.35, 0), Vector3(3.2, 0.7, 1.9), turn, STRIPE)
	_add(b, _world.mat)
	# Green signs over the carriageway, held on one leg, telling you where the road goes.
	for q: Vector2 in [Vector2(172, 107), Vector2(122, 107)]:
		var i := _track.nearest(q)
		var g := PaperKit.Builder.new(41)
		var face := Vector3(-_track.tang[i].x, 0, -_track.tang[i].y)
		var right := Vector3.UP.cross(face)
		var y := _track.elev[i]
		var post := _track.pts[i] + _track.nrm[i] * (Track.WIDTH * 0.5 + 0.5)
		g.box(Vector3(post.x, y + 2.6, post.y), Vector3(0.45, 6.0, 0.45), Transform3D(), STEEL)
		var mid := Vector3(post.x, y + 5.0, post.y) - Vector3(_track.nrm[i].x, 0, _track.nrm[i].y) * 3.4
		var up := (Vector3.UP * 0.8 - face * 0.6).normalized()
		var tilt := Transform3D(Basis(right, up, right.cross(up)), mid)
		g.box(Vector3.ZERO, Vector3(8.2, 2.2, 0.2), tilt, STEEL)
		var st := Neon.sheet()
		Neon.poster(st, 9 if q.x > 150.0 else 10, Transform3D(tilt.basis, tilt * Vector3(0, 0, 0.12)), 8.0, 2.0, 0.35)
		add_child(Neon.node(st.commit(), _world.prints))
		_add(g, _world.mat)


# --- the underpass -------------------------------------------------------------------------------------

func _underpass() -> void:
	var paving := PaperKit.Builder.new(50)
	var sides := PaperKit.Builder.new(51)
	var lights := PaperKit.Builder.new(52)
	var n := _track.pts.size()
	for i in range(0, n, 2):
		var j := (i + 2) % n
		var s := i * _track.length / n
		if (_track.elev[i] > -0.12 and _track.elev[j] > -0.12) or _track.on_card(s) or _track.in_gap(s):
			continue
		for side in 2:
			var way := 1.0 if side == 0 else -1.0
			var lat := way * (Track.WIDTH * 0.5 + 0.45)
			var a := _at(s, lat, -0.4)
			var c := _at(s + 1.0, lat, -0.4)
			var into := Vector3(_track.nrm[i].x, 0, _track.nrm[i].y) * -way
			var a1 := Vector3(a.x, 0.02, a.z)
			var c1 := Vector3(c.x, 0.02, c.z)
			var tile := Color("#d8d2c4") if (i / 6) % 2 == 0 else Color("#c9c1b2")
			sides.quad(a, c, c1, a1, into, PaperKit.lin(tile))
			var y0 := lerpf(a.y, 0.0, 0.55)
			var y1 := lerpf(c.y, 0.0, 0.55)
			sides.quad(Vector3(a.x, y0, a.z) + into * 0.03, Vector3(c.x, y1, c.z) + into * 0.03, Vector3(c.x, y1 + 0.35, c.z) + into * 0.03, Vector3(a.x, y0 + 0.35, a.z) + into * 0.03, into, PaperKit.lin(Color("#c4402f")))
			var e := a1 - into * 7.6
			var f := c1 - into * 7.6
			for row in 3:       # flags 3 m by 2.5 m, laid like bricks
				var tone := fposmod(sin(((i + row * 3) / 6) * 12.9 + row * 78.2 + side * 37.7) * 437.5, 1.0)
				paving.quad(a1.lerp(e, row / 3.0), c1.lerp(f, row / 3.0), c1.lerp(f, (row + 1) / 3.0), a1.lerp(e, (row + 1) / 3.0), Vector3.UP, PaperKit.lin(Color("#8f8982").lerp(Color("#a69f94"), tone)))
			if not _track.in_tunnel(s, 1.0) and _track.elev[i] < -0.5:      # a rail along the drop
				var r := a1 - into * 0.5
				var q := c1 - into * 0.5
				sides.quad(r + Vector3(0, 0.75, 0), q + Vector3(0, 0.75, 0), q + Vector3(0, 0.95, 0), r + Vector3(0, 0.95, 0), into, PaperKit.lin(Color("#e6dfd0")))
				sides.quad(r + Vector3(0, 0.95, 0), q + Vector3(0, 0.95, 0), q + Vector3(0, 0.95, 0) - into * 0.2, r + Vector3(0, 0.95, 0) - into * 0.2, Vector3.UP, PaperKit.lin(Color("#f4eee2")))
				if (i / 2) % 4 == 0:
					sides.box(r + Vector3(0, 0.45, 0) - into * 0.1, Vector3(0.2, 0.9, 0.2), Transform3D(), STEEL)
			if _track.in_tunnel(s) and (i / 2) % 5 == 0:
				var w := _at(s, way * (Track.WIDTH * 0.5 + 0.35), 3.1)
				lights.box(w, Vector3(2.2, 0.22, 0.2), Transform3D(), Color("#ffe9b8"))
	_add(paving, _world.concrete(), false)
	_add(sides, _world.mat, false)
	_add(lights, Harbour._plain(Color("#ffedc4")), false)
	var from := _track.tunnel.x
	var to := _track.tunnel.y
	var count := roundi((to - from) / PANEL)
	var each := (to - from) / count
	for k in count:
		_lids.append({"node": _lid(from + (k + 0.5) * each, each, k), "s": from + (k + 0.5) * each, "open": 0.0, "way": 1.0 if k % 2 == 0 else -1.0})
	# A striped beam and a sign over the way in.
	for mouth: float in [from, to]:
		var b := PaperKit.Builder.new(53)
		var wide := Track.WIDTH + 1.6
		var i := _track.index_at(mouth)
		var turn := Transform3D(Basis(Vector3.UP, atan2(_track.tang[i].x, _track.tang[i].y)), Vector3(_track.pts[i].x, 0, _track.pts[i].y))
		b.skin = PaperKit.GRANITE
		b.box(Vector3(0, 0.35, 0), Vector3(wide, 0.7, 0.9), turn, CONCRETE)
		b.skin = PaperKit.CARD
		for k in 10:
			b.box(Vector3((k - 4.5) * wide / 10.0, 0.35, 0), Vector3(wide / 20.0, 0.72, 0.94), turn, STRIPE if k % 2 == 0 else DARK)
		_add(b, _world.mat)
	var kit := Tower.Kit.new(54)
	var g := Tower.Kit.new(54)
	var i := _track.index_at(from)
	var face := Vector3(-_track.tang[i].x, 0, -_track.tang[i].y)
	kit.sign(Vector3(_track.pts[i].x, 1.6, _track.pts[i].y) + face * 0.3, Vector3.UP.cross(face), (Vector3.UP * 0.8 - face * 0.6).normalized(), 5.6, 2.0, 9, 0.2, g)
	_add(kit, walls)
	_shine(g, self)


## A piece of the square above, hinged along one side by turns.
func _lid(s: float, long: float, k: int) -> Node3D:
	var i := _track.index_at(s)
	var way := 1.0 if k % 2 == 0 else -1.0
	var wide := Track.WIDTH + 0.9
	var p := _track.pts[i] + _track.nrm[i] * way * wide * 0.5
	var hinge := Node3D.new()
	hinge.position = Vector3(p.x, 0.06, p.y)
	hinge.rotation.y = atan2(_track.tang[i].x, _track.tang[i].y)     # +x is the left of the road
	add_child(hinge)
	var b := PaperKit.Builder.new(60 + k)
	var z := long * 0.5 - 0.02
	var cells := 5
	for q in cells:
		var x0 := -way * wide * q / cells
		var x1 := -way * wide * (q + 1) / cells
		for half in 2:
			var z0 := -z + z * half
			var tone := Color("#b3a894") if (q + half + k) % 2 == 0 else Color("#8d8478")
			b.quad(Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z0 + z), Vector3(x0, 0, z0 + z), Vector3.UP, PaperKit.lin(tone))
	# Its underside: painted card creased into a zigzag, seen when it is thrown open.
	var ink: Color = [Color("#a8483a"), Color("#3f7f88"), Color("#c99a4a")][k % 3]
	for q in 8:
		var x0 := -way * wide * q / 8.0
		var x1 := -way * wide * (q + 1) / 8.0
		b.quad(Vector3(x0, -0.35, -z), Vector3(x1, -0.35, -z), Vector3(x1, -0.35, z), Vector3(x0, -0.35, z), Vector3.DOWN, PaperKit.lin(ink.darkened(0.12 * (q % 2))))
		var a := z * (0.8 if q % 2 == 0 else -0.8)
		b.quad(Vector3(x0, -0.37, a - 0.22), Vector3(x1, -0.37, -a - 0.22), Vector3(x1, -0.37, -a + 0.22), Vector3(x0, -0.37, a + 0.22), Vector3.DOWN, PaperKit.lin(Color("#ead9b8")))
	for e: Array in [[Vector3(0, 0, -z), Vector3(-way * wide, 0, -z), Vector3.FORWARD], [Vector3(0, 0, z), Vector3(-way * wide, 0, z), Vector3.BACK], [Vector3(-way * wide, 0, -z), Vector3(-way * wide, 0, z), Vector3(-way, 0, 0)]]:
		var drop := Vector3(0, -0.35, 0)
		b.quad(e[0] + drop, e[1] + drop, e[1], e[0], e[2], PaperKit.lin(Color("#d8ae74")))
	if k % 3 == 1:      # benches and planters, that tip up with it
		b.box(Vector3(-way * 4.0, 0.3, 0), Vector3(2.6, 0.5, 1.0), Transform3D(), Color("#a5663c"))
		b.box(Vector3(-way * 8.5, 0.45, 0.4), Vector3(1.8, 0.9, 1.8), Transform3D(), Color("#7a4a86"))
		b.box(Vector3(-way * 8.5, 1.2, 0.4), Vector3(1.5, 0.9, 1.5), Transform3D(), Color("#5d8a45"))
	_add(b, _world.mat, true, hinge)
	return hinge


# --- the railway ---------------------------------------------------------------------------------------

func _railway() -> void:
	var z: float = _track.def.metro
	for x: float in [250.0, -50.0]:      # where it goes over the road
		_track.roof(_track._nearest_s_of(Vector2(x, z)))
	var b := PaperKit.Builder.new(70)
	var x := -132.0
	while x < 345.0:
		var x1 := x + 8.0
		var tone := CONCRETE.darkened(0.06 if int(x) % 16 == 0 else 0.0)
		b.box(Vector3(x + 4.0, DECK - 0.45, z), Vector3(8.0, 0.9, 4.6), Transform3D(), tone, Color("#6b6763"))
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(x + 4.0, DECK + 0.35, z + side * 2.2), Vector3(8.0, 0.75, 0.22), Transform3D(), Color("#3f7f8c") if int(x) % 16 == 0 else Color("#4a8d9a"))
			b.box(Vector3(x + 4.0, DECK + 0.07, z + side * 0.72), Vector3(8.0, 0.14, 0.12), Transform3D(), Color("#c9c4bb"))
		for k in 4:
			b.box(Vector3(x + 1.0 + k * 2.0, DECK + 0.02, z), Vector3(0.5, 0.06, 2.3), Transform3D(), Color("#7d5a40"))
		var p := Vector2(x1, z)
		if int(x) % 16 == 0 and _track.clearance(p) > Track.WIDTH * 0.5 + 1.8:
			var foot := _track.ground(p)
			if foot < DECK - 1.0:
				b.box(Vector3(p.x, (DECK - 1.6 + foot - 0.8) * 0.5, z), Vector3(1.3, DECK - 1.6 - foot + 0.8, 1.5), Transform3D(), CONCRETE.darkened(0.14))
				b.box(Vector3(p.x, DECK - 1.25, z), Vector3(1.6, 0.8, 4.4), Transform3D(), CONCRETE)
				b.box(Vector3(p.x, DECK + 1.9, z - 2.3), Vector3(0.16, 3.8, 0.16), Transform3D(), STEEL)
				b.box(Vector3(p.x, DECK + 3.7, z - 1.4), Vector3(0.12, 0.12, 2.0), Transform3D(), STEEL)
		x = x1
	_add(b, _world.mat)
	_train = Node3D.new()
	_train.position = Vector3(0, DECK, z)
	_train.visible = false
	add_child(_train)
	var body := Tower.Kit.new(71)
	var l := CAR_LONG * 0.5 - 0.25
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(-l * side, 0.35, side * 1.4)
		var right := Vector3(side, 0, 0)
		body.pane([foot, foot + right * l * 2.0, foot + right * l * 2.0 + Vector3(0, 1.0, 0), foot + Vector3(0, 1.0, 0)], Vector3(0, 0, side), PaperKit.lin(Color("#efe9dc")), [Vector2(), Vector2(), Vector2(), Vector2()], Vector2.ZERO)
		foot.y = 0.75
		body.pane([foot + Vector3(0, 0, side * 0.02), foot + right * l * 2.0 + Vector3(0, 0, side * 0.02), foot + right * l * 2.0 + Vector3(0, 0.35, side * 0.02), foot + Vector3(0, 0.35, side * 0.02)], Vector3(0, 0, side), PaperKit.lin(Color("#e0483a")), [Vector2(), Vector2(), Vector2(), Vector2()], Vector2.ZERO)
		foot.y = 1.35
		body.pane([foot, foot + right * l * 2.0, foot + right * l * 2.0 + Vector3(0, 1.75, 0), foot + Vector3(0, 1.75, 0)], Vector3(0, 0, side), PaperKit.lin(Color("#efe9dc")), [Vector2(40, 0), Vector2(46, 0), Vector2(46, 1), Vector2(40, 1)], Vector2(1, 3))
		body.quad(Vector3(side * l, 0.35, -1.4), Vector3(side * l, 0.35, 1.4), Vector3(side * l, 3.1, 1.4), Vector3(side * l, 3.1, -1.4), Vector3(side, 0, 0), PaperKit.lin(Color("#d8d0c0")))
	body.box(Vector3(0, 3.2, 0), Vector3(l * 2.0, 0.25, 2.9), Transform3D(), Color("#b9bcba"))
	for at: float in [-3.6, 0.0, 3.6]:
		body.box(Vector3(at, 3.5, 0), Vector3(2.2, 0.4, 1.7), Transform3D(), Color("#8f9596"))
	var mesh := body.mesh()
	var skin: ShaderMaterial = walls.duplicate()
	skin.set_shader_parameter("number", 0.37)
	_world.materials.append(skin)
	var tags := Chalk.run("city", 9)
	for k in CARS:
		var car := MeshInstance3D.new()
		car.mesh = mesh
		car.material_override = skin
		car.position.x = (k - (CARS - 1) * 0.5) * CAR_LONG
		_train.add_child(car)
		var ink := Chalk.new()      # painted from the platform, one end to the other
		for n in 3:
			for side: float in [-1.0, 1.0]:
				var c := side * (n - 1) * 3.9
				ink.quad([Vector3(c - side * 1.35, 0.4, side * 1.46), Vector3(c + side * 1.35, 0.4, side * 1.46), Vector3(c + side * 1.35, 3.1, side * 1.46), Vector3(c - side * 1.35, 3.1, side * 1.46)], tags[k * 3 + n], Vector3(0, 0, side))
		ink.finish(car)
	var lamp := Harbour._plain(Color("#fff4cf"))
	for way: float in [-1.0, 1.0]:
		var end := PaperKit.Builder.new(72)
		var edge := CARS * CAR_LONG * 0.5 - 0.22
		for side: float in [-0.9, 0.9]:
			end.box(Vector3(way * edge, 0.95, side), Vector3(0.16, 0.35, 0.5), Transform3D(), Color.WHITE)
		end.box(Vector3(way * edge, 2.2, 0), Vector3(0.12, 1.1, 2.3), Transform3D(), Color.WHITE)
		_add(end, lamp, false, _train)
	# The light from its windows, falling either side.
	var wash := MeshInstance3D.new()
	wash.mesh = _disc(Color(1.0, 0.8, 0.45, 0.30))
	wash.material_override = _flare
	wash.scale = Vector3(CARS * CAR_LONG * 0.56, 1, 5.5)
	wash.position.y = 0.5
	wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_train.add_child(wash)
	halos.append(wash)


# --- the police and the helicopter -----------------------------------------------------------------------

func _police() -> void:
	var look: Dictionary = {}
	for c: Dictionary in Roster.cars():
		if c.id == "nimbus":
			look = c.duplicate()
	var d: Array = _track.def.police
	var i := _track.nearest(Vector2(184, 84))
	var under := Vector2(184, 84)
	for k in 5:
		var node := Node3D.new()
		add_child(node)
		look["body"] = Color("#f3efe4")
		look["stripe"] = Color("#23252c")
		look["accent"] = Color("#23252c")
		var model := CarModel.build(look, 110 + k, _world.mat)
		node.add_child(model["root"])
		var bar := PaperKit.Builder.new(80)
		bar.box(Vector3(0, 1.72, -0.1), Vector3(1.3, 0.14, 0.34), Transform3D(), DARK)
		_add(bar, _world.mat, false, node)
		var lights: Array = []
		for side: float in [-1.0, 1.0]:
			var col := Color(1.0, 0.12, 0.08) if side < 0.0 else Color(0.12, 0.35, 1.0)
			var box := MeshInstance3D.new()
			var cube := BoxMesh.new()
			cube.size = Vector3(0.56, 0.24, 0.36)
			box.mesh = cube
			box.material_override = Harbour._plain(col.lightened(0.25))
			box.position = Vector3(side * 0.34, 1.9, -0.1)
			box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(box)
			for glow: Array in [[Vector3(side * 0.5, 2.05, -0.1), 2.2, 0.95], [Vector3(side * 2.6, 0.22, 0.4), 6.0, 0.55]]:
				var m := MeshInstance3D.new()
				m.mesh = _disc(Color(col, glow[2]))
				m.material_override = _flare
				m.position = glow[0]
				m.scale = Vector3(glow[1], 1, glow[1])
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(m)
				lights.append([m, side])
			lights.append([box, side])
		if k < 3:
			var z := float(d[3]) - k * 7.5
			node.position = Vector3(float(d[0]) + [0.0, -1.7, 1.6][k], -0.12, z)
			node.rotation.y = [0.35, 0.0, -0.12][k]
			_patrol.append({"node": node, "lights": lights, "stop": z, "phase": k * 0.21})
		else:     # two waiting in the street the rooftop jump flies over
			node.position = Vector3(under.x + [2.4, -2.2][k - 3], 0.0, under.y + [-3.0, 3.4][k - 3])
			node.rotation.y = [0.5, PI + 0.3][k - 3]
			_patrol.append({"node": node, "lights": lights, "stop": INF, "phase": k * 0.21, "i": i})


func _helicopter() -> void:
	_heli = Helicopter.new()
	_heli.visible = false
	add_child(_heli)
	_heli.build(_world, _flare, _disc)
	_lamps.append_array(_heli.lamps)
	_spot = MeshInstance3D.new()
	_spot.mesh = _disc(Color(1.0, 0.95, 0.80, 0.55))
	_spot.material_override = _flare
	_spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spot)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:        # a cone of light, one metre long, to be stretched from the lamp to the ground
		var a := PI * k / 5.0
		var side := Vector3(cos(a), sin(a), 0)
		for q: Array in [[Vector3.ZERO, 0.16], [Vector3(0, 0, -1) + side, 0.0], [Vector3(0, 0, -1) + side * 0.35, 0.05], [Vector3.ZERO, 0.16], [Vector3(0, 0, -1) + side * 0.35, 0.05], [Vector3(0, 0, -1) - side * 0.35, 0.05], [Vector3.ZERO, 0.16], [Vector3(0, 0, -1) - side * 0.35, 0.05], [Vector3(0, 0, -1) - side, 0.0]]:
			st.set_color(Color(1.0, 0.95, 0.80, q[1]))
			st.add_vertex(q[0])
	var glow := Harbour._plain(Color.WHITE, true, true)
	glow.vertex_color_use_as_albedo = true
	_beam = MeshInstance3D.new()
	_beam.mesh = st.commit()
	_beam.material_override = glow
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


## Loops played louder the nearer their source is.
func sounds(sfx: Sfx) -> void:
	for spec: Array in [["siren", Sfx.loop("siren")], ["rotor", Sfx.loop("rotor")], ["train", Sfx.loop("train")]]:
		var p := LoopPlayer.new(spec[1])
		add_child(p)
		p.play()
		_sounds[spec[0]] = p


func _hear(what: String, far: float, reach: float, loud: float, quiet: bool) -> void:
	if _sounds.has(what):
		var k := 0.0 if quiet else clampf(1.0 - far / reach, 0.0, 1.0)
		(_sounds[what] as LoopPlayer).loud = lerpf(-46.0, loud, sqrt(k)) if k > 0.0 else -80.0


func _ahead(s: float, car: Car) -> float:
	return wrapf(s - car.s, -_track.length * 0.5, _track.length * 0.5)


# --- everything that moves ------------------------------------------------------------------------------

func update(delta: float, car: Car, entries: Array, dark: float, quiet: bool) -> void:
	_clock += delta
	for l: Array in _lamps:
		(l[0] as Node3D).visible = fposmod(_clock * 1.1 + float(l[1]), 1.0) < 0.55
	# The bridge folds open as you come to it, and lies down again behind the last car.
	var lip: float = _track.jumps[0].lip
	var want := 0.0
	for e: Dictionary in entries:
		var gone := -_ahead(lip, e.car)
		if gone > (-52.0 if e.car == car else -26.0) and gone < 40.0:
			want = 1.0
	_open = move_toward(_open, want, delta * (1.05 if want > 0.0 else 0.6))
	var e := _open * _open * (3.0 - 2.0 * _open) + sin(_open * PI) * 0.07
	for leaf: Array in _leaves:
		(leaf[0] as Node3D).basis = (leaf[2] as Basis) * Basis(Vector3.RIGHT, float(leaf[1]) * 1.95 * e)
	for l: Dictionary in _lids:
		var ahead := _ahead(l.s, car)
		var up := 1.0 if ahead > -12.0 and ahead < 13.0 and _track.in_tunnel(car.s, 30.0) else 0.0
		l.open = move_toward(l.open, up, delta * (4.5 if up > 0.0 else 1.6))
		var k: float = l.open
		(l.node as Node3D).rotation.z = -float(l.way) * 2.95 * (k * k * (3.0 - 2.0 * k) + sin(k * PI) * 0.05)
	_run_train(delta, car, quiet)
	_run_police(delta, car, quiet)
	_run_helicopter(delta, car, dark, quiet)


## It passes over the road as you go under it, then runs beside you along the rooftops.
func _run_train(delta: float, car: Car, quiet: bool) -> void:
	var z: float = _track.def.metro
	if _train_way == 0.0:
		for cross: Array in [[250.0, -1.0], [-50.0, 1.0]]:
			var ahead := _ahead(_track._nearest_s_of(Vector2(cross[0], z)), car)
			if ahead > 20.0 and ahead < 52.0:
				_train_way = cross[1]
				_train_x = float(cross[0]) - _train_way * (ahead * 1.05 + CARS * CAR_LONG * 0.5 - 8.0)
	else:
		_train_x += _train_way * 25.0 * delta
		if _train_x < -190.0 or _train_x > 390.0:
			_train_way = 0.0
	_train.visible = _train_way != 0.0
	_train.position.x = _train_x
	var near := maxf(absf(car.pos.x - _train_x) - CARS * CAR_LONG * 0.5, 0.0)
	_hear("train", Vector2(near, car.pos.y - z).length() if _train.visible else 999.0, 75.0, -9.0, quiet)


func _run_police(delta: float, car: Car, quiet: bool) -> void:
	var d: Array = _track.def.police
	var corner := _ahead(_track._nearest_s_of(Vector2(d[0], 40)), car)
	if corner < 70.0 and corner > -60.0:
		_patrol_on = minf(_patrol_on + delta, 9.0)
	else:
		_patrol_on = 0.0
	var close := 999.0
	for p: Dictionary in _patrol:
		var node: Node3D = p.node
		var here := car.pos.distance_to(Vector2(node.position.x, p.stop if p.stop != INF else node.position.z))
		node.visible = here < 80.0
		if not node.visible:
			continue
		if p.stop != INF:      # brakes hard at the end of the street
			var k := clampf((_patrol_on - float(p.phase)) / 2.3, 0.0, 1.0)
			node.position.z = lerpf(d[1], p.stop, 1.0 - pow(1.0 - k, 2.2))
			node.rotation.x = 0.05 * sin(k * PI) * k
			if _patrol_on > 0.0:
				close = minf(close, here)
		else:
			close = minf(close, here + 15.0)
		var beat := fposmod(_clock * 2.4 + float(p.phase), 1.0)
		for l: Array in p.lights:
			var mine: bool = (beat < 0.5) == (float(l[1]) < 0.0)
			(l[0] as Node3D).visible = mine and fposmod(beat * 6.0, 1.0) < 0.72
	_hear("siren", close, 70.0, -17.0, quiet)


func _run_helicopter(delta: float, car: Car, dark: float, quiet: bool) -> void:
	var begin := _track._nearest_s_of(Vector2(118, 92))
	var end := _track._nearest_s_of(Vector2(262, 150))
	var on: bool = _ahead(begin, car) < 0.0 and _ahead(end, car) > 0.0 and absf(_ahead(begin, car)) < 260.0
	var f := Vector3(sin(car.h), 0, cos(car.h))
	if on and not _heli.visible:
		_heli_at = Vector3(car.pos.x, 26, car.pos.y) - f * 60.0 + Vector3(f.z, 0, -f.x) * 20.0
		_heli_out = 0.0
	_heli_out = move_toward(_heli_out, 0.0 if on else 1.0, delta * 0.35)
	_heli.visible = on or _heli_out < 1.0
	_beam.visible = _heli.visible
	_spot.visible = _heli.visible
	if not _heli.visible:
		_hear("rotor", 999.0, 1.0, 0.0, quiet)
		return
	var side := Vector3(f.z, 0, -f.x)
	# It drifts from one side of the car to the other, over the top of it, dipping as it goes.
	var over := sin(_clock * 0.42)
	var want := Vector3(car.pos.x, 0, car.pos.y) + f * (9.0 + 3.0 * absf(over)) + side * (12.5 * signf(over) * pow(absf(over), 0.6)) + Vector3(0, 14.0 + 3.0 * (1.0 - absf(over)) + sin(_clock * 1.3) * 0.7, 0)
	if _heli_out > 0.0:
		want += (Vector3(0, 22, 0) + side * 60.0) * _heli_out
	var was := _heli_at
	_heli_at = _heli_at.lerp(want, 1.0 - exp(-2.2 * delta))
	if was.distance_to(_heli.position) > 5.0:
		_heli.position = was
	_heli.fly(_heli_at, Vector3(car.pos.x, car.y, car.pos.y) + f * 9.0, delta)
	# Its lamp hunts about the car.
	var ground := Vector3(car.pos.x, maxf(_track.height(car.s), -4.2) + 0.16, car.pos.y) + f * (1.5 + 1.6 * sin(_clock * 1.1)) + side * 1.4 * sin(_clock * 1.7)
	_spot.position = ground
	_spot.scale = Vector3(5.4, 1, 5.4)
	var lamp := _heli_at + _heli.basis * Vector3(0, -0.6, 2.0)
	var away := ground - lamp
	_beam.transform = Transform3D(Basis.looking_at(away, Vector3.UP) * Basis.from_scale(Vector3(3.6, 3.6, away.length())), lamp)
	var bright := smoothstep(0.1, 0.5, dark) * (1.0 - _heli_out)
	_spot.visible = bright > 0.05
	_beam.visible = bright > 0.05
	_hear("rotor", _heli_at.distance_to(Vector3(car.pos.x, car.y, car.pos.y)) - 12.0, 45.0, -15.0, quiet)


# --- where the buildings go -----------------------------------------------------------------------------

const GRID := 1.5
const LOOK := 24.0


func _plan() -> void:
	var n := _track.pts.size()
	for i in range(0, n, 6):
		for back: int in [0, 36, 76]:       # the view turns after the car does
			var key := Vector2i((_track.pts[i] / LOOK).floor())
			if not _views.has(key):
				_views[key] = []
			_views[key].append([_track.pts[i], _track.tang[posmod(i - back, n)], _track.elev[i]])
	# First along both sides of every street, shoulder to shoulder.
	var step := _track.length / n
	for side: float in [1.0, -1.0]:
		var s := 0.0
		var k := 0
		while s < _track.length:
			var i := _track.index_at(s)
			var p := _track.pts[i]
			var garden := suburb(p + _track.nrm[i] * side * 14.0) and p.y < 24.0
			var w: float = ([7.0, 9.0, 11.0, 8.0, 10.0][(k * 7 + int(side)) % 5]) if not garden else 9.0
			var d := 8.0 if not garden else 7.0
			var j := _track.index_at(s + w * 0.5)
			var si := 0 if side > 0.0 else 1
			var off: float = Track.WIDTH * 0.5 + _track.extra[si][j] + _track.soft[si][j] + (2.7 if not garden else 5.5) + d * 0.5
			var at := _track.pts[j] + _track.nrm[j] * side * off
			var face := -_track.nrm[j] * side
			var yaw := atan2(face.x, face.y)
			if absf(_track.curvature(j)) < 0.03 and urban(at) and _fits(at, yaw, w, d, 1.7):
				if garden:
					_take(at, yaw, w, d)
					lots.append({"at": at, "yaw": yaw, "house": true, "seed": k})
				else:
					_raise(at, yaw, w, d, -side, k)
				s += w + 0.25
				k += 1
			else:
				s += 2.5
	# Then the blocks behind, wherever there is room.
	var k := 0
	var z := -66.0
	while z < 262.0:
		var x := 128.0 + (4.0 if k % 2 == 0 else 0.0)
		while x < 344.0:
			var at := Vector2(x, z)
			var w: float = [9.0, 11.0, 8.0, 10.0][k % 4]
			if not suburb(at) and _fits(at, 0.0, w, 8.0, 2.2):
				var i := _track.nearest(at)
				var yaw := 0.0
				var way := 1.0 if k % 2 == 0 else -1.0
				if i >= 0:
					var to := _track.pts[i] - at
					yaw = (0.0 if to.y > 0.0 else PI)
				_raise(at, yaw, w, 8.0, way, k)
			x += 11.8
			k += 1
		z += 10.5


func _corners(at: Vector2, yaw: float, w: float, d: float) -> Array:
	var x := Vector2(cos(yaw), -sin(yaw))
	var z := Vector2(sin(yaw), cos(yaw))
	return [x, z, w * 0.5, d * 0.5]


func _fits(at: Vector2, yaw: float, w: float, d: float, room: float) -> bool:
	var a := _corners(at, yaw, w, d)
	var nx := ceili(w / GRID)
	var nz := ceili(d / GRID)
	var police: Array = _track.def.police
	var dug := Rect2(140, 116, 78, 28)
	for i in nx + 1:
		for j in nz + 1:
			var p: Vector2 = at + a[0] * lerpf(-a[2], a[2], float(i) / nx) + a[1] * lerpf(-a[3], a[3], float(j) / nz)
			if _used.has(Vector2i((p / GRID).floor())) or absf(p.y - float(_track.def.metro)) < 3.6 or _track.terrain.river(p) < 3.0 or dug.has_point(p):
				return false
			if absf(p.x - float(police[0])) < 5.2 and p.y < 34.0:
				return false
			if (i % 2 == 0 or i == nx) and (j % 2 == 0 or j == nz) and _track.clearance(p) < Track.WIDTH * 0.5 + room:
				return false
	return true


func _take(at: Vector2, yaw: float, w: float, d: float) -> void:
	var a := _corners(at, yaw, w - 0.4, d - 0.4)
	var nx := ceili(w / GRID) * 2
	var nz := ceili(d / GRID) * 2
	for i in nx + 1:
		for j in nz + 1:
			var p: Vector2 = at + a[0] * lerpf(-a[2], a[2], float(i) / nx) + a[1] * lerpf(-a[3], a[3], float(j) / nz)
			_used[Vector2i((p / GRID).floor())] = true


## Has a building been put here?
func built(p: Vector2) -> bool:
	return _used.has(Vector2i((p / GRID).floor()))


## How tall something may be here and still never come between the camera and the road.
func _limit(at: Vector2, w: float, d: float) -> float:
	var best := 30.0
	var r := maxf(w, d) * 0.5 + 0.5
	var key := Vector2i((at / LOOK).floor())
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for v: Array in _views.get(key + Vector2i(dx, dz), []):
				var rel: Vector2 = at - v[0]
				var h: Vector2 = v[1]
				var toward := -rel.dot(h)          # metres nearer the camera than that bit of road
				if toward < -r or absf(rel.dot(h.orthogonal())) > r + 3.5:
					continue
				best = minf(best, float(v[2]) + 0.8 + maxf(toward - r, 0.0) * 1.3)
	return best


func _raise(at: Vector2, yaw: float, w: float, d: float, way: float, k: int) -> void:
	var high := _limit(at, w, d)
	var centre := clampf(1.0 - (at.distance_to(Vector2(200, 110)) - 40.0) / 130.0, 0.35, 1.0)
	var wish := (5.0 + _rng.randf() * 17.0) * centre + 1.5
	var floors := int((minf(high, wish) - Tower.FLOOR * 1.25) / Tower.FLOOR) + 1
	if high < 3.6:
		return
	_take(at, yaw, w, d)
	var style: int = 3 if floors <= 2 else [0, 2, 1, 2, 0, 1][_rng.randi() % 6]
	lots.append({"at": at, "yaw": yaw, "w": w, "d": d, "floors": maxi(floors, 1), "style": style, "way": way, "seed": k % 6, "house": false})
	var made := tower(lots[-1])
	var road := _track.clearance(at)
	if made.tint != Color.BLACK and road < 26.0:
		glows.append([at + Vector2(sin(yaw), cos(yaw)) * (d * 0.5 + 2.2), 9.0, made.tint])
	# Every few roofs carry a big sign, turned square to the cars that will see it.
	if floors < 2 or road > 30.0 or made.high + 4.6 > high + 6.0:
		return
	if signs.any(func(o): return at.distance_to(o[0]) < 21.0):
		return
	var i := _track.nearest(at)
	if i < 0:
		return
	var h := _track.tang[posmod(i - 34, _track.pts.size())]
	var which := signs.size() * 3 % Neon.ROOF
	lots[-1].sign = [which, atan2(-h.x, -h.y) - yaw, made.high]
	signs.append([at, which])
	glows.append([at + (_track.pts[i] - at) * 0.75, 11.0, [Neon.GOLD, Neon.BLUE, Neon.RED, Neon.GOLD, Neon.VIOLET, Neon.GREEN, Neon.BLUE, Neon.PINK][which]])


## The building for a lot. Alike lots share one.
func tower(lot: Dictionary) -> Dictionary:
	var key := "%d_%d_%d_%d_%d" % [int(lot.w), lot.floors, lot.style, int(lot.way), lot.seed]
	if not _made.has(key):
		_made[key] = Tower.make(lot.w, lot.floors, lot.d, lot.style, lot.way, lot.seed + lot.floors * 6)
	return _made[key]


## A lot's building as a node, ready to unfold.
func raise(lot: Dictionary) -> Node3D:
	var made := tower(lot)
	var node := MeshInstance3D.new()
	node.mesh = made.mesh
	node.material_override = walls
	if (made.halo as ArrayMesh).get_surface_count() > 0:
		var g := MeshInstance3D.new()
		g.mesh = made.halo
		g.material_override = halo
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(g)
		halos.append(g)
	if (made.tubes as ArrayMesh).get_surface_count() > 0:
		node.add_child(Neon.node(made.tubes, _world.neon))
	if lot.has("sign"):
		node.add_child(_roof_sign(lot.sign[0], lot.sign[1], lot.sign[2]))
	return node


## One of the big ones: frame, tubes and glow.
func _roof_sign(which: int, turn: float, y: float) -> Node3D:
	if not _boards.has(which):
		var b := PaperKit.Builder.new(70 + which)
		var made := Neon.roof_sign(which, b)
		var g := Tower.Kit.new(which)
		var half: Vector2 = made[1]
		var lean: Transform3D = made[3]
		var reach := half + Vector2.ONE * 2.4
		g.pane([lean * Vector3(-reach.x, -reach.y, -0.5), lean * Vector3(reach.x, -reach.y, -0.5), lean * Vector3(reach.x, reach.y, -0.5), lean * Vector3(-reach.x, reach.y, -0.5)], lean.basis.z, Color(made[2], 0.1),
			[-reach, Vector2(reach.x, -reach.y), reach, Vector2(-reach.x, reach.y)], half * 0.9)
		_boards[which] = [b.mesh(), made[0], g.mesh()]
	var node := MeshInstance3D.new()
	node.mesh = _boards[which][0]
	node.material_override = _world.mat
	node.position.y = y
	node.rotation.y = turn
	node.add_child(Neon.node(_boards[which][1], _world.neon))
	var g := Neon.node(_boards[which][2], halo)
	node.add_child(g)
	halos.append(g)
	return node


## The glow round signs and lamps, from the settings and the hour.
func show_halos(on: bool) -> void:
	for k in range(halos.size() - 1, -1, -1):
		if is_instance_valid(halos[k]):
			(halos[k] as Node3D).visible = on
		else:
			halos.remove_at(k)


# --- the suburb ---------------------------------------------------------------------------------------

const HOMES := [["#dfd0b2", "#7a3f34", "#f0ead8", "#3f6f7a"], ["#b98a6a", "#4a5560", "#efe6d2", "#8a3f34"], ["#a9bcb4", "#6b4a3a", "#f0ead8", "#a8642f"], ["#d8b48a", "#3f5a52", "#f0ead8", "#4a6a8a"], ["#c9c4bc", "#8a4a38", "#e8dfcc", "#4f7a4a"], ["#e0c07a", "#54484a", "#f0ead8", "#7a4a6a"]]


## A house on the edge of town: two floors under a tiled roof, a wing or a bay window, a porch, a garage with its drive, a
## hedge and a letter box. No two neighbours are alike.
static func home(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var paint: Array = HOMES[seed_v % HOMES.size()].map(func(c: String) -> Color: return Color(c))
	var wall: Color = paint[0]
	var tile: Color = paint[1]
	var trim: Color = paint[2]
	var gay: Color = paint[3]      # the door and the shutters
	var tiles := [tile, tile.lightened(0.07), tile.darkened(0.05)]
	var side := 1.0 if seed_v % 2 == 0 else -1.0
	var kind := seed_v % 3
	b.skin = PaperKit.BRICK if kind == 1 else PaperKit.PLASTER
	Folds.house(b, Folds.at(-side * 1.2, 0, 0), 6.0, 5.2, 2 if kind != 2 else 1, wall, tiles, trim, gay if kind != 1 else Color(-1, 0, 0), 2.0 if kind != 2 else 2.8, Color("#a79c8c") if kind == 1 else Color(-1, 0, 0))
	b.skin = PaperKit.CARD
	# The garage, its door in panels, and the drive.
	b.skin = PaperKit.PLASTER
	b.box(Vector3(side * 3.35, 1.1, -0.3), Vector3(3.1, 3.0, 4.6), Folds.I, wall.darkened(0.06))
	Folds.gable(b, Folds.at(side * 3.35, 2.6, -0.3, PI * 0.5), 4.6, 3.1, 1.1, tiles, 0.3, 3, wall.darkened(0.06))
	b.skin = PaperKit.CARD
	for k in 4:
		b.skin = PaperKit.PLANKS
		b.box(Vector3(side * 3.35, 0.42 + k * 0.5, 2.04), Vector3(2.3, 0.46, 0.08), Folds.I, trim.darkened(0.05 * (k % 2)))
		b.skin = PaperKit.CARD
	b.box(Vector3(side * 3.35, 2.32, 2.06), Vector3(2.6, 0.14, 0.14), Folds.I, gay)
	b.skin = PaperKit.GRANITE
	b.box(Vector3(side * 3.35, 0.03, 3.4), Vector3(2.5, 0.06, 2.8), Folds.I, Color("#8d8a86"))
	b.skin = PaperKit.CARD
	var front := -side * 1.2
	var way_in := front + 1.5      # where Folds.house puts its door
	match kind:
		0:      # a bay window up both floors, with a little roof of its own
			var x := front - 1.5
			b.skin = PaperKit.PLASTER
			b.box(Vector3(x, 2.15, 2.9), Vector3(1.96, 4.8, 0.9), Folds.I, wall.lightened(0.05))
			b.skin = PaperKit.CARD
			for y: float in [1.65, 3.7]:
				Folds.window(b, Folds.at(x, y, 3.35), 1.3, 1.2, trim)
			b.box(Vector3(x, 2.65, 3.37), Vector3(1.96, 0.5, 0.06), Folds.I, gay)
			Folds.hip(b, Folds.at(x, 4.55, 2.85), 2.3, 1.4, 0.5, tiles, 0.5, 2)
		1:      # a balcony over the door
			b.box(Vector3(front, 2.62, 3.1), Vector3(4.2, 0.16, 1.2), Folds.I, trim)
			for k in 8:
				b.box(Vector3(front - 2.0 + k * 0.571, 3.05, 3.64), Vector3(0.08, 0.76, 0.08), Folds.I, trim)
			b.box(Vector3(front, 3.45, 3.64), Vector3(4.2, 0.1, 0.12), Folds.I, gay)
		2:      # dormers in a steep roof
			for x: float in [front - 1.5, front + 1.5]:
				b.skin = PaperKit.PLASTER
				b.box(Vector3(x, 3.75, 1.35), Vector3(1.3, 1.5, 1.7), Folds.I, wall)
				b.skin = PaperKit.CARD
				Folds.window(b, Folds.at(x, 3.85, 2.2), 0.72, 0.85, trim)
				Folds.gable(b, Folds.at(x, 4.5, 1.35, PI * 0.5), 1.7, 1.3, 0.75, tiles, 0.16, 2, wall)
	if kind != 1:      # the porch
		for x: float in [way_in - 0.95, way_in + 0.95]:
			b.box(Vector3(x, 1.2, 3.75), Vector3(0.14, 2.3, 0.14), Folds.I, trim)
		b.skin = PaperKit.TILES
		b.quad(Vector3(way_in - 1.25, 2.35, 4.0), Vector3(way_in + 1.25, 2.35, 4.0), Vector3(way_in + 1.25, 2.85, 2.6), Vector3(way_in - 1.25, 2.85, 2.6), Vector3(0, 0.94, 0.34), PaperKit.lin(tile.lightened(0.05)))
		b.skin = PaperKit.CARD
		b.box(Vector3(way_in, 2.33, 3.98), Vector3(2.5, 0.12, 0.08), Folds.I, trim)
	# The path, the hedge and the letter box.
	for k in 4:
		b.skin = PaperKit.GRANITE
		b.box(Vector3(way_in, 0.03, 3.3 + k * 0.62), Vector3(1.0, 0.07, 0.5), Folds.I, Color("#a9a08f").darkened(0.05 * (k % 2)))
		b.skin = PaperKit.CARD
	for k in 5:
		var x := way_in - 1.1 - k * 0.62
		Folds.lathe(b, Folds.at(x, 0, 4.9, k * 1.3), [[0.36, -0.3], [0.44, 0.45], [0.30, 0.82], [0.0, 0.94]], [Color("#4f7a3a"), Color("#5d8a42"), Color("#6b9a4a")], 7, 0.12)
	b.box(Vector3(way_in + 0.9, 0.5, 5.2), Vector3(0.09, 1.0, 0.09), Folds.I, trim.darkened(0.3))
	b.box(Vector3(way_in + 0.9, 1.1, 5.2), Vector3(0.3, 0.3, 0.46), Folds.I, gay)
	if seed_v % 4 == 1:      # a dish on the roof's edge
		Folds.lathe(b, Folds.at(side * 1.4, 5.2 if kind != 2 else 3.2, 1.6), [[0.05, 0.0], [0.42, 0.22]], [Color("#c9c4bc")], 9)
	return b.mesh()
