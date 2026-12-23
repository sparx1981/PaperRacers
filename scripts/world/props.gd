class_name Props
extends Node3D
## Straw bales, loose tyres and snowmen. Cars knock them flying and they stay where they land until the next
## race. A snowman is four pieces that all go when one is touched.

signal knocked(at: Vector3, strength: float, what: String)

const CELL := 4.0

var _items: Array = []     # {mm, idx, home, xf, vel, axis, spin, live, what, r, hit, floor, group (pieces that go together)}
var _grid := {}
var _moving: Array = []


const SQUARE := 56.0


func build(bales: Array, tyres: Array, snowmen: Array, mat: Material, loads := "straw", huts := []) -> void:
	var b := PaperKit.Builder.new(31)
	if loads == "crate":
		_crate(b)
	elif loads == "chair":
		Seaside.deckchair(b)
	else:
		_bale(b)
	var homes: Array = []
	var tints: Array = []
	for i in bales.size():
		var x: Transform3D = bales[i]
		if loads == "chair" and x.origin.y < -2.6:      # nobody sits in the sea
			continue
		x.origin.y += 0.36
		if loads == "chair":      # set out facing the race, no two quite alike
			x = Transform3D(x.basis * Basis(Vector3.UP, PI * 0.5 + 0.4 * sin(i * 2.3)), x.origin + Vector3(0, 0.02, 0))
		homes.append(x)
		if loads == "chair":
			tints.append(Seaside.BRIGHT[i % 6])
		elif loads == "crate":
			tints.append([Color("#c99a62"), Color("#b58350"), Color("#5f8fa3")][i % 3])
		else:
			tints.append(Color("#d9b552") if i % 2 == 0 else Color("#c9a043"))
	_pool(b.mesh(), mat, homes, tints, homes.map(func(x): return x.origin.y), loads)
	if not huts.is_empty():
		_huts(huts, mat)
	var t := PaperKit.Builder.new(32)
	_tyre(t, 0.66, 0.32)
	homes = []
	tints = []
	var floors: Array = []
	for e: Array in tyres:
		floors.append(e[2])
		homes.append(Transform3D(Basis(), e[0]))
		tints.append(e[1])
	_pool(t.mesh(), mat, homes, tints, floors, "tyre")
	if not snowmen.is_empty():
		_snowmen(snowmen, mat)


## A fish crate: slats on a frame, open at the top, with something silver in it.
func _crate(b: PaperKit.Builder) -> void:
	var was := b.skin
	b.skin = PaperKit.PLANKS
	b.box(Vector3(0, -0.1, 0), Vector3(0.8, 0.5, 1.9), Transform3D(), Color("#7c7468"))
	for y: float in [-0.22, 0.02, 0.26]:
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(side * 0.42, y, 0), Vector3(0.07, 0.18, 2.05), Transform3D(), Color("#ffffff"))
			b.box(Vector3(0, y, side * 1.0), Vector3(0.84, 0.18, 0.07), Transform3D(), Color("#ece6da"))
	for k in 7:
		var at := Vector3(0.22 * sin(k * 2.2), 0.2, -0.78 + k * 0.26)
		b.box(at, Vector3(0.5, 0.08, 0.16), Transform3D(Basis(Vector3.UP, sin(k * 1.7) * 0.7), Vector3.ZERO), Color("#dfe9ee") if k % 2 == 0 else Color("#b9cbd4"))
	b.skin = was


## A straw bale: a block bristling with stalks, pale and dark, tied with two loops of twine.
func _bale(b: PaperKit.Builder) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	b.box(Vector3.ZERO, Vector3(0.85, 0.72, 2.1), Transform3D(), Color("#d8d4cc"))
	var shades := [Color("#ffffff"), Color("#fff6d8"), Color("#b9ab8c"), Color("#94866a")]
	for i in 46:   # stalks lying on the top, running mostly along the bale
		var at := Vector3(rng.randf_range(-0.34, 0.34), 0.366 + rng.randf() * 0.012, rng.randf_range(-0.9, 0.9))
		var turn := Basis(Vector3.UP, rng.randf_range(-0.45, 0.45))
		var half := turn * Vector3(0, 0, rng.randf_range(0.14, 0.32))
		var wide := turn * Vector3(rng.randf_range(0.018, 0.034), 0, 0)
		b.quad(at - half - wide, at - half + wide, at + half + wide, at + half - wide, Vector3.UP, PaperKit.lin(shades[rng.randi() % 4]))
	for side: float in [-1.0, 1.0]:
		for i in 22:   # and along both flanks
			var at := Vector3(side * (0.428 + rng.randf() * 0.008), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.9, 0.9))
			var half := Vector3(0, rng.randf_range(-0.07, 0.07), rng.randf_range(0.14, 0.3))
			var wide := Vector3(0, 0.022, 0)
			b.quad(at - half - wide, at - half + wide, at + half + wide, at + half - wide, Vector3(side, 0, 0), PaperKit.lin(shades[rng.randi() % 4]))
	for i in 26:   # loose ends poking out of the two cut faces and the top edges
		var end := 1.0 if i % 2 == 0 else -1.0
		var at := Vector3(rng.randf_range(-0.38, 0.38), rng.randf_range(-0.26, 0.36), end * 1.04)
		var tip := at + Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.02, 0.1), end * rng.randf_range(0.1, 0.24))
		var wide := Vector3(0.03, 0, 0)
		b.quad(at - wide, at + wide, tip, tip, Vector3.UP, PaperKit.lin(shades[rng.randi() % 3]))
	for z: float in [-0.52, 0.52]:
		b.box(Vector3(0, 0.012, z), Vector3(0.885, 0.745, 0.055), Transform3D(), Color("#7d5a43"))


## Three snowballs and a hat, each its own batch. `at` holds [place, turn].
func _snowmen(at: Array, mat: Material) -> void:
	var white := [Color("#f6f9ff"), Color("#dfe8f5"), Color("#ecf2fb")]
	var coal := Color("#2a2a30")
	var base := PaperKit.Builder.new(41)
	_ball(base, 0.78, white, 3)
	var middle := PaperKit.Builder.new(42)
	_ball(middle, 0.56, white, 5)
	for y: float in [-0.18, 0.02, 0.22]:
		middle.box(Vector3(0, y, 0.55), Vector3(0.09, 0.09, 0.08), Transform3D(), coal)
	for side: float in [-1.0, 1.0]:   # twigs for arms, and the ends of a scarf
		var arm := Transform3D(Basis(Vector3.BACK, side * 0.5), Vector3(side * 0.85, 0.28, 0))
		middle.box(Vector3.ZERO, Vector3(0.95, 0.07, 0.07), arm, Color("#6b4527"))
		middle.box(Vector3(side * 0.38, 0.12, 0), Vector3(0.06, 0.26, 0.06), arm, Color("#6b4527"))
	middle.box(Vector3(0, 0.46, 0), Vector3(0.78, 0.16, 0.78), Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO), Color("#c4302b"))
	middle.box(Vector3(0.24, 0.22, 0.5), Vector3(0.17, 0.5, 0.07), Transform3D(), Color("#a82824"))
	var head := PaperKit.Builder.new(43)
	_ball(head, 0.40, white, 7)
	for side: float in [-1.0, 1.0]:
		head.box(Vector3(side * 0.14, 0.1, 0.37), Vector3(0.08, 0.1, 0.07), Transform3D(), coal)
	for k in 4:   # the carrot
		var a := TAU * k / 4.0
		var c := TAU * (k + 1) / 4.0
		var p := Vector3(cos(a) * 0.09, sin(a) * 0.09 - 0.02, 0.36)
		var q := Vector3(cos(c) * 0.09, sin(c) * 0.09 - 0.02, 0.36)
		var orange := PaperKit.lin(Color("#e8782a") if k % 2 == 0 else Color("#cf611c"))
		head.tri3(p, q, Vector3(0, -0.02, 0.88), Vector3(cos((a + c) * 0.5), sin((a + c) * 0.5), 0.2).normalized(), orange, orange, orange)
	var hat := PaperKit.Builder.new(44)
	for k in 8:
		var a := TAU * k / 8.0
		var c := TAU * (k + 1) / 8.0
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(c), 0, sin(c))
		var dark := PaperKit.lin(Color("#33343c") if k % 2 == 0 else Color("#26272e"))
		var up := Vector3(0, 0.48, 0)
		var out := (p + q).normalized()
		hat.quad(p * 0.3, q * 0.3, q * 0.33 + up, p * 0.33 + up, out, dark)
		hat.quad(p * 0.315 + up * 0.08, q * 0.315 + up * 0.08, q * 0.32 + up * 0.32, p * 0.32 + up * 0.32, out, PaperKit.lin(Color("#c4302b")))
		hat.tri3(up, p * 0.33 + up, q * 0.33 + up, Vector3.UP, dark, dark, dark)
		hat.quad(p * 0.3, q * 0.3, q * 0.52, p * 0.52, Vector3.UP, PaperKit.lin(Color("#3b3c45")))
	var first := _items.size()
	var parts := [[base, 0.62, 0.62], [middle, 1.62, 0.45], [head, 2.38, 0.32], [hat, 2.70, 0.06]]     # mesh, height, height at rest
	for part: Array in parts:
		var homes: Array = []
		var floors: Array = []
		for s: Array in at:
			var turn := Basis(Vector3.UP, s[1])
			homes.append(Transform3D(turn, s[0] + Vector3.UP * part[1]))
			floors.append(s[0].y + part[2])
		_pool((part[0] as PaperKit.Builder).mesh(), mat, homes, homes.map(func(_x): return Color.WHITE), floors, "snow")
	for i in at.size():
		var group: Array = []
		for k in 4:
			group.append(_items[first + k * at.size() + i])
		for piece: Dictionary in group:
			piece.group = group


## Beach huts, in bright colours: walls, roof and door, each its own batch. `at` holds [place, turn, number].
func _huts(at: Array, mat: Material) -> void:
	var first := _items.size()
	var parts := Seaside.hut_parts()
	for k in parts.size():
		var part: Array = parts[k]
		var homes: Array = []
		var floors: Array = []
		var tints: Array = []
		for h: Array in at:
			var turn := Basis(Vector3.UP, h[1])
			homes.append(Transform3D(turn, h[0] + turn * Vector3(0, part[1], part[3])))
			floors.append(h[0].y + part[2])
			tints.append(Seaside.BRIGHT[h[2] % 6] if k == 0 else Seaside.CREAM if k == 1 else Seaside.BRIGHT[(h[2] + 2) % 6])
		_pool(part[0], mat, homes, tints, floors, "hut")
	for i in at.size():
		var group: Array = []
		for k in parts.size():
			group.append(_items[first + k * at.size() + i])
		for piece: Dictionary in group:
			piece.r = 1.05
			piece.group = group


## A lumpy ball folded from flat faces.
func _ball(b: PaperKit.Builder, r: float, cols: Array, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var rings: Array = []
	for j in 5:
		var up := cos(PI * j / 4.0)
		var ring: Array = []
		for k in 8:
			var a := TAU * (k + 0.5 * (j % 2)) / 8.0
			ring.append(Vector3(cos(a) * sin(PI * j / 4.0), up * 0.94, sin(a) * sin(PI * j / 4.0)) * r * (rng.randf_range(0.94, 1.05) if j in [1, 2, 3] else 1.0))
		rings.append(ring)
	for j in 4:
		for k in 8:
			var n := (k + 1) % 8
			for f: Array in [[rings[j][k], rings[j][n], rings[j + 1][k]], [rings[j][n], rings[j + 1][n], rings[j + 1][k]]]:
				var out: Vector3 = (f[0] + f[1] + f[2]).normalized()
				var c := PaperKit.lin(cols[rng.randi() % cols.size()])
				b.tri3(f[0], f[1], f[2], out, c, c, c)


func _tyre(b: PaperKit.Builder, r: float, h: float) -> void:
	var seg := 12
	var up := Vector3(0, h, 0)
	var base := Vector3(0, 0, 0)
	for k in seg:
		var a := TAU * k / seg
		var d := TAU * (k + 1) / seg
		var pa := base + Vector3(cos(a), 0, sin(a)) * r
		var pd := base + Vector3(cos(d), 0, sin(d)) * r
		b.quad(pa, pd, pd + up, pa + up, Vector3(cos((a + d) * 0.5), 0, sin((a + d) * 0.5)), PaperKit.lin(Color("#cccccc" if k % 2 == 0 else "#9a9a9a")))   # tread blocks
		b.quad(up, pa * 1.0 + up, pd + up, pd + up, Vector3.UP, PaperKit.lin(Color("#ffffff")))
		b.quad(up + Vector3.UP * 0.01, pa * 0.42 + up + Vector3.UP * 0.01, pd * 0.42 + up + Vector3.UP * 0.01, pd * 0.42 + up + Vector3.UP * 0.01, Vector3.UP, PaperKit.lin(Color("#222222")))


func _pool(mesh: Mesh, mat: Material, homes: Array, tints: Array, floors: Array, what: String) -> void:
	# In squares, so only what is near is drawn, and only that throws a shadow.
	var squares := {}
	for i in homes.size():
		var key := Vector2i((Vector2(homes[i].origin.x, homes[i].origin.z) / SQUARE).floor())
		if not squares.has(key):
			squares[key] = []
		squares[key].append(i)
	var where: Array = []
	where.resize(homes.size())
	for key: Vector2i in squares:
		var list: Array = squares[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		var low := INF
		var high := -INF
		for k in list.size():
			var i: int = list[k]
			mm.set_instance_transform(k, homes[i])
			mm.set_instance_color(k, tints[i])
			where[i] = [mm, k]
			low = minf(low, homes[i].origin.y)
			high = maxf(high, homes[i].origin.y)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.custom_aabb = AABB(Vector3(key.x * SQUARE - 16.0, low - 14.0, key.y * SQUARE - 16.0), Vector3(SQUARE + 32.0, high - low + 30.0, SQUARE + 32.0))      # room to be thrown about in
		add_child(node)
	for i in homes.size():
		var x: Transform3D = homes[i]
		var item := {"mm": where[i][0], "idx": where[i][1], "home": x, "xf": x, "vel": Vector3.ZERO, "axis": Vector3.UP, "spin": 0.0, "live": false, "what": what, "r": 0.8 if what == "straw" else 0.65, "hit": false, "floor": floors[i], "group": []}
		_items.append(item)
		_file(item)


func _key(p: Vector3) -> Vector2i:
	return Vector2i((Vector2(p.x, p.z) / CELL).floor())


func _file(item: Dictionary) -> void:
	var k := _key(item.xf.origin)
	item["key"] = k
	if not _grid.has(k):
		_grid[k] = []
	_grid[k].append(item)


func reset() -> void:
	_grid.clear()
	_moving.clear()
	for item: Dictionary in _items:
		item.xf = item.home
		item.live = false
		item.hit = false
		item.mm.set_instance_transform(item.idx, item.home)
		_file(item)


## A car ploughs through: whatever its body covers is thrown, and a bale takes some speed with it.
func collide(car: Car) -> void:
	var centre := _key(Vector3(car.pos.x, 0, car.pos.y))
	var f := car.fwd()
	var r := car.right_axis()
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var cell: Array = _grid.get(centre + Vector2i(dx, dz), [])
			for item: Dictionary in cell.duplicate():
				var at: Vector3 = item.xf.origin
				if item.live or absf(at.y - car.y - 0.5) > (1.1 if item.group.is_empty() or item.hit else 2.4):
					continue
				var rel := Vector2(at.x, at.z) - car.pos
				if absf(rel.dot(f)) > car.half_len + item.r or absf(rel.dot(r)) > car.half_wid + item.r:
					continue
				var speed := car.speed()
				if speed < 2.0:
					continue
				if item.what in ["snow", "hut"] and not item.hit:
					_burst(item, car, rel, speed)
					continue
				_launch(item, car.vel * 0.75 + rel.normalized() * speed * 0.3, speed)
				car.vel *= (0.86 if item.what == "straw" else 0.94) if not item.hit else 0.98
				item.hit = true


## A snowman goes to pieces: the snowballs tumble on ahead of the car, the hat goes highest.
func _burst(item: Dictionary, car: Car, rel: Vector2, speed: float) -> void:
	for k in item.group.size():
		var part: Dictionary = item.group[k]
		if part.live:
			continue
		var wide := Vector2.from_angle(randf() * TAU) * speed * randf_range(0.06, 0.2)
		_launch(part, car.vel * [0.55, 0.8, 0.95, 0.6][k] + rel.normalized() * speed * 0.15 + wide, speed)
		part.vel.y += [0.0, 1.0, 2.5, 6.0][k]
		part.hit = true
	car.vel *= 0.95


## A hard knock into a tyre wall sends the nearest tyres back over the road.
func blast(at: Vector2, toward_road: Vector2, strength: float) -> void:
	var count := 1 + int(strength > 5.0) + int(strength > 9.0) + int(strength > 14.0)
	var centre := _key(Vector3(at.x, 0, at.y))
	var near: Array = []
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for item: Dictionary in _grid.get(centre + Vector2i(dx, dz), []):
				if item.what == "tyre" and not item.live and not item.hit and Vector2(item.xf.origin.x, item.xf.origin.z).distance_to(at) < 3.0:
					near.append(item)
	near.sort_custom(func(a, b): return a.xf.origin.y > b.xf.origin.y)
	for item: Dictionary in near.slice(0, count * 2):
		var side := Vector2(-toward_road.y, toward_road.x)
		var dir := (toward_road + side * randf_range(-0.45, 0.45)).normalized()
		item.hit = true
		_launch(item, dir * (3.2 + strength * 0.6), strength)


func _launch(item: Dictionary, v: Vector2, strength: float) -> void:
	_grid[item.key].erase(item)
	item.live = true
	item.vel = Vector3(v.x, randf_range(2.5, 4.0) + strength * 0.08, v.y)
	item.axis = Vector3(randf_range(-1, 1), randf_range(-0.2, 0.2), randf_range(-1, 1)).normalized()
	item.spin = randf_range(4.0, 9.0)
	_moving.append(item)
	knocked.emit(item.xf.origin, strength, item.what)


func step(dt: float) -> void:
	for i in range(_moving.size() - 1, -1, -1):
		var item: Dictionary = _moving[i]
		var v: Vector3 = item.vel
		v.y -= 22.0 * dt
		var x: Transform3D = item.xf
		x.origin += v * dt
		x.basis = Basis(item.axis, item.spin * dt) * x.basis
		var floor_y: float = item.floor
		if x.origin.y < floor_y and v.y < 0.0:
			x.origin.y = floor_y
			v = Vector3(v.x * 0.55, -v.y * 0.3, v.z * 0.55)
			item.spin *= 0.5
			if Vector2(v.x, v.z).length() < 0.8 and v.y < 1.5:
				item.live = false
				# Come to rest lying flat.
				x.basis = Basis(Vector3.UP, x.basis.get_euler().y)
				x.origin.y = floor_y
		item.vel = v
		item.xf = x
		item.mm.set_instance_transform(item.idx, x)
		if not item.live:
			_moving.remove_at(i)
			_file(item)
