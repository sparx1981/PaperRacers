class_name Forest
extends Node3D
## The deep woods: mossy ground, a rock wall with drawings on it, a river far below the log ramp, and the
## pieces only found here, among them the hollow tree and the trees that hang over the road.

const BARK := [Color("#6b4a30"), Color("#5a3d28"), Color("#7a5638"), Color("#4d3524")]
const WOOD := [Color("#b98a56"), Color("#a67847"), Color("#c99b66")]
const LEAF := [Color("#2c5a2b"), Color("#437a31"), Color("#66953d"), Color("#87aa50")]
const STONE := [Color("#7c7a72"), Color("#6b6963"), Color("#8b887e"), Color("#5f5d59")]
const MOSS := [Color("#587a38"), Color("#4a6a31"), Color("#668843")]

var _track: Track
var _rng := RandomNumberGenerator.new()


func build(world: World, track: Track) -> void:
	_track = track
	_rng.seed = 23
	var tone := FastNoiseLite.new()
	tone.seed = 12
	tone.frequency = 0.028
	track.terrain.build_mesh(self, world.woodland(), func(at: Vector3, n: Vector3) -> Color:
		var wave := tone.get_noise_2d(at.x, at.z)
		var shade := _rng.randf_range(0.0, 0.07)
		if n.y < 0.70:
			return PaperKit.lin((STONE[_rng.randi() % 4] as Color).lerp(MOSS[1], clampf(wave + 0.2, 0.0, 0.5)).darkened(shade))
		if at.y < 0.3 and track.terrain.in_gorge(Vector2(at.x, at.z)):
			return PaperKit.lin(Color("#7d7660"))
		var grass := Color("#557c36").lerp(Color("#7a9446"), clampf(wave * 1.5 + 0.45, 0.0, 1.0))
		# Under the trees the ground is brown with last year's leaves.
		return PaperKit.lin(grass.lerp(Color("#80683c"), smoothstep(0.12, 0.42, tone.get_noise_2d(at.z + 300.0, at.x)) * 0.75).darkened(shade)))
	var ink := Chalk.new()
	ink.on_road(track)
	_rock_wall(world, ink)
	ink.finish(self)
	_river(world)


func _add(b: PaperKit.Builder, mat: Material, shadows := true) -> void:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Courses of cut rock beside the plunge. Its top keeps nearly level while the road falls away, so it towers
## over the bottom of the hill.
func _rock_wall(world: World, ink: Chalk) -> void:
	var b := PaperKit.Builder.new(31)
	var bay := 4.0
	var n := int((_track.cliff.y - _track.cliff.x) / bay)
	var foot := func(k: int) -> Vector3:
		var i := _track.index_at(_track.cliff.x + k * bay)
		var p: Vector2 = _track.pts[i] + _track.nrm[i] * (Track.WIDTH * 0.5 + _track.extra[0][i] + 0.9)
		return Vector3(p.x, _track.elev[i] - 0.3, p.y)
	var mid_i := _track.index_at((_track.cliff.x + _track.cliff.y) * 0.5)
	var out := Vector3(_track.nrm[mid_i].x, 0, _track.nrm[mid_i].y)
	var top_y: float = (foot.call(0) as Vector3).y + 4.6
	var tops: Array = []
	for k in n + 1:
		var f: Vector3 = foot.call(k)
		tops.append(clampf(lerpf(top_y, f.y + 5.0, 0.35), f.y + 4.4, f.y + 9.0) + _rng.randf_range(-0.25, 0.25))
	var pictures := [10, 1, 6, 7, 5, 4, 0]
	for k in n:
		var a: Vector3 = foot.call(k)
		var c: Vector3 = foot.call(k + 1)
		var rows := 5
		for r in rows:
			for half in 2:
				# Blocks: four corners between the slanted foot and the ragged top, each leaning back a little.
				var u0 := half * 0.5
				var u1 := u0 + 0.5
				var spot := func(u: float, v: float) -> Vector3:
					var low := a.lerp(c, u)
					var high: float = lerpf(tops[k], tops[k + 1], u)
					return Vector3(low.x, lerpf(low.y, high, v), low.z) + out * (0.25 + v * 1.7)
				var jut := out * -_rng.randf_range(0.0, 0.22)
				var v0 := float(r) / rows
				var v1 := float(r + 1) / rows
				var face := (-out + Vector3.UP * 0.25).normalized()
				var col: Color = STONE[_rng.randi() % 4]
				if r == rows - 1 and _rng.randf() < 0.5:
					col = col.lerp(MOSS[1], 0.45)
				b.quad(spot.call(u0, v0) + jut, spot.call(u1, v0) + jut, spot.call(u1, v1) + jut, spot.call(u0, v1) + jut, face, PaperKit.lin(col))
				b.quad(spot.call(u0, v1) + jut, spot.call(u1, v1) + jut, spot.call(u1, v1) + out * 0.3, spot.call(u0, v1) + out * 0.3, Vector3.UP, PaperKit.lin(col.lightened(0.12)))
				b.quad(spot.call(u1, v0) + jut, spot.call(u1, v0) + out * 0.3, spot.call(u1, v1) + out * 0.3, spot.call(u1, v1) + jut, (c - a).normalized(), PaperKit.lin(col.darkened(0.3)))
		var ta := Vector3(a.x, tops[k], a.z) + out * 1.9
		var tc := Vector3(c.x, tops[k + 1], c.z) + out * 1.9
		b.quad(ta, tc, tc + out * 3.0, ta + out * 3.0, Vector3.UP, PaperKit.lin(MOSS[k % 3]))
		if k % 2 == 0 and k < n - 1:   # a drawing on every other bay, standing clear of the blocks
			var e: Vector3 = foot.call(k + 1)
			var g := (a + e) * 0.5
			var high: float = (tops[k] + tops[k + 1]) * 0.5
			var size := minf((high - g.y) * 0.42, 2.7)
			var along := Vector3(e.x - a.x, 0, e.z - a.z).normalized()
			var at := Vector3(g.x, lerpf(g.y, high, 0.52), g.z) + out * (0.25 + 0.52 * 1.7 - 0.36)
			var up := (Vector3.UP * (high - g.y) + out * 1.7).normalized() * size
			ink.quad([at - along * size - up, at + along * size - up, at + along * size + up, at - along * size + up], pictures[(k / 2) % pictures.size()], 0.0, 1.0, (-out + Vector3.UP * 0.25).normalized())
	for end: int in [0, n]:
		var f: Vector3 = foot.call(end)
		var way := Vector3(_track.tang[mid_i].x, 0, _track.tang[mid_i].y) * (-1.0 if end == 0 else 1.0)
		var t := Vector3(f.x, tops[end], f.z)
		b.quad(f + out * 0.2, f + out * 5.0, t + out * 4.9, t + out * 1.9, way, PaperKit.lin(STONE[1]))
	_add(b, world.mat)


## The river at the foot of the gorge, and the fall that feeds it.
func _river(world: World) -> void:
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/water.gdshader")
	world.materials.append(wm)
	for j: Dictionary in _track.jumps:
		var a := _track.pos_at(j.lip)
		var c := _track.pos_at(j.lip + j.gap)
		var x0 := minf(a.x, c.x) - 6.0
		var x1 := maxf(a.x, c.x) + 6.0
		var z0 := a.y - float(j.reach[0]) - 3.0
		var y := float(j.floor)
		var b := PaperKit.Builder.new(4)
		b.quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, _track.terrain.area.end.y), Vector3(x0, y, _track.terrain.area.end.y), Vector3.UP, PaperKit.lin(Color("#2b929c")))
		var mid := (x0 + x1) * 0.5
		var z := z0 + 2.6
		var high := _track.ground(Vector2(mid, z0 - 3.0))
		for k in 9:   # strips of blue card down the rock at its head
			var x := mid - 4.5 + k
			var drop := z + _rng.randf_range(-0.3, 0.5)
			var tint: Color = [Color("#9fd6d8"), Color("#5fb0b8"), Color("#d8f0ee")][k % 3]
			b.quad(Vector3(x, y, drop + 1.2), Vector3(x + 1.04, y, drop + 1.2), Vector3(x + 1.04, high + 0.2, drop - 1.6), Vector3(x, high + 0.2, drop - 1.6), Vector3(0, 0.3, 1).normalized(), PaperKit.lin(tint))
		_add(b, wm, false)
		var stones := PaperKit.Builder.new(5)
		for k in 16:
			var p := Vector3(_rng.randf_range(x0 + 7.0, x1 - 7.0), y, a.y + _rng.randf_range(-13.0, 45.0))
			var r := _rng.randf_range(0.6, 1.4)
			var tip := p + Vector3(_rng.randf_range(-0.2, 0.2), r * 0.7, 0)
			for f in 6:
				var u := p + Vector3(cos(TAU * f / 6.0) * r, -0.2, sin(TAU * f / 6.0) * r * 0.75)
				var v := p + Vector3(cos(TAU * (f + 1) / 6.0) * r, -0.2, sin(TAU * (f + 1) / 6.0) * r * 0.75)
				var tint := PaperKit.lin((STONE[(k + f) % 4] as Color).darkened(0.15))
				stones.tri3(u, v, tip, ((u + v) * 0.5 - p + Vector3.UP * r).normalized(), tint, tint, tint)
		_add(stones, world.mat)


# --- pieces that unfold ----------------------------------------------------------------------------

## A tapering limb of folded card from a to c.
static func _limb(b: PaperKit.Builder, a: Vector3, c: Vector3, ra: float, rc: float, cols: Array, seed_v: int) -> void:
	var up := (c - a).normalized()
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var z := up.cross(x)
	for k in 5:
		var p := x * cos(TAU * k / 5.0) + z * sin(TAU * k / 5.0)
		var q := x * cos(TAU * (k + 1) / 5.0) + z * sin(TAU * (k + 1) / 5.0)
		b.quad(a + p * ra, a + q * ra, c + q * rc, c + p * rc, (p + q).normalized(), PaperKit.lin(cols[(k + seed_v) % cols.size()]))


## A tree on the verge whose crown reaches out over the road (+z) and hides a car for a moment.
static func overhang(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var line := [Vector3(0, -0.4, 0), Vector3(rng.randf_range(-0.3, 0.3), 3.2, 0.1), Vector3(rng.randf_range(-0.5, 0.5), 5.6, 2.0), Vector3(0, 6.9, 4.6)]
	for k in 3:
		_limb(b, line[k], line[k + 1], [0.55, 0.42, 0.32][k], [0.42, 0.32, 0.18][k], BARK, k)
	for side: float in [-1.0, 1.0]:
		_limb(b, line[2], line[2] + Vector3(side * 2.2, 1.3, rng.randf_range(0.0, 1.2)), 0.24, 0.1, BARK, 2)
	# Clumps of leaves in tiers: broad and dark below, small and pale on top.
	for tier: Array in [[7, 2.7, 5.9, 1.5, 0], [6, 2.0, 6.6, 1.3, 1], [4, 1.1, 7.3, 1.1, 2], [1, 0.0, 7.5, 1.2, 2]]:
		for k in tier[0]:
			var a: float = TAU * (k + rng.randf_range(-0.25, 0.25)) / tier[0]
			var at := Vector3(cos(a) * tier[1], tier[2] + rng.randf_range(-0.25, 0.25), 4.9 + sin(a) * tier[1] * 1.25)
			var out := Vector3(cos(a), 0, sin(a))
			# Each clump droops outward like a shallow roof of folded leaf card.
			var r: float = tier[3] * rng.randf_range(0.85, 1.15)
			var col: Color = LEAF[tier[4]]
			var pale: Color = LEAF[tier[4] + 1]
			for f in 7:
				var p := Vector3(cos(TAU * f / 7.0), 0, sin(TAU * f / 7.0)) * r * (1.0 if f % 2 == 0 else 0.8)
				var q := Vector3(cos(TAU * (f + 1) / 7.0), 0, sin(TAU * (f + 1) / 7.0)) * r * (0.8 if f % 2 == 0 else 1.0)
				p.y = -0.35 - 0.3 * p.dot(out) / r
				q.y = -0.35 - 0.3 * q.dot(out) / r
				var top := Vector3(0, 0.35, 0)
				var n := (q - top).cross(p - top).normalized()
				if n.y < 0.0:
					n = -n
				var c := PaperKit.lin(col.lerp(pale, clampf(0.5 - 0.5 * n.x - 0.3 * n.z + rng.randf_range(-0.2, 0.2), 0.0, 1.0)))
				b.tri3(at + p, at + q, at + top, n, c, c, c)
				b.tri3(at + p, at + q, at + Vector3(0, -0.5, 0), -n, PaperKit.lin(LEAF[0].darkened(0.3)), PaperKit.lin(LEAF[0].darkened(0.3)), PaperKit.lin(LEAF[0].darkened(0.3)))
	return b.mesh()


static func toadstool(seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	for k in 3:
		var at := Vector3(0.75 * cos(k * 2.1), 0, 0.65 * sin(k * 2.1)) * (0.0 if k == 0 else 1.0)
		var h: float = [1.0, 0.62, 0.45][k] * rng.randf_range(0.9, 1.15)
		var r := h * 0.62
		_limb(b, at, at + Vector3(0, h * 0.72, 0), h * 0.16, h * 0.13, [Color("#f0e6d0"), Color("#ddd0b4")], 0)
		var tip := at + Vector3(0, h * 1.12, 0)
		for s in 7:
			var p := at + Vector3(cos(TAU * s / 7.0) * r, h * 0.66, sin(TAU * s / 7.0) * r)
			var q := at + Vector3(cos(TAU * (s + 1) / 7.0) * r, h * 0.66, sin(TAU * (s + 1) / 7.0) * r)
			var n := ((p + q) * 0.5 - at - Vector3(0, h * 0.3, 0)).normalized()
			var red := PaperKit.lin(Color("#d23a2c") if s % 2 == 0 else Color("#b92f26"))
			b.tri3(p, q, tip, n, red, red, red)
			var spot := p.lerp(q, 0.5).lerp(tip, 0.4) + n * 0.03
			b.quad(spot + Vector3(-0.07, 0, -0.07) * h * 1.4, spot + Vector3(0.07, 0, -0.07) * h * 1.4, spot + Vector3(0.07, 0.02, 0.07) * h * 1.4, spot + Vector3(-0.07, 0.02, 0.07) * h * 1.4, n, PaperKit.lin(Color("#fbf3e2")))
	return b.mesh()


## One length of the fallen giant: a ring of bark with the heartwood rotted out. The road runs through along z.
## Rings between the ends have lost their tops, so the cars inside can be seen.
static func trunk(k: int, count: int, long: float) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + k
	var b := PaperKit.Builder.new(60 + k)
	var steps := 18
	var whole := k == 0 or k == count - 1
	var gap := Vector2(48.0 + 9.0 * sin(k * 2.1), 142.0 + 11.0 * cos(k * 1.7))   # degrees lost from the crown
	var ring := func(a: float, r: float, z: float) -> Vector3:
		return Vector3(cos(a) * r, 0.5 + sin(a) * r * 0.86, z)
	for s in steps:
		var a0 := deg_to_rad(lerpf(-9.0, 189.0, float(s) / steps))
		var a1 := deg_to_rad(lerpf(-9.0, 189.0, float(s + 1) / steps))
		var mid := rad_to_deg((a0 + a1) * 0.5)
		if not whole and mid > gap.x and mid < gap.y:
			continue
		var bulge := 8.7 + 0.35 * sin(s * 2.4) + 0.12 * (k % 2)
		var next := 8.7 + 0.35 * sin((s + 1) * 2.4) + 0.12 * (k % 2)
		var n := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0)
		var z0 := long * 0.5
		var z1 := -long * 0.5 - 0.05
		var torn0 := z0 + (rng.randf_range(0.0, 1.0) if k == 0 else 0.0)
		var torn1 := z1 - (rng.randf_range(0.0, 1.0) if k == count - 1 else 0.0)
		var bark: Color = BARK[(s + k) % 4]
		var green := smoothstep(35.0, 65.0, mid) * (1.0 - smoothstep(115.0, 150.0, mid))
		if green > 0.3 and (s + k) % 3 != 0:
			bark = MOSS[(s + k) % 3]
		b.quad(ring.call(a0, bulge, torn0), ring.call(a1, next, torn0), ring.call(a1, next, torn1), ring.call(a0, bulge, torn1), n, PaperKit.lin(bark))
		b.quad(ring.call(a0, 7.6, torn0), ring.call(a1, 7.6, torn0), ring.call(a1, 7.6, torn1), ring.call(a0, 7.6, torn1), -n, PaperKit.lin((WOOD[s % 3] as Color).darkened(0.25)))
		for end: float in [1.0, -1.0]:
			var z := torn0 if end > 0.0 else torn1
			b.quad(ring.call(a0, 7.6, z), ring.call(a1, 7.6, z), ring.call(a1, next, z), ring.call(a0, bulge, z), Vector3(0, 0, end), PaperKit.lin(WOOD[(s + k) % 3]))
		# Splintered lips along the torn crown.
		for edge: Array in [[a0, bulge], [a1, next]]:
			var deg := rad_to_deg(edge[0])
			if not whole and (absf(deg - gap.x) < 11.0 or absf(deg - gap.y) < 11.0):
				b.quad(ring.call(edge[0], 7.6, z0), ring.call(edge[0], 7.6, z1), ring.call(edge[0], edge[1], z1), ring.call(edge[0], edge[1], z0), Vector3(-n.y * signf(n.x) * -1.0, absf(n.x), 0).normalized(), PaperKit.lin(WOOD[2]))
	if k == count - 1:   # the roots it tore up as it fell, spread round the far end
		for r in 13:
			var a := deg_to_rad(lerpf(0.0, 180.0, r / 12.0))
			var from: Vector3 = ring.call(a, 8.2, -long * 0.5 - 0.3)
			var out := Vector3(cos(a), sin(a), 0)
			var knee := from + out * rng.randf_range(1.2, 2.4) + Vector3(0, 0, -rng.randf_range(0.4, 1.4))
			_limb(b, from, knee, 0.75, 0.42, BARK, r)
			_limb(b, knee, knee + out.rotated(Vector3.BACK, rng.randf_range(-0.6, 0.6)) * rng.randf_range(1.0, 2.2) + Vector3(0, 0, -0.8), 0.42, 0.06, BARK, r + 1)
	return b.mesh()


static func campfire() -> Mesh:
	var b := PaperKit.Builder.new(3)
	for k in 7:
		var a := TAU * k / 7.0
		b.box(Vector3(cos(a), 0.12, sin(a)) * Vector3(0.95, 1, 0.95), Vector3(0.42, 0.34, 0.42), Transform3D(), STONE[k % 4])
	for k in 4:
		var a := TAU * k / 4.0 + 0.3
		_limb(b, Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75), Vector3(0, 0.85, 0), 0.13, 0.08, BARK, k)
	for k in 6:
		var a := TAU * k / 6.0
		var flame := PaperKit.lin([Color("#f2a53a"), Color("#e2632b"), Color("#f7d057")][k % 3], 0.0)
		b.tri3(Vector3(cos(a) * 0.45, 0.25, sin(a) * 0.45), Vector3(cos(a + 0.9) * 0.45, 0.25, sin(a + 0.9) * 0.45), Vector3(cos(a) * 0.1, 1.5 - 0.18 * (k % 3), sin(a) * 0.1), Vector3(cos(a), 0.4, sin(a)).normalized(), flame, flame, flame)
	for k in 3:   # logs to sit on
		var a := TAU * k / 3.0 + 0.8
		var side := Vector3(-sin(a), 0, cos(a)) * 1.1
		var at := Vector3(cos(a) * 2.5, 0.28, sin(a) * 2.5)
		_limb(b, at - side, at + side, 0.3, 0.3, BARK, k)
	return b.mesh()
