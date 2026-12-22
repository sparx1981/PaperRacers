class_name Dressing
extends RefCounted
## Everything flat or fixed around the circuit: water and shoreline, layered paper ground, leaves and grass,
## and tyre stacks on the outside of the bends. Built once into a few batched meshes.

const CELL := 1.6
const CHUNK := 48.0

var _root: Node3D
var _track: Track
var _paper: Material
var _lake: Lake


func build(root: Node3D, track: Track, paper: Material, lake: Lake) -> void:
	_root = root
	_track = track
	_paper = paper
	_lake = lake
	_water()
	_patches()
	_litter()
	_tyres()


func _add(b: PaperKit.Builder, mat: Material, shadows: bool) -> void:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(m)


func _poly(b: PaperKit.Builder, pts: Array, y: float, col: Color) -> void:
	var c := PaperKit.lin(col)
	var a := Vector3(pts[0].x, y, pts[0].y)
	for i in range(1, pts.size() - 1):
		var p := Vector3(pts[i].x, y, pts[i].y)
		var q := Vector3(pts[i + 1].x, y, pts[i + 1].y)
		b.quad(a, p, q, q, Vector3.UP, c)


## The part of a grid cell where the field is at least `level` (marching squares).
func _clip(corners: Array, values: Array, level: float) -> Array:
	var out: Array = []
	for i in 4:
		var j := (i + 1) % 4
		var a: float = values[i] - level
		var b: float = values[j] - level
		if a >= 0.0:
			out.append(corners[i])
		if (a >= 0.0) != (b >= 0.0):
			out.append((corners[i] as Vector2).lerp(corners[j], a / (a - b)))
	return out


func _water() -> void:
	var shore := PaperKit.Builder.new(21)
	var water := PaperKit.Builder.new(22)
	var lo := Vector2(-70, -52)
	var nx := int(245.0 / CELL)
	var nz := int(230.0 / CELL)
	var field: Array = []
	for i in nx + 1:
		var row := PackedFloat32Array()
		for j in nz + 1:
			row.append(_lake.field(lo + Vector2(i, j) * CELL))
		field.append(row)
	for i in nx:
		for j in nz:
			var v := [field[i][j], field[i + 1][j], field[i + 1][j + 1], field[i][j + 1]]
			if maxf(maxf(v[0], v[1]), maxf(v[2], v[3])) < -1.3:
				continue
			var o := lo + Vector2(i, j) * CELL
			var c := [o, o + Vector2(CELL, 0), o + Vector2(CELL, CELL), o + Vector2(0, CELL)]
			# Stacked card: a tan beach, a pale lip of foam, then shallow and deep water.
			for band: Array in [[-1.3, -0.026, Color("#c9a86a"), false], [-0.45, -0.021, Color("#e9ddb8"), false],
					[0.0, -0.016, Color("#4fb4b0"), true], [1.6, -0.011, Color("#2f8c9c"), true], [3.6, -0.006, Color("#256f88"), true]]:
				var poly := _clip(c, v, band[0])
				if poly.size() >= 3:
					_poly(water if band[3] else shore, poly, band[1], band[2])
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/water.gdshader")
	_add(shore, _paper, false)
	_add(water, wm, false)


func _dry(p: Vector2, margin: float) -> bool:
	return _lake.field(p) < -1.4 and _track.clearance(p) > Track.WIDTH * 0.5 + margin


## Big torn-paper patches on the ground, each with a darker edge peeking out below it.
func _patches() -> void:
	var b := PaperKit.Builder.new(23)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var cols := [Color("#7f9a3a"), Color("#93a445"), Color("#b39a3e"), Color("#c4883a"), Color("#6f8c35"), Color("#a9652f")]
	var placed := 0
	var guard := 0
	while placed < 520 and guard < 5000:
		guard += 1
		var p := Vector2(rng.randf_range(-70, 172), rng.randf_range(-50, 176))
		var r := rng.randf_range(2.0, 5.5)
		if not _dry(p, r * 1.15 + 0.6):
			continue
		var ring: Array = []
		var seg := 11
		for k in seg:
			ring.append(p + Vector2.from_angle(TAU * k / seg) * r * rng.randf_range(0.65, 1.15))
		var col: Color = cols[rng.randi() % cols.size()]
		var lift := -0.0395 + placed * 0.000012
		_poly(b, ring.map(func(q): return q + Vector2(0.28, 0.34)), lift - 0.000005, col.darkened(0.3))
		_poly(b, ring, lift, col)
		placed += 1
	_add(b, _paper, false)


## Fallen leaves and grass blades, batched by square so only those in view are drawn.
func _litter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var leaves := [Color("#c8502f"), Color("#e0902f"), Color("#e7c23c"), Color("#a9302a"), Color("#d96b25")]
	var greens := [Color("#4f7a2c"), Color("#6c9436"), Color("#94a83c"), Color("#b58f34")]
	var chunks := {}
	var placed := 0
	while placed < 16000:
		var p := Vector2(rng.randf_range(-70, 172), rng.randf_range(-50, 176))
		if not _dry(p, 0.8):
			continue
		placed += 1
		var key := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
		if not chunks.has(key):
			chunks[key] = PaperKit.Builder.new(24)
		var b: PaperKit.Builder = chunks[key]
		var u := Vector2.from_angle(rng.randf() * TAU)
		if placed % 3 != 0:   # a leaf lying flat
			var l := u * rng.randf_range(0.18, 0.42)
			var w := l.orthogonal() * 0.55
			_poly(b, [p - l, p - w, p + l, p + w], -0.019 + rng.randf() * 0.004, leaves[rng.randi() % leaves.size()])
		else:                 # a tuft of three folded blades
			var col := PaperKit.lin(greens[rng.randi() % greens.size()])
			for k in 3:
				var d := u.rotated(k * 2.1)
				var w := d.orthogonal() * 0.09
				var tip := Vector3(p.x + d.x * 0.28, rng.randf_range(0.25, 0.55), p.y + d.y * 0.28)
				var a := Vector3(p.x - w.x, -0.04, p.y - w.y)
				var c := Vector3(p.x + w.x, -0.04, p.y + w.y)
				var n := Vector3(d.x * 0.4, 0.9, d.y * 0.4).normalized()
				b.quad(a, c, tip, tip, n, col)
				b.quad(c, a, tip, tip, n, col)
	for key in chunks:
		_add(chunks[key], _paper, false)


## Stacks of tyres just behind the wall on the outside of each tight bend.
func _tyres() -> void:
	var b := PaperKit.Builder.new(26)
	var last := Vector2.INF
	var s := 0.0
	while s < _track.length:
		var i := _track.index_at(s)
		var k := _track.curvature(i)
		s += 1.6
		if absf(k) < 0.05 or _track.in_gap(s):
			continue
		var side := -signf(k)   # nrm points left; the outside of a left bend is on the right
		var p: Vector2 = _track.pts[i] + _track.nrm[i] * side * (Track.WIDTH * 0.5 + 1.25)
		if p.distance_to(last) < 1.35 or _track.clearance(p) < Track.WIDTH * 0.5 + 0.9 or _lake.field(p) > -0.5:
			continue
		last = p
		var top := Color("#c4302b") if int(s / 3.2) % 2 == 0 else Color("#f4ede0")
		for tier in 3:
			var col: Color = top if tier == 2 else Color("#2b2829")
			_drum(b, Vector3(p.x, _track.elev[i] * 0.0 + tier * 0.34, p.y), 0.62, 0.32, col)
		_drum(b, Vector3(p.x, 1.02, p.y), 0.27, 0.02, Color("#17161a"))
	_add(b, _paper, true)


func _drum(b: PaperKit.Builder, at: Vector3, r: float, h: float, col: Color) -> void:
	var c := PaperKit.lin(col)
	var side := PaperKit.lin(col.darkened(0.18))
	var seg := 9
	var mid := at + Vector3(0, h, 0)
	for k in seg:
		var a := TAU * k / seg
		var d := TAU * (k + 1) / seg
		var pa := at + Vector3(cos(a), 0, sin(a)) * r
		var pd := at + Vector3(cos(d), 0, sin(d)) * r
		var up := Vector3(0, h, 0)
		b.quad(pa, pd, pd + up, pa + up, Vector3(cos((a + d) * 0.5), 0, sin((a + d) * 0.5)), side)
		b.quad(mid, pa + up, pd + up, pd + up, Vector3.UP, c)
