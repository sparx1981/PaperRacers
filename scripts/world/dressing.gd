class_name Dressing
extends RefCounted
## The flat things around the circuit: water and shoreline, layered paper ground, leaves and grass.
## Built once into a few batched meshes.

const CELL := 1.6
const CHUNK := 48.0
const SHEET := 80.0      # the big flat things are cut into squares this wide, so only those in view are drawn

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
		b.tri3(a, p, q, Vector3.UP, c, c, c)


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


const BANDS := [[-1.3, -0.026, Color("#c9a86a"), false], [-0.45, -0.021, Color("#e9ddb8"), false],
	[0.0, -0.016, Color("#4fb4b0"), true], [1.6, -0.011, Color("#2f8c9c"), true], [3.6, -0.006, Color("#256f88"), true]]


## The builder for the square of land that p is in.
func _square(all: Dictionary, p: Vector2) -> PaperKit.Builder:
	var key := Vector2i((p / SHEET).floor())
	if not all.has(key):
		all[key] = PaperKit.Builder.new(23)
	return all[key]


func _water() -> void:
	var shore := {}
	var water := {}
	var area := _track.bounds.grow(90.0)
	var lo := area.position
	var nx := int(area.size.x / CELL)
	var nz := int(area.size.y / CELL)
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
			var low := minf(minf(v[0], v[1]), minf(v[2], v[3]))
			for k in BANDS.size():
				var band: Array = BANDS[k]
				if k < BANDS.size() - 1 and low >= float(BANDS[k + 1][0]):      # the next sheet covers all of it
					continue
				var poly := _clip(c, v, band[0])
				if poly.size() >= 3:
					_poly(_square(water if band[3] else shore, o), poly, band[1], band[2])
	var wm := (_root as World).sea(0.0, Vector2.ZERO, func(p: Vector2) -> float: return -maxf(_lake.field(p), -1.0) * 0.42)
	for b: PaperKit.Builder in shore.values():
		_add(b, _paper, false)
	for b: PaperKit.Builder in water.values():
		_add(b, wm, false)


func _dry(p: Vector2, margin: float) -> bool:
	return _lake.field(p) < -1.4 and _track.clearance(p) > Track.WIDTH * 0.5 + margin


## Big torn-paper patches on the ground, each with a darker edge peeking out below it.
func _patches() -> void:
	var all := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var cols := [Color("#7f9a3a"), Color("#93a445"), Color("#b39a3e"), Color("#c4883a"), Color("#6f8c35"), Color("#a9652f")]
	var placed := 0
	var guard := 0
	var laid: Array = []   # [centre, reach, layer]
	var area := _track.bounds.grow(95.0)
	while placed < 1100 and guard < 9000:
		guard += 1
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		var r := rng.randf_range(2.0, 5.5)
		if not _dry(p, r * 1.15 + 0.6):
			continue
		var ring: Array = []
		var seg := 11
		for k in seg:
			ring.append(p + Vector2.from_angle(TAU * k / seg) * r * rng.randf_range(0.65, 1.15))
		var col: Color = cols[rng.randi() % cols.size()]
		var reach := r * 1.15 + 0.45
		var used := {}
		for other: Array in laid:
			if p.distance_to(other[0]) < reach + float(other[1]):
				used[other[2]] = true
		var layer := 0
		while used.has(layer):
			layer += 1
		if layer > 7:
			continue
		laid.append([p, reach, layer])
		var lift := -0.105 + layer * 0.009
		var b := _square(all, p)
		_poly(b, ring.map(func(q): return q + Vector2(0.28, 0.34)), lift - 0.0045, col.darkened(0.3))
		_poly(b, ring, lift, col)
		placed += 1
	for b: PaperKit.Builder in all.values():
		_add(b, (_root as World).card_ground if _root is World else _paper, false)


## Fallen leaves and grass blades, batched by square so only those in view are drawn.
func _litter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var leaves := [Color("#c8502f"), Color("#e0902f"), Color("#e7c23c"), Color("#a9302a"), Color("#d96b25")]
	var greens := [Color("#4f7a2c"), Color("#6c9436"), Color("#94a83c"), Color("#b58f34")]
	var chunks := {}
	var placed := 0
	var area := _track.bounds.grow(80.0)
	while placed < 22000:
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		# Thinner far from the road, where it is seen less.
		if not _dry(p, 0.8) or (_track.clearance(p) > 28.0 and rng.randf() > 0.4):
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
