class_name Props
extends Node3D
## Straw bales, loose tyres, snowmen and wooden fences. Cars knock them flying and they stay where they land until the next
## race. A snowman is four pieces that all go when one is touched, and a panel of fence as many as it has boards.

signal knocked(at: Vector3, strength: float, what: String)

const CELL := 4.0

var _items: Array = []     # {mm, idx, home, xf, vel, axis, spin, live, what, r, hit, floor, group (pieces that go together)}
var _grid := {}
var _moving: Array = []
var _panels: Array = []        # of fence: {parts, a, b (its two ends), y, down}
var _panel_grid := {}


const SQUARE := 56.0


func build(bales: Array, tyres: Array, snowmen: Array, mat: Material, loads := "straw", huts := [], fences := [], sets := []) -> void:
	_fences(fences, mat)
	_sets(sets, mat)
	var b := PaperKit.Builder.new(31)
	if loads == "crate":
		_crate(b)
	elif loads == "chair":
		Seaside.deckchair(b)
	elif loads != "straw":
		SmashKit.load(b, loads)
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
		elif loads != "straw" and loads != "crate":
			tints.append(SmashKit.TINTS[loads][i % SmashKit.TINTS[loads].size()])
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


## Furniture and stores: [kind, place, turn] each. What a kind is made of is in smash_kit.gd.
func _sets(all: Array, mat: Material) -> void:
	var kinds := {}
	for one: Array in all:
		if not kinds.has(one[0]):
			kinds[one[0]] = []
		kinds[one[0]].append(one)
	for kind: String in kinds:
		var list: Array = kinds[kind]
		var parts := SmashKit.parts(kind)
		var first := _items.size()
		for part: Array in parts:      # [mesh, where it is, how high its middle lies once it is down, colours]
			var homes: Array = []
			var floors: Array = []
			var tints: Array = []
			for n in list.size():
				homes.append(Transform3D(Basis(Vector3.UP, list[n][2]), list[n][1]) * (part[1] as Transform3D))
				floors.append((list[n][1] as Vector3).y + float(part[2]))
				tints.append(part[3][n % part[3].size()] if part.size() > 3 else Color.WHITE)
			_pool(part[0], mat, homes, tints, floors, "wood")
		if parts.size() > 1:
			for n in list.size():
				var group: Array = []
				for k in parts.size():
					group.append(_items[first + k * list.size() + n])
				for piece: Dictionary in group:
					piece.group = group


## Every panel is a handful of loose pieces. Only the first of them is looked for when a car comes by, until they lie about.
func _fences(panels: Array, mat: Material) -> void:
	var pools := {}      # style -> for each of its meshes [homes, tints, floors, [group, part]...]
	var groups: Array = []
	for p: Array in panels:
		var st := Fences.style(p[0])
		if not pools.has(p[0]):
			pools[p[0]] = (st.meshes as Array).map(func(_m): return [[], [], [], []])
		var base: Transform3D = p[1]
		var half := base.basis.z * Fences.LENGTH * 0.5
		var group := {"parts": [], "a": Vector2(base.origin.x - half.x, base.origin.z - half.z), "b": Vector2(base.origin.x + half.x, base.origin.z + half.z), "y": base.origin.y}
		groups.append(group)
		for part: Array in st.parts:
			var pool: Array = pools[p[0]][part[0]]
			var home := base * (part[1] as Transform3D)
			pool[0].append(home)
			pool[1].append((part[2] as Color).srgb_to_linear())
			pool[2].append(base.origin.y + half.y * (part[1] as Transform3D).origin.z / (Fences.LENGTH * 0.5) + float(part[3]))
			pool[3].append(group)
	for id: String in pools:
		var st := Fences.style(id)
		for k in st.meshes.size():
			var pool: Array = pools[id][k]
			var first := _items.size()
			if not pool[0].is_empty():
				_pool(st.meshes[k], mat, pool[0], pool[1], pool[2], "wood")
			for i in pool[0].size():
				var item := _items[first + i] as Dictionary
				item.panel = pool[3][i]
				item.r = 0.55
				pool[3][i].parts.append(item)
	for group: Dictionary in groups:
		for item: Dictionary in group.parts:
			(_grid[item.key] as Array).erase(item)
	_panels = groups
	_stand_panels()


func _stand_panels() -> void:
	for group: Dictionary in _panels:
		group.down = false
		var at: Vector2 = (group.a + group.b) * 0.5
		var key := Vector2i((at / CELL).floor())
		if not _panel_grid.has(key):
			_panel_grid[key] = []
		_panel_grid[key].append(group)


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
		node.visibility_range_end = 240.0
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
	_panel_grid.clear()
	_stand_panels()
	for item: Dictionary in _items:
		item.xf = item.home
		item.live = false
		item.hit = false
		item.erase("was")
		item.mm.set_instance_transform(item.idx, item.home)
		if not item.has("panel"):
			_file(item)


## A car ploughs through: whatever its body covers is thrown, and a bale takes some speed with it.
func collide(car: Car) -> void:
	var centre := _key(Vector3(car.pos.x, 0, car.pos.y))
	var f := car.fwd()
	var r := car.right_axis()
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for panel: Dictionary in (_panel_grid.get(centre + Vector2i(dx, dz), []) as Array).duplicate():
				if absf(panel.y - car.y) < 1.3 and car.speed() > 1.0 and _leans_on(car, panel, f, r):
					_smash(panel, car, centre + Vector2i(dx, dz))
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
				if not item.group.is_empty() and not item.hit:
					_burst(item, car, rel, speed)
					continue
				_launch(item, car.vel * 0.75 + rel.normalized() * speed * 0.3, speed)
				car.vel *= (0.86 if item.what == "straw" else 0.94) if not item.hit else 0.98
				item.hit = true


## Is any of this panel inside the car's body?
func _leans_on(car: Car, panel: Dictionary, f: Vector2, r: Vector2) -> bool:
	for k in 7:
		var rel: Vector2 = (panel.a as Vector2).lerp(panel.b, k / 6.0) - car.pos
		if absf(rel.dot(f)) < car.half_len + 0.08 and absf(rel.dot(r)) < car.half_wid + 0.08:
			return true
	return false


## A fence gives way: the boards nearest the car go furthest, and a post it did not touch is left standing askew.
func _smash(panel: Dictionary, car: Car, key: Vector2i) -> void:
	_panel_grid[key].erase(panel)
	panel.down = true
	var speed := car.speed()
	var way := car.vel.normalized()
	var line: Vector2 = (panel.b - panel.a).normalized()
	var out := Vector2(-line.y, line.x)
	if out.dot(car.vel) < 0.0:
		out = -out
	var told := false
	for part: Dictionary in panel.parts:
		var at := Vector2(part.xf.origin.x, part.xf.origin.z)
		var far := at.distance_to(car.pos + car.fwd() * car.half_len * 0.6)
		if far > 2.3 and part.xf.basis.y.y > 0.9 and at.distance_to(panel.a) < 0.4:      # a post out of reach
			var lean: Transform3D = part.home
			lean.basis = Basis(Vector3(out.y, 0, -out.x).normalized(), randf_range(0.12, 0.4)) * lean.basis
			part.xf = lean
			part.mm.set_instance_transform(part.idx, lean)
			continue
		var near := clampf(1.3 - far * 0.3, 0.25, 1.0)
		var v := (way * 0.55 + out * randf_range(0.1, 0.5) + line * randf_range(-0.2, 0.2)) * speed * near * randf_range(0.7, 1.15)
		part.live = true
		part.hit = true
		part.vel = Vector3(v.x, randf_range(1.5, 4.2) * (0.6 + 0.6 * near) + speed * 0.05, v.y)
		part.axis = Vector3(randf_range(-1, 1), randf_range(-0.8, 0.8), randf_range(-1, 1)).normalized()
		part.spin = randf_range(3.0, 11.0) * (0.5 + near)
		_moving.append(part)
		if not told:
			told = true
			knocked.emit(Vector3(car.pos.x, car.y + 0.4, car.pos.y) + Vector3(car.fwd().x, 0, car.fwd().y) * car.half_len, speed, "wood")
	car.vel *= 0.955


## A snowman goes to pieces: the snowballs tumble on ahead of the car, the hat goes highest.
func _burst(item: Dictionary, car: Car, rel: Vector2, speed: float) -> void:
	for k in item.group.size():
		var part: Dictionary = item.group[k]
		if part.live:
			continue
		var wide := Vector2.from_angle(randf() * TAU) * speed * randf_range(0.06, 0.2)
		_launch(part, car.vel * [0.55, 0.8, 0.95, 0.6][k % 4] + rel.normalized() * speed * 0.15 + wide, speed)
		part.vel.y += [0.0, 1.0, 2.5, 6.0][k % 4]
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
	if _grid.has(item.key):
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
		item.was = x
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
				if item.what == "wood":      # face down, whichever way it points
					var long := Vector3(x.basis.z.x, 0, x.basis.z.z) if absf(x.basis.z.y) < 0.8 else Vector3(x.basis.x.x, 0, x.basis.x.z)
					x.basis = Basis(Vector3.UP, atan2(long.x, long.z)) * Basis(Vector3.BACK, PI * 0.5)
				else:
					x.basis = Basis(Vector3.UP, x.basis.get_euler().y)
				x.origin.y = floor_y
		item.vel = v
		item.xf = x
		if not item.live:
			item.erase("was")
			item.mm.set_instance_transform(item.idx, x)
			_moving.remove_at(i)
			_file(item)


## Whatever is in the air is drawn between its last two steps, as the cars are.
func _process(_delta: float) -> void:
	var part := Engine.get_physics_interpolation_fraction()
	for item: Dictionary in _moving:
		if item.has("was"):
			item.mm.set_instance_transform(item.idx, (item.was as Transform3D).interpolate_with(item.xf, part))
