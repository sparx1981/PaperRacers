class_name RoadTrain
extends Railway
## A line on the ground that runs beside the road, swings under one of its jumps and goes off into a hill. The train keeps a
## little ahead of the player all the way, so that they leap over its carriages.

const LEAD := 27.0        # metres the engine is past the crossing as the player goes over it

var _curve := Curve2D.new()
var _cross_s := 0.0
var _cross_d := 0.0
var _live := false


## `line`: points in tracks.gd's own [x, z], from where the train comes in to where it goes out. `cross`: where the road goes over it.
func lay(place: Place, line: Array, cross: Vector2) -> void:
	_track = place._track
	_card = place._mat
	_kind = "western"
	_high = 0.12
	var pts := line.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
	if _track.back:
		pts.reverse()
	var n := pts.size()
	_curve.bake_interval = 0.5
	for k in n:
		var way: Vector2 = ((pts[mini(k + 1, n - 1)] as Vector2) - pts[maxi(k - 1, 0)]) / 6.0
		_curve.add_point(pts[k], -way, way)
	_long = _curve.get_baked_length()
	_cross_d = _curve.get_closest_offset(cross)
	_cross_s = _track._nearest_s_of(cross)
	_rails()
	_make_train(place._world)
	_live = false


func _at(d: float) -> Transform2D:
	return _curve.sample_baked_with_rotation(clampf(d, 0.0, _long))


func _rails() -> void:
	var step := 1.0
	var d := 0.0
	var b := PaperKit.Builder.new(61)
	var side := func(at: float, out: float, y: float) -> Vector3:
		var x := _at(at)
		var p := x.origin + x.x.orthogonal().normalized() * out
		return Vector3(p.x, y, p.y)
	while d < _long - 0.01:
		var e := minf(d + step, _long)
		var k := int(d / step)
		var stone := PaperKit.lin([Color("#a98f72"), Color("#9c8468"), Color("#b39a7e")][k % 3])
		b.quad(side.call(d, -1.7, 0.04), side.call(d, 1.7, 0.04), side.call(e, 1.7, 0.04), side.call(e, -1.7, 0.04), Vector3.UP, stone)
		for s: float in [-1.0, 1.0]:
			var out: Vector3 = (side.call(d, s, 0.0) - side.call(d, 0.0, 0.0)) + Vector3.UP * 0.4
			b.quad(side.call(d, s * 1.7, 0.04), side.call(e, s * 1.7, 0.04), side.call(e, s * 2.4, -0.3), side.call(d, s * 2.4, -0.3), out.normalized(), stone)
			b.quad(side.call(d, s * 0.74, 0.2), side.call(e, s * 0.74, 0.2), side.call(e, s * 0.88, 0.2), side.call(d, s * 0.88, 0.2), Vector3.UP, PaperKit.lin(Color("#c9ced2")))
			b.quad(side.call(d, s * 0.72, 0.04), side.call(e, s * 0.72, 0.04), side.call(e, s * 0.74, 0.2), side.call(d, s * 0.74, 0.2), -out, PaperKit.lin(Color("#7a5f50")))
			b.quad(side.call(d, s * 0.9, 0.04), side.call(e, s * 0.9, 0.04), side.call(e, s * 0.88, 0.2), side.call(d, s * 0.88, 0.2), out, PaperKit.lin(Color("#7a5f50")))
		var x := _at(d + 0.5)
		b.box(Vector3(0, 0.07, 0), Vector3(2.7, 0.12, 0.36), Transform3D(Basis(Vector3.UP, atan2(x.x.x, x.x.y)), Vector3(x.origin.x, 0, x.origin.y)), Color("#6b4d38").darkened(0.08 * (k % 3)))
		d += step
		if k % 90 == 89 or d >= _long - 0.01:      # in lengths, so that what is out of sight is not drawn
			_add(b)
			b = PaperKit.Builder.new(61 + k)


## How far p is from the line, for whoever lays out the land.
static func off(p: Vector2, line: Array) -> float:
	var best := INF
	for k in line.size() - 1:
		var a := Vector2(line[k][0], line[k][1])
		var c := Vector2(line[k + 1][0], line[k + 1][1])
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, c)))
	return best


func update(delta: float, car: Car, sfx: Sfx, quiet: bool) -> void:
	var left := wrapf(_cross_s - car.s, -_track.length * 0.5, _track.length * 0.5)
	var want := _cross_d + LEAD - left      # where the engine ought to be
	if not _live:
		if want > -20.0 and want < _cross_d - 30.0 and left > 0.0 and not quiet:
			_live = true
			_head = maxf(want, 0.0)
			_pace = maxf(car.speed(), 12.0)
			_whistled = false
	if not _live:
		for c: Array in _cars:
			(c[0] as Node3D).visible = false
		_smoke.emitting = false
		return
	var pace := clampf(car.speed() + (want - _head) * 0.9, 9.0, 46.0) if left > -30.0 else 24.0
	_pace = lerpf(_pace, pace, 1.0 - exp(-4.0 * delta))
	_head += _pace * delta
	_turn += _pace * delta
	for c: Array in _cars:
		var at: float = _head - c[1]
		var node: Node3D = c[0]
		node.visible = at > 0.0 and at < _long
		if not node.visible:
			continue
		var fore := _at(at + 2.6).origin
		var aft := _at(at - 2.6).origin
		var p := (fore + aft) * 0.5
		var w := fore - aft
		node.position = Vector3(p.x, _high + 0.02 + 0.012 * sin(_turn * 1.7 + float(c[1])), p.y)
		node.rotation = Vector3(0, atan2(w.x, w.y), 0.008 * sin(_turn * 0.9 + float(c[1])))
		for wheel: Node3D in c[2]:
			wheel.rotation.x = _turn / float(c[3])
	for r: Array in _rods:
		var a: float = _turn / float(r[1]) + (0.0 if r[2] > 0.0 else PI * 0.5)
		(r[0] as Node3D).position = Vector3(0, float(r[1]) + 0.03 + cos(a) * 0.4, sin(a) * 0.4)
	var engine: Node3D = _cars[0][0]
	_smoke.emitting = engine.visible
	if engine.visible:
		_smoke.position = engine.transform * Vector3(0, 4.5, 3.0)
		if not _whistled and _head > _cross_d - 75.0:
			_whistled = true
			if sfx and not quiet:
				sfx.play_at("whistle", Vector2(engine.position.x, engine.position.z), car.pos, 110.0, -8.0, 1.0)
	if _head - _train > _long:
		_live = false


## Where the engine is, for its sound, or far away.
func engine_at() -> Vector2:
	var engine: Node3D = _cars[0][0]
	return Vector2(engine.position.x, engine.position.z) if engine.visible else Vector2(9999, 9999)
