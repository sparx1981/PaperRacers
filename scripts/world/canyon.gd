class_name Canyon
extends Node3D
## The desert: sand, ledges of red rock in stripes, and the pieces that stand on it, all folded from card.

const STRIPES := ["#a8684a", "#b98362", "#9a5a40", "#c49a76", "#ad7252", "#8d5039"]
const CARD := Color("#c1935f")
const CARD_DARK := Color("#9a6b3f")
const CARD_PALE := Color("#dcb585")
const WHITE := Color("#efe6d6")
const RED := Color("#c4302b")

var _track: Track


func build(world: World, track: Track) -> void:
	_track = track
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var tone := FastNoiseLite.new()
	tone.seed = 4
	tone.frequency = 0.03
	track.terrain.build_mesh(self, world.sand(), func(at: Vector3, n: Vector3) -> Color:
		var wave := tone.get_noise_2d(at.x, at.z)
		if n.y < 0.80:    # rock, in level stripes that wander a little
			return PaperKit.lin(Color("#b0623f").lerp(Color("#c07a4c"), clampf(wave + 0.5, 0.0, 1.0)).darkened(rng.randf_range(0.0, 0.10)))      # the shader lays the bands of stone
		if at.y < -3.0:   # the dry river bed
			return PaperKit.lin(Color("#c9ab80").lerp(Color("#a98a66"), clampf(wave * 1.6 + 0.4, 0.0, 1.0)))
		var top := smoothstep(2.4, 4.5, at.y - _road_near(at))
		var sand := Color("#cfb184").lerp(Color("#bd9a6c"), clampf(wave * 1.3 + 0.45, 0.0, 1.0)).darkened(rng.randf_range(0.0, 0.045))
		return PaperKit.lin(sand.lerp(Color("#bd8a66"), top * 0.8)))

	_graffiti(world)


## Card walls beside the road, with a drawing here and there.
func _graffiti(world: World) -> void:
	var ink := Chalk.new()
	var b := PaperKit.Builder.new(9)
	_wall(b, ink, _track.def.walls[0], 0)
	_wall(b, ink, _track.def.walls[1], 5)
	var wall := MeshInstance3D.new()
	wall.mesh = b.mesh()
	wall.material_override = world.mat
	add_child(wall)
	ink.finish(self)


## A high card wall on the left of the road, leaning back from it, with a drawing on every third bay.
func _wall(b: PaperKit.Builder, ink: Chalk, ends: Array, shift: int) -> void:
	var from := _track.nearest(Vector2(ends[0][0], ends[0][1]))
	var to := _track.nearest(Vector2(ends[1][0], ends[1][1]))
	var step := -1 if _track.back else 1
	var bay := 6.0
	var n := int(absi(to - from) * Track.STEP / bay)
	var foot := func(k: int) -> Vector3:
		var i := from + step * int(k * bay / Track.STEP)
		var p: Vector2 = _track.pts[i] + _track.nrm[i] * _track.hand * (Track.WIDTH * 0.5 + _track.extra[1 if _track.back else 0][i] + 0.9)
		return Vector3(p.x, _track.elev[i] - 0.2, p.y)
	var lean := func(k: int) -> Vector3:      # the same for both bays that meet there, so no gap opens on a bend
		var i := from + step * int(k * bay / Track.STEP)
		return Vector3(_track.nrm[i].x, 0, _track.nrm[i].y) * _track.hand
	var pictures := Chalk.run("canyon", 4 + shift)
	for k in n:
		var a: Vector3 = foot.call(k)
		var c: Vector3 = foot.call(k + 1)
		var along := (c - a).normalized()
		var oa: Vector3 = lean.call(k)
		var oc: Vector3 = lean.call(k + 1)
		var out := (oa + oc).normalized()
		var ta := a + oa * 2.3 + Vector3.UP * 5.2
		var tc := c + oc * 2.3 + Vector3.UP * 5.2
		var rise := out * 2.3 + Vector3.UP * 5.2
		var face := along.cross(rise).normalized()
		if face.dot(out) > 0.0:
			face = -face
		b.skin = PaperKit.PLANKS
		b.quad(a, c, tc, ta, face, PaperKit.lin([CARD, Color("#b5875a")][k % 2]))
		b.quad(ta, tc, tc + oc * 0.3, ta + oa * 0.3, Vector3.UP, PaperKit.lin(CARD_PALE))
		b.quad(ta + oa * 0.3, tc + oc * 0.3, c + oc * 3.0, a + oa * 3.0, out, PaperKit.lin(CARD_DARK))
		b.skin = PaperKit.CARD
		var mid := (a + c) * 0.5 + rise * 0.52 + face * 0.08
		var up := rise.normalized() * 2.35
		var side := along * 2.35
		if k % 3 == 1:
			ink.quad([mid - side - up, mid + side - up, mid + side + up, mid - side + up], pictures[k], face)
	for end: int in [0, n]:
		var a: Vector3 = foot.call(end)
		var c: Vector3 = foot.call(end + 1)
		var level := Vector3(c.x - a.x, 0, c.z - a.z).normalized()
		var out: Vector3 = lean.call(end)
		var col := PaperKit.lin(CARD_PALE)
		var way := -level if end == 0 else level
		b.tri3(a, a + out * 3.0, a + out * 2.6 + Vector3.UP * 5.2, way, col, col, col)
		b.tri3(a, a + out * 2.6 + Vector3.UP * 5.2, a + out * 2.3 + Vector3.UP * 5.2, way, col, col, col)


func _road_near(at: Vector3) -> float:
	var i := _track.nearest(Vector2(at.x, at.z))
	return _track.elev[i] if i >= 0 else 0.0


# --- pieces ------------------------------------------------------------------------------------------

## A six-sided stem from a to c, tapering.
static func _limb(b: PaperKit.Builder, a: Vector3, c: Vector3, r0: float, r1: float, cols: Array, cap := true) -> void:
	var way := (c - a).normalized()
	var side := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
	var other := way.cross(side)
	for k in 6:
		var p := side * cos(TAU * k / 6.0) + other * sin(TAU * k / 6.0)
		var q := side * cos(TAU * (k + 1) / 6.0) + other * sin(TAU * (k + 1) / 6.0)
		var col := PaperKit.lin(cols[k % cols.size()])
		b.quad(a + p * r0, a + q * r0, c + q * r1, c + p * r1, (p + q).normalized(), col)
		if cap:
			b.tri3(c + p * r1, c + q * r1, c + way * r1 * 0.55, (way + (p + q) * 0.4).normalized(), col, col, col)


## Ribbed all the way up, its arms growing out and turning to the sky in one curve, some with a crown of flowers.
static func saguaro(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var h := rng.randf_range(3.3, 4.5)
	_ribbed(b, [[Vector3(0, -0.2, 0), 0.33], [Vector3(0, h * 0.30, 0), 0.42], [Vector3(rng.randf_range(-0.06, 0.06), h * 0.72, 0), 0.40], [Vector3(0, h, 0), 0.34]], 8, seed_v % 2 == 0)
	for side: float in ([-1.0, 1.0] if seed_v % 3 > 0 else [1.0]):
		var y := h * rng.randf_range(0.32, 0.50)
		var out := rng.randf_range(0.92, 1.15) * side
		var lean := rng.randf_range(-0.25, 0.25)
		var top := y + h * rng.randf_range(0.30, 0.44)
		_ribbed(b, [[Vector3(side * 0.2, y, 0), 0.20], [Vector3(out * 0.72, y + 0.10, lean * 0.6), 0.23], [Vector3(out, y + 0.48, lean), 0.25], [Vector3(out * 1.03, top, lean), 0.22]], 6, rng.randf() < 0.5)
	return b.mesh()


## A fluted stem through `line` ([place, radius]), closed at the top by a dome.
static func _ribbed(b: PaperKit.Builder, line: Array, ribs: int, flowers: bool) -> void:
	var last := line.size() - 1
	var rings: Array = []
	for k in last:
		for j in 2:
			var before: Vector3 = line[k - 1][0] if k > 0 else line[0][0] * 2.0 - line[1][0]
			var after: Vector3 = line[k + 2][0] if k + 2 <= last else line[last][0] * 2.0 - line[last - 1][0]
			rings.append([(line[k][0] as Vector3).cubic_interpolate(line[k + 1][0], before, after, j * 0.5), lerpf(line[k][1], line[k + 1][1], j * 0.5)])
	var end: Vector3 = line[last][0]
	var tip: float = line[last][1]
	var up := (end - rings[-1][0] as Vector3).normalized()
	rings.append([end, tip])
	rings.append([end + up * tip * 0.55, tip * 0.80])
	rings.append([end + up * tip * 0.86, tip * 0.42])
	var x := Vector3.BACK
	var ridge := PaperKit.lin(Color("#86b858"))
	var groove := PaperKit.lin(Color("#2f6430"))
	var prev: Array = []
	for k in rings.size():
		var way: Vector3 = (rings[mini(k + 1, rings.size() - 1)][0] - rings[maxi(k - 1, 0)][0]).normalized()
		x = (x - way * x.dot(way)).normalized()
		var z := way.cross(x)
		var ring: Array = []
		for q in ribs * 2 + 1:
			var a := PI * q / ribs
			ring.append(rings[k][0] + (x * cos(a) + z * sin(a)) * rings[k][1] * (1.0 if q % 2 == 0 else 0.80))
		if k > 0:
			for q in ribs * 2:
				var n: Vector3 = (prev[q + 1] - prev[q] as Vector3).cross(ring[q] - prev[q]).normalized()
				if n.dot(prev[q] + prev[q + 1] - rings[k - 1][0] * 2.0) < 0.0:
					n = -n
				var c0 := ridge if q % 2 == 0 else groove
				var c1 := groove if q % 2 == 0 else ridge
				b.quad4(prev[q], prev[q + 1], ring[q + 1], ring[q], n, c0, c1, c1, c0)
		prev = ring
	var top: Vector3 = end + up * tip * 0.98
	for q in ribs * 2:
		var shade := PaperKit.lin(Color("#6fa04a") if q % 2 == 0 else Color("#4f8540"))
		b.tri3(prev[q], prev[q + 1], top, up, shade, shade, shade)
	if flowers:
		for q in 5:
			var a := TAU * q / 5.0 + tip * 9.0
			var out := x * cos(a) + up.cross(x) * sin(a)
			var at := end + up * tip * 0.72 + out * tip * 0.55
			for p in 5:
				var c := TAU * p / 5.0
				var e := TAU * (p + 1) / 5.0
				var lift := (up + out * 0.5).normalized()
				var side_a := lift.cross(Vector3.RIGHT).normalized()
				var side_b := lift.cross(side_a)
				var pink := PaperKit.lin(Color("#f6e6ee") if p % 2 == 0 else Color("#ee9fc0"))
				var gold := PaperKit.lin(Color("#f4c33a"))
				b.tri3(at + lift * 0.02, at + lift * 0.09 + (side_a * cos(c) + side_b * sin(c)) * 0.13, at + lift * 0.09 + (side_a * cos(e) + side_b * sin(e)) * 0.13, lift, gold, pink, pink)


## Prickly pear: flat pads growing out of one another.
static func pear(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	for k in 5:
		var at := Vector3(rng.randf_range(-0.5, 0.5), 0.0 if k < 3 else 0.55, rng.randf_range(-0.35, 0.35))
		b.card(PaperKit.blob(0.38, 0, 0.36, 7, 0.08, seed_v + k, 9), Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)), at), [Color("#5f9a48"), Color("#4a8440")][k % 2], {"thick": 0.12, "edge": 0.0, "lip": 0.0})
	return b.mesh()


## Spiky leaves in a star.
static func agave(seed_v: int, dry := false) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var cols := [Color("#7d9c5a"), Color("#5f8450"), Color("#93ad68")] if not dry else [Color("#c79a4e"), Color("#b38440"), Color("#d8b066")]
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.11
		var long := rng.randf_range(0.7, 1.05) * (0.8 if dry else 1.0)
		var tip := out * long * rng.randf_range(0.6, 0.95) + Vector3.UP * long * rng.randf_range(0.55, 0.95)
		var col := PaperKit.lin(cols[k % 3])
		var n := (Vector3.UP - out * 0.4).normalized()
		b.tri3(side, -side, tip, n, col, col, col)
		b.tri3(-side, side, tip, -n, col, col, col)
	return b.mesh()


## A stand with a roof, folded like the ones in the title picture: steps full of people, open to +z.
static func grandstand(seed_v: int, wide := 13.0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var at := Transform3D()
	var rows := 5
	var folk: Array = []
	var team: Color = [Color("#c4433a"), Color("#3f7fae"), Color("#e2a33c")][seed_v % 3]
	for r in rows:
		var top := 0.7 + r * 0.72
		b.skin = PaperKit.PLANKS
		b.box(Vector3(0, top * 0.5, -r * 1.15), Vector3(wide, top, 1.15), at, CARD if r % 2 == 0 else CARD_PALE)
		b.skin = PaperKit.CARD
		b.box(Vector3(0, top + 0.26, -r * 1.15 - 0.14), Vector3(wide - 0.4, 0.09, 0.46), at, team.lightened(0.1 * (r % 2)))
		var x := -wide * 0.5 + 0.6
		while x < wide * 0.5 - 0.5:
			if rng.randf() < 0.84:
				Crowd.add(folk, Transform3D(Basis(), Vector3(x, top, -r * 1.15 - 0.08)), rng, team, true, 0.4)
			x += rng.randf_range(0.64, 0.78)
	var back := -rows * 1.15 + 0.4
	var high := 0.7 + rows * 0.72 + 2.6
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, high * 0.5, back - 0.25), Vector3(wide + 0.3, high, 0.2), at, CARD_DARK)
	b.skin = PaperKit.CARD
	for side: float in [-1.0, 1.0]:
		var x := side * (wide * 0.5 + 0.1)
		var n := Vector3(side, 0, 0)
		var shape := [Vector3(x, 0, 0.7), Vector3(x, 0, back), Vector3(x, high, back), Vector3(x, high * 0.52, back + 1.6), Vector3(x, 1.2, 0.7)]
		for k in range(1, 4):
			var col := PaperKit.lin(CARD)
			b.tri3(shape[0], shape[k], shape[k + 1], n, col, col, col)
			b.tri3(shape[0], shape[k], shape[k + 1], -n, PaperKit.lin(CARD_DARK), PaperKit.lin(CARD_DARK), PaperKit.lin(CARD_DARK))
	# The roof covers only the back rows, so the crowd can be seen from above.
	var roof := Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, high + 0.1, back + 1.3))
	b.box(Vector3.ZERO, Vector3(wide + 1.2, 0.16, 3.4), roof, WHITE)
	for k in int(wide / 1.6):
		if k % 2 == 0:
			b.box(Vector3(-wide * 0.5 + 0.8 + k * 1.6, 0.0, 1.72), Vector3(1.6, 0.4, 0.06), roof, RED)
	return [b.mesh(), Crowd.gather(folk)]


## Three garages side by side, open to +z.
static func pits(seed_v: int) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	b.skin = PaperKit.TIN
	var at := Transform3D()
	for k in 3:
		var x := (k - 1) * 5.4
		b.box(Vector3(x, 1.6, -2.4), Vector3(5.2, 3.2, 0.2), at, CARD_DARK)
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(x + side * 2.55, 1.6, 0), Vector3(0.2, 3.2, 5.0), at, CARD)
		b.box(Vector3(x, 0.03, 0.2), Vector3(5.0, 0.08, 5.2), at, Color("#8f8a84"))
		var stripe: Color = [RED, Color("#2f8f8a"), Color("#e2a33c")][k]
		b.box(Vector3(x, 3.3, -0.9), Vector3(5.5, 0.18, 3.4), at, WHITE)
		b.box(Vector3(x, 3.42, -0.9), Vector3(1.4, 0.06, 3.42), at, stripe)
		b.box(Vector3(x, 3.05, 0.86), Vector3(5.5, 0.6, 0.12), at, stripe)
		# A bench, a tool chest and a stack of tyres in each.
		b.box(Vector3(x - 1.5, 0.5, -1.7), Vector3(1.6, 0.9, 0.7), at, stripe.darkened(0.15))
		for t in 3:
			b.box(Vector3(x + 1.7, 0.2 + t * 0.36, 1.6), Vector3(0.95, 0.32, 0.95), at * Transform3D(Basis(Vector3.UP, 0.3 * t), Vector3.ZERO), Color("#2e2b2c") if t < 2 else WHITE)
	return b.mesh()


## A natural arch right over the road: two footings and a span of striped rock. Local x is across the road.
static func arch(span: float) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var b := PaperKit.Builder.new(12)
	b.skin = PaperKit.SANDSTONE
	var rings: Array = []
	var steps := 14
	for k in steps + 1:
		var a := PI * k / steps
		var c := cos(a)
		var s := sin(a)
		var rough := rng.randf_range(-0.35, 0.35)
		var inner := Vector2(c * span * 0.5, s * 5.4 - 0.5)
		var outer := Vector2(c * (span * 0.5 + 2.7 + 1.6 * absf(c) + rough), s * (8.0 + rough) - 0.5)
		rings.append([inner, outer, 1.15 + 1.5 * absf(c) + rng.randf_range(-0.2, 0.2)])
	for k in steps:
		var p: Array = rings[k]
		var q: Array = rings[k + 1]
		var tone := func(y: float) -> Color: return PaperKit.lin(Color(STRIPES[posmod(int(y / 1.5), STRIPES.size())]))
		var mid := ((p[1] as Vector2) + (q[1] as Vector2)) * 0.5
		for z: float in [1.0, -1.0]:
			var corners := [Vector3(p[0].x, p[0].y, z * p[2]), Vector3(p[1].x, p[1].y, z * p[2] * 0.8), Vector3(q[1].x, q[1].y, z * q[2] * 0.8), Vector3(q[0].x, q[0].y, z * q[2])]
			b.quad(corners[0], corners[1], corners[2], corners[3], Vector3(0, 0.25, z).normalized(), tone.call(mid.y + 0.7 * z))
		var up := Vector3(mid.x * 0.6, maxf(mid.y, 1.0), 0).normalized()
		b.quad(Vector3(p[1].x, p[1].y, p[2] * 0.8), Vector3(q[1].x, q[1].y, q[2] * 0.8), Vector3(q[1].x, q[1].y, -q[2] * 0.8), Vector3(p[1].x, p[1].y, -p[2] * 0.8), up, PaperKit.lin(Color("#b98a68").darkened(rng.randf_range(0.0, 0.08))))
		b.quad(Vector3(p[0].x, p[0].y, p[2]), Vector3(q[0].x, q[0].y, q[2]), Vector3(q[0].x, q[0].y, -q[2]), Vector3(p[0].x, p[0].y, -p[2]), -up, PaperKit.lin(Color("#7a4632")))
	return b.mesh()
