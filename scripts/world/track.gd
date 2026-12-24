class_name Track
extends RefCounted
## A closed circuit built from corner points with a fillet radius at every corner, sampled every STEP
## metres. The circuits themselves are in tracks.gd. Coordinates are Vector2(x, z). `s` is distance round the lap, `lat` is offset along nrm (left +).
## Jumps, hills, bridges and barriers are placed by map position and turned into lap distances.

const STEP := 0.5
const LEAN_GRIP := 1.35     # how much more a car can lean on a banked bend, for every metre of rise a metre across
const WIDTH := 12.0
const RUNOFF := 8.0         # extra metres of grass or gravel beside an open section

enum { WALL, ARMCO, TYRES, OPEN, RAIL, BANK, DROP, FENCE }   # BANK: ploughed snow. DROP: nothing at all, mind the edge

const START_S := 18.0

## A lap can be run the other way round: "lake~" is Autumn Lake backwards. The road, the hills and the scenery stay where
## they are; the line moves back a little, ramps stand on the far side of their gaps, and left is right.
const BACK_LINE_X := 47.5

var id := ""
var key := ""                # the same with a "~" on the end when it is run backwards: laps and ghosts are kept under this
var back := false
var hand := 1.0              # which way "left" in tracks.gd now lies: -1 when backwards
var def: Dictionary
var look := {}               # colours and habits of the level, where it has a script of its own: see place.gd
var terrain: Terrain         # the hills, or null where the land is flat
var halls: Array = []         # see hall()
var tunnel := Vector2(-1, -1)  # lap distances of its two mouths
var dirt := false            # the road itself is loose: it slides, dusts and ruts
var card := Vector2(-1, -1)  # lap distances between which the road stands on folded card, not on the land
var mud: Array = []         # Vector2s of lap distances: loose stretches of a road that is otherwise tarmac
var cliff := Vector2(-1, -1)  # lap distances of a rock wall on the left
var tilt := PackedFloat32Array()   # how steeply the road leans at each point: above 0 the left side is the high one
var paving: Array = []      # [what, Vector2 of lap distances]: stretches with a surface of their own
var ice: Array = []         # {s, lat, len, wid}
var ice_at := PackedFloat32Array()   # grip a driver should count on at each point, 1 off the ice and mud
var pts := PackedVector2Array()
var tang := PackedVector2Array()
var nrm := PackedVector2Array()
var elev := PackedFloat32Array()
var length := 0.0
var bounds := Rect2()
const EDGE := 0.35          # how far below the far edge a landing car may be
var jumps: Array = []       # {lip, gap, ramp_h, ramp_len, water} in lap distance
var kind := [PackedByteArray(), PackedByteArray()]        # barrier type, [left, right]
var extra := [PackedFloat32Array(), PackedFloat32Array()] # run-off width beyond the road edge
var soft := [PackedFloat32Array(), PackedFloat32Array()]  # drivable grass beyond the bales
var slope := [PackedFloat32Array(), PackedFloat32Array()] # width of the grass bank below a raised road

var _grid := {}
var kerbed: Array = [PackedByteArray(), PackedByteArray()]      # where on either side there is a rumble strip; World lays them
var _roofs := PackedFloat32Array()     # lap distances with a bridge of the same lap above them
var _roofs_known := false
const CELL := 15.0


func _init(track_id := "lake") -> void:
	back = track_id.ends_with("~")
	hand = -1.0 if back else 1.0
	id = track_id.trim_suffix("~")
	if not Tracks.LIST.has(id):
		id = "lake"
	key = id + ("~" if back else "")
	def = Tracks.by_id(id)
	var place := Places.script_of(def.theme)
	if place:
		look = place.look()
	_build_line()
	for i in pts.size():
		var key := Vector2i((pts[i] / CELL).floor())
		if i % 3 == 0:
			if not _grid.has(key):
				_grid[key] = PackedInt32Array()
			_grid[key].append(i)
		bounds = bounds.expand(pts[i]) if i > 0 else Rect2(pts[0], Vector2.ZERO)
	for j: Dictionary in def.jumps:
		var d := j.duplicate()
		d.lip = _nearest_s(Vector2(j.at[0], j.at[1]))
		if back:
			d.lip = fposmod(d.lip - float(d.gap), length)
			d.merge(d.get("back", {}), true)
		jumps.append(d)
	dirt = def.get("surface", "") == "dirt"
	if def.has("card"):
		card = _stretch(def.card)
	if def.has("cliff"):
		cliff = _stretch(def.cliff)
	for m: Array in def.get("mud", []):
		mud.append_array(_parts(m))
	for p: Array in def.get("paving", []):
		for part: Vector2 in _parts([p[1], p[2]]):
			paving.append([p[0], part])
	_heights()
	_bank_bends()
	_sides()
	if def.has("tunnel"):
		tunnel = _stretch(def.tunnel)
	ice_at.resize(pts.size())
	ice_at.fill(1.0)
	for k: Array in def.ice:
		var patch := {"s": _nearest_s(Vector2(k[0], k[1])), "lat": float(k[2]) * hand, "len": float(k[3]), "wid": float(k[4])}
		ice.append(patch)
		for i in pts.size():
			if absf(wrapf(i * length / pts.size() - patch.s, -length * 0.5, length * 0.5)) < patch.len + 3.0:
				ice_at[i] = 0.7
	for i in pts.size():
		if on_mud(i * length / pts.size()):
			ice_at[i] = mud_grip() + 0.02
		ice_at[i] = minf(ice_at[i], slick(i * length / pts.size())) * (1.0 + absf(tilt[i]) * LEAN_GRIP)
	if def.theme != "lake":
		terrain = Terrain.new(self)
	for j: Dictionary in jumps:
		j["need"] = _need(j)


func _build_line() -> void:
	var poly := PackedVector2Array()
	var radii := PackedFloat32Array()
	for v: Array in def.verts:
		poly.append(Vector2(v[0], v[1]))
		radii.append(v[2])
	if back:
		poly.reverse()
		radii.reverse()
	var raw := PackedVector2Array()
	var n := poly.size()
	for i in n:
		var p := poly[i]
		var din := (p - poly[(i + n - 1) % n]).normalized()
		var dout := (poly[(i + 1) % n] - p).normalized()
		var turn := din.angle_to(dout)
		var t: float = radii[i] * tan(absf(turn) * 0.5)
		var a := p - din * t
		var centre := a + din.orthogonal() * radii[i] * (-signf(turn))
		var from := a - centre
		var steps := maxi(int(absf(turn) * radii[i] / STEP), 2)
		for k in steps + 1:
			raw.append(centre + from.rotated(turn * float(k) / steps))
	raw.append(raw[0])
	var total := 0.0
	for i in raw.size() - 1:
		total += raw[i].distance_to(raw[i + 1])
	var count := int(total / STEP)
	var spacing := total / count
	var seg := 0
	var seg_start := 0.0
	var dense := PackedVector2Array()
	for k in count:
		var want := k * spacing
		while seg < raw.size() - 2 and seg_start + raw[seg].distance_to(raw[seg + 1]) < want:
			seg_start += raw[seg].distance_to(raw[seg + 1])
			seg += 1
		var l := raw[seg].distance_to(raw[seg + 1])
		dense.append(raw[seg].lerp(raw[seg + 1], clampf((want - seg_start) / maxf(l, 0.001), 0.0, 1.0)))
	# Lap distance 0 is at x = 12 on the first (bottom) straight, or on the other side of the line when run backwards.
	var from := Vector2(BACK_LINE_X if back else 12.0, 0)
	var first := 0
	var best := INF
	for i in dense.size():
		var d := dense[i].distance_to(from)
		if d < best:
			best = d
			first = i
	for i in dense.size():
		pts.append(dense[(first + i) % dense.size()])
	length = pts.size() * spacing
	for i in pts.size():
		var t := (pts[(i + 1) % pts.size()] - pts[(i + pts.size() - 1) % pts.size()]).normalized()
		tang.append(t)
		nrm.append(Vector2(t.y, -t.x))   # left of the direction of travel


## The same, quickly, for a point beside the road.
func _nearest_s_of(p: Vector2) -> float:
	return maxi(nearest(p), 0) * length / pts.size()


func _nearest_s(p: Vector2) -> float:
	var best := 0
	for i in pts.size():
		if p.distance_squared_to(pts[i]) < p.distance_squared_to(pts[best]):
			best = i
	return best * length / pts.size()


## [[from x, z], [to x, z]] as lap distances.
func _stretch(ends: Array) -> Vector2:
	var a := _nearest_s(Vector2(ends[0][0], ends[0][1]))
	var b := _nearest_s(Vector2(ends[1][0], ends[1][1]))
	return Vector2(b, a) if back else Vector2(a, b)


## The same, in two parts where the start of the lap lies between them.
func _parts(ends: Array) -> Array:
	var whole := _stretch(ends)
	return [whole] if whole.y > whole.x or not back else [Vector2(whole.x, length + 1.0), Vector2(-1.0, whole.y)]


## Lap distance of what tracks.gd puts at `s` metres into the usual lap.
func turned(s: float) -> float:
	return fposmod(length + BACK_LINE_X - 12.0 - s, length) if back else s


func _heights() -> void:
	var keys: Array = [[0.0, 0.0]]
	for k: Array in def.elev:
		keys.append([_nearest_s(Vector2(k[0], k[1])), k[2]])
	if back:
		keys.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	keys.append([length, 0.0])
	var at := 0
	for i in pts.size():
		var v := i * length / pts.size()
		while at < keys.size() - 2 and v > keys[at + 1][0]:
			at += 1
		var f := clampf(inverse_lerp(keys[at][0], keys[at + 1][0], v), 0.0, 1.0)
		elev.append(lerpf(keys[at][1], keys[at + 1][1], smoothstep(0.0, 1.0, f)))


## Bends tilted like a bowl: they lean over gradually, and back again.
func _bank_bends() -> void:
	tilt.resize(pts.size())
	for b: Array in def.get("banked", []):
		var part := _stretch([b[0], b[1]])
		for i in pts.size():
			var s := i * length / pts.size()
			tilt[i] += float(b[2]) * hand * smoothstep(0.0, 26.0, minf(s - part.x, part.y - s))


## How much higher than the inside edge the road is at this point across it.
func lean(i: int, lat: float) -> float:
	var k := tilt[i]
	return 0.0 if k == 0.0 else maxf(lat * signf(k) + WIDTH * 0.5, 0.0) * absf(k)


## Share of the usual grip left on the loose stretches.
func mud_grip() -> float:
	return def.get("mud_grip", 0.66)


func _sides() -> void:
	var n := pts.size()
	var starts: Array = []
	for b: Array in def.barriers:
		starts.append([_nearest_s(Vector2(b[0], b[1])), b[2], b[3]])
	if back:      # what held from one post to the next now holds from the next back to the one, on the other hand
		var turned_round: Array = []
		for k in range(starts.size() - 2, -1, -1):      # one that a later post overrules never held
			for later: Array in starts.slice(k + 1):
				if turned(later[0]) <= turned(starts[k][0]):
					starts.remove_at(k)
					break
		for k in starts.size():
			turned_round.append([starts[(k + 1) % starts.size()][0], starts[k][2], starts[k][1]])
		turned_round.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		starts = turned_round
	for side in 2:
		var types := PackedByteArray()
		var want := PackedFloat32Array()
		var bank := PackedFloat32Array()
		var give := PackedFloat32Array()
		var out := 1.0 if side == 0 else -1.0
		for i in n:
			var v := i * length / n
			var t: int = starts[-1][1 + side]
			for st: Array in starts:
				if v >= st[0]:
					t = st[1 + side]
			if t == DROP and _quay_at(pts[i] + nrm[i] * out * (WIDTH * 0.5 + 1.6)):     # no fall here yet, only more quay
				t = ARMCO
			var low: bool = elev[i] < 0.3 or def.theme in ["canyon", "forest", "stadium", "beach"] or not look.is_empty()    # beside a hill road there is nothing to run off on to
			types.append(ARMCO if t == OPEN and not low else t)
			var room := _room(i, out)
			var e := RUNOFF if t == OPEN and low else (1.4 if t == BANK else (0.7 if t == DROP else 0.0))
			# Never wider than the inside of the bend or the gap to another part of the track.
			var k := curvature(i) * out
			if k > 0.001:
				e = minf(e, maxf(0.0, 1.0 / k - WIDTH * 0.5 - 1.0))
			want.append(minf(e, maxf(0.0, room - 1.5)))
			give.append(clampf(room - 2.0 - want[i], 0.0, 3.0) if want[i] > 2.0 and t != FENCE else clampf(room - 2.5 - want[i], 0.0, 1.7) if t == FENCE else 0.0)      # what a car can go beyond the bales, or through a fence
			bank.append(clampf(minf(elev[i] * 1.4, room - 1.0), 0.0, 8.0) if t != RAIL and def.theme == "lake" else 0.0)
		# Taper the ends of run-off areas so the barrier closes in gently.
		var eased := PackedFloat32Array()
		var reach := int(9.0 / STEP)
		var eased_give := PackedFloat32Array()
		for i in n:
			var total := 0.0
			for k in range(-reach, reach + 1, 3):
				total += give[posmod(i + k, n)]
			eased_give.append(minf(give[i], total / (reach * 2 / 3 + 1)))
		for i in n:
			var sum := 0.0
			for k in range(-reach, reach + 1, 3):
				sum += want[posmod(i + k, n)]
			eased.append(minf(want[i] + 1.5, sum / (reach * 2 / 3 + 1)))
		kind[side] = types
		kerbed[side].resize(n)
		extra[side] = eased
		slope[side] = bank
		soft[side] = eased_give


func _quay_at(p: Vector2) -> bool:
	for q: Array in def.get("quays", []):
		if p.x > q[0] and p.y > q[1] and p.x < q[2] and p.y < q[3]:
			return true
	return false


## Free distance from the road edge to the nearest other part of the track, on one side.
func _room(i: int, out: float) -> float:
	var free := 0.0
	while free < 11.0:
		var p := pts[i] + nrm[i] * out * (WIDTH * 0.5 + free + 1.0)
		var key := Vector2i((p / CELL).floor())
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for j: int in _grid.get(key + Vector2i(dx, dz), PackedInt32Array()):
					if absi(wrapi(j - i, -pts.size() / 2, pts.size() / 2)) > 60 and p.distance_to(pts[j]) < WIDTH * 0.5 + 0.6:
						return free
		free += 1.0
	return free


func index_at(s: float) -> int:
	return int(floor(fposmod(s, length) / length * pts.size())) % pts.size()


## Distance from the lip of jump `j` to s (negative before it), wrapped round the lap.
func past_lip(s: float, j: Dictionary) -> float:
	return wrapf(s - j.lip, -length * 0.5, length * 0.5)


func in_gap(s: float) -> bool:
	for j: Dictionary in jumps:
		var d := past_lip(s, j)
		if d > 0.0 and d < j.gap:
			return true
	return false


## Where to put a car back: never in a gap or on ice, and past the gap if it fell there.
func safe_s(s: float) -> float:
	for j: Dictionary in jumps:
		var d := past_lip(s, j)
		if d > -2.0 and d < j.gap + 1.0:
			return j.lip + j.gap + 5.0
	for k: Dictionary in ice:
		var d := wrapf(s - k.s, -length * 0.5, length * 0.5)
		if absf(d) < k.len + 1.0:
			return fposmod(k.s + k.len + 2.0, length)
	return s


## Height of the driving surface at lap distance s (water level inside a jump gap).
func height(s: float) -> float:
	var v := fposmod(s, length)
	for j: Dictionary in jumps:
		var past := past_lip(v, j)
		if past > 0.0 and past < j.gap:
			return j.floor
	return deck(v)


## Is a car at height y over a gap sure to come down short? It has to reach the far edge, give or take a wheel.
func misses(s: float, y: float) -> bool:
	for j: Dictionary in jumps:
		var d := past_lip(s, j)
		if d > 0.0 and d < j.gap:
			return y < deck(s) - (EDGE if d > j.gap - 0.7 else 1.4 if terrain else 99.0)
	return false


## The least speed at the lip that carries a car over: the flight is worked out as in Car.step().
func _need(j: Dictionary) -> float:
	var top := deck(j.lip - 0.02)
	var rise := (top - deck(j.lip - 0.4)) / 0.38
	for q in range(56, 160):
		var v := q * 0.25
		var vy := minf(v * rise, 11.0)
		var y := top
		var x := 0.0
		while x < j.gap:
			v *= 1.0 - 0.001
			vy -= Car.GRAVITY / 120.0
			y += vy / 120.0
			x += v / 120.0
			if y <= j.floor or misses(j.lip + x, y):
				break
		if x >= j.gap:
			return q * 0.25
	return 26.0


## The road's own height, ramps included, taking no notice of gaps.
func deck(s: float) -> float:
	var v := fposmod(s, length)
	var x := v / length * pts.size()
	var i := int(x) % pts.size()
	var h := lerpf(elev[i], elev[(i + 1) % pts.size()], x - floorf(x))
	for j: Dictionary in jumps:
		var d := past_lip(v, j)
		if d > -j.ramp_len and d <= 0.0:
			h += j.ramp_h * pow(1.0 + d / j.ramp_len, 1.25)
	return h


## Height of the land at p, and so where scenery stands and falling cars stop.
func ground(p: Vector2) -> float:
	return terrain.at(p) if terrain else 0.0


## Something else that goes over the road there: a railway, say.
func roof(s: float) -> void:
	_know_roofs()
	_roofs.append(s)


## Walls close on both sides of the road, from one lap distance to another: how far it is to the one on the left and on the right.
func hall(from: float, to: float, left: float, right: float) -> void:
	halls.append([from, to, left, right])


## Where a camera at p has to be so as not to stand in such a wall.
func keep_in(p: Vector2, room := 5.4) -> Vector2:
	if halls.is_empty():
		return p
	var i := nearest(p)
	if i < 0:
		return p
	var s := i * length / pts.size()
	for h: Array in halls:
		var k := smoothstep(-12.0, 0.0, wrapf(s - float(h[0]), -length * 0.5, length * 0.5)) * smoothstep(-12.0, 0.0, wrapf(float(h[1]) - s, -length * 0.5, length * 0.5))
		if k > 0.0:
			var lat := (p - pts[i]).dot(nrm[i])
			p += nrm[i] * (clampf(lat, room - float(h[3]), float(h[2]) - room) - lat) * k
	return p


func _know_roofs() -> void:
	if _roofs_known:
		return
	_roofs_known = true
	var n := pts.size()
	var each := length / n
	var stride := ceili(3.0 / each)
	for i in range(0, n, stride):
		for j in range(0, n, stride):
			if pts[i].distance_squared_to(pts[j]) < 64.0 and absf(wrapf((i - j) * each, -length * 0.5, length * 0.5)) > 30.0 and not in_gap(j * each) and deck(j * each) > deck(i * each) + 3.0:
				_roofs.append(i * each)
				break


## How near is another stretch of the lap, or anything else named with `roof`, overhead? 1 below it and close by, falling away
## to 0 at `from` metres before it and `to` metres after.
func shelter(s: float, from: float, to: float) -> float:
	_know_roofs()
	var most := 0.0
	for r in _roofs:
		var d := wrapf(r - s, -length * 0.5, length * 0.5)
		most = maxf(most, smoothstep(from, 14.0, d) if d > 0.0 else smoothstep(-to, -24.0, d))
	return most


func on_ice(at_s: float, at_lat: float) -> bool:
	for k: Dictionary in ice:
		var d := Vector2(wrapf(at_s - k.s, -length * 0.5, length * 0.5) / k.len, (at_lat - k.lat) / k.wid)
		if d.length_squared() < 1.0:
			return true
	return false


func on_mud(s: float) -> bool:
	for m: Vector2 in mud:
		if s > m.x and s < m.y:
			return true
	return false


## What the road is made of here, "" for its usual surface.
func paving_at(s: float) -> String:
	for p: Array in paving:
		if s >= p[1].x and s < p[1].y:
			return p[0]
	return ""


## Does shallow water lie over the road here? A level says how high it stands with "tide", and the road is wet where it dips below.
## On a beach the waves come and go.
func awash(s: float) -> bool:
	if look.has("tide"):
		return not in_gap(s) and deck(s) < look.tide
	return paving_at(s) == "wash" and Beach.level(pts[index_at(s)]) > deck(s) + 0.01


## How high that water stands.
func water_at(s: float) -> float:
	return look.tide if look.has("tide") else maxf(Beach.level(pts[index_at(s)]), deck(s)) + 0.03


## Grip on that surface, next to the usual one.
func slick(s: float) -> float:
	if look.has("paving") and look.paving.has(paving_at(s)):
		return look.paving[paving_at(s)].get("grip", 1.0)
	return 1.0 if paving.is_empty() else {"": 1.0, "roof": 1.0, "deck": 1.0, "cobbles": 0.92, "boards": 0.88, "tar": 1.16, "wash": 0.84}.get(paving_at(s), 0.9)


## Does any stretch of the road lie across the line from one point to another?
func road_between(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(int(from.distance_to(to) / 2.0), 2)
	for n in steps:
		var a := from.lerp(to, float(n) / steps)
		var b := from.lerp(to, float(n + 1) / steps)
		var p := Vector2(a.x + b.x, a.z + b.z) * 0.5
		var key := Vector2i((p / CELL).floor())
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for i: int in _grid.get(key + Vector2i(dx, dz), PackedInt32Array()):
					if elev[i] <= maxf(a.y, b.y) + 0.1 and elev[i] >= minf(a.y, b.y) - 0.1 and p.distance_squared_to(pts[i]) < 42.0:
						return true
	return false


## Is there sea below this point?
func over_water(p: Vector2) -> bool:
	if look.has("sea"):
		return terrain.at(p) < float(look.sea) - 0.4
	return terrain != null and (terrain.at(p) < -1.5 and (not terrain.quays.is_empty() or terrain.river(p) < 1.0) or def.theme == "beach" and terrain.at(p) < -3.2)


## Does the road itself slide, throw up dirt and take ruts here?
func loose(s: float) -> bool:
	return (dirt and paving_at(s) != "tar") or on_mud(s)


func on_card(s: float) -> bool:
	return card.x >= 0.0 and s > card.x and s < card.y


func in_tunnel(s: float, margin := 0.0) -> bool:
	return tunnel.x >= 0.0 and s > tunnel.x - margin and s < tunnel.y + margin


## Nearest point on the lap, searched near `hint` so neighbouring sections never steal the car.
## Returns [index, s, lat].
func project(p: Vector2, hint: int) -> Array:
	var best := hint
	var best_d := INF
	for k in range(-24, 25):
		var i := posmod(hint + k, pts.size())
		var d := p.distance_squared_to(pts[i])
		if d < best_d:
			best_d = d
			best = i
	var off := p - pts[best]
	var s := fposmod((best * length / pts.size()) + off.dot(tang[best]), length)
	return [best, s, off.dot(nrm[best])]


func pos_at(s: float, lat := 0.0) -> Vector2:
	var i := index_at(s)
	return pts[i] + nrm[i] * lat


## Signed turn per metre around index i (+ = turning left).
## The racing line: how far off the centre to be at each point of the lap, and how tightly that path bends.
var line := PackedFloat32Array()
var line_curve := PackedFloat32Array()
const LINE_WIDE := 4.4


## Pulls the path straight, point by point, while keeping it on the road: it comes out wide into a bend,
## tight at the apex and wide again.
func build_line() -> void:
	if not line.is_empty():
		return
	var n := pts.size()
	line.resize(n)
	for reach: int in [24, 12, 6, 3]:
		for pass_no in 60:
			for i in n:
				var a := posmod(i - reach, n)
				var b := (i + reach) % n
				var mid := (pts[a] + nrm[a] * line[a] + pts[b] + nrm[b] * line[b]) * 0.5
				line[i] = clampf((mid - pts[i]).dot(nrm[i]), -LINE_WIDE, LINE_WIDE)
	line_curve.resize(n)
	for i in n:
		var a := posmod(i - 5, n)
		var b := (i + 5) % n
		var here := pts[i] + nrm[i] * line[i]
		var before := here - (pts[a] + nrm[a] * line[a])
		var after := pts[b] + nrm[b] * line[b] - here
		line_curve[i] = before.angle_to(after) / maxf((before.length() + after.length()) * 0.5, 0.1)


func curvature(i: int) -> float:
	var a := tang[posmod(i - 4, pts.size())]
	var b := tang[posmod(i + 4, pts.size())]
	return -a.angle_to(b) / (8.0 * length / pts.size())


## The point of the lap nearest to p on the map, or -1 when no road is within about 30 m.
func nearest(p: Vector2) -> int:
	var best := -1
	var near := INF
	var key := Vector2i((p / CELL).floor())
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for i: int in _grid.get(key + Vector2i(dx, dz), PackedInt32Array()):
				var d := p.distance_squared_to(pts[i])
				if d < near:
					near = d
					best = i
	return best


## Distance from p to the nearest road centre, less any run-off or bank on that side (keeps scenery clear).
## Returns 99 when nothing is within about 30 m. `under` ignores bridges, so water can run beneath them.
func clearance(p: Vector2, under := false) -> float:
	var best := 99.0
	var key := Vector2i((p / CELL).floor())
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var cell: PackedInt32Array = _grid.get(key + Vector2i(dx, dz), PackedInt32Array())
			for i in cell:
				var off := p - pts[i]
				var side := 0 if off.dot(nrm[i]) >= 0.0 else 1
				if under and kind[side][i] == RAIL:
					continue
				var d: float = off.length() - maxf(extra[side][i] + soft[side][i], slope[side][i])
				if d < best:
					best = d
	return best
