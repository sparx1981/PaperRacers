class_name Funfair
extends Node3D
## The rides on the pier. The wheel, the carousel, the swings and the coaster's train all move; Beach places it.

const CREAM := Color("#e2d9c6")
const RED := Color("#e2493f")
const BLUE := Color("#2f8fb5")
const GOLD := Color("#f0b32e")
const GREEN := Color("#3fa38a")
const STEEL := Color("#e9e4d8")
const LAMP := Color("#ffdf8a")
const I := Transform3D()
const WHEEL_R := 9.5
const HUB := 11.6
const PODS := 10
const LONG := 5              # cars to a train
## The coaster's course, in the world: it swoops over the pier road twice, well above the cars.
const COURSE := [Vector3(144, 3.2, 177), Vector3(166, 2.8, 181), Vector3(188, 4.5, 177), Vector3(193, 10.5, 160), Vector3(189, 14.5, 142), Vector3(180, 10.0, 126), Vector3(162, 5.0, 121), Vector3(145, 7.5, 126),
	Vector3(128, 10.6, 131), Vector3(108, 11.5, 131), Vector3(95, 8.0, 142), Vector3(94, 9.5, 158), Vector3(106, 11.2, 169), Vector3(128, 10.4, 170)]

var course: Array = COURSE
var floor_at := Callable()      # how high the ground is under the coaster's legs, where it is not the pier
var _mat: ShaderMaterial
var _track: Track
var _wheel: Node3D
var _pods: MultiMesh
var _carousel: Node3D
var _swings: Node3D
var _chairs: Array = []
var _curve := Curve3D.new()
var _trains: Array = []       # {at: how far round, fast, cars}
var _clock := 0.0


func _node(b: PaperKit.Builder, under: Node3D = self, shadows := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = Boards.skin(m.mesh, _mat)
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if under:
		under.add_child(m)
	return m


func setup(track: Track, mat: ShaderMaterial) -> void:
	_track = track
	_mat = mat
	_coaster()


# --- rides that unfold where they stand ------------------------------------------------------------------

func big_wheel() -> Node3D:
	var b := PaperKit.Builder.new(1)
	for z: float in [-1.5, 1.5]:
		for side: float in [-1.0, 1.0]:
			Harbour._strut(b, Vector3(side * 5.0, 0, z * 1.5), Vector3(0, HUB, z), 0.42, CREAM)
	b.box(Vector3(0, 0.25, 0), Vector3(13.0, 0.5, 5.4), I, RED, CREAM)
	b.box(Vector3(0, HUB, 0), Vector3(0.8, 0.8, 3.4), I, RED)
	b.box(Vector3(-4.8, 1.3, 3.6), Vector3(1.8, 2.2, 1.6), I, BLUE, CREAM)
	b.box(Vector3(-4.8, 1.6, 4.42), Vector3(1.2, 0.8, 0.05), I, LAMP, Color(-1, 0, 0), true)
	var stand := _node(b, null)
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, HUB, 0)
	stand.add_child(_wheel)
	var w := PaperKit.Builder.new(2)
	for z: float in [-0.95, 0.95]:
		for k in 20:
			var a := TAU * k / 20.0
			var c := TAU * (k + 1) / 20.0
			Harbour._strut(w, Vector3(cos(a), sin(a), 0) * WHEEL_R + Vector3(0, 0, z), Vector3(cos(c), sin(c), 0) * WHEEL_R + Vector3(0, 0, z), 0.26, RED if k % 2 == 0 else CREAM)
			if k % 2 == 0:
				Harbour._strut(w, Vector3(0, 0, z), Vector3(cos(a), sin(a), 0) * WHEEL_R + Vector3(0, 0, z), 0.14, CREAM)
				w.box(Vector3(cos(a), sin(a), 0) * WHEEL_R * 0.62 + Vector3(0, 0, z * 1.15), Vector3(0.3, 0.3, 0.2), I, LAMP, Color(-1, 0, 0), true)
			w.box(Vector3(cos(a), sin(a), 0) * (WHEEL_R + 0.1) + Vector3(0, 0, z * 1.15), Vector3(0.34, 0.34, 0.24), I, LAMP, Color(-1, 0, 0), true)
	_node(w, _wheel)
	var p := PaperKit.Builder.new(3)
	p.box(Vector3(0, -1.15, 0), Vector3(1.5, 0.9, 1.5), I, Color("#ffffff"))
	p.box(Vector3(0, -0.05, 0), Vector3(1.7, 0.16, 1.7), I, Color("#ffffff"))
	for x: float in [-0.65, 0.65]:
		p.box(Vector3(x, -0.4, 0), Vector3(0.1, 0.8, 0.1), I, Color("#9a948a"))
	_pods = MultiMesh.new()
	_pods.transform_format = MultiMesh.TRANSFORM_3D
	_pods.use_colors = true
	_pods.mesh = p.mesh()
	_pods.instance_count = PODS
	for k in PODS:
		_pods.set_instance_color(k, [RED, GOLD, BLUE, GREEN, CREAM][k % 5])
	var pods := MultiMeshInstance3D.new()
	pods.multimesh = _pods
	pods.material_override = _mat
	pods.custom_aabb = AABB(Vector3(-12, -12, -3), Vector3(24, 24, 6))
	stand.add_child(pods)
	pods.position = Vector3(0, HUB, 0)
	_turn_wheel(0.0)
	return stand


func _turn_wheel(a: float) -> void:
	_wheel.rotation.z = a
	for k in PODS:
		var at := a + TAU * k / PODS
		_pods.set_instance_transform(k, Transform3D(Basis(Vector3.BACK, 0.10 * sin(_clock * 1.7 + k)), Vector3(cos(at), sin(at), 0) * WHEEL_R))


func carousel() -> Node3D:
	var b := PaperKit.Builder.new(4)
	Harbour._drum(b, Vector3.ZERO, 5.4, 0.4, RED, CREAM, 14)
	var stand := _node(b, null)
	_carousel = Node3D.new()
	stand.add_child(_carousel)
	var t := PaperKit.Builder.new(5)
	Harbour._drum(t, Vector3(0, 0.4, 0), 1.1, 3.6, GOLD, Color(-1, 0, 0), 10)
	for k in 14:
		var p := Vector3(cos(TAU * k / 14.0), 0, sin(TAU * k / 14.0))
		var q := Vector3(cos(TAU * (k + 1) / 14.0), 0, sin(TAU * (k + 1) / 14.0))
		var ink := PaperKit.lin(RED if k % 2 == 0 else CREAM)
		t.tri3(Vector3(0, 6.2, 0), p * 5.2 + Vector3(0, 4.3, 0), q * 5.2 + Vector3(0, 4.3, 0), ((p + q) * 0.5 + Vector3(0, 2.0, 0)).normalized(), ink, ink, ink)
		t.quad(p * 5.2 + Vector3(0, 3.75, 0), q * 5.2 + Vector3(0, 3.75, 0), q * 5.2 + Vector3(0, 4.3, 0), p * 5.2 + Vector3(0, 4.3, 0), (p + q).normalized(), PaperKit.lin(GOLD if k % 2 == 0 else BLUE))
		t.box(p * 5.25 + Vector3(0, 3.72, 0), Vector3(0.24, 0.24, 0.24), I, LAMP, Color(-1, 0, 0), true)
	t.box(Vector3(0, 6.5, 0), Vector3(0.3, 0.9, 0.3), I, GOLD)
	for k in 10:       # horses
		var a := TAU * k / 10.0
		var turn := Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (4.1 if k % 2 == 0 else 3.0) + Vector3(0, 1.2 + 0.3 * sin(k * 2.0), 0))
		var coat: Color = [CREAM, Color("#c98a5a"), BLUE.lightened(0.4), Color("#5a4a48"), Color("#f2c6b4")][k % 5]
		t.box(Vector3(0, 0, 0), Vector3(0.42, 0.55, 1.3), turn, coat)
		t.box(Vector3(0, 0.55, 0.7), Vector3(0.3, 0.8, 0.36), Transform3D(turn.basis * Basis(Vector3.RIGHT, 0.35), turn.origin), coat)
		t.box(Vector3(0, 0.95, 1.05), Vector3(0.28, 0.32, 0.6), turn, coat)
		t.box(Vector3(0, 0.32, -0.1), Vector3(0.46, 0.14, 0.5), turn, RED)
		t.box(Vector3(0, 1.0, -0.05), Vector3(0.08, 3.4, 0.08), turn, GOLD)
	_node(t, _carousel)
	return stand


## Chairs on chains, flying out as it spins.
func swings() -> Node3D:
	var b := PaperKit.Builder.new(6)
	Harbour._drum(b, Vector3.ZERO, 3.0, 0.4, BLUE, CREAM, 12)
	Harbour._drum(b, Vector3(0, 0.4, 0), 0.7, 7.6, CREAM, Color(-1, 0, 0), 8)
	for k in 5:
		Harbour._drum(b, Vector3(0, 1.0 + k * 1.4, 0), 0.74, 0.6, RED, Color(-1, 0, 0), 8)
	var stand := _node(b, null)
	_swings = Node3D.new()
	_swings.position = Vector3(0, 8.0, 0)
	stand.add_child(_swings)
	var t := PaperKit.Builder.new(7)
	for k in 12:
		var p := Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0))
		var q := Vector3(cos(TAU * (k + 1) / 12.0), 0, sin(TAU * (k + 1) / 12.0))
		var ink := PaperKit.lin(BLUE if k % 2 == 0 else CREAM)
		t.tri3(Vector3(0, 1.6, 0), p * 3.6 + Vector3(0, 0.4, 0), q * 3.6 + Vector3(0, 0.4, 0), ((p + q) * 0.5 + Vector3(0, 2.0, 0)).normalized(), ink, ink, ink)
		t.quad(p * 3.6 - Vector3(0, 0.2, 0), q * 3.6 - Vector3(0, 0.2, 0), q * 3.6 + Vector3(0, 0.4, 0), p * 3.6 + Vector3(0, 0.4, 0), (p + q).normalized(), PaperKit.lin(GOLD if k % 2 == 0 else RED))
		t.box(p * 3.66, Vector3(0.2, 0.2, 0.2), I, LAMP, Color(-1, 0, 0), true)
	_node(t, _swings)
	var c := PaperKit.Builder.new(8)
	c.box(Vector3(0, -2.4, 0), Vector3(0.07, 4.6, 0.07), I, Color("#6a6a70"))
	c.box(Vector3(0, -4.75, 0), Vector3(0.6, 0.12, 0.6), I, GOLD)
	c.box(Vector3(0, -4.25, 0), Vector3(0.4, 0.8, 0.34), I, RED)
	c.box(Vector3(0, -3.7, 0), Vector3(0.28, 0.3, 0.28), I, Color("#e6b48c"))
	var chair := c.mesh()
	_chairs.clear()
	for k in 9:
		var arm := Node3D.new()
		arm.rotation.y = TAU * k / 9.0
		_swings.add_child(arm)
		var seat := MeshInstance3D.new()
		seat.mesh = chair
		seat.material_override = _mat
		seat.position = Vector3(3.3, 0, 0)
		arm.add_child(seat)
		_chairs.append(seat)
	return stand


## A striped tower with a slide winding down it.
static func helter_skelter() -> Mesh:
	var b := PaperKit.Builder.new(9)
	b.skin = PaperKit.PLANKS
	var n := 12
	for r in 7:
		var y0 := r * 1.5
		var r0 := lerpf(2.5, 1.5, r / 7.0)
		var r1 := lerpf(2.5, 1.5, (r + 1) / 7.0)
		for k in n:
			var p := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n))
			var q := Vector3(cos(TAU * (k + 1) / n), 0, sin(TAU * (k + 1) / n))
			b.quad(p * r0 + Vector3(0, y0, 0), q * r0 + Vector3(0, y0, 0), q * r1 + Vector3(0, y0 + 1.5, 0), p * r1 + Vector3(0, y0 + 1.5, 0), (p + q).normalized(), PaperKit.lin((RED if r % 2 == 0 else CREAM).darkened(0.07 * (k % 2))))
	Harbour._drum(b, Vector3(0, 10.5, 0), 2.0, 0.25, GOLD, Color(-1, 0, 0), n)
	for k in 6:
		b.box(Vector3(cos(TAU * k / 6.0) * 1.7, 11.4, sin(TAU * k / 6.0) * 1.7), Vector3(0.14, 1.4, 0.14), I, CREAM)
	for k in n:
		var p := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n)) * 2.3 + Vector3(0, 12.1, 0)
		var q := Vector3(cos(TAU * (k + 1) / n), 0, sin(TAU * (k + 1) / n)) * 2.3 + Vector3(0, 12.1, 0)
		var ink := PaperKit.lin(BLUE if k % 2 == 0 else CREAM)
		b.skin = PaperKit.CANVAS
		b.tri3(Vector3(0, 14.2, 0), p, q, ((p + q) * Vector3(1, 0, 1) + Vector3(0, 3, 0)).normalized(), ink, ink, ink)
		b.skin = PaperKit.PLANKS
	var steps := 54
	for k in steps:       # the slide, two and a half times round
		var ends: Array = []
		for j in 2:
			var u := float(k + j) / steps
			var a := u * TAU * 2.5
			var out := Vector3(cos(a), 0, sin(a))
			var y := lerpf(10.2, 0.5, u)
			var r := lerpf(2.5, 1.5, y / 10.5)
			ends.append([out * r + Vector3(0, y, 0), out * (r + 1.1) + Vector3(0, y, 0), out * (r + 1.1) + Vector3(0, y + 0.4, 0), out])
		b.skin = PaperKit.CARD
		b.quad(ends[0][0], ends[0][1], ends[1][1], ends[1][0], Vector3.UP, PaperKit.lin(GOLD if k % 4 < 2 else GOLD.lightened(0.2)))
		b.quad(ends[0][1], ends[1][1], ends[1][2], ends[0][2], ends[0][3], PaperKit.lin(BLUE))
		b.quad(ends[0][1], ends[1][1], ends[1][2], ends[0][2], -ends[0][3], PaperKit.lin(BLUE.lightened(0.15)))
		b.skin = PaperKit.PLANKS
	return b.mesh()


## The way on to the pier: two striped towers and an arch of bulbs. Faces +z.
static func gateway() -> Mesh:
	var b := PaperKit.Builder.new(10)
	b.skin = PaperKit.PLANKS
	for side: float in [-1.0, 1.0]:
		for r in 6:
			b.box(Vector3(side * 8.6, 0.6 + r * 1.2, 0), Vector3(2.0, 1.2, 2.0), I, RED if r % 2 == 0 else CREAM)
		b.skin = PaperKit.CARD
		b.box(Vector3(side * 8.6, 7.4, 0), Vector3(2.5, 0.3, 2.5), I, GOLD)
		b.skin = PaperKit.PLANKS
		for f in 4:
			var out := Vector3(sin(f * PI * 0.5), 0, cos(f * PI * 0.5))
			var across := out.cross(Vector3.UP) * 1.2
			var ink := PaperKit.lin(BLUE if f % 2 == 0 else BLUE.lightened(0.2))
			var c := Vector3(side * 8.6, 7.55, 0) + out * 1.2
			b.skin = PaperKit.CARD
			b.tri3(c - across, c + across, Vector3(side * 8.6, 10.2, 0), (out + Vector3(0, 0.5, 0)).normalized(), ink, ink, ink)
			b.skin = PaperKit.PLANKS
	var n := 12
	for k in n:
		var a := PI * k / n
		var c := PI * (k + 1) / n
		var p := Vector3(-cos(a) * 7.7, 6.4 + sin(a) * 2.2, 0)
		var q := Vector3(-cos(c) * 7.7, 6.4 + sin(c) * 2.2, 0)
		for z: float in [-0.3, 0.3]:
			b.quad(p + Vector3(0, -0.6, z), q + Vector3(0, -0.6, z), q + Vector3(0, 0.6, z), p + Vector3(0, 0.6, z), Vector3(0, 0, signf(z)), PaperKit.lin(GOLD if k % 2 == 0 else RED))
		b.quad(p + Vector3(0, 0.6, -0.3), q + Vector3(0, 0.6, -0.3), q + Vector3(0, 0.6, 0.3), p + Vector3(0, 0.6, 0.3), Vector3.UP, PaperKit.lin(CREAM))
		b.box((p + q) * 0.5 + Vector3(0, 0.75, 0.2), Vector3(0.36, 0.36, 0.36), I, LAMP, Color(-1, 0, 0), true)
	return b.mesh()


# --- the coaster -------------------------------------------------------------------------------------------

func _coaster() -> void:
	var n := course.size()
	for k in n + 1:
		var p: Vector3 = course[k % n]
		var arm: Vector3 = (course[(k + 1) % n] - course[(k + n - 1) % n]) / 6.0
		_curve.add_point(p, -arm, arm)
	var long := _curve.get_baked_length()
	var b := PaperKit.Builder.new(11)
	var steps := int(long / 1.1)
	var prev: Array = []
	for k in steps + 1:
		var frame := _frame(long * k / steps)
		var x := frame.basis.x
		var up := frame.basis.y
		var row := [frame.origin - x * 0.62, frame.origin + x * 0.62, frame.origin - up * 0.55]
		if not prev.is_empty():
			for r in 2:
				var a: Vector3 = prev[r]
				var c: Vector3 = row[r]
				var w := x * 0.12
				b.quad(a - w, a + w, c + w, c - w, up, PaperKit.lin(CREAM))
				b.quad(a - w - up * 0.14, a - w, c - w, c - w - up * 0.14, -x, PaperKit.lin(RED))
				b.quad(a + w - up * 0.14, a + w, c + w, c + w - up * 0.14, x, PaperKit.lin(RED))
			b.quad(prev[2] - x * 0.16, prev[2] + x * 0.16, row[2] + x * 0.16, row[2] - x * 0.16, up, PaperKit.lin(BLUE))
			b.quad(prev[2] - x * 0.16, prev[2] + x * 0.16, row[2] + x * 0.16, row[2] - x * 0.16, -up, PaperKit.lin(BLUE))
			if k % 2 == 0:
				b.quad(row[0] - up * 0.05, row[1] - up * 0.05, row[1] - up * 0.05 - frame.basis.z * 0.24, row[0] - up * 0.05 - frame.basis.z * 0.24, up, PaperKit.lin(Color("#a9764a")))
		if k % 7 == 0:
			var p := frame.origin
			var floor_y := Terrain.SEA - 1.0
			if floor_at.is_valid():
				floor_y = floor_at.call(Vector2(p.x, p.z))
			for r in Beach.DECKS if not floor_at.is_valid() else []:
				if (r as Rect2).has_point(Vector2(p.x, p.z)):
					floor_y = Beach.DECK
			if _track.clearance(Vector2(p.x, p.z), true) > Track.WIDTH * 0.5 + 1.6 and p.y - floor_y > 1.0:
				for r in 2:
					var foot: Vector3 = row[r] + (row[r] - p) * 0.9
					Harbour._strut(b, Vector3(foot.x, floor_y, foot.z), row[r] - up * 0.15, 0.24, STEEL)
			if k % 14 == 0:
				b.box(row[0] - x * 0.3, Vector3(0.26, 0.26, 0.26), I, LAMP, Color(-1, 0, 0), true)
		prev = row
	_node(b)
	# As many trains as there is room for, each in its own colours and a like time behind the one ahead.
	var many := clampi(int(long / 62.0), 2, 4)
	for n_train in many:
		_trains.append({"at": 0.0, "fast": 9.0, "cars": []})
	var lap := 0.0
	var probe: Dictionary = {"at": 0.0, "fast": 9.0}
	while probe.at < long:
		_roll(probe, 0.05)
		lap += 0.05
	for n_train in many:
		for step in int(lap * n_train / many / 0.05):
			_roll(_trains[n_train], 0.05)
	for number in many * LONG:
		var k := number % LONG
		var team := number / LONG
		var c := PaperKit.Builder.new(20 + number)
		c.wear = 0.3
		var paint: Color = [[GOLD, RED], [BLUE, CREAM], [GREEN, GOLD], [RED, BLUE]][team][k % 2]
		c.box(Vector3(0, 0.42, 0), Vector3(1.4, 0.62, 2.0), I, paint)
		c.box(Vector3(0, 0.95, -0.85), Vector3(1.3, 0.6, 0.2), I, paint.darkened(0.15))
		if k == 0:
			c.box(Vector3(0, 0.5, 1.2), Vector3(1.1, 0.5, 0.6), I, CREAM)
		for side: float in [-0.32, 0.32]:
			c.box(Vector3(side, 0.95, -0.2), Vector3(0.42, 0.6, 0.36), I, [BLUE, CREAM, RED, GOLD][(k + int(side > 0.0)) % 4])
			c.box(Vector3(side, 1.4, -0.2), Vector3(0.28, 0.3, 0.28), I, Color("#e6b48c") if (k + int(side > 0.0)) % 3 != 0 else Color("#7a4f38"))
			c.box(Vector3(side, 1.75, -0.05), Vector3(0.1, 0.6, 0.1), I, Color("#e6b48c"))      # hands up
		_trains[team].cars.append(_node(c))


## A train slows over the tops and hurtles through the dips.
func _roll(t: Dictionary, delta: float) -> void:
	var high := _curve.sample_baked(fposmod(t.at - 4.0, _curve.get_baked_length())).y
	t.fast = lerpf(t.fast, 4.0 + sqrt(2.0 * 9.0 * maxf(15.0 - high, 0.2)), 1.0 - exp(-2.5 * delta))
	t.at += t.fast * delta


func _frame(s: float) -> Transform3D:
	var long := _curve.get_baked_length()
	var p := _curve.sample_baked(fposmod(s, long), true)
	var q := _curve.sample_baked(fposmod(s + 0.6, long), true)
	var r := _curve.sample_baked(fposmod(s + 3.0, long), true)
	var z := (q - p).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var turn := (r - p).normalized().dot(x)      # leaning into the bend
	x = x.rotated(z, -clampf(turn * 2.2, -0.7, 0.7))
	return Transform3D(Basis(x, z.cross(x), z), p)


func update(delta: float) -> void:
	_clock += delta
	if _wheel and _wheel.is_visible_in_tree():
		_turn_wheel(_clock * 0.22)
	if _carousel:
		_carousel.rotation.y = -_clock * 0.55
	if _swings:
		_swings.rotation.y = _clock * 1.15
		_swings.position.y = 8.0 + 0.4 * sin(_clock * 0.5)
		for seat: Node3D in _chairs:
			seat.rotation.z = 0.62 + 0.05 * sin(_clock * 2.0)
	for t: Dictionary in _trains:
		_roll(t, delta)
		for k in LONG:
			(t.cars[k] as Node3D).transform = _frame(t.at - k * 2.35)
