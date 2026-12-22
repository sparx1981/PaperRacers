class_name Props
extends Node3D
## Straw bales and loose tyres. Cars knock them flying and they stay where they land until the next race.

signal knocked(at: Vector3, strength: float, straw: bool)

const CELL := 4.0

var _items: Array = []     # {mm, idx, home, xf, vel, axis, spin, live, straw, r, hit}
var _grid := {}
var _moving: Array = []


func build(bales: Array, tyres: Array, mat: Material) -> void:
	var b := PaperKit.Builder.new(31)
	b.box(Vector3.ZERO, Vector3(0.85, 0.72, 2.1), Transform3D(), Color("#ffffff"))
	b.box(Vector3(0, 0.01, 0), Vector3(0.89, 0.74, 0.16), Transform3D(), Color("#8c6a50"))
	var homes: Array = []
	var tints: Array = []
	for i in bales.size():
		var x: Transform3D = bales[i]
		x.origin.y += 0.36
		homes.append(x)
		tints.append(Color("#d9b552") if i % 2 == 0 else Color("#c9a043"))
	_pool(b.mesh(), mat, homes, tints, homes.map(func(x): return x.origin.y), true)
	var t := PaperKit.Builder.new(32)
	_tyre(t, 0.66, 0.32)
	homes = []
	tints = []
	var floors: Array = []
	for e: Array in tyres:
		floors.append(e[2])
		homes.append(Transform3D(Basis(), e[0]))
		tints.append(e[1])
	_pool(t.mesh(), mat, homes, tints, floors, false)


func _tyre(b: PaperKit.Builder, r: float, h: float) -> void:
	var seg := 8
	var up := Vector3(0, h, 0)
	var base := Vector3(0, 0, 0)
	for k in seg:
		var a := TAU * k / seg
		var d := TAU * (k + 1) / seg
		var pa := base + Vector3(cos(a), 0, sin(a)) * r
		var pd := base + Vector3(cos(d), 0, sin(d)) * r
		b.quad(pa, pd, pd + up, pa + up, Vector3(cos((a + d) * 0.5), 0, sin((a + d) * 0.5)), PaperKit.lin(Color("#cccccc")))
		b.quad(up, pa * 1.0 + up, pd + up, pd + up, Vector3.UP, PaperKit.lin(Color("#ffffff")))
		b.quad(up + Vector3.UP * 0.01, pa * 0.42 + up + Vector3.UP * 0.01, pd * 0.42 + up + Vector3.UP * 0.01, pd * 0.42 + up + Vector3.UP * 0.01, Vector3.UP, PaperKit.lin(Color("#222222")))


func _pool(mesh: Mesh, mat: Material, homes: Array, tints: Array, floors: Array, straw: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = homes.size()
	for i in homes.size():
		var x: Transform3D = homes[i]
		mm.set_instance_transform(i, x)
		mm.set_instance_color(i, tints[i])
		var item := {"mm": mm, "idx": i, "home": x, "xf": x, "vel": Vector3.ZERO, "axis": Vector3.UP, "spin": 0.0, "live": false, "straw": straw, "r": 0.8 if straw else 0.65, "hit": false, "floor": floors[i]}
		_items.append(item)
		_file(item)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-250, -10, -250), Vector3(600, 40, 600))
	add_child(node)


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
				if item.live or absf(at.y - car.y - 0.5) > 1.1:
					continue
				var rel := Vector2(at.x, at.z) - car.pos
				if absf(rel.dot(f)) > car.half_len + item.r or absf(rel.dot(r)) > car.half_wid + item.r:
					continue
				var speed := car.speed()
				if speed < 2.0:
					continue
				_launch(item, car.vel * 0.75 + rel.normalized() * speed * 0.3, speed)
				car.vel *= (0.86 if item.straw else 0.94) if not item.hit else 0.98
				item.hit = true


## A hard knock into a tyre wall sends the nearest tyres back over the road.
func blast(at: Vector2, toward_road: Vector2, strength: float) -> void:
	var count := 1 + int(strength > 5.0) + int(strength > 9.0) + int(strength > 14.0)
	var centre := _key(Vector3(at.x, 0, at.y))
	var near: Array = []
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for item: Dictionary in _grid.get(centre + Vector2i(dx, dz), []):
				if not item.straw and not item.live and not item.hit and Vector2(item.xf.origin.x, item.xf.origin.z).distance_to(at) < 3.0:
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
	knocked.emit(item.xf.origin, strength, item.straw)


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
