class_name Shows
extends Node3D
## The big moments of a circuit: things that happen because the player has come by. A giant ball that rolls along beside the
## road, a slide of rock or snow, a tree that falls into an arch, a paper dragon, jets, a plane with a banner, a monster truck
## that jumps over the race, magma that bubbles, a train. For show only: none of it touches the cars.

const BILL := {
	"lake": [["train"], ["roll", "pumpkin"]], "canyon": [["train"], ["slide", "rock"], ["roll", "tumbleweed"]], "desk": [["train"], ["roll", "marble"]], "lakes": [["train"], ["roll", "barrel"]],
	"mountain": [["slide", "snow"], ["roll", "snowball"]], "aurora": [["roll", "snowball"], ["slide", "snow"]], "volcano": [["slide", "lava"], ["bubbles"], ["roll", "ember"]],
	"quarry": [["slide", "rock"], ["roll", "tyre"]], "forest": [["tree"], ["roll", "log"]], "hill": [["roll", "cheese"], ["plane", "glider"]], "mud": [["leap"], ["roll", "tyre"]],
	"beach": [["plane", "banner"], ["roll", "beachball"]], "greek": [["slide", "rock"], ["roll", "amphora"], ["plane", "banner"]], "jungle": [["roll", "idol"], ["tree"]],
	"airfield": [["jets"]], "blossom": [["dragon"], ["roll", "drum"]]}

const ROCKS := {"canyon": [Color("#c0522c"), Color("#d9713a"), Color("#a84524")], "quarry": [Color("#cfc2a6"), Color("#bfae8e"), Color("#ddd2ba")], "greek": [Color("#d8cbb0"), Color("#c4b698"), Color("#e6dcc6")]}

var _track: Track
var _world: World
var _scenery: Scenery
var _card: Material
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _acts: Array = []        # each a Callable(delta, car, sfx, quiet)
var _resets: Array = []      # what a new race puts back


func build(track: Track, world: World, scenery: Scenery) -> void:
	_track = track
	_world = world
	_scenery = scenery
	_card = scenery.still if scenery.still else scenery._track_mat
	_rng.seed = hash(track.id) + 1
	for act: Array in BILL.get(track.def.theme, []):
		match act[0]:
			"train":
				if Railway.LINES.has(track.id):
					var line := Railway.new()
					add_child(line)
					line.build(track, world, scenery)
					_acts.append(line.update)
			"roll": _roll(act[1])
			"slide": _slide(act[1])
			"tree": _falling_tree()
			"dragon": _dragon()
			"jets": _jets()
			"plane": _plane(act[1])
			"leap": _leap()
			"bubbles": _bubbles()


func update(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
	_t += delta
	for act: Callable in _acts:
		act.call(delta, car, sfx, quiet)


func new_race() -> void:
	for back: Callable in _resets:
		back.call()


# --- finding room ------------------------------------------------------------------------------------------------

func _open(p: Vector2, r: float, steep := 0.80) -> bool:
	if _track.clearance(p, true) < Track.WIDTH * 0.5 + r + 1.2 or _track.over_water(p) or _scenery._lake.field(p) > -r - 0.6:
		return false
	if _track.terrain and (_track.terrain.normal(p).y < steep or _scenery._in_gorge(p)):
		return false
	if _scenery.beach and Beach.on_deck(p):
		return false
	return not _scenery._keep_clear.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) * 0.8 + r)


## A smooth point beside the road.
func _at(s: float, lat: float) -> Vector2:
	var f := fposmod(s, _track.length) / _track.length * _track.pts.size()
	var i := int(f) % _track.pts.size()
	var j := (i + 1) % _track.pts.size()
	return (_track.pts[i] + _track.nrm[i] * lat).lerp(_track.pts[j] + _track.nrm[j] * lat, f - int(f))


func _mesh_node(b: PaperKit.Builder, under: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = Boards.skin(m.mesh, _card)
	under.add_child(m)
	return m


## Dust of the colour of this ground, light enough to be seen for what it is.
func _dust(other: String) -> Color:
	return (_track.look.dust as Color).lightened(0.35) if _track.look.has("dust") else Color(other)


func _where(what: String, s: float) -> void:
	if OS.has_environment("WHERE"):
		print("%s: show %s at %d %s" % [_track.id, what, int(s), str(_track.pos_at(s).round())])


# --- something huge rolling along beside the player --------------------------------------------------------------

func _roll(kind: String) -> void:
	var r: float = {"idol": 2.7, "snowball": 1.9, "marble": 1.8, "cheese": 1.9, "tyre": 1.9, "beachball": 2.4, "barrel": 1.1, "pumpkin": 1.8, "tumbleweed": 1.4, "log": 1.0, "ember": 1.9, "amphora": 1.0, "drum": 1.5}[kind]
	var best := [0.0, 0.0, 0.0]      # length, start, lateral
	for side: float in [1.0, -1.0]:
		for more: float in [0.4, 3.2]:
			var run := 0.0
			var s := 24.0
			while s < _track.length + 40.0:
				var i := _track.index_at(s)
				var k := 0 if side > 0.0 else 1
				var lat := side * (Track.WIDTH * 0.5 + maxf(_track.extra[k][i] + _track.soft[k][i], _track.slope[k][i]) + r + 2.0 + more)
				var fine := _open(_at(s, lat), r) and absf(_track.ground(_at(s, lat)) - _track.elev[i]) < 3.5
				if fine:
					run += 5.0
					if run > best[0] and run < 125.0:
						best = [run, s - run + 5.0, side * more]
				else:
					run = 0.0
				s += 5.0
	if best[0] < 38.0:
		if OS.has_environment("WHERE"):
			print("%s: no room for show %s" % [_track.id, kind])
		return
	var side := signf(best[2])
	var from: float = best[1]
	var to: float = from + best[0] - 5.0
	var line: Array = []      # where its middle goes, and how high the ground is there
	var s := from
	while s <= to:
		var i := _track.index_at(s)
		var k := 0 if side > 0.0 else 1
		var p := _at(s, side * (Track.WIDTH * 0.5 + maxf(_track.extra[k][i] + _track.soft[k][i], _track.slope[k][i]) + r + 2.0 + absf(best[2])))
		line.append(p)
		if int(s - from) % 10 == 0:
			_scenery._keep_clear.append([p, r + 1.0])
		s += 5.0
	for go in 3:      # no sudden sideways steps where the run-off begins or ends
		var even := line.duplicate()
		for k in range(1, line.size() - 1):
			even[k] = (line[k - 1] + line[k] * 2.0 + line[k + 1]) * 0.25
		line = even
	_where(kind, from)
	var holder := Node3D.new()
	add_child(holder)
	var ball := _ball(kind, r)
	holder.add_child(ball)
	var puffs := _world.puffs(16, 2.0, 1.1)
	puffs.color = (_dust("#f3d59c")) if kind not in ["snowball"] else Color("#eef4ff")
	puffs.spread = 60.0
	puffs.direction = Vector3.UP
	puffs.initial_velocity_min = 1.0
	puffs.initial_velocity_max = 3.0
	var state := {"d": 0.0, "v": 0.0, "go": false, "done": false}
	var long := (line.size() - 1) * 5.0
	var place := func(d: float, delta: float) -> void:
		var f := clampf(d / 5.0, 0.0, line.size() - 1.001)
		var p: Vector2 = (line[int(f)] as Vector2).lerp(line[int(f) + 1], f - int(f))
		var way: Vector2 = (line[int(f) + 1] as Vector2) - line[int(f)]
		var hop := absf(sin(d * 0.23)) * 0.5 * clampf(state.v / 20.0, 0.0, 1.0) if kind != "tumbleweed" else absf(sin(d * 0.35)) * 1.6
		var y := maxf(_track.ground(p), maxf(_track.ground(p + way.normalized() * r * 0.6), _track.ground(p - way.normalized() * r * 0.6)))
		holder.position = Vector3(p.x, y + r * 0.96 + hop, p.y)
		holder.rotation.y = atan2(way.x, way.y)
		ball.rotation.x += state.v * delta / r
		puffs.position = Vector3(p.x, y + 0.3, p.y)
	place.call(0.0, 0.0)
	_resets.append(func() -> void:
		state.d = 0.0
		state.v = 0.0
		state.go = false
		state.done = false
		place.call(0.0, 0.0))
	_acts.append(func(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
		var ahead := wrapf(from + state.d - car.s, -_track.length * 0.5, _track.length * 0.5)
		if not state.go:
			puffs.emitting = false
			if state.done:
				if absf(ahead) > 130.0:      # out of sight: back to the top for the next lap
					state.done = false
					state.d = 0.0
					place.call(0.0, 0.0)
			elif ahead < 14.0 and ahead > -10.0:
				state.go = true
				if sfx and not quiet:
					sfx.play("rockfall" if kind in ["idol", "ember"] else "rustle", -8.0, 0.8)
			return
		# It keeps just ahead of the player, whatever they drive, and runs out of road in the end.
		var want := clampf(car.vel.length() + (9.0 - ahead) * 0.8, 9.0, 46.0)
		var left: float = long - state.d
		want = minf(want, sqrt(maxf(left, 0.0) * 2.0 * 13.0) + 0.4)
		state.v = move_toward(state.v, want, delta * (26.0 if want > state.v else 60.0))
		state.d = minf(state.d + state.v * delta, long)
		place.call(state.d, delta)
		puffs.emitting = state.v > 6.0
		if left < 0.3:
			state.go = false
			state.done = true
			if sfx and not quiet:
				sfx.play("thud" if sfx.has("thud") else "rustle", -10.0, 0.7))


func _ball(kind: String, r: float) -> Node3D:
	var b := PaperKit.Builder.new(hash(kind) % 91)
	var axle := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)      # lathes lie along the axle it turns on
	var globe := func(cols: Array, sides: int, squash := 1.0, rough := 0.0) -> void:
		var rings: Array = []
		for k in 9:
			var a := PI * k / 8.0
			rings.append([r * sin(a) * (1.0 + rough * (0.5 - fmod(k * 0.618, 1.0))) if k in range(1, 8) else 0.0, -cos(a) * r * squash])
		Folds.lathe(b, axle, rings, cols, sides, 0.06)
	match kind:
		"idol":      # carved stone with a face on either side that comes round and round
			b.skin = PaperKit.STONE
			globe.call([Color("#8f8a78"), Color("#a19a84"), Color("#7f8a68"), Color("#a8a08a")], 14, 0.9, 0.05)
			b.skin = PaperKit.CARD
			for turn in 2:
				var xf := Transform3D(Basis(Vector3.RIGHT, PI * turn), Vector3.ZERO)
				for s: float in [-1.0, 1.0]:
					b.box(Vector3(s * 0.85, r * 0.86, -0.5), Vector3(0.9, 0.6, 0.7), xf, Color("#5a6046"))
					b.box(Vector3(s * 0.85, r * 0.97, -0.5), Vector3(0.42, 0.3, 0.36), xf, Color("#ffb03a"), Color(-1, 0, 0), true)
					b.box(Vector3(s * 0.85, r * 0.94, -1.0), Vector3(1.2, 0.45, 0.24), xf, Color("#a89f86"))
				b.box(Vector3(0, r * 0.98, 0.2), Vector3(0.6, 0.5, 0.8), xf, Color("#a89f86"))
				b.box(Vector3(0, r * 0.86, 1.05), Vector3(1.9, 0.5, 0.5), xf, Color("#4a4a38"))
				for k in 5:
					b.box(Vector3(-0.7 + k * 0.35, r * 0.92, 1.05), Vector3(0.24, 0.5, 0.42), xf, Color("#d8ceb0"))
			for k in 10:
				b.box(Vector3(0, r * 0.98, 0), Vector3(2.0, 0.14, 0.3), Transform3D(Basis(Vector3.RIGHT, TAU * k / 10.0 + 0.3), Vector3.ZERO) if k % 5 > 0 else axle, Color("#6d8a48"))
		"snowball":
			b.skin = PaperKit.ROCK
			globe.call([Color("#eef3fb"), Color("#dfe8f5"), Color("#f7faff")], 12, 0.95, 0.08)
			b.skin = PaperKit.CARD
			for k in 9:      # what it has picked up on the way: twigs, a hat, a ski
				var xf := Transform3D(Basis(Vector3.RIGHT, k * 2.4) * Basis(Vector3.BACK, sin(k * 1.9) * 0.8), Vector3.ZERO)
				Folds.strut(b, xf * Vector3(0, r * 0.85, 0), xf * Vector3(0.2 * sin(k), r * 1.25, 0.2), 0.09, Color("#7a5336"))
			b.box(Vector3(0.2, r * 1.0, 0.2), Vector3(0.24, 0.12, 2.4), Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3.ZERO), Color("#d8402f"))
		"marble":
			globe.call([Color("#3fa0e0"), Color("#eaf6ff"), Color("#2f6fd0"), Color("#ffd23a"), Color("#e8f4ff"), Color("#3fa0e0"), Color("#d8402f"), Color("#eaf6ff")], 16)
		"cheese":      # as they chase down Cooper's Hill
			Folds.lathe(b, axle, [[0.0, -0.62], [r * 0.93, -0.62], [r, -0.45], [r, 0.45], [r * 0.93, 0.62], [0.0, 0.62]], [Color("#f0c64a"), Color("#d8402f"), Color("#c4342a"), Color("#d8402f"), Color("#f0c64a")], 18, 0.04)
			for s: float in [-1.0, 1.0]:
				for k in 7:
					Folds.lathe(b, Transform3D(axle.basis, Vector3(s * 0.60, cos(k * 2.4) * r * 0.25 * sqrt(k + 0.5), sin(k * 2.4) * r * 0.25 * sqrt(k + 0.5))), [[0.12 + 0.05 * (k % 3), 0.05 * -s], [0.0, 0.052 * -s]], [Color("#c98f1e")], 8, 0.0)
				b.box(Vector3(s * 0.64, 0, 0), Vector3(0.03, r * 1.5, 0.16), Folds.I, Color("#4f8fd0"))
				b.box(Vector3(s * 0.64, 0, 0), Vector3(0.03, 0.16, r * 1.5), Folds.I, Color("#4f8fd0"))
		"tyre":
			ArenaKit.wheel(b, Vector3.ZERO, r, 1.3, Color("#e8b23a"))
			for k in 16:
				b.box(Vector3(0, r + 0.05, 0), Vector3(1.36, 0.22, 0.34), Transform3D(Basis(Vector3.RIGHT, TAU * k / 16.0), Vector3.ZERO), Color("#1d1d23"))
		"beachball":
			var six := [Color("#e8453a"), Color("#fff6e6"), Color("#2f8fe0"), Color("#fff6e6"), Color("#ffc93a"), Color("#fff6e6")]
			for k in 12:
				var rings: Array = []
				var a0 := TAU * k / 12.0
				var a1 := TAU * (k + 1) / 12.0
				for q in 8:
					var t0 := PI * q / 8.0
					var t1 := PI * (q + 1) / 8.0
					var pt := func(t: float, a: float) -> Vector3: return Vector3(-cos(t), sin(t) * cos(a), sin(t) * sin(a)) * r
					var n: Vector3 = pt.call((t0 + t1) * 0.5, (a0 + a1) * 0.5) / r
					b.quad(pt.call(t0, a0), pt.call(t1, a0), pt.call(t1, a1), pt.call(t0, a1), n, PaperKit.lin(six[k / 2]))
		"barrel":
			b.wear = 0.5
			b.skin = PaperKit.PLANKS
			Folds.lathe(b, axle, [[0.0, -1.35], [r * 0.8, -1.4], [r * 0.93, -0.8], [r, -0.35], [r, 0.35], [r * 0.93, 0.8], [r * 0.8, 1.4], [0.0, 1.35]], [Color("#c29a6d"), Color("#a86c3e"), Color("#5a5f66"), Color("#9a5a34"), Color("#5a5f66"), Color("#a86c3e"), Color("#c29a6d")], 14, 0.07)
			b.box(Vector3(0, r * 0.98, 0), Vector3(0.4, 0.2, 0.4), Folds.I, Color("#7a2f4a"))
		"pumpkin":
			for k in 12:      # ribs
				var a := TAU * k / 12.0
				var xf := Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)
				Folds.lathe(b, xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, r * 0.46, 0)), [[0.0, -r * 0.72], [r * 0.34, -r * 0.55], [r * 0.52, 0.0], [r * 0.34, r * 0.55], [0.0, r * 0.72]], [Color("#e8832a"), Color("#f09a36") if k % 2 else Color("#de7422")], 7, 0.05)
			for s: float in [1.0]:
				Folds.strut(b, Vector3(r * 0.6, 0, 0), Vector3(r * 1.1, 0.25, 0.1), 0.34, Color("#6d7a38"))
		"tumbleweed":
			for k in 110:
				var y := 1.0 - 2.0 * (k + 0.5) / 110.0
				var a := k * 2.4
				var p := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)) * r
				var q := p.rotated(Vector3(sin(k * 1.3), cos(k * 2.1), sin(k * 0.7)).normalized(), 0.9)
				Folds.strut(b, p, q * 0.9, 0.09, [Color("#b98f55"), Color("#9a7442"), Color("#cfa566")][k % 3])
		"log":
			b.skin = PaperKit.BARK
			Folds.lathe(b, axle, [[0.0, -2.6], [r * 0.97, -2.6], [r, 0.0], [r * 0.93, 2.6], [0.0, 2.6]], [Color("#dcb380"), Color("#7a5336"), Color("#6b4a33"), Color("#dcb380")], 11, 0.1)
			b.skin = PaperKit.CARD
			for s: float in [-1.0, 1.0]:
				Folds.lathe(b, Transform3D(axle.basis, Vector3(s * 2.62, 0, 0)), [[r * 0.6, -s * 0.0], [r * 0.4, -s * 0.01], [0.0, -s * 0.02]], [Color("#c4945c"), Color("#e6c394")], 11, 0.04)
			for k in 4:
				var xf := Transform3D(Basis(Vector3.RIGHT, k * 1.7), Vector3(-1.8 + k * 1.2, 0, 0))
				Folds.strut(b, xf * Vector3(0, r * 0.8, 0), xf * Vector3(0.3, r * 1.4, 0.2), 0.26, Color("#6b4a33"))
		"ember":
			b.skin = PaperKit.ROCK
			globe.call([Color("#3a2f31"), Color("#4a3b3c"), Color("#2f2729")], 9, 0.95, 0.12)
			b.skin = PaperKit.CARD
			for k in 22:      # cracks that glow
				var xf := Transform3D(Basis(Vector3.RIGHT, k * 2.4) * Basis(Vector3.BACK, asin(1.0 - 2.0 * (k + 0.5) / 22.0)), Vector3.ZERO)
				b.box(Vector3(0, r * 0.90, 0), Vector3(0.16, 0.2, 1.0 + 0.4 * (k % 2)), xf * Transform3D(Basis(Vector3.UP, k * 1.1), Vector3.ZERO), Color("#ff7a1e"), Color(-1, 0, 0), true)
		"amphora":
			Folds.lathe(b, axle, [[0.0, -1.7], [0.24, -1.6], [r * 0.6, -0.9], [r, 0.1], [r * 0.92, 0.7], [r * 0.4, 1.2], [r * 0.36, 1.7], [r * 0.52, 1.8], [0.0, 1.8]], [Color("#c9703e"), Color("#33302f"), Color("#d8854e"), Color("#33302f"), Color("#c9703e"), Color("#d8854e"), Color("#33302f")], 13, 0.05)
		"drum":
			Folds.lathe(b, axle, [[0.0, -0.95], [r * 0.9, -0.95], [r, -0.6], [r * 1.02, 0.0], [r, 0.6], [r * 0.9, 0.95], [0.0, 0.95]], [Color("#f3e6c8"), Color("#33302f"), Color("#b5302a"), Color("#c23a30"), Color("#33302f"), Color("#f3e6c8")], 16, 0.04)
			for s: float in [-1.0, 1.0]:
				for k in 3:      # three commas chasing each other round the skin
					var a := TAU * k / 3.0
					Folds.lathe(b, Transform3D(axle.basis, Vector3(s * 0.965, cos(a) * r * 0.32, sin(a) * r * 0.32)), [[r * 0.2, 0.0], [0.0, -s * 0.01]], [Color("#26262c")], 10, 0.0)
	return _bare(b)


func _bare(b: PaperKit.Builder) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = Boards.skin(m.mesh, _card)
	return m


# --- rock, snow or lava bombs coming down a slope ----------------------------------------------------------------

func _slide(kind: String) -> void:
	if _track.terrain == null:
		return
	var best := [-9.0, 0.0, 0.0]      # how good, lap distance, side
	var s := 30.0
	while s < _track.length - 10.0:
		var i := _track.index_at(s)
		for k in 2:
			var side := 1.0 if k == 0 else -1.0
			var edge := Track.WIDTH * 0.5 + maxf(_track.extra[k][i] + _track.soft[k][i], _track.slope[k][i])
			var fine := edge < 17.0
			for lat: float in [2.6, 8.0, 14.0, 20.0]:
				fine = fine and _track.clearance(_at(s, side * (edge + lat)), true) > Track.WIDTH * 0.5 + 1.6 and not _track.over_water(_at(s, side * (edge + lat)))
			if fine:
				var rise := _track.ground(_at(s, side * (edge + 19.0))) - _track.ground(_at(s, side * (edge + 2.6)))
				var score := minf(rise, 12.0) - (edge - 6.0) * 0.7 - absf(_track.curvature(i)) * 30.0
				if rise > 2.6 and score > best[0] and not _scenery._keep_clear.any(func(c: Array) -> bool: return _at(s, side * (edge + 7.0)).distance_to(c[0]) < float(c[1]) + 4.0):
					best = [score, s, side]
		s += 6.0
	if best[2] == 0.0:
		if OS.has_environment("WHERE"):
			print("%s: no slope for show slide" % _track.id)
		return
	var from: float = best[1]
	var side: float = best[2]
	var i := _track.index_at(from)
	var k0 := 0 if side > 0.0 else 1
	var edge := Track.WIDTH * 0.5 + maxf(_track.extra[k0][i] + _track.soft[k0][i], _track.slope[k0][i])
	_where("slide", from)
	_scenery._keep_clear.append([_at(from, side * (edge + 5.0)), 5.0])
	_scenery._keep_clear.append([_at(from, side * (edge + 13.0)), 5.0])
	var snow := kind == "snow"
	var b := PaperKit.Builder.new(71)
	b.skin = PaperKit.ROCK
	var cols: Array = [Color("#eaf0fa"), Color("#d8e2f0"), Color("#f5f8ff")] if snow else [Color("#3f3436"), Color("#54464a"), Color("#322a2c")] if kind == "lava" else ROCKS.get(_track.def.theme, [Color("#a89a86"), Color("#94866f"), Color("#bcae98")])
	Folds.lathe(b, Folds.at(0, -0.5, 0), [[0.0, -0.05], [0.42, 0.05], [0.56, 0.45], [0.44, 0.85], [0.0, 1.05]], cols, 7, 0.14)
	if kind == "lava":
		b.skin = PaperKit.CARD
		for q in 5:
			var xf := Transform3D(Basis(Vector3.RIGHT, q * 1.9) * Basis(Vector3.BACK, q * 1.1), Vector3.ZERO)
			b.box(Vector3(0, 0.48, 0), Vector3(0.12, 0.14, 0.6), xf, Color("#ff7a1e"), Color(-1, 0, 0), true)
	var count := 34
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b.mesh()
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _card
	var mid := _at(from, side * (edge + 10.0))
	node.custom_aabb = AABB(Vector3(mid.x - 34.0, _track.elev[i] - 14.0, mid.y - 34.0), Vector3(68, 50, 68))
	add_child(node)
	var bits: Array = []
	for k in count:
		var big := _rng.randf_range(0.5, 1.2) if k > 4 else _rng.randf_range(1.6, 2.5)
		bits.append([from + _rng.randf_range(-10.0, 10.0), edge + _rng.randf_range(16.0, 23.0), edge + 1.0 + big * 0.5 + _rng.randf() * 4.6, big, _rng.randf() * 1.1, _rng.randf_range(1.3, 2.1), _rng.randf() * TAU])
	var dust := _world.puffs(26, 4.4 if snow else 3.2, 2.0)
	dust.one_shot = true
	dust.explosiveness = 0.55
	dust.color = Color("#f2f7ff") if snow else (_dust("#f3d59c"))
	var down := _track.nrm[i] * -side
	dust.direction = Vector3(down.x, 0.35, down.y)
	dust.spread = 40.0
	dust.initial_velocity_min = 5.0
	dust.initial_velocity_max = 12.0
	dust.gravity = Vector3(0, -1.0, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(7, 1, 7)
	var top := _at(from, side * (edge + 14.0))
	dust.position = Vector3(top.x, _track.ground(top) + 1.0, top.y)
	var state := {"t": -1.0}
	var pose := func(t: float) -> void:
		for k in count:
			var q: Array = bits[k]
			var u := clampf((t - float(q[4])) / float(q[5]), 0.0, 1.0)
			var lat := lerpf(q[1], q[2], u * u * (1.6 - 0.6 * u))
			var p := _at(q[0], side * lat)
			var hop := absf(sin(u * PI * 3.0)) * (1.0 - u) * 2.2 + (1.0 - smoothstep(0.92, 1.0, u)) * 0.3
			var spin := u * 11.0
			var turn := Basis(Vector3.UP, float(q[6])) * Basis(Vector3.RIGHT, spin)
			mm.set_instance_transform(k, Transform3D(turn.scaled(Vector3.ONE * float(q[3])), Vector3(p.x, _track.ground(p) + float(q[3]) * 0.38 + hop * (1.0 if u > 0.0 else 0.0), p.y)))
	pose.call(0.0)
	_resets.append(func() -> void:
		state.t = -1.0
		pose.call(0.0))
	_acts.append(func(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
		if state.t < 0.0:
			var ahead := wrapf(from - car.s, -_track.length * 0.5, _track.length * 0.5)
			if ahead < maxf(26.0, car.vel.length() * 1.5) and ahead > 4.0:
				state.t = 0.0
				dust.restart()
				if sfx and not quiet:
					sfx.play("avalanche" if snow else "rockfall", -3.0, 1.0)
		elif state.t < 4.2:
			state.t += delta
			pose.call(state.t))


# --- a tree that comes down across the road, onto a rock on the other side ---------------------------------------

func _falling_tree() -> void:
	const HIGH := 8.2
	var best := [0.0, 0.0, 0.0]
	var s := 40.0
	while s < _track.length - 30.0:
		var i := _track.index_at(s)
		if not _near_jump(s) and absf(_track.curvature(i)) < 0.03:
			var a := _at(s, 12.4)
			var c := _at(s, -12.4)
			if _clear_stand(a, 4.2) and _clear_stand(c, 4.2) and absf(_track.ground(a) - _track.elev[i]) < 2.6 and absf(_track.ground(c) - _track.elev[i]) < 2.6:
				var score := 100.0 - absf(fposmod(s, _track.length) / _track.length - 0.55) * 60.0
				if score > best[0]:
					best = [score, s, 1.0]
		s += 6.0
	if best[2] == 0.0:
		if OS.has_environment("WHERE"):
			print("%s: no room for show tree" % _track.id)
		return
	var from: float = best[1]
	var i := _track.index_at(from)
	_where("tree", from)
	var wall: Array = _track.look.get("wall", [Color("#8a8f80"), Color("#777c6c"), Color("#9a9f8c")])
	var cap := Color("#6f8f45")
	for k in 2:
		var p := _at(from, 12.4 if k == 0 else -12.4)
		_scenery._keep_clear.append([p, 5.0])
		var b := PaperKit.Builder.new(80 + k)
		var y := _track.ground(p) - 0.8
		Folds.crag(b, Transform3D(Basis(Vector3.UP, atan2(_track.tang[i].x, _track.tang[i].y)), Vector3(p.x, y, p.y)), Vector3(6.4, _track.elev[i] + HIGH - y, 7.4), wall, cap, 9 + k)
		_mesh_node(b)
	var hinge := Node3D.new()
	var root := _at(from, 12.0)
	hinge.position = Vector3(root.x, _track.elev[i] + HIGH - 0.3, root.y)
	hinge.rotation.y = atan2(-_track.nrm[i].x, -_track.nrm[i].y)      # +z over the road
	add_child(hinge)
	var trunk := PaperKit.Builder.new(82)
	trunk.skin = PaperKit.BARK
	var bark := Color("#7a5336")
	Folds.lathe(trunk, Folds.I, [[1.7, -0.6], [1.15, 0.8], [0.95, 6.0], [0.82, 14.0], [0.66, 21.0], [0.4, 27.0], [0.0, 29.0]], [bark, bark.darkened(0.08), bark.lightened(0.05)], 11, 0.1)
	trunk.skin = PaperKit.CARD
	for k in 5:      # roots torn out with it
		var a := TAU * k / 5.0
		Folds.strut(trunk, Vector3(cos(a) * 0.8, 0.2, sin(a) * 0.8), Vector3(cos(a) * 2.6, -0.5 + 0.4 * sin(k * 2.0), sin(a) * 2.6), 0.34, bark.darkened(0.15))
	var tree := _mesh_node(trunk, hinge)
	var greens: Array = [Color("#4f7a3a"), Color("#6b9a45"), Color("#3f6a35")] if _track.def.theme == "forest" else [Color("#2f8a45"), Color("#57b04a"), Color("#23703a")]
	for k in 15:      # boughs, thickest at the top
		var h := 4.5 + 24.0 * pow(k / 14.0, 0.7)
		var a := k * 2.4
		var clump := MeshInstance3D.new()
		clump.mesh = Folds.clump(860 + k % 5, 1.5 + 0.07 * k, 1.9, greens)
		clump.material_override = Boards.skin(clump.mesh, _card)
		clump.position = Vector3(cos(a) * 1.3, h, -absf(sin(a)) * 1.3)
		tree.add_child(clump)
	var end := 1.545      # lying down, a touch above level
	var dust := _world.puffs(26, 3.4, 1.8)
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.color = (_dust("#cfc8ae"))
	dust.spread = 80.0
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 8.0
	var far := _at(from, -12.0)
	dust.position = Vector3(far.x, _track.elev[i] + HIGH + 0.4, far.y)
	var state := {"t": -1.0}
	_resets.append(func() -> void:
		state.t = -1.0
		tree.rotation.x = 0.0)
	_acts.append(func(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
		var t: float = state.t
		if t < 0.0:
			tree.rotation.x = 0.012 * sin(_t * 1.1)
			var ahead := wrapf(from - car.s, -_track.length * 0.5, _track.length * 0.5)
			if ahead < 62.0 and ahead > 24.0 and car.vel.length() > 6.0:
				state.t = 0.0
				if sfx and not quiet:
					sfx.play("timber", -3.0)
			return
		if t > 3.4:
			return
		state.t += delta
		t = state.t
		if t < 1.5:
			tree.rotation.x = end * pow(t / 1.5, 2.6)
		else:
			if t - delta < 1.5:
				dust.restart()
			var u := t - 1.5
			tree.rotation.x = end - absf(sin(u * 7.0)) * 0.05 * exp(-3.0 * u))


## Where cars may be high in the air: from the ramp to well past the landing.
func _near_jump(s: float) -> bool:
	return _track.jumps.any(func(j: Dictionary) -> bool:
		var d := _track.past_lip(s, j)
		return d > -float(j.ramp_len) - 12.0 and d < float(j.gap) + 34.0)


func _clear_stand(p: Vector2, r: float) -> bool:
	if _track.clearance(p, true) < Track.WIDTH * 0.5 + r * 0.75 or _track.over_water(p) or _scenery._lake.field(p) > -1.0:
		return false
	return not _scenery._keep_clear.any(func(c: Array) -> bool: return p.distance_to(c[0]) < float(c[1]) * 0.8 + r)


# --- a long paper dragon that flies the circuit ------------------------------------------------------------------

func _dragon() -> void:
	const RED := Color("#d23a2c")
	const GOLD := Color("#f0bc3c")
	const CREAM := Color("#f6e6c4")
	const N := 30
	var b := PaperKit.Builder.new(90)
	var ring := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	Folds.lathe(b, ring, [[0.86, -0.85], [1.02, -0.2], [0.98, 0.5], [0.80, 0.85]], [RED, RED.lightened(0.10), GOLD], 10, 0.07)
	b.box(Vector3(0, -0.82, 0), Vector3(1.0, 0.36, 1.5), Folds.I, CREAM)
	for z: float in [-0.45, 0.3]:      # a crest along the back
		for f: float in [-1.0, 1.0]:
			var c := PaperKit.lin(GOLD.darkened(0.08 * (f + 1.0)))
			b.tri3(Vector3(0, 0.85, z + 0.45), Vector3(0, 0.85, z - 0.4), Vector3(0, 1.75, z - 0.55), Vector3(f, 0, 0), c, c, c)
	for s: float in [-1.0, 1.0]:      # paper scales
		for k in 3:
			var c := PaperKit.lin([GOLD, CREAM, GOLD][k])
			b.tri3(Vector3(s * 1.0, 0.45 - k * 0.42, 0.45), Vector3(s * 1.0, 0.1 - k * 0.42, 0.45), Vector3(s * 1.12, 0.27 - k * 0.42, -0.25), Vector3(s, 0, 0), c, c, c)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b.mesh()
	mm.instance_count = N
	var body := MultiMeshInstance3D.new()
	body.multimesh = mm
	body.material_override = _card
	body.custom_aabb = AABB(Vector3(-300, -20, -300), Vector3(900, 120, 900))
	add_child(body)
	var h := PaperKit.Builder.new(91)
	h.prism(PackedVector2Array([Vector2(-0.9, -0.7), Vector2(1.0, -0.35), Vector2(2.6, -0.1), Vector2(2.75, 0.55), Vector2(1.5, 0.75), Vector2(0.9, 1.35), Vector2(-0.9, 1.25)]), -1.05, 1.05, Folds.I, RED)
	h.prism(PackedVector2Array([Vector2(-0.4, -1.15), Vector2(2.2, -0.85), Vector2(2.3, -0.62), Vector2(-0.2, -0.75)]), -0.8, 0.8, Folds.I, RED.darkened(0.2))      # the jaw
	h.box(Vector3(0, -0.55, 1.4), Vector3(1.3, 0.12, 1.4), Folds.I, Color("#8a1f1a"))
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(s * 0.72, 1.15, 1.15), Vector3(0.62, 0.62, 0.5), Folds.I, CREAM)
		h.box(Vector3(s * 0.74, 1.18, 1.42), Vector3(0.3, 0.36, 0.06), Folds.I, Color("#1c1b1f"))
		h.box(Vector3(s * 0.74, 1.56, 1.1), Vector3(0.86, 0.18, 0.7), Transform3D(Basis(Vector3.BACK, s * 0.2), Vector3.ZERO), GOLD)
		h.box(Vector3(s * 0.5, 0.6, 2.62), Vector3(0.4, 0.3, 0.3), Folds.I, GOLD)
		for k in 5:
			var c := PaperKit.lin(CREAM)
			h.tri3(Vector3(s * 0.95, -0.15, 2.3 - k * 0.42), Vector3(s * 0.95, -0.12, 2.0 - k * 0.42), Vector3(s * 0.95, -0.55, 2.15 - k * 0.42), Vector3(s, 0, 0), c, c, c)
		Folds.strut(h, Vector3(s * 0.5, 1.3, -0.1), Vector3(s * 0.95, 2.5, -1.1), 0.24, GOLD)      # antlers
		Folds.strut(h, Vector3(s * 0.72, 1.9, -0.6), Vector3(s * 1.5, 2.4, -0.5), 0.18, GOLD)
		Folds.strut(h, Vector3(s * 0.9, 0.3, 2.4), Vector3(s * 2.1, 0.7, 1.6), 0.09, CREAM)        # whiskers
		Folds.strut(h, Vector3(s * 2.1, 0.7, 1.6), Vector3(s * 2.6, 0.4, 0.2), 0.07, CREAM)
	for k in 11:      # a mane of cut paper
		var a := PI * (k / 10.0) * 1.3 - 0.47
		var out := Vector3(cos(a), sin(a), 0)
		for f: float in [-1.0, 1.0]:
			var c := PaperKit.lin([GOLD, CREAM, Color("#e8832a")][k % 3])
			h.tri3(out * 0.9 + Vector3(-out.y, out.x, 0) * 0.32 + Vector3(0, 0.2, -0.5), out * 0.9 - Vector3(-out.y, out.x, 0) * 0.32 + Vector3(0, 0.2, -0.5), out * 2.1 + Vector3(0, 0.3, -1.9), Vector3(0, 0, f), c, c, c)
	var head := _mesh_node(h)
	var path := func(s: float) -> Vector3:
		var lat := 12.5 * sin(s * TAU / 96.0) + 2.0 * sin(s * 0.17)
		var p := _at(s, lat)
		var f := fposmod(s, _track.length) / _track.length * _track.pts.size()
		var i := int(f) % _track.pts.size()
		return Vector3(p.x, lerpf(_track.elev[i], _track.elev[(i + 1) % _track.pts.size()], f - int(f)) + 9.5 + 2.6 * sin(s * 0.105) + 1.2 * absf(cos(s * TAU / 96.0)), p.y)
	var state := {"s": 70.0}
	_acts.append(func(delta: float, car: Car, _sfx: Sfx, _quiet: bool) -> void:
		# It circles faster than it is chased: the player meets it more than once a lap.
		var gap := wrapf(state.s - car.s, -_track.length * 0.5, _track.length * 0.5)
		state.s = fposmod(state.s + delta * (17.0 if gap > -20.0 and gap < 60.0 else 36.0), _track.length)
		var show := absf(gap) < 170.0
		body.visible = show
		head.visible = show
		if not show:
			return
		var front: Vector3 = path.call(state.s + 1.2)
		var last: Vector3 = path.call(state.s)
		head.transform = Transform3D(Basis.looking_at(last - front, Vector3.UP).scaled(Vector3.ONE * 1.35), last)
		var before := last
		for k in N:
			var p: Vector3 = path.call(state.s - 1.9 - k * 1.62)
			p.y += 0.35 * sin(_t * 4.0 - k * 0.5)
			var thin := 1.12 if k < 4 else lerpf(1.12, 0.22, pow((k - 4.0) / (N - 5.0), 1.5))
			mm.set_instance_transform(k, Transform3D(Basis.looking_at(p - before, Vector3.UP).scaled(Vector3(thin, thin, 1.06)), p))
			before = p)


# --- in the air --------------------------------------------------------------------------------------------------

## Three jets in a row, low over the race, trailing colours.
func _jets() -> void:
	var flight: Array = []
	for k in 3:
		var b := PaperKit.Builder.new(95)
		b.wear = 0.15
		var red := Color("#d8362c")
		var nose := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		Folds.lathe(b, nose, [[0.34, -3.6], [0.52, -2.4], [0.62, 0.0], [0.5, 2.0], [0.22, 3.8], [0.0, 4.6]], [red, red.lightened(0.05), red, Color("#f3efe6"), Color("#26262c")], 10, 0.05)
		b.box(Vector3(0, 0.55, 1.5), Vector3(0.5, 0.42, 1.7), Folds.I, Color("#5a6f80"))
		b.box(Vector3(0, 0, -3.65), Vector3(0.5, 0.5, 0.12), Folds.I, Color("#ffb040"), Color(-1, 0, 0), true)
		for s: float in [-1.0, 1.0]:
			b.slab(Vector3(s * 0.4, 0.0, 1.3), Vector3(s * 3.6, -0.05, -1.9), Vector3(s * 3.6, -0.05, -2.8), Vector3(s * 0.4, 0.0, -1.7), 0.14, red)
			b.slab(Vector3(s * 2.7, 0.06, -1.0), Vector3(s * 3.6, 0.03, -1.9), Vector3(s * 3.6, 0.03, -2.8), Vector3(s * 2.7, 0.06, -2.4), 0.12, Color("#f3efe6"))
			b.slab(Vector3(s * 0.3, 0.1, -2.4), Vector3(s * 1.5, 0.1, -3.5), Vector3(s * 1.5, 0.1, -4.0), Vector3(s * 0.3, 0.1, -3.5), 0.1, red)
		b.prism(PackedVector2Array([Vector2(-3.7, 0.3), Vector2(-1.6, 0.4), Vector2(-3.2, 2.0), Vector2(-4.0, 2.0)]), -0.07, 0.07, Folds.I, Color("#2f5fb0"))
		var jet := _mesh_node(b)
		jet.visible = false
		var trail := _world.puffs(150, 2.5, 1.9)
		trail.color = [Color("#e8453a"), Color("#f7f4ee"), Color("#3f7fe0")][k]
		trail.gravity = Vector3.ZERO
		trail.spread = 10.0
		trail.initial_velocity_min = 0.2
		trail.initial_velocity_max = 1.0
		flight.append([jet, trail, [Vector3(0, 0, 0), Vector3(-7.5, 0.6, -8.0), Vector3(7.5, 0.6, -8.0)][k]])
	var state := {"t": 6.0, "at": Vector3.ZERO, "way": Vector2.RIGHT, "on": false, "sound": false}
	_acts.append(func(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
		state.t -= delta
		if state.t <= 0.0 and not state.on:      # across the player's bows, where they will be in a second and a half
			state.on = true
			state.sound = false
			var ahead: Vector2 = car.vel.normalized() if car.vel.length() > 3.0 else Vector2.RIGHT
			state.way = ahead.rotated(_rng.randf_range(0.5, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
			var over := car.pos + car.vel * 1.6 + ahead * 14.0
			var from: Vector2 = over - state.way * 150.0
			state.at = Vector3(from.x, _track.elev[car.ti] + 19.0, from.y)
		if state.on:
			state.at += Vector3(state.way.x, 0, state.way.y) * delta * 92.0
			var gone: bool = Vector2(state.at.x, state.at.z).distance_to(car.pos) > 210.0
			if not state.sound and Vector2(state.at.x, state.at.z).distance_to(car.pos) < 120.0:
				state.sound = true
				if sfx and not quiet:
					sfx.play("jet", -5.0)
			var turn := Basis(Vector3.UP, atan2(state.way.x, state.way.y))
			for f: Array in flight:
				f[0].visible = not gone
				f[1].emitting = not gone
				f[0].transform = Transform3D(turn.scaled(Vector3.ONE * 1.35), state.at + turn * (f[2] as Vector3))
				f[1].position = f[0].position - turn * Vector3(0, 0, 5.5)
			if gone:
				state.on = false
				state.t = _rng.randf_range(15.0, 24.0))


## A biplane towing a banner, or a hang glider, wandering over the circuit.
func _plane(kind: String) -> void:
	var node := Node3D.new()
	add_child(node)
	var tail: Array = []
	var prop: Node3D
	if kind == "glider":
		var b := PaperKit.Builder.new(97)
		var cols := [Color("#e8453a"), Color("#ffc93a"), Color("#3f8fd0"), Color("#f6efe0")]
		for s: float in [-1.0, 1.0]:
			for k in 4:
				var x0 := k * 1.3
				var x1 := (k + 1) * 1.3
				b.slab(Vector3(s * x0, 0.12 * k, 1.9 - x0 * 0.62), Vector3(s * x1, 0.12 * (k + 1), 1.9 - x1 * 0.62), Vector3(s * x1, 0.12 * (k + 1) + 0.1, -0.9 - x1 * 0.16), Vector3(s * x0, 0.12 * k + 0.1, -0.9 - x0 * 0.16), 0.08, cols[k])
			Folds.strut(b, Vector3(0, -0.1, 0.3), Vector3(s * 0.7, -1.5, 0.5), 0.07, Color("#33302f"))
		Folds.strut(b, Vector3(-0.7, -1.5, 0.5), Vector3(0.7, -1.5, 0.5), 0.08, Color("#33302f"))
		Folds.person(b, Transform3D(Basis(Vector3.RIGHT, PI * 0.46), Vector3(0, -1.25, -1.3)), Color("#2f6fb0"), Color("#38425a"), Color("#e8bf98"), Color("#f6efe0"))
		_mesh_node(b, node)
	else:
		var field := load("res://scripts/world/places/airfield.gd")
		node.add_child(_named(field.plane("biplane", Color("#e8b23a"), Color("#c4302b"), false)))
		var p := PaperKit.Builder.new(98)
		p.box(Vector3.ZERO, Vector3(3.0, 0.24, 0.1), Folds.I, Color("#8a5f3c"))
		prop = _mesh_node(p, node)
		prop.position = Vector3(0, 1.75, 2.75)
		for k in 9:      # the banner, in strips that follow one another
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var which := absi(hash(_track.id)) % 6
			for f: float in [-1.0, 1.0]:
				for e: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]] if f > 0.0 else [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					var u: float = (k + e[0]) / 9.0
					st.set_color(Color(0.25, 0, 0))
					st.set_uv(Vector2(which % 2 + (0.005 + 0.99 * (u if f > 0.0 else 1.0 - u)), which / 2 + 0.985 - 0.97 * e[1]) / Vector2(2, 14))
					st.set_normal(Vector3(f, 0.6, 0).normalized())
					st.add_vertex(Vector3(0.02 * f + (e[1] - 0.5) * -0.9 * f * 0.0, (e[1] - 0.5) * 2.7, -e[0] * 1.62))
			var strip := Neon.node(st.commit(), _world.prints)
			add_child(strip)
			tail.append(strip)
	var mid := _track.bounds.get_center()
	var half := _track.bounds.size * 0.5 + Vector2(16, 16)
	var path := func(u: float) -> Vector3:
		return Vector3(mid.x + cos(u) * half.x, 0, mid.y + sin(u * 2.0 + 0.6) * half.y * 0.8)
	var pace := (15.0 if kind != "glider" else 8.0) / maxf(half.x, half.y)
	var high := {"y": 30.0}
	_acts.append(func(delta: float, _car: Car, _sfx: Sfx, _quiet: bool) -> void:
		var u := _t * pace
		var p: Vector3 = path.call(u)
		var q: Vector3 = path.call(u + 0.02)
		var r: Vector3 = path.call(u + 0.12)
		high.y = lerpf(high.y, maxf(_track.ground(Vector2(p.x, p.z)), 0.0) + (17.0 if kind != "glider" else 13.0), 1.0 - exp(-0.6 * delta))
		p.y = high.y + 1.2 * sin(_t * 0.7)
		var way := Vector3(q.x - p.x, 0, q.z - p.z).normalized()
		var side := Vector3.UP.cross(way)
		var bank := clampf(Vector3(r.x - p.x, 0, r.z - p.z).normalized().dot(side) * 1.6, -0.6, 0.6)
		var x := side.rotated(way, -bank)
		node.transform = Transform3D(Basis(x, way.cross(x), way).scaled(Vector3.ONE * 1.3), p)
		if prop:
			prop.rotation.z = _t * 31.0
		for k in tail.size():
			var b0: Vector3 = path.call(u - (8.5 + k * 1.62) / (half.x + half.y) * 0.8)
			var b1: Vector3 = path.call(u - (8.5 + (k + 1) * 1.62) / (half.x + half.y) * 0.8)
			var w := Vector3(b0.x - b1.x, 0, b0.z - b1.z).normalized()
			# Leaning back, so that it reads from above.
			var up := Vector3.UP.rotated(w, 0.75 + 0.18 * sin(_t * 5.0 - k * 0.8))
			tail[k].transform = Transform3D(Basis(up.cross(w).normalized(), up, w), p - way * 5.2 - w * (k * 1.6) + Vector3(0, 1.9 + 0.25 * sin(_t * 4.0 - k * 0.7), 0)))


func _named(mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Boards.skin(mesh, _card)
	return m


# --- a monster truck that jumps over the race ---------------------------------------------------------------------

func _leap() -> void:
	var best := [0.0, 0.0]
	var s := 30.0
	while s < _track.length - 20.0:
		var i := _track.index_at(s)
		var run := 0.0
		if not _track.in_gap(s) and absf(_track.elev[i]) < 6.0:
			var both: Array = []
			for side: float in [1.0, -1.0]:
				var lat := 14.0
				while lat < 48.0 and _track.clearance(_at(s, side * lat) if lat < 20.0 else _track.pos_at(s) + _track.nrm[i] * side * lat, true) > Track.WIDTH * 0.5 + 2.8 and absf(_track.ground(_track.pos_at(s) + _track.nrm[i] * side * lat) - _track.elev[i]) < 3.0 \
						and not _scenery._keep_clear.any(func(c: Array) -> bool: return (_track.pos_at(s) + _track.nrm[i] * side * lat).distance_to(c[0]) < float(c[1]) * 0.7 + 2.0):
					lat += 2.0
				both.append(lat)
			run = minf(both[0], both[1])
		if run > best[0]:
			best = [run, s]
		s += 4.0
	if best[0] < 26.0:
		if OS.has_environment("WHERE"):
			print("%s: no room for show leap (%.0f)" % [_track.id, best[0]])
		return
	var from: float = best[1]
	var reach: float = best[0] - 2.0
	var i := _track.index_at(from)
	_where("leap", from)
	var mid := _track.pos_at(from)
	var frame := Node3D.new()
	frame.position = Vector3(mid.x, _track.elev[i], mid.y)
	frame.rotation.y = atan2(_track.nrm[i].x, _track.nrm[i].y)      # z across the road
	add_child(frame)
	const FOOT := 21.0
	const LIP := 12.6
	const HIGH := 3.4
	for side: float in [-1.0, 1.0]:
		var b := PaperKit.Builder.new(99)
		b.wear = 0.5
		var xf := Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), Vector3.ZERO)
		b.skin = PaperKit.PLANKS
		b.prism(PackedVector2Array([Vector2(-FOOT, -0.4), Vector2(-LIP, -0.4), Vector2(-LIP, HIGH), Vector2(-LIP - 2.4, HIGH * 0.66), Vector2(-LIP - 5.2, HIGH * 0.28)]), -2.4, 2.4, xf, Color("#a87a4c"))
		b.skin = PaperKit.CARD
		for k in 6:
			b.box(Vector3(-2.0 + k * 0.8, HIGH - 0.28, -LIP + 0.05), Vector3(0.8, 0.6, 0.06), xf, Color("#d8402c") if k % 2 else Color("#f0e8d6"))
		for x: float in [-2.6, 2.6]:
			Folds.strut(b, xf * Vector3(x, 0, -LIP - 0.2), xf * Vector3(x, 5.6, -LIP - 0.2), 0.16, Color("#d8d2c4"))
			b.box(Vector3(x + 0.6, 5.0, -LIP - 0.2), Vector3(1.2, 0.8, 0.05), xf, Color("#f0a92e"))
		_mesh_node(b, frame)
		var at := mid + _track.nrm[i] * side * 17.0
		_scenery._keep_clear.append([at, 6.0])
		_scenery._keep_clear.append([mid + _track.nrm[i] * side * (reach * 0.5 + 12.0), 4.0])
	var truck := Works.arena("monster", 5, _card, _world.prints)
	frame.add_child(truck)
	var puffs := _world.puffs(18, 2.6, 1.2)
	puffs.color = (_dust("#c79a6c"))
	puffs.spread = 50.0
	puffs.direction = Vector3.UP
	puffs.initial_velocity_min = 1.0
	puffs.initial_velocity_max = 4.0
	# There and back: it waits at one end, runs up, flies over the road, pulls up and turns round.
	var height := func(z: float) -> float:
		var a := absf(z)
		if a > FOOT:
			var p := mid + _track.nrm[i] * z
			return lerpf(0.0, _track.ground(p) - _track.elev[i], smoothstep(FOOT, FOOT + 5.0, a))
		if a > LIP:
			return HIGH * pow((FOOT - a) / (FOOT - LIP), 1.5)
		return HIGH + 3.6 * (1.0 - pow(z / LIP, 2.0))
	var state := {"t": 0.0, "dir": 1.0, "wait": 1.0, "air": false}
	const V := 17.0
	_acts.append(func(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
		var off := car.pos.distance_to(mid)
		if off > 120.0:
			puffs.emitting = false
			return
		if state.wait > 0.0:
			state.wait -= delta
			puffs.emitting = false
			# It goes when the player is nearly there.
			if state.wait <= 0.0 and off > 62.0:
				state.wait = 0.05
			if state.wait <= 0.0:
				state.t = 0.0
				if sfx and not quiet:
					sfx.play_at("turbo", mid, car.pos, 90.0, -8.0, 0.6)
			else:
				var turn := smoothstep(0.0, 1.2, 1.2 - state.wait)
				truck.position = Vector3(0, height.call(-state.dir * reach), -state.dir * reach)
				truck.rotation = Vector3(0, (0.0 if state.dir > 0.0 else PI) - PI * (1.0 - turn), 0)
				return
		state.t += delta
		var run: float = reach * 2.0
		var tt: float = state.t
		# Up to speed in the first part, and brakes in the last.
		var up := (reach - FOOT) / V * 2.0
		var d := 0.0
		if tt < up:
			d = 0.5 * V / up * tt * tt
		else:
			d = 0.5 * V * up + V * (tt - up)
			var brake := run - 0.5 * V * up
			if d > brake:
				var over := (d - brake) / V
				d = brake + V * over - 0.5 * V / up * over * over
				if over >= up:
					state.wait = 1.2
					state.dir = -state.dir
		var z: float = (-reach + minf(d, run)) * state.dir
		var y: float = height.call(z)
		var y2: float = height.call(z + 0.6 * state.dir)
		truck.position = Vector3(0, y, z)
		truck.rotation = Vector3(-atan2(y2 - y, 0.6) * (0.75 if absf(z) < LIP else 1.0), 0.0 if state.dir > 0.0 else PI, 0)
		var air := absf(z) < LIP
		if state.air and not air and sfx and not quiet:
			sfx.land(0.5 * clampf(1.0 - off / 90.0, 0.0, 1.0))
		state.air = air
		puffs.emitting = not air
		puffs.position = frame.transform * (truck.position + Vector3(0, 0.3, -2.0 * state.dir)))


# --- magma --------------------------------------------------------------------------------------------------------

## Bubbles that swell out of the lava beside the road, glow, and burst into drops.
func _bubbles() -> void:
	var spots: Array = _world.place.pools if _world.place and "pools" in _world.place else []
	if spots.is_empty():
		return
	var b := PaperKit.Builder.new(101)
	var hot := [Color("#ff8a24"), Color("#ffb43a"), Color("#f2601a")]
	Folds.lathe(b, Folds.I, [[1.0, -0.15], [0.96, 0.25], [0.74, 0.62], [0.38, 0.86], [0.0, 0.95]], hot, 10, 0.12)
	for k in b.c.size():
		b.c[k].a = 0.0 if (k / 3) % 5 > 0 else 1.0
	var drop := PaperKit.Builder.new(102)
	Folds.lathe(drop, Folds.I, [[0.0, -0.3], [0.26, 0.0], [0.0, 0.4]], [Color("#ffc85a"), Color("#ff8a24")], 5, 0.1)
	for k in drop.c.size():
		drop.c[k].a = 0.0
	const N := 26
	const DROPS := 5
	var domes := _many(b.mesh(), N)
	var drops := _many(drop.mesh(), N * DROPS)
	var all: Array = []
	for k in N:
		all.append([spots[_rng.randi() % spots.size()], _rng.randf() * -5.0, _rng.randf_range(0.7, 1.9), _rng.randf_range(1.6, 3.0), _rng.randf() * TAU])
	var none := Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0))
	_acts.append(func(delta: float, car: Car, _sfx: Sfx, _quiet: bool) -> void:
		for k in N:
			var q: Array = all[k]
			q[1] += delta
			var t: float = q[1] / float(q[3])
			var at: Vector3 = q[0]
			if t > 1.35 or (t < 0.0 and Vector2(at.x, at.z).distance_to(car.pos) > 75.0):      # the next one comes up near the player
				var pick: Vector3 = spots[_rng.randi() % spots.size()]
				for go in 6:
					if Vector2(pick.x, pick.z).distance_to(car.pos + car.vel) < 58.0:
						break
					pick = spots[_rng.randi() % spots.size()]
				q[0] = pick
				q[1] = _rng.randf() * -1.6
				q[2] = _rng.randf_range(0.7, 2.1)
				t = -1.0
			var big: float = q[2]
			var grown := 0.0
			if t > 0.0 and t < 1.0:
				grown = pow(t, 0.7) * (1.0 + 0.05 * sin(_t * 9.0 + k))
			domes.set_instance_transform(k, Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3(big, big * (0.6 + 0.6 * t), big) * grown), at) if grown > 0.0 else none)
			for d in DROPS:
				var u := (t - 1.0) * float(q[3])
				if t < 1.0:
					drops.set_instance_transform(k * DROPS + d, none)
					continue
				var a := TAU * d / DROPS + float(q[4])
				var p := at + Vector3(cos(a) * big * (0.4 + 2.2 * u), big + 6.0 * u - 11.0 * u * u, sin(a) * big * (0.4 + 2.2 * u))
				drops.set_instance_transform(k * DROPS + d, Transform3D(Basis().scaled(Vector3.ONE * big * 0.8), p) if p.y > at.y - 0.4 else none))


func _many(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for k in count:
		mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _card
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(1000, 90, 1000))
	add_child(node)
	return mm
