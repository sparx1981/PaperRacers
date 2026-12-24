class_name Helicopter
extends Node3D
## The police helicopter: a folded card body, a glass nose, turning rotors, and a pilot who leans into every move.

const BLUE := Color("#24508f")
const WHITE := Color("#efe9dc")
const GLASS := Color("#7fc4dc")
const DARK := Color("#2b2d34")
const GOLD := Color("#e8b030")
## Rings of the body from nose to tail: z, height of the middle, half width, half height.
const HULL := [[3.05, 0.25, 0.10, 0.10], [2.75, 0.32, 0.52, 0.42], [2.1, 0.45, 0.86, 0.74], [1.2, 0.60, 1.02, 0.96], [0.0, 0.62, 1.04, 1.02], [-1.0, 0.66, 0.92, 0.92], [-1.8, 0.82, 0.55, 0.60], [-2.5, 0.98, 0.30, 0.34], [-5.4, 1.28, 0.15, 0.17]]

var lamps: Array = []       # the winking ones: [node, phase]
var _rotor: Node3D
var _tail: Node3D
var _was := Vector3.ZERO
var _pull := Vector3.ZERO
var _clock := 0.0


func build(world: World, flare: Material, disc: Callable) -> void:
	var b := PaperKit.Builder.new(90)
	b.wear = 0.25
	var n := 10
	for k in HULL.size() - 1:
		var p: Array = HULL[k]
		var q: Array = HULL[k + 1]
		for j in n:
			var a := TAU * j / n - PI * 0.5 + PI / n
			var e := TAU * (j + 1) / n - PI * 0.5 + PI / n
			var c := [Vector3(cos(a) * p[2], p[1] + sin(a) * p[3], p[0]), Vector3(cos(e) * p[2], p[1] + sin(e) * p[3], p[0]), Vector3(cos(e) * q[2], q[1] + sin(e) * q[3], q[0]), Vector3(cos(a) * q[2], q[1] + sin(a) * q[3], q[0])]
			var mid := (a + e) * 0.5
			var out := Vector3(cos(mid), sin(mid), clampf((float(q[2]) - float(p[2])) / maxf(float(p[0]) - float(q[0]), 0.1), -1.0, 1.4)).normalized()
			var up := sin(mid)
			var col := BLUE if up > 0.25 else WHITE if up > -0.45 else BLUE.darkened(0.25)
			if k in [1, 2] and up > -0.35:
				col = GLASS.darkened(0.08 * (j % 2))
			elif k == 3 and up > -0.1 and up < 0.75:       # the doors' windows
				col = GLASS.darkened(0.15)
			elif k == 7:
				col = BLUE if up > -0.2 else WHITE
			b.quad(c[0], c[1], c[2], c[3], out, PaperKit.lin(col))
	var I := Transform3D()
	for x: float in [-0.42, 0.42]:                            # the window frames
		Harbour._strut(b, Vector3(x * 0.6, 0.72, 2.74), Vector3(x, 1.52, 1.25), 0.07, DARK)
	Harbour._strut(b, Vector3(0, 0.75, 2.78), Vector3(0, 1.58, 1.2), 0.07, DARK)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 1.02, 0.62, 0.55), Vector3(0.06, 1.35, 0.07), I, DARK)
		b.box(Vector3(side * 1.05, 0.36, 0.35), Vector3(0.06, 0.07, 0.24), I, DARK)
		b.box(Vector3(side * 0.42, 1.72, -0.9), Vector3(0.36, 0.36, 1.5), I, DARK, Color("#54565f"))      # its engines
		Harbour._drum(b, Vector3(side * 0.42, 1.62, -1.75), 0.16, 0.24, Color("#6a5a50"), Color("#1c1c20"), 6)
	b.prism(PackedVector2Array([Vector2(1.0, 1.5), Vector2(0.5, 1.95), Vector2(-1.2, 1.95), Vector2(-1.9, 1.35)]), -0.42, 0.42, I, BLUE.lightened(0.08))
	b.box(Vector3(0, 2.1, 0), Vector3(0.24, 0.55, 0.24), I, DARK)
	b.prism(PackedVector2Array([Vector2(-4.7, 1.3), Vector2(-5.5, 2.75), Vector2(-6.05, 2.75), Vector2(-5.75, 1.2)]), -0.08, 0.08, I, WHITE)      # the fin
	b.prism(PackedVector2Array([Vector2(-5.2, 2.2), Vector2(-5.5, 2.78), Vector2(-6.07, 2.78), Vector2(-5.95, 2.2)]), -0.10, 0.10, I, GOLD)
	b.prism(PackedVector2Array([Vector2(-5.2, 1.2), Vector2(-5.5, 0.5), Vector2(-5.75, 0.5), Vector2(-5.75, 1.2)]), -0.07, 0.07, I, BLUE)
	b.box(Vector3(0, 1.22, -4.5), Vector3(2.3, 0.08, 0.6), I, WHITE)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 1.15, 1.3, -4.6), Vector3(0.07, 0.62, 0.8), I, GOLD)
		var skid := [Vector3(side * 1.1, -0.78, -1.5), Vector3(side * 1.1, -0.82, 1.5), Vector3(side * 1.1, -0.66, 2.1), Vector3(side * 1.1, -0.40, 2.4)]
		for k in 3:
			Harbour._strut(b, skid[k], skid[k + 1], 0.13, DARK)
		for z: float in [-0.8, 1.0]:
			Harbour._strut(b, Vector3(side * 0.5, -0.25, z), Vector3(side * 1.1, -0.78, z), 0.11, DARK)
	b.box(Vector3(0, -0.52, 1.75), Vector3(0.5, 0.42, 0.5), I, DARK)                          # the searchlight
	b.box(Vector3(0, -0.6, 2.02), Vector3(0.36, 0.3, 0.06), I, Color("#fff4d0"), Color(-1, 0, 0), true)
	var body := MeshInstance3D.new()
	body.mesh = b.mesh()
	body.material_override = Boards.skin(body.mesh, world.mat)
	add_child(body)
	var st := Neon.sheet()       # POLICE down both sides, and across the back where the camera sees it
	for side: float in [-1.0, 1.0]:
		Neon.poster(st, 11, Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 1.07, 0.42, -0.45)), 1.9, 0.5, 0.35)
	Neon.poster(st, 11, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.97, -0.35)), 0.82, 0.62, 0.35)
	Neon.poster(st, 11, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.50, -3.6)), 1.7, 0.42, 0.35)
	add_child(Neon.node(st.commit(), world.prints))
	_rotor = _blades(world, 4, 4.7, 0.34)
	_rotor.position = Vector3(0, 2.42, 0)
	add_child(_rotor)
	_tail = _blades(world, 3, 0.95, 0.16)
	var pivot := Node3D.new()
	pivot.position = Vector3(0.24, 1.75, -5.6)
	pivot.rotation.z = -PI * 0.5
	add_child(pivot)
	pivot.add_child(_tail)
	for spec: Array in [[Color(1.0, 0.16, 0.10, 0.9), Vector3(0, 2.9, -5.8), 0.3, 1.1], [Color(0.25, 0.5, 1.0, 0.9), Vector3(0, -0.5, -0.6), 0.8, 2.4], [Color(1.0, 0.2, 0.15, 0.9), Vector3(-1.25, 1.3, -4.6), 0.0, 1.0], [Color(0.2, 1.0, 0.4, 0.9), Vector3(1.25, 1.3, -4.6), 0.0, 1.0]]:
		var l := Neon.node(disc.call(spec[0]), flare)
		l.scale = Vector3(spec[3], 1, spec[3])
		l.position = spec[1]
		add_child(l)
		if spec[2] > 0.0:
			lamps.append([l, spec[2]])


## Drooping blades with coloured tips, under the blur they make.
func _blades(world: World, count: int, long: float, wide: float) -> Node3D:
	var hub := Node3D.new()
	var b := PaperKit.Builder.new(91)
	b.box(Vector3.ZERO, Vector3(wide * 1.6, wide * 0.6, wide * 1.6), Transform3D(), DARK)
	for k in count:
		var turn := Transform3D(Basis(Vector3.UP, TAU * k / count) * Basis(Vector3.BACK, 0.05) * Basis(Vector3.RIGHT, 0.14), Vector3.ZERO)
		b.box(Vector3(long * 0.45, 0, 0), Vector3(long * 0.82, 0.05, wide), turn, Color("#4a4c56"))
		b.box(Vector3(long * 0.93, 0, 0), Vector3(long * 0.14, 0.055, wide), turn, GOLD)
	var solid := Neon.node(b.mesh(), world.mat)
	solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hub.add_child(solid)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 28:
		var p := Vector3(cos(TAU * k / 28.0), 0, sin(TAU * k / 28.0)) * long
		var q := Vector3(cos(TAU * (k + 1) / 28.0), 0, sin(TAU * (k + 1) / 28.0)) * long
		var thick := 0.20 if k % 7 < 3 else 0.09       # darker where a blade has just been
		for c: Array in [[Vector3.ZERO, 0.02], [p, thick], [q, thick]]:
			st.set_color(Color(0.72, 0.78, 0.86, c[1]))
			st.add_vertex((c[0] as Vector3) + Vector3(0, 0.06, 0))
	var blur := Harbour._plain(Color.WHITE, true)
	blur.vertex_color_use_as_albedo = true
	hub.add_child(Neon.node(st.commit(), blur))
	return hub


## Flies it to `at`, looking toward `watch`: nose down to speed up, over on its side to turn.
func fly(at: Vector3, watch: Vector3, delta: float) -> void:
	_clock += delta
	var go := (at - position) / maxf(delta, 0.001)
	_pull = _pull.lerp(((go - _was) / maxf(delta, 0.001)).limit_length(60.0), 1.0 - exp(-2.5 * delta))
	_was = go
	position = at
	var to := watch - at
	var course := Vector3(go.x, 0, go.z)
	# It looks where it is going when it hurries, and at the car when it hangs beside it.
	var look := Vector3(to.x, 0, to.z).normalized() * 0.8 + course * 0.05
	rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), 1.0 - exp(-2.2 * delta))
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var side := Vector3(f.z, 0, -f.x)
	var ease := 1.0 - exp(-4.0 * delta)
	rotation.x = lerpf(rotation.x, clampf(course.dot(f) * 0.008 + _pull.dot(f) * 0.02, -0.35, 0.45) + 0.02 * sin(_clock * 1.7), ease)
	rotation.z = lerpf(rotation.z, clampf(-course.dot(side) * 0.012 - _pull.dot(side) * 0.03, -0.55, 0.55) + 0.05 * sin(_clock * 1.1), ease)
	_rotor.rotation.y += delta * 21.0
	_tail.rotation.y += delta * 34.0
