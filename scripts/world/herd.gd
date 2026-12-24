class_name Herd
extends Node3D
## Animals: a few of a kind that keep together. They graze, look up when the cars come, stroll to better grass, bolt if
## anything gets too near, or gallop round a loop beside the road. All of one herd is drawn in one go.

## What lives where: [kind, how many, what they do, coat]. Coats are a tint, its alpha 1 as it is, 0 bleached white.
const LIVES := {
	"lake": [["stag", 4, "graze"], ["rabbit", 6, "graze"], ["fox", 1, "roam"], ["stag", 3, "graze"], ["rabbit", 5, "graze"], ["bear", 1, "roam"]],
	"mountain": [["goat", 5, "graze"], ["fox", 2, "roam", "white"], ["stag", 4, "graze"], ["rabbit", 5, "graze", "white"], ["bear", 1, "roam"]],
	"canyon": [["horse", 6, "run"], ["rabbit", 5, "graze"], ["goat", 5, "graze", "sand"], ["horse", 4, "graze", "sand"]],
	"forest": [["bear", 2, "roam"], ["stag", 4, "graze"], ["fox", 2, "roam"], ["rabbit", 6, "graze"], ["stag", 3, "graze"], ["rabbit", 4, "graze"]],
	"beach": [["flamingo", 9, "graze"], ["horse", 4, "run"], ["flamingo", 6, "graze"]],
	"hill": [["sheep", 8, "graze"], ["cow", 4, "graze", "ginger"], ["sheep", 6, "graze"], ["stag", 5, "graze"], ["rabbit", 5, "graze"], ["sheep", 6, "graze"]],
	"greek": [["goat", 7, "graze"], ["horse", 3, "graze", "donkey"], ["goat", 5, "graze", "sand"], ["rabbit", 4, "graze"]],
	"lakes": [["cow", 6, "graze"], ["horse", 5, "run"], ["cow", 5, "graze", "ginger"], ["pig", 5, "graze"], ["rabbit", 5, "graze"], ["sheep", 5, "graze"]],
	"mud": [["pig", 7, "graze"], ["pig", 5, "graze"]],
	"jungle": [["gorilla", 3, "roam"], ["chimp", 6, "graze"], ["pig", 4, "roam", "boar"], ["gorilla", 2, "roam"], ["chimp", 5, "graze"]],
	"volcano": [["goat", 5, "graze", "ash"], ["goat", 4, "graze", "ash"]],
	"blossom": [["stag", 5, "graze"], ["flamingo", 6, "graze", "white"], ["fox", 1, "roam"], ["rabbit", 6, "graze"], ["flamingo", 5, "graze", "white"]],
	"aurora": [["bear", 2, "roam", "white"], ["stag", 7, "run", "ash"], ["fox", 2, "roam", "white"], ["rabbit", 5, "graze", "white"], ["stag", 5, "graze", "ash"], ["stag", 4, "graze", "ash"]],
	"quarry": [["goat", 5, "graze", "sand"], ["rabbit", 4, "graze"]],
	"airfield": [["rabbit", 8, "graze"], ["sheep", 7, "graze"], ["fox", 1, "roam"], ["cow", 5, "graze"]],
	"city": [["cow", 5, "graze"], ["horse", 3, "graze"]],
	"west": [["horse", 4, "graze"], ["cow", 6, "graze", "ginger"], ["horse", 3, "graze", "sand"], ["goat", 4, "graze", "sand"], ["rabbit", 5, "graze"]],
	"safari": [["giraffe", 4, "graze"], ["elephant", 4, "roam"], ["zebra", 7, "graze"], ["lion", 4, "roam"], ["stag", 7, "graze", "sand"], ["giraffe", 3, "graze"], ["elephant", 3, "roam"], ["zebra", 6, "graze"], ["pig", 5, "roam", "boar"]],
	"polar": [["penguin", 12, "graze"], ["seal", 6, "graze"], ["penguin", 10, "graze"], ["bear", 2, "roam", "white"], ["seal", 5, "graze"], ["penguin", 9, "graze"], ["fox", 2, "roam", "white"]],
	"pyramid": [["camel", 5, "graze"], ["goat", 6, "graze", "sand"], ["camel", 4, "graze"], ["horse", 3, "graze", "donkey"]]}
const COATS := {"white": Color(1.0, 1.0, 1.0, 0.12), "sand": Color(1.15, 0.98, 0.78, 0.75), "ginger": Color(0.95, 0.52, 0.26, 0.80), "donkey": Color(0.8, 0.85, 0.95, 0.35), "boar": Color(0.42, 0.30, 0.24, 1.0), "ash": Color(0.78, 0.74, 0.72, 0.62)}
## Room it needs, how near is too near, its walk and its run (metres a second), hops to a metre (where it has no legs), how far the neck turns to eat.
const WAYS := {"cow": [1.5, 9.0, 0.8, 5.0, 1.9, 1.35], "horse": [1.5, 13.0, 1.4, 11.0, 1.25, 1.5], "sheep": [0.95, 13.0, 0.8, 6.0, 2.8, 1.1], "goat": [0.95, 13.0, 1.0, 7.0, 2.7, 1.2],
	"rabbit": [0.5, 19.0, 1.6, 8.0, 3.0, 0.5], "fox": [0.9, 20.0, 1.5, 9.5, 2.8, 0.9], "bear": [1.5, 11.0, 1.0, 6.5, 1.9, 0.7], "stag": [1.2, 18.0, 1.2, 11.0, 1.7, 1.55],
	"gorilla": [1.2, 10.0, 0.9, 6.0, 2.0, 0.5], "chimp": [0.9, 12.0, 1.2, 6.0, 2.6, 0.35], "flamingo": [0.8, 14.0, 0.5, 4.0, 2.4, 1.7], "pig": [0.9, 11.0, 0.9, 6.5, 2.8, 0.75],
	"elephant": [2.6, 10.0, 0.9, 6.0, 1.2, 0.5], "giraffe": [1.8, 12.0, 1.1, 9.0, 1.1, 0.75], "zebra": [1.4, 14.0, 1.2, 11.0, 1.4, 1.4], "lion": [1.4, 9.0, 0.9, 9.0, 1.9, 0.7],
	"camel": [1.7, 9.0, 0.9, 7.0, 1.3, 1.2], "hippo": [1.9, 8.0, 0.6, 4.0, 1.9, 0.6], "crocodile": [1.6, 0.0, 0.5, 4.0, 2.2, 0.3], "penguin": [0.6, 11.0, 0.7, 2.6, 3.4, 0.4], "seal": [1.0, 9.0, 0.5, 2.0, 2.2, 0.5],
	"whale": [0.0, 0.0, 0.0, 0.0, 0.0, 0.6], "swan": [0.0, 0.0, 0.0, 0.0, 0.0, 1.9], "dolphin": [0.0, 0.0, 0.0, 0.0, 0.0, 1.0]}
## Larger than life, so that they read from the height of the camera.
const BIG := {"rabbit": 2.1, "flamingo": 1.75, "chimp": 1.6, "fox": 1.6, "goat": 1.5, "sheep": 1.5, "pig": 1.5, "penguin": 1.7, "seal": 1.5, "lion": 1.5, "giraffe": 1.3, "elephant": 1.2, "whale": 1.6}
const HOPS := ["rabbit", "chimp", "seal"]      # no legs of their own to move: they go by leaps
const REACH := 105.0
const AWAY := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -50, 0))

static var _skins := {}

var kind := ""
var _all: Array = []       # {p, yaw, aim, wait, pace, beat, graze, own, size}
var _many: MultiMesh
var _home := Vector2.ZERO
var _range := 6.0
var _how := "graze"
var _ground: Callable
var _free: Callable        # may an animal stand here?
var _curve: Curve2D
var _long := 0.0
var _at := 0.0
var _rng := RandomNumberGenerator.new()
var _set := false


## New materials for a new level; each joins `materials`, so rain, night and lamps reach it.
static func skin(what: String, materials: Array) -> ShaderMaterial:
	if not _skins.has(what) or not materials.has(_skins[what]):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/beast.gdshader")
		m.set_shader_parameter("how", mesh_of(what).get_meta("how"))
		m.set_shader_parameter("hips", mesh_of(what).get_meta("hips"))
		m.set_shader_parameter("nod", WAYS[what][5])
		_skins[what] = m
		materials.append(m)
	return _skins[what]


static func mesh_of(what: String) -> Mesh:
	return load("res://assets/models/beasts/%s.res" % what)


static func big(what: String) -> float:
	return BIG.get(what, 1.4)


## How far round its stride an animal gets in a metre: long legs take fewer steps, and the feet stay where they are put.
static func stride(what: String, size: float, fast: bool) -> float:
	if what in HOPS:
		return WAYS[what][4] / size * (0.62 if fast else 1.0)
	var leg: Vector4 = mesh_of(what).get_meta("how")
	return (1.4 if fast else 3.85) / (maxf(leg.x, 0.3) * size)


static func tint(coat: String) -> Color:
	return COATS.get(coat, Color.WHITE)


## A few animals somebody else moves: a team in harness, a swan, a dolphin. Then pose() each of them.
static func still(what: String, count: int, coat: String, skin_of: Material, room := 6.0) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh_of(what)
	many.instance_count = count
	for k in count:
		many.set_instance_transform(k, AWAY)      # out of sight until it is given a place, or it would stand at the start line
		many.set_instance_color(k, tint(coat))
		many.set_instance_custom_data(k, Color(0, 0, 0, k * 0.37))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = skin_of
	node.custom_aabb = AABB(Vector3(-room, -3.0, -room), Vector3(room * 2.0, 9.0, room * 2.0))
	return node


static func pose(node: MultiMeshInstance3D, k: int, at: Transform3D, beat: float, pace: float, down := 0.0) -> void:
	node.multimesh.set_instance_transform(k, at)
	node.multimesh.set_instance_custom_data(k, Color(fposmod(beat, TAU), pace, down, k * 0.37))


func _init(what: String, count: int, how: String, coat: String, home: Vector2, room: float, ground: Callable, free: Callable, skin_of: Material) -> void:
	kind = what
	_home = home
	_range = room
	_how = how
	_ground = ground
	_free = free
	_rng.seed = hash(what) + int(home.x * 7.0) + int(home.y * 13.0)
	_many = MultiMesh.new()
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.use_custom_data = true
	_many.mesh = mesh_of(what)
	var need: float = WAYS[what][0] * big(what)
	var spots := PackedVector2Array()      # as many as there is room for: none where a car can drive
	for k in count:
		for go in 30:
			var a := _rng.randf() * TAU
			var p := home + Vector2(cos(a), sin(a)) * room * sqrt(_rng.randf())
			if free.call(p) and not Array(spots).any(func(o: Vector2) -> bool: return p.distance_to(o) < need * (1.7 if go < 15 else 1.2)):
				spots.append(p)
				break
	count = spots.size()
	_many.instance_count = count
	for k in count:
		var p := spots[k]
		_all.append({"p": p, "yaw": _rng.randf() * TAU, "aim": p, "wait": _rng.randf_range(1.0, 9.0), "pace": 0.0, "beat": _rng.randf() * TAU, "graze": 0.0, "own": _rng.randf(), "size": big(what) * (_rng.randf_range(0.88, 1.08) if k < count * 0.75 else _rng.randf_range(0.6, 0.75))})
		var c := tint(coat)
		var tone := _rng.randf_range(0.88, 1.08)
		_many.set_instance_color(k, Color(c.r * tone, c.g * tone, c.b * tone, c.a))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.material_override = skin_of
	node.custom_aabb = AABB(Vector3(home.x - room - 26.0, -30.0, home.y - room - 26.0), Vector3(room * 2.0 + 52.0, 90.0, room * 2.0 + 52.0))
	add_child(node)


## Give a galloping herd its loop.
func round(loop: PackedVector2Array) -> void:
	_curve = Curve2D.new()
	_curve.bake_interval = 1.0
	var n := loop.size()
	for k in n + 1:
		var way := (loop[(k + 1) % n] - loop[(k - 1 + n) % n]) / 6.0
		_curve.add_point(loop[k % n], -way, way)
	_long = _curve.get_baked_length()
	var box := Rect2(loop[0], Vector2.ZERO)
	for p: Vector2 in loop:
		box = box.expand(p)
	box = box.grow(8.0)
	(get_child(0) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(box.position.x, -30.0, box.position.y), Vector3(box.size.x, 90.0, box.size.y))


func _process(delta: float) -> void:
	var star := Rig.star
	if _curve:
		_at = fposmod(_at + delta * WAYS[kind][3], _long)
		if _set and _curve.sample_baked(_at).distance_to(star) > REACH:
			return
		_gallop(delta)
	else:
		if _set and _home.distance_to(star) > REACH:
			return
		for b: Dictionary in _all:
			_live(b, star, delta)
	for k in _all.size():
		_draw_one(k)
	_set = true


func _gallop(delta: float) -> void:
	for k in _all.size():
		var b: Dictionary = _all[k]
		var s := fposmod(_at - (k / 2) * 6.0 - (k % 2) * 2.7 + sin(_at * 0.05 + k * 2.0) * 1.2, _long)
		var p := _curve.sample_baked(s)
		var q := _curve.sample_baked(fposmod(s + 1.5, _long))
		var way := (q - p).normalized()
		b.p = p + Vector2(-way.y, way.x) * ((k % 2) * 4.0 - 2.0 + sin(_at * 0.07 + k) * 0.5)
		b.yaw = atan2(way.x, way.y)
		b.pace = 2.0
		b.graze = 0.0
		b.beat = fposmod(b.beat + delta * WAYS[kind][3] * stride(kind, b.size, true), TAU)


## Nothing in the way from p to q: neither fence nor stone, and above all no road.
func _open(p: Vector2, q: Vector2) -> bool:
	var n := ceili(p.distance_to(q) / 1.5)
	for k in range(n, 0, -1):
		if not _free.call(p.lerp(q, float(k) / n)):
			return false
	return true


func _live(b: Dictionary, star: Vector2, delta: float) -> void:
	var way: Array = WAYS[kind]
	var p: Vector2 = b.p
	var off := p.distance_to(star)
	var scared: bool = off < way[1]
	b.wait -= delta
	b.stuck = float(b.get("stuck", 0.0)) - delta
	if scared and b.pace < 1.5 and b.stuck < 0.0:
		b.stuck = 0.5
		# Off, and away from the road, to the first free place there is.
		var out := (p - star).normalized()
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
			var q: Vector2 = p + out.rotated(turn + (b.own - 0.5) * 0.5) * (7.0 + 4.0 * b.own)
			if q.distance_to(_home) < _range + 12.0 and _open(p, q):
				b.aim = q
				b.pace = 2.0
				break
		b.wait = 3.0 + 4.0 * b.own
	elif b.wait < 0.0:
		b.wait = _rng.randf_range(2.0, 6.5) if _how == "graze" else _rng.randf_range(0.6, 2.5)
		if b.pace == 0.0 and _rng.randf() < (0.7 if _how == "graze" else 0.95):
			var a := _rng.randf() * TAU
			var q: Vector2 = _home + Vector2(cos(a), sin(a)) * _range * sqrt(_rng.randf())
			if _all.all(func(o: Dictionary) -> bool: return o == b or q.distance_to(o.aim) > way[0] * big(kind) * 1.7) and _open(p, q):
				b.aim = q
				b.pace = 1.0
	var to: Vector2 = b.aim - p
	var left := to.length()
	if b.pace > 0.0:
		if left < 0.3:
			b.pace = 0.0
		else:
			var want := atan2(to.x, to.y)
			b.yaw = rotate_toward(b.yaw, want, delta * (6.0 if b.pace > 1.5 else 2.2))
			var speed: float = way[3] if b.pace > 1.5 else way[2]
			speed *= clampf(cos(angle_difference(b.yaw, want)) - 0.2, 0.0, 0.8) * 1.25 * clampf(left / 1.2, 0.35, 1.0)
			b.p = p + Vector2(sin(b.yaw), cos(b.yaw)) * minf(speed * delta, left)
			b.beat = fposmod(b.beat + delta * speed * stride(kind, b.size, b.pace > 1.5), TAU)
	# Heads go down to eat, and come up when an engine is near.
	var eat := 0.0 if b.pace > 0.0 or off < way[1] * 2.1 or _how != "graze" else (1.0 if sin(b.wait * 0.9 + b.own * 20.0) > -0.55 else 0.0)
	b.graze = move_toward(b.graze, eat, delta * (3.0 if eat < b.graze else 0.9))


func _draw_one(k: int) -> void:
	var b: Dictionary = _all[k]
	_many.set_instance_custom_data(k, Color(b.beat, b.pace, b.graze, b.own))
	if b.pace == 0.0 and b.has("still"):
		return
	b.erase("still")
	if b.pace == 0.0:
		b.still = true
	var p: Vector2 = b.p
	var y: float = _ground.call(p)
	var ahead := Vector2(sin(b.yaw), cos(b.yaw)) * 0.8
	var lean := clampf(atan2(float(_ground.call(p + ahead)) - float(_ground.call(p - ahead)), 1.6), -0.6, 0.6)
	var hop := 0.0
	if kind in HOPS and b.pace > 0.0:
		hop = absf(sin(b.beat * 0.5)) * (0.5 if b.pace > 1.5 else 0.22)
		lean += cos(b.beat * 0.5) * signf(sin(b.beat * 0.5)) * 0.4
	var turn := Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, -lean)
	_many.set_instance_transform(k, Transform3D(turn.scaled(Vector3.ONE * b.size), Vector3(p.x, y + hop, p.y)))


## Swans gliding round a patch of water in a line, the young ones grey and last. [[centre, how wide a ring, how many]…]
class Swans extends Node3D:
	var _rings: Array
	var _y := 0.0
	var _all: MultiMeshInstance3D
	var _t := 0.0

	func _init(rings: Array, y: float, skin_of: Material) -> void:
		_rings = rings
		_y = y
		var count := 0
		for q: Array in rings:
			count += int(q[2])
		_all = Herd.still("swan", count, "", skin_of)
		_all.custom_aabb = AABB(Vector3(-400, y - 1.0, -400), Vector3(1000, 4.0, 1000))
		add_child(_all)

	func _process(delta: float) -> void:
		_t += delta
		var k := 0
		for q: Array in _rings:
			for n in int(q[2]):
				var young: bool = n > 1
				var a: float = _t * 0.9 / float(q[1]) - (n * 1.9 + (0.8 if young else 0.0)) / float(q[1])
				var p: Vector2 = q[0] + Vector2(cos(a), sin(a) * 0.7) * float(q[1])
				var turn := Basis(Vector3.UP, atan2(-sin(a), cos(a) * 0.7)) * Basis(Vector3.RIGHT, 0.03 * sin(_t * 1.7 + n))
				# Now and then one puts its head under.
				var dip := smoothstep(0.86, 0.97, sin(_t * 0.31 + n * 2.3 + float(q[1])))
				Herd.pose(_all, k, Transform3D(turn.scaled(Vector3.ONE * (0.95 if young else 1.5)), Vector3(p.x, _y - 0.08 + 0.03 * sin(_t * 2.0 + n), p.y)), 0.0, 0.0, dip)
				if young:
					_all.multimesh.set_instance_color(k, Color(0.80, 0.76, 0.72, 1.0))
				k += 1
