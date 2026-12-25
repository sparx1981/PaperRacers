class_name DentJob
extends RefCounted
## What a knock does to the shape of a car, worked out on another thread so that no frame waits for it: folds the card in,
## tears it, cuts out the panels that have sprung open and collects the paintwork other cars have rubbed against. Never
## touches the scene: car_damage.gd hands over the arrays, and puts the finished ones on the car.

const RUB_TALL := 0.9      # metres of bodywork from top to bottom of a strip of the rub map
static var FACES: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]      # +x, -x, front, rear: the strips in order

signal ready

## One surface of loose triangles, with the shape it had when new.
class Soup:
	static var SLOTS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]
	var a: Array = []
	var rest: PackedVector3Array
	var spans: Array = []      # of what it was joined together from: [from, to, middle], if `parts` said so
	var long := PackedInt32Array()      # where the triangles start that are large enough to fold
	var looked := false
	var raised := PackedByteArray()      # a 1 for every triangle that is printed on another; empty if nobody knows

	static func of(b: PaperKit.Builder) -> Soup:
		var it := Soup.new(null)
		it.a.resize(Mesh.ARRAY_MAX)
		it.a[Mesh.ARRAY_VERTEX] = b.v
		it.a[Mesh.ARRAY_NORMAL] = b.n
		it.a[Mesh.ARRAY_COLOR] = b.c
		var mask := PackedVector2Array()
		mask.resize(b.v.size())
		mask.fill(Vector2.RIGHT)
		it.a[Mesh.ARRAY_TEX_UV2] = mask
		it.rest = b.v.duplicate()
		return it

	func _init(mesh: Mesh, parts: Array = []) -> void:
		if mesh == null:
			return
		var from := mesh.surface_get_arrays(0)
		a.resize(Mesh.ARRAY_MAX)
		var index: Variant = from[Mesh.ARRAY_INDEX]
		for slot: int in SLOTS:
			if from[slot] == null or from[slot].is_empty():
				continue
			if index == null or index.is_empty():
				a[slot] = from[slot]
				continue
			var loose: Variant = from[slot].duplicate()
			loose.resize(index.size())
			for i: int in index.size():
				loose[i] = from[slot][index[i]]
			a[slot] = loose
		spans = parts
		if index != null and not index.is_empty():
			spans = []
			var at := 0
			for part: Array in parts:
				var begin := at
				while at < index.size() and index[at] < part[1]:
					at += 1
				spans.append([begin, at, part[2]])
		rest = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()


# given
var shell: Soup
var glass: Soup
var bolts: Soup            # the detailed car's fittings
var bars := {}             # "bf", "br": the bumpers
var others: Array = []     # more soups that bend along: the insides of doors and bays
var hits: Array = []       # {center, outward, radius, crush, torn}
var seams := {}            # zone -> PanelCut.Seam
var to_furnish: Array = []      # zones that open for the first time
var past: Array = []       # all hits so far, these included
var car: Dictionary
var shape: Dictionary
var flaps_left := 0
var lost: Array = []       # zones whose panel has gone: cut it out and throw it away
var owners := {}           # a loose part -> the box whose fittings go with it
var rubbed := {}           # 0 to 3 -> true: the faces that have been rubbed
var rub_height := 0.6
var finished := false      # the detailed car, whose UV2 says what is paint
var wheel := Vector3.ZERO
var wheel_r := 0.4
var half := Vector2.ONE    # half width, half length
var fine := 0.06           # the longest edge squared left in a dent
# made
var body: Array
var moving := {}           # zone -> arrays
var pane: Array
var fixings: Array
var carried := {}          # a loose part -> arrays
var scuffs := {}           # "" for the shell, or the part they are on -> arrays
var rooms := {}            # zone -> [cards, glass or null], as soups
var took := 0              # microseconds
var _task := -1


## One car after the other: a pile-up would otherwise take every core of the phone. And never loop over a `const` list or a
## list written out in the code (`for x in [1, 2]`) in anything this thread and the game can run at the same time: the engine
## hands both the same scratch value, and each gets the other's.
static var _queue: Array[DentJob] = []
static var _busy: DentJob


func start(first := false) -> void:
	if first:
		_queue.push_front(self)
	else:
		_queue.append(self)
	_next()


static func _next() -> void:
	while _busy == null and not _queue.is_empty():
		var job: DentJob = _queue.pop_front()
		if job.ready.get_connections().is_empty():      # its car has gone
			continue
		_busy = job
		job._task = WorkerThreadPool.add_task(job._run, false, "Dents")


func _run() -> void:
	var began := Time.get_ticks_usec()
	work()
	took = Time.get_ticks_usec() - began
	_done.call_deferred(self)


func _done(_alive: RefCounted) -> void:      # reaped even if the car is gone by now
	if _busy != self:      # already waited for, see close()
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_busy = null
	ready.emit()
	_next()


## The game is closing: nothing may still be at work when the engine is taken apart.
static func close() -> void:
	_queue.clear()
	if _busy:
		WorkerThreadPool.wait_for_task_completion(_busy._task)
		_busy = null


func work() -> void:
	for hit: Dictionary in hits:
		_refine(shell, hit)
		_dent(hit)
		for other: Soup in [glass, bolts] + bars.values() + others:
			if other:
				_refine(other, hit)
				follow(other, hit)
	body = shell.a
	pane = glass.a if glass else []
	for zone: String in seams:
		body = _split(body, seams[zone], zone)
		if glass and seams[zone].outward.x != 0.0:
			pane = _without_pane(pane, seams[zone])
	for zone: String in lost:
		moving.erase(zone)
	for zone: String in to_furnish:
		if not moving.has(zone):
			continue
		var made := PanelCut.insides(seams[zone], zone, car, shape)
		rooms[zone] = []
		for b: PaperKit.Builder in made:
			if b == null or b.v.is_empty():
				rooms[zone].append(null)
				continue
			var soup := Soup.of(b)
			if finished and b == made[0]:
				CarFinish.finished(soup.a, car)
			for hit: Dictionary in past:
				_refine(soup, hit)
				follow(soup, hit)
			rooms[zone].append(soup)
	if bolts:
		_share_out()
	if not rubbed.is_empty():
		_rubbings("", body)
		for zone: String in moving:
			_rubbings(zone, moving[zone])
		for bar: String in bars:
			_rubbings(bar, bars[bar].a)


# --- dents ---------------------------------------------------------------------------------------------------------

## Long edges near the blow are halved until the card can fold there. Whether an edge is halved depends on the edge alone,
## so both its triangles agree and no crack opens.
func _refine(soup: Soup, hit: Dictionary) -> void:
	var at: Vector3 = hit.center
	var reach: float = hit.radius
	reach *= reach
	if not soup.spans.is_empty():      # joined from small parts that have to keep their places
		return
	var rest := soup.rest
	if not soup.looked:
		soup.looked = true
		for i in range(0, rest.size(), 3):
			var a := rest[i]
			var b := rest[i + 1]
			if a.distance_squared_to(b) > fine or b.distance_squared_to(rest[i + 2]) > fine or a.distance_squared_to(rest[i + 2]) > fine:
				soup.long.append(i)
	for i in soup.long.duplicate():
		if not (_halve(rest[i], rest[i + 1], at, reach) or _halve(rest[i + 1], rest[i + 2], at, reach) or _halve(rest[i + 2], rest[i], at, reach)):
			continue
		var first := true
		var stack: Array = [[_corner(soup, i), _corner(soup, i + 1), _corner(soup, i + 2)]]
		while not stack.is_empty():
			var t: Array = stack.pop_back()
			var edge := -1
			var longest := 0.0
			for e in 3:
				var long: float = (t[e][0] as Vector3).distance_squared_to(t[(e + 1) % 3][0])
				if long > longest and _halve(t[e][0], t[(e + 1) % 3][0], at, reach):
					longest = long
					edge = e
			if edge < 0:
				_lay(soup, t, i if first else -1, i)
				first = false
				continue
			var a: Array = t[edge]
			var b: Array = t[(edge + 1) % 3]
			var c: Array = t[(edge + 2) % 3]
			var m := []
			for k in a.size():
				m.append(a[k].lerp(b[k], 0.5) if a[k] != null else null)
			stack.append([a, m, c])
			stack.append([m, b, c])


func _halve(a: Vector3, b: Vector3, at: Vector3, reach: float) -> bool:
	return a.distance_squared_to(b) > fine and Geometry3D.get_closest_point_to_segment(at, a, b).distance_squared_to(at) < reach


func _corner(soup: Soup, i: int) -> Array:
	var out := [soup.rest[i]]
	for slot: int in Soup.SLOTS:
		out.append(soup.a[slot][i] if soup.a[slot] != null else null)
	return out


func _lay(soup: Soup, t: Array, at: int, like: int) -> void:
	if at < 0:
		soup.long.append(soup.rest.size())
		if not soup.raised.is_empty():
			soup.raised.append(soup.raised[like / 3])
	for k in 3:
		if at < 0:
			soup.rest.append(t[k][0])
		else:
			soup.rest[at + k] = t[k][0]
		for s in Soup.SLOTS.size():
			if soup.a[Soup.SLOTS[s]] == null:
				continue
			if at < 0:
				soup.a[Soup.SLOTS[s]].append(t[k][s + 1])
			else:
				soup.a[Soup.SLOTS[s]][at + k] = t[k][s + 1]


func _dent(hit: Dictionary) -> void:
	var at: Vector3 = hit.center
	var outward: Vector3 = hit.outward
	var near: float = hit.radius * hit.radius
	var rest := shell.rest
	var v: PackedVector3Array = shell.a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = shell.a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = shell.a[Mesh.ARRAY_COLOR]
	var w: Variant = shell.a[Mesh.ARRAY_TEX_UV2]
	var bent := {}
	var printed := not shell.raised.is_empty()
	var known := {}      # several triangles meet in most corners
	for i in rest.size():
		var p := rest[i]
		if p.distance_squared_to(at) < near:
			var now: Variant = known.get(p)
			if now == null:
				now = crushed(p, v[i], hit)
				known[p] = now
			if printed and shell.raised[i / 3] == 1:      # or a number would sink into the folds of the larger triangles under it
				now += outward * 0.014 * (1.0 - p.distance_to(at) / hit.radius)
			if now != v[i]:
				bent[i - i % 3] = true
				v[i] = now
	var edge := PackedInt32Array()      # corners the card could tear at
	for i: int in bent:
		var normal := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
		if normal.length_squared() > 1e-12:
			normal = normal.normalized()
			if normal.dot(n[i]) < 0.0:
				normal = -normal
			n[i] = normal
			n[i + 1] = normal
			n[i + 2] = normal
		for k in range(i, i + 3):
			if c[k].a < 0.01:      # a smashed lens shows its dark socket and bits of foil
				var off := rest[k] - at
				off.y *= 1.55
				if off.length() < hit.radius * 0.62:
					c[k] = Color(0.045, 0.039, 0.035).lerp(Color(0.57, 0.52, 0.44), pow(absf(sin(float(k / 3) * 13.57)), 8.0) * 0.72)
			elif n[k].dot(outward) > 0.35:
				var worn := smoothstep(0.035, 0.18, rest[k].distance_to(v[k])) * 0.18
				c[k] = c[k].lerp(Color(0.28, 0.24, 0.20, c[k].a), worn)
				if hit.torn and (not finished or (w != null and absf(w[k].y - 0.1) < 0.03)) and (rest[k] - at).dot(outward) > -0.3:
					edge.append(k)
	if hit.torn and flaps_left > 0 and not edge.is_empty():
		_tear(hit, edge)


## Ragged flaps of card stand up round the dent, showing the pale core. They are part of the bodywork: each hangs on a corner
## of it, goes where that corner goes, and opens with the door it is on.
func _tear(hit: Dictionary, edge: PackedInt32Array) -> void:
	var at: Vector3 = hit.center
	var outward: Vector3 = hit.outward
	var along := outward.cross(Vector3.UP)
	var used := {}
	for k in 5:
		var a := TAU * (k + randf() * 0.6) / 5.0
		var out := along * cos(a) + Vector3.UP * sin(a) * 0.6
		var spot: Vector3 = at + out * (0.20 + hit.crush * 1.6)
		var best := -1
		var least := 0.32 * 0.32
		for i in edge:
			var far := shell.rest[i].distance_squared_to(spot)
			if far < least:
				least = far
				best = i
		if best < 0 or used.has(shell.rest[best]):
			continue
		used[shell.rest[best]] = true
		flaps_left -= 1
		var base: Vector3 = shell.a[Mesh.ARRAY_VERTEX][best]
		var moved: Vector3 = base - shell.rest[best]
		var skin: Vector3 = shell.a[Mesh.ARRAY_NORMAL][best]
		var way := (out - skin * out.dot(skin)).normalized()
		var wide := way.cross(skin).normalized() * randf_range(0.035, 0.075)
		var tip := base + (way * 0.75 + skin * 0.55 + Vector3.UP * 0.1) * randf_range(0.07, 0.17)
		base -= skin * 0.004
		var split := tip + wide * randf_range(-0.5, 0.5) - way * 0.03
		for flap: Array in [[base - wide, base + wide, tip], [base + wide, base + wide * 0.55 + (tip - base) * 0.62, split]]:
			var normal: Vector3 = ((flap[2] - flap[0]) as Vector3).cross(flap[1] - flap[0]).normalized()
			if normal.dot(outward + Vector3.UP * 0.6) < 0.0:
				normal = -normal
				flap = [flap[1], flap[0], flap[2]]
			_flap(flap, normal, PaperKit.lin(PaperKit.CREAM), moved)
			_flap([flap[1], flap[0], flap[2]], -normal, PaperKit.lin(PaperKit.KRAFT), moved)


func _flap(p: Array, normal: Vector3, ink: Color, moved: Vector3) -> void:
	if not shell.raised.is_empty():
		shell.raised.append(0)
	for q: Vector3 in p:
		shell.rest.append(q - moved)
		shell.a[Mesh.ARRAY_VERTEX].append(q)
		shell.a[Mesh.ARRAY_NORMAL].append(normal)
		shell.a[Mesh.ARRAY_COLOR].append(ink)
		if shell.a[Mesh.ARRAY_TEX_UV] != null:
			shell.a[Mesh.ARRAY_TEX_UV].append(Vector2(9, 9))
		if shell.a[Mesh.ARRAY_TEX_UV2] != null:
			shell.a[Mesh.ARRAY_TEX_UV2].append(Vector2(9, 0) if finished else Vector2.RIGHT)


## Glass, bumpers and bolted-on parts go in with the bodywork they sit in.
func follow(soup: Soup, hit: Dictionary) -> void:
	var v: PackedVector3Array = soup.a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = soup.a[Mesh.ARRAY_NORMAL]
	var near: float = hit.radius * hit.radius
	for i in range(0, v.size(), 3):
		var bent := false
		for k in range(i, i + 3):
			if soup.rest[k].distance_squared_to(hit.center) < near:
				v[k] = crushed(soup.rest[k], v[k], hit)
				bent = true
		if bent:
			var normal := (v[i + 2] - v[i]).cross(v[i + 1] - v[i])
			if normal.length_squared() > 1e-12:
				normal = normal.normalized()
				if normal.dot(n[i]) < 0.0:
					normal = -normal
				if n[i] == n[i + 1]:      # a flat facet, not a round one
					n[i] = normal
					n[i + 1] = normal
					n[i + 2] = normal


## Where a point ends up. The card creases along a slanting line and bulges beside it; the arches keep clear of the wheels and
## the lamps at the ends move as one. From Paper Rally's damage_job.gd, a little deeper.
func crushed(rest: Vector3, now: Vector3, hit: Dictionary) -> Vector3:
	var outward: Vector3 = hit.outward
	var off: Vector3 = rest - hit.center
	off.y *= 1.55
	var far := off.length()
	if far >= hit.radius:
		return now
	var falloff := 1.0 - smoothstep(0.0, hit.radius, far)
	var across := off.z if outward.x != 0.0 else off.x
	var seam := absf(across * signf(outward.x + outward.z) + 0.42 * off.y - 0.23 * off.dot(outward))
	var crease := 1.0 - smoothstep(0.02, 0.30, seam)
	var shoulder := 1.0 - smoothstep(0.0, 0.24, absf(seam - 0.36))
	var way := Vector3.UP * (0.2 + 0.72 * shoulder - 0.22 * crease) - outward * (0.83 + 0.94 * crease - 0.33 * shoulder)
	var side := absf(wheel.x)
	var radial := Vector2(rest.z - signf(rest.z) * absf(wheel.z), rest.y - wheel.y)
	var from_hub := radial.length()
	var near_wheel := smoothstep(side - 0.24, side, absf(rest.x))
	var arch := near_wheel * (1.0 - smoothstep(wheel_r + 0.11, wheel_r + 0.30, from_hub))
	if arch > 0.0:
		way = way.lerp(Vector3(signf(rest.x), 0, 0) * (0.25 + 0.62 * shoulder - 0.34 * crease) + Vector3.UP * (0.18 + 0.58 * shoulder), arch)
	var fascia := smoothstep(half.y - 0.38, half.y - 0.13, absf(rest.z))
	way = way.lerp(-outward + Vector3.UP * 0.14, fascia)
	var moved := (now - rest + way * float(hit.crush) * falloff).limit_length(0.17 - 0.04 * fascia)
	if near_wheel > 0.0 and from_hub > 0.0 and from_hub < wheel_r + 0.20:
		var there := radial + Vector2(moved.z, moved.y)
		var clear := minf(from_hub, wheel_r + 0.046)
		if there.length_squared() < clear * clear:
			var push := there.normalized() * clear - there
			moved += Vector3(0.0, push.y, push.x) * near_wheel
	return rest + moved


# --- panels --------------------------------------------------------------------------------------------------------

## Everything inside the seam's box goes to `moving[zone]`, with a dark lining behind it; the edges of the hole are lined too.
func _split(source: Array, seam: PanelCut.Seam, zone: String) -> Array:
	var fixed := _copied(source)
	var lid := _empty(source)
	var v: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var out: PackedVector3Array = fixed[Mesh.ARRAY_VERTEX]
	var lo := seam.bounds.position
	var hi := seam.bounds.end
	var door := seam.outward.x != 0.0
	for i in range(0, v.size(), 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		if (a.x < lo.x and b.x < lo.x and c.x < lo.x) or (a.x > hi.x and b.x > hi.x and c.x > hi.x) \
				or (a.y < lo.y and b.y < lo.y and c.y < lo.y) or (a.y > hi.y and b.y > hi.y and c.y > hi.y) \
				or (a.z < lo.z and b.z < lo.z and c.z < lo.z) or (a.z > hi.z and b.z > hi.z and c.z > hi.z) or (a == b and b == c):
			continue
		var poly := []
		for j in range(i, i + 3):
			var corner := []
			for slot: int in Soup.SLOTS:
				corner.append(source[slot][j] if source[slot] != null else null)
			poly.append(corner)
		var first := a.min(b).min(c)
		var last := a.max(b).max(c)
		out[i + 1] = a
		out[i + 2] = a
		for dim in 3:
			if poly.size() >= 3 and first[dim] < lo[dim]:
				poly = _slice(poly, dim, lo[dim], 1.0, fixed)
			if poly.size() >= 3 and last[dim] > hi[dim]:
				poly = _slice(poly, dim, hi[dim], -1.0, fixed)
		if poly.size() < 3:
			continue
		_emit(lid, poly)
		var lining := []
		for corner: Array in poly:
			var back := corner.duplicate()
			if door:
				back[0].x = seam.pivot.x - seam.outward.x * 0.122
			else:
				back[0] -= seam.outward * 0.025
			back[1] = -back[1]
			_dark(back)
			lining.append(back)
		for j in poly.size():      # the thickness of the panel along its cut edges
			for dim: int in ([1, 2] if door else [0, 2]):
				for edge: float in [lo[dim], hi[dim]]:
					if absf(poly[j][0][dim] - edge) < 0.0001 and absf(poly[j - 1][0][dim] - edge) < 0.0001:
						_emit(lid, [lining[j], lining[j - 1], poly[j - 1], poly[j]])
						if not door:
							_wall(fixed, poly[j], poly[j - 1], lo.y)
		lining.reverse()
		_emit(lid, lining)
		if door:      # the dark of the doorway
			var recess := []
			for corner: Array in poly:
				var in_there := corner.duplicate()
				in_there[0] -= seam.outward * 0.012
				_dark(in_there)
				recess.append(in_there)
			_emit(fixed, recess)
	if not (lid[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		moving[zone] = lid
	return fixed


static func _dark(corner: Array) -> void:
	corner[2] = Color(0.043, 0.035, 0.031)
	if corner[4] != null:
		corner[4] = Vector2.RIGHT


## From the edge of a lid's opening straight down to the floor of the bay, seen from both sides.
func _wall(fixed: Array, a: Array, b: Array, floor_y: float) -> void:
	var wall := [a.duplicate(), b.duplicate(), b.duplicate(), a.duplicate()]
	wall[2][0].y = floor_y
	wall[3][0].y = floor_y
	for corner: Array in wall:
		_dark(corner)
	_emit(fixed, wall)
	wall.reverse()
	_emit(fixed, wall)


func _slice(poly: Array, dim: int, edge: float, way: float, fixed: Array) -> Array:
	var inside := []
	var outside := []
	var a: Array = poly.back()
	var da: float = (a[0][dim] - edge) * way
	for b: Array in poly:
		var db: float = (b[0][dim] - edge) * way
		if (da < 0.0) != (db < 0.0):
			var cut := []
			for k in b.size():
				cut.append(a[k].lerp(b[k], da / (da - db)) if a[k] != null else null)
			cut[0][dim] = edge
			inside.append(cut)
			outside.append(cut)
		if db >= 0.0:
			inside.append(b)
		else:
			outside.append(b)
		a = b
		da = db
	_emit(fixed, outside)
	return inside


static func _emit(to: Array, poly: Array) -> void:
	for i in range(1, poly.size() - 1):
		for corner: Array in [poly[0], poly[i], poly[i + 1]]:
			for s in Soup.SLOTS.size():
				if corner[s] != null:
					to[Soup.SLOTS[s]].append(corner[s])


static func _copied(from: Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in Soup.SLOTS:
		out[slot] = from[slot].duplicate() if from[slot] != null else null
	return out


static func _empty(like: Array) -> Array:
	var out := _copied(like)
	for slot: int in Soup.SLOTS:
		if out[slot] != null:
			out[slot].clear()
	return out


## The door has taken its window with it; the rear quarter glass stays.
func _without_pane(from: Array, seam: PanelCut.Seam) -> Array:
	var out := _empty(from)
	var v: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	for i in range(0, v.size(), 3):
		var tri := []
		for k in range(i, i + 3):
			var corner := []
			for slot: int in Soup.SLOTS:
				corner.append(from[slot][k] if from[slot] != null else null)
			tri.append(corner)
		var middle := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		if middle.dot(seam.outward) > 0.32 and absf(n[i].x) > 0.65:
			var kept := []
			var a: Array = tri[2]
			for b: Array in tri:
				var da: float = (a[0] - seam.rear_edge).dot(seam.rear_normal)
				var db: float = (b[0] - seam.rear_edge).dot(seam.rear_normal)
				if (da < 0.0) != (db < 0.0):
					var cut := []
					for s in b.size():
						cut.append(a[s].lerp(b[s], da / (da - db)) if a[s] != null else null)
					kept.append(cut)
				if db < 0.0:
					kept.append(b)
				a = b
			tri = kept
		if tri.size() >= 3:
			_emit(out, tri)
	return out


## The bolted-on parts of the detailed car: which stay, and which go with a door, a lid or a bumper.
func _share_out() -> void:
	fixings = _copied(bolts.a)
	for one: Array in bolts.spans:
		for part: String in owners:
			if not (owners[part] as AABB).has_point(one[2]):
				continue
			if not carried.has(part):
				carried[part] = _empty(bolts.a)
			for slot: int in Soup.SLOTS:
				if bolts.a[slot] != null:
					carried[part][slot].append_array(bolts.a[slot].slice(one[0], one[1]))
			for i in range(one[0], one[1]):
				fixings[Mesh.ARRAY_VERTEX][i] = one[2]
			break


# --- rubbed paint --------------------------------------------------------------------------------------------------

## A second skin over the paintwork that has been rubbed, a hair above it, that knows its place on the rub map.
func _rubbings(part: String, from: Array) -> void:
	var v: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = from[Mesh.ARRAY_COLOR]
	var w: Variant = from[Mesh.ARRAY_TEX_UV2]
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	var pu := PackedVector2Array()
	for i in range(0, v.size(), 3):
		if absf(v[i].y - rub_height) > RUB_TALL * 0.5 and absf(v[i + 1].y - rub_height) > RUB_TALL * 0.5 and absf(v[i + 2].y - rub_height) > RUB_TALL * 0.5:
			continue
		if c[i].a < 0.5 or c[i].v < 0.02 or (finished and w != null and w[i].y > 0.34) or v[i] == v[i + 1]:
			continue
		var face := -1
		for f: int in rubbed:
			if n[i].dot(FACES[f]) > 0.55 and v[i].dot(FACES[f]) > (half.x * 0.70 if f < 2 else half.y * 0.72):
				face = f
		if face < 0:
			continue
		for k in range(i, i + 3):
			pv.append(v[k] + n[i] * 0.004)
			pn.append(n[i])
			pu.append(Vector2(0.5 + (v[k].z / half.y if face < 2 else v[k].x / half.x) / 2.3, (face + clampf((v[k].y - rub_height) / RUB_TALL + 0.5, 0.02, 0.98)) * 0.25))
	if pv.is_empty():
		return
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = pv
	out[Mesh.ARRAY_NORMAL] = pn
	out[Mesh.ARRAY_TEX_UV] = pu
	scuffs[part] = out
