class_name Burrow
extends Node3D
## A covered stretch of road: a mine, a saloon, an ice cave, the inside of a pyramid. The walls stand for good. The roof is in
## panels, a pair to every few metres, hinged along the tops of the walls. Seen from above they fold away over the car and shut
## behind it; the low cameras duck and drive in under it with the roof shut.

var chased := false      # the camera is a low one
var from := 0.0
var to := 0.0

var _track: Track
var _place: Place
var _panels: Array = []      # [node, its closed basis, lap distance, how far open, how far it turns, opens this far ahead, shuts this far behind, speed]
var _left := 7.0             # how far the walls stand from the middle, for the lap as it is drawn
var _right := 7.0
var _tall := 5.6
var _wide_open := 2.2


## `ends`: [[x, z], [x, z]] from tracks.gd. `how`: left, right, tall, each (metres to a panel), open (how far a panel turns), and
##   wall(b, long, k)        fills one bay of wall. Its origin is the foot of the wall, +x is into the road, z along it from -long / 2
##   lid(b, wide, long, k)   one panel: hinged along z at its origin, reaching out along +x to the middle of the road
##   floor(b, long, k)       anything on the ground of a bay, +x to the left of the lap as it is drawn (may be left out)
func dig(place: Place, ends: Array, how: Dictionary) -> void:
	_place = place
	_track = place._track
	_left = how.get("left", 7.0)
	_right = how.get("right", 7.0)
	_tall = how.get("tall", 5.6)
	_wide_open = how.get("open", 2.2)
	var run := _track._stretch(ends)
	from = run.x
	to = run.y
	if to < from:
		to += _track.length
	var n := maxi(int(round((to - from) / float(how.get("each", 5.0)))), 1)
	var long := (to - from) / n
	var walls := PaperKit.Builder.new(17)
	var lids := {}
	for k in n:
		var s := from + (k + 0.5) * long
		var bay := k if not _track.back else n - 1 - k
		for side: float in [1.0, -1.0]:
			var xf := _face(s, side)
			(how.wall as Callable).call(walls, xf, long + 0.06, bay, side)
			if how.has("lid"):
				var key := [bay % 3, side]
				if not lids.has(key):
					var b := PaperKit.Builder.new(30 + bay % 3)
					(how.lid as Callable).call(b, _left if side > 0.0 else _right, long + 0.05, bay % 3)
					lids[key] = b.mesh()
				var node := place.node_of(lids[key], how.get("mat"))
				node.transform = Transform3D(xf.basis, xf.origin + Vector3(0, _tall, 0))
				add_child(node)
				_panels.append([node, xf.basis, s, 0.0, _wide_open, 30.0, 15.0, 3.6])
		if how.has("floor"):
			var mid := _on(s) * (Transform3D() if not _track.back else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
			(how.floor as Callable).call(walls, mid, long + 0.06, bay)
	place.add(walls, how.get("mat"), true, self)
	_roofs()
	_track.hall(from, to, _left if _track.hand > 0.0 else _right, _right if _track.hand > 0.0 else _left)


func _roofs() -> void:
	var s := from + 1.0
	while s < to:
		_track.roof(s)
		s += 6.0


## Something great over the road, a tree or a pyramid, in two halves that part like the pages of a pop-up book for a camera
## that looks from above. Each half is drawn with +z along the lap as tracks.gd has it, x = 0 where they meet, the left one toward +x.
## They hang at x = `hinge.x`, y = `hinge.y` and lean out by `turn`.
func split(place: Place, ends: Array, left: Node3D, right: Node3D, hinge: Vector2, turn: float) -> void:
	_place = place
	_track = place._track
	var run := _track._stretch(ends)
	from = run.x
	to = run.y if run.y > run.x else run.y + _track.length
	var mid := (from + to) * 0.5
	var xf := _on(mid) * (Transform3D() if not _track.back else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	for s: float in [1.0, -1.0]:
		var half := left if s > 0.0 else right
		var hung := Node3D.new()
		hung.transform = xf * Folds.at(s * hinge.x, hinge.y, 0)
		half.position = Vector3(-s * hinge.x, -hinge.y, 0)
		hung.add_child(half)
		add_child(hung)
		_panels.append([hung, xf.basis, mid, 0.0, -s * turn, (to - from) * 0.5 + 42.0, (to - from) * 0.5 + 6.0, 1.7])
	_roofs()


## The foot of the wall on one side at s: +x into the road, y up. `side` 1 is the left of the lap as it is drawn.
func _face(s: float, side: float) -> Transform3D:
	var lat := side * _track.hand
	var xf := _on(s, lat * (_left if side > 0.0 else _right))
	return xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if lat > 0.0 else xf


## As Place.along, to the centimetre: bays that are a hand's breadth out leave cracks.
func _on(s: float, lat := 0.0) -> Transform3D:
	var n := _track.pts.size()
	var at := s / _track.length * n
	var i := posmod(int(floorf(at)), n)
	var p := _track.pts[i].lerp(_track.pts[(i + 1) % n], at - floorf(at)) + _track.nrm[i] * lat
	return Transform3D(Basis(Vector3.UP, atan2(_track.tang[i].x, _track.tang[i].y)), Vector3(p.x, _track.deck(s), p.y))


## The middle of the road at one of its two ends (0 is the first in tracks.gd), +z facing out.
func mouth(which: int, out := 0.0) -> Transform3D:
	var first := (which == 0) != _track.back      # the end the traffic comes in by
	var xf := _on(from if first else to)
	return xf * Transform3D(Basis(Vector3.UP, PI if first else 0.0), Vector3.ZERO) * Folds.at(0, 0, out)


func update(delta: float, car: Car) -> void:
	for p: Array in _panels:
		var ahead := wrapf(float(p[2]) - car.s, -_track.length * 0.5, _track.length * 0.5)
		var want := 1.0 if not chased and ahead > -float(p[6]) and ahead < float(p[5]) else 0.0
		if p[3] == want:
			continue
		p[3] = move_toward(p[3], want, delta * float(p[7]) * (1.0 if want > 0.0 else 0.45))
		var e: float = p[3]
		(p[0] as Node3D).basis = (p[1] as Basis) * Basis(Vector3.BACK, float(p[4]) * (e * e * (3.0 - 2.0 * e) + sin(e * PI) * 0.06))


## Whether the car is inside, for sounds.
func holds(car: Car) -> bool:
	return car.s > from and car.s < to
