class_name Birds
extends Node3D
## Flocks. Some circle overhead; others sit about on the ground, on roofs and on the edge of the road, and all go up
## together when a car comes, to settle again when things are quiet.

## size: its length in metres, and a good deal larger than life, since it is seen from high above.
## cols: back, belly, head, cap, beak, shoulder, covert, flight (feathers), tip, tail
const KINDS := {
	"macaw": {"size": 1.7, "cols": ["#e23a24", "#c92d1d", "#e84630", "#f4ead8", "#2c2a2c", "#e23a24", "#f2b92c", "#1f7ec4", "#14508f", "#e8402a"], "beak": "hook", "tail": 1.15, "wing": 1.0, "rate": 12.0},
	"bluemacaw": {"size": 1.7, "cols": ["#1f86c9", "#f3b62a", "#2a93d2", "#4aa35a", "#2c2a2c", "#1f86c9", "#2fa3da", "#1a5fa8", "#123f78", "#1c74b8"], "beak": "hook", "tail": 1.15, "wing": 1.0, "rate": 12.0},
	"toucan": {"size": 1.6, "cols": ["#26262b", "#f6e7a4", "#26262b", "#f2f0e6", "#f29422", "#2c2c33", "#26262b", "#1c1c21", "#111114", "#26262b"], "beak": "banana", "tail": 0.55, "wing": 0.86, "rate": 14.0},
	"parakeet": {"size": 1.05, "cols": ["#4fae3a", "#a6cf46", "#6ac04a", "#f2d23a", "#d8553a", "#3f9a34", "#5cb944", "#2b7a3a", "#1f5a5e", "#2f8a6a"], "beak": "hook", "tail": 0.95, "wing": 0.9, "rate": 17.0},
	"gull": {"size": 1.5, "cols": ["#e9edf0", "#f8f8f4", "#f8f8f4", "#f8f8f4", "#f0a52c", "#c2ccd4", "#b4c0ca", "#a9b6c1", "#2e3238", "#f4f4f0"], "beak": "short", "tail": 0.45, "wing": 1.2, "rate": 7.0},
	"crow": {"size": 1.4, "cols": ["#2b2c34", "#34353e", "#2b2c34", "#2b2c34", "#1b1b20", "#363844", "#2e303a", "#25262e", "#191a20", "#2b2c34"], "beak": "short", "tail": 0.6, "wing": 1.0, "rate": 9.0},
	"pigeon": {"size": 1.1, "cols": ["#8d97a5", "#a4adb9", "#66707f", "#5d8a7c", "#3c3a3e", "#9aa4b1", "#a9b2be", "#7b8593", "#4b525e", "#848e9c"], "beak": "short", "tail": 0.5, "wing": 0.92, "rate": 15.0},
	"dove": {"size": 1.15, "cols": ["#f4f0e8", "#fbf8f2", "#f7f3ec", "#f7f3ec", "#d98d7a", "#eee8dd", "#f6f2ea", "#e6dfd2", "#d8cfbf", "#f4f0e8"], "beak": "short", "tail": 0.55, "wing": 0.95, "rate": 14.0},
	"duck": {"size": 1.4, "cols": ["#8a6f56", "#d8cdb8", "#2f7a54", "#2f7a54", "#e8b02e", "#9a8068", "#7a614b", "#5f6f92", "#4b3d31", "#efe9dc"], "beak": "flat", "tail": 0.35, "wing": 0.9, "rate": 17.0, "neck": 0.12},
	"goose": {"size": 1.9, "cols": ["#8b7660", "#d9cfbf", "#2c2a2a", "#efe8da", "#28282a", "#97826b", "#84705a", "#5f5043", "#3d342c", "#efe9dc"], "beak": "flat", "tail": 0.35, "wing": 1.12, "rate": 7.5, "neck": 0.42},
	"crane": {"size": 2.1, "cols": ["#f7f5ef", "#ffffff", "#2b2b30", "#d6382c", "#6d6a58", "#ffffff", "#f7f5ef", "#ece8de", "#26262b", "#f0ede4"], "beak": "long", "tail": 0.4, "wing": 1.25, "rate": 5.5, "neck": 0.6, "legs": 0.7},
	"heron": {"size": 1.9, "cols": ["#93a4b3", "#dfe5e8", "#eef0ee", "#2d3440", "#e2a838", "#9fb0bf", "#8d9fb0", "#5e6d7d", "#39444f", "#93a4b3"], "beak": "long", "tail": 0.4, "wing": 1.2, "rate": 5.0, "neck": 0.45, "legs": 0.7},
	"eagle": {"size": 2.4, "cols": ["#5e4330", "#6e5039", "#f3efe4", "#f3efe4", "#eeb02c", "#6e5039", "#7d5d42", "#4d3727", "#2f221a", "#f3efe4"], "beak": "hook", "tail": 0.6, "wing": 1.35, "rate": 4.0},
	"vulture": {"size": 2.3, "cols": ["#3b322e", "#4a3f39", "#c8584a", "#d9695a", "#e6d6bc", "#4a3f39", "#3f3631", "#8c8178", "#5c534c", "#3b322e"], "beak": "hook", "tail": 0.5, "wing": 1.4, "rate": 3.6},
	"bat": {"size": 1.2, "cols": ["#3a2f3d", "#4d3f50", "#3a2f3d", "#3a2f3d", "#241d27", "#4a3b4e", "#43354a", "#382b3f", "#2a2030", "#3a2f3d"], "beak": "none", "tail": 0.2, "wing": 1.1, "rate": 19.0},
}
## Which birds live where. ["round", kind, how many, how far round the lap (0 to 1) the middle of their flight is, height
## above the road, how wide [x, z], metres a second, form] or ["sit", kind, how many, how far round, metres to the right of
## the road's middle (within 5 they are on the road itself), how spread out].
const HOMES := {
	"lake": [["round", "goose", 9, 0.35, 17.0, [70, 55], 9.0, "vee"], ["sit", "duck", 8, 0.62, 14.0, 4.0], ["sit", "crow", 6, 0.18, -2.0, 3.0], ["sit", "crow", 7, 0.84, 12.0, 4.0]],
	"forest": [["round", "crow", 8, 0.5, 15.0, [34, 26], 7.0, "loose"], ["sit", "crow", 8, 0.12, -11.5, 4.0], ["sit", "crow", 6, 0.55, 1.5, 3.0], ["sit", "dove", 7, 0.8, 12.0, 4.0]],
	"lakes": [["round", "heron", 4, 0.3, 14.0, [46, 40], 6.0, "loose"], ["sit", "duck", 9, 0.42, 13.0, 4.5], ["sit", "duck", 7, 0.7, -2.0, 3.0], ["sit", "dove", 8, 0.93, 12.0, 4.0]],
	"blossom": [["round", "crane", 7, 0.4, 16.0, [60, 48], 7.5, "vee"], ["round", "crane", 3, 0.85, 12.0, [26, 30], 5.5, "loose"], ["sit", "crane", 5, 0.25, 13.0, 6.0], ["sit", "dove", 9, 0.62, -2.0, 3.0]],
	"mud": [["sit", "crow", 9, 0.2, 12.0, 4.0], ["sit", "pigeon", 9, 0.65, -11.5, 4.0]],
	"mountain": [["round", "eagle", 3, 0.3, 18.0, [30, 26], 6.0, "wheel"], ["round", "eagle", 2, 0.75, 16.0, [24, 20], 6.0, "wheel"], ["sit", "crow", 7, 0.5, 11.0, 4.0]],
	"hill": [["round", "gull", 6, 0.6, 14.0, [34, 26], 7.0, "loose"], ["sit", "pigeon", 9, 0.25, 11.5, 4.0], ["sit", "crow", 6, 0.55, -1.5, 3.0], ["round", "eagle", 2, 0.45, 20.0, [22, 20], 6.0, "wheel"]],
	"volcano": [["round", "bat", 12, 0.5, 9.0, [24, 18], 8.0, "loose"], ["round", "vulture", 3, 0.15, 17.0, [28, 24], 5.5, "wheel"]],
	"quarry": [["sit", "crow", 8, 0.3, 12.0, 4.0], ["sit", "pigeon", 9, 0.7, -2.0, 3.0], ["round", "crow", 5, 0.5, 15.0, [30, 26], 7.0, "loose"]],
	"aurora": [["round", "goose", 7, 0.4, 15.0, [64, 50], 8.0, "vee"], ["sit", "gull", 7, 0.7, 12.0, 4.0]],
	"canyon": [["round", "vulture", 5, 0.45, 18.0, [30, 26], 5.5, "wheel"], ["sit", "vulture", 4, 0.2, 12.5, 4.0], ["sit", "crow", 7, 0.7, 1.5, 3.0], ["round", "eagle", 2, 0.85, 17.0, [34, 24], 6.5, "wheel"]],
	"beach": [["round", "gull", 9, 0.7, 13.0, [48, 30], 7.0, "loose"], ["round", "gull", 5, 0.3, 11.0, [26, 22], 6.5, "wheel"], ["sit", "gull", 9, 0.55, 1.5, 3.5], ["sit", "gull", 8, 0.1, 12.0, 4.0], ["sit", "pigeon", 9, 0.9, -11.0, 3.5]],
	"greek": [["round", "gull", 8, 0.3, 14.0, [44, 30], 7.0, "loose"], ["sit", "dove", 9, 0.08, 11.5, 3.5], ["sit", "gull", 7, 0.45, -12.0, 4.0], ["sit", "dove", 8, 0.75, 1.5, 3.0]],
	"jungle": [["round", "macaw", 6, 0.2, 13.0, [32, 24], 8.0, "loose"], ["round", "bluemacaw", 5, 0.6, 14.0, [38, 26], 8.0, "loose"], ["round", "parakeet", 14, 0.85, 11.0, [28, 30], 9.0, "loose"], ["sit", "macaw", 7, 0.1, 11.5, 4.0], ["sit", "toucan", 6, 0.35, -11.5, 4.0], ["sit", "parakeet", 12, 0.5, 1.0, 3.5], ["sit", "bluemacaw", 6, 0.75, 11.5, 4.0], ["round", "toucan", 4, 0.4, 12.0, [22, 20], 7.0, "loose"]],
	"harbour": [["round", "gull", 9, 0.5, 14.0, [46, 34], 7.0, "loose"], ["sit", "gull", 8, 0.22, 11.0, 3.5], ["sit", "gull", 7, 0.66, -1.5, 3.0]],
	"city": [["sit", "pigeon", 11, 0.12, 11.0, 3.5], ["sit", "pigeon", 10, 0.55, -1.5, 3.0], ["round", "pigeon", 10, 0.4, 16.0, [30, 24], 9.0, "loose"], ["sit", "crow", 6, 0.8, 11.0, 4.0]],
	"stadium": [["round", "pigeon", 9, 0.5, 15.0, [40, 30], 9.0, "loose"], ["sit", "pigeon", 9, 0.3, 14.0, 4.0]],
	"fair": [["sit", "pigeon", 11, 0.25, 11.5, 3.5], ["sit", "dove", 8, 0.7, -11.5, 3.5], ["round", "bat", 9, 0.5, 9.0, [26, 20], 8.0, "loose"]],
	"airfield": [["sit", "crow", 9, 0.15, 1.5, 3.5], ["sit", "gull", 9, 0.5, 13.0, 5.0], ["round", "goose", 7, 0.7, 16.0, [70, 45], 9.0, "vee"], ["sit", "pigeon", 9, 0.8, -12.0, 4.0]],
	"desk": [["round", "crane", 5, 0.4, 14.0, [44, 30], 7.0, "vee"], ["round", "dove", 5, 0.8, 12.0, [30, 24], 6.5, "loose"]],
	"venice": [["sit", "pigeon", 14, 0.405, 1.0, 4.5], ["sit", "pigeon", 14, 0.43, -1.5, 5.0], ["sit", "pigeon", 12, 0.385, 9.5, 4.0], ["round", "pigeon", 12, 0.42, 15.0, [34, 28], 9.0, "loose"], ["round", "gull", 8, 0.1, 13.0, [50, 26], 7.0, "loose"], ["sit", "gull", 7, 0.03, 10.0, 2.0]],
	"west": [["round", "vulture", 5, 0.5, 18.0, [30, 26], 5.5, "wheel"], ["sit", "vulture", 4, 0.72, 12.5, 4.0], ["sit", "crow", 8, 0.2, 1.5, 3.0], ["sit", "crow", 7, 0.9, -11.5, 4.0]],
	"safari": [["round", "vulture", 5, 0.75, 18.0, [30, 26], 5.5, "wheel"], ["round", "heron", 5, 0.3, 13.0, [40, 30], 6.0, "loose"], ["sit", "vulture", 5, 0.6, 12.0, 4.0], ["sit", "parakeet", 12, 0.15, 1.5, 3.5], ["round", "parakeet", 12, 0.9, 11.0, [28, 30], 9.0, "loose"], ["round", "eagle", 2, 0.45, 19.0, [30, 24], 6.0, "wheel"]],
	"polar": [["round", "gull", 9, 0.3, 13.0, [48, 30], 7.0, "loose"], ["sit", "gull", 9, 0.6, 12.0, 4.0], ["round", "goose", 7, 0.8, 16.0, [64, 50], 8.5, "vee"]],
	"turbine": [["round", "pigeon", 11, 0.62, 17.0, [34, 26], 9.0, "loose"], ["sit", "pigeon", 9, 0.10, 11.5, 4.0], ["sit", "crow", 7, 0.88, 11.0, 4.0], ["round", "gull", 6, 0.35, 19.0, [44, 34], 7.0, "loose"]],
	"pyramid": [["round", "vulture", 4, 0.5, 19.0, [32, 28], 5.5, "wheel"], ["sit", "dove", 9, 0.12, 11.5, 4.0], ["round", "eagle", 2, 0.85, 18.0, [30, 24], 6.0, "wheel"], ["sit", "crow", 6, 0.35, 1.5, 3.0], ["round", "heron", 4, 0.2, 13.0, [40, 30], 6.0, "loose"]],
}
const BIGGER := 1.1
const SCARE := 24.0      # metres at which a car puts them up

static var _meshes := {}

var sfx: Sfx
var materials: Array = []
var _flocks: Array = []
var _rng := RandomNumberGenerator.new()
var _clock := 0.0


func _init() -> void:
	_rng.seed = 77


func settle(track: Track) -> void:
	var span := track.bounds.size * 0.5
	for h: Array in HOMES.get(track.def.theme, []):
		var s := track.length * float(h[3])
		for tries in 12:      # never over a gap, or in a tunnel
			if track.in_gap(s) or track.in_tunnel(s, 12.0):
				s = fposmod(s + 14.0, track.length)
		var i := track.index_at(s)
		if h[0] == "round":
			var near := track.pts[i].lerp(track.bounds.get_center(), 0.35)
			circle(h[1], h[2], Vector3(near.x, track.elev[i] + float(h[4]), near.y), Vector2(minf(h[5][0], span.x), minf(h[5][1], span.y)), h[6], h[7])
			continue
		var spots: Array = []
		var lat: float = h[4]
		for k in 90:
			if spots.size() >= int(h[2]):
				break
			var j := posmod(i + int(_rng.randf_range(-1.0, 1.0) * float(h[5]) * track.pts.size() / track.length), track.pts.size())
			var off := lat + _rng.randf_range(-0.6, 0.6) * float(h[5])
			var p := track.pts[j] + track.nrm[j] * off
			while absf(lat) >= 6.0 and absf(off) < 30.0 and track.clearance(p) < Track.WIDTH * 0.5 + 0.8:      # out past the run-off
				off += signf(lat)
				p = track.pts[j] + track.nrm[j] * off
			if spots.any(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(p) < 1.7):
				continue
			if absf(lat) < 6.0:
				if not track.in_gap(j * track.length / track.pts.size()):
					spots.append(Vector3(p.x, track.elev[j] + 0.03, p.y))
			elif track.clearance(p) > Track.WIDTH * 0.5 + 0.6 and not track.over_water(p):
				spots.append(Vector3(p.x, track.ground(p), p.y))
		if spots.size() > 2:
			sit(h[1], spots)


func _batch(kind: String, count: int) -> MultiMesh:
	var how: Dictionary = KINDS[kind]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bird.gdshader")
	m.set_shader_parameter("rate", how.rate)
	m.set_shader_parameter("wrist", 0.44 * float(how.wing))
	materials.append(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true      # without it this renderer draws them black
	mm.use_custom_data = true
	mm.mesh = mesh_of(kind)
	mm.instance_count = count
	for k in count:
		mm.set_instance_color(k, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = m
	node.custom_aabb = AABB(Vector3(-400, -80, -400), Vector3(1000, 260, 1000))
	add_child(node)
	return mm


## A flock that keeps going round: `at` the middle of its round, `r` how wide, `speed` metres a second.
## `form` is "loose", "vee" for geese, or "wheel" for hunters that hang on the wind.
func circle(kind: String, count: int, at: Vector3, r: Vector2, speed: float, form := "loose") -> void:
	_flocks.append({"what": "round", "mm": _batch(kind, count), "n": count, "at": at, "r": r, "speed": speed, "form": form, "from": _rng.randf() * TAU, "size": float(KINDS[kind].size) * 0.8})


## A flock that sits at these places until a car comes near. `home` is where it flies while it is up.
func sit(kind: String, spots: Array, up := 13.0) -> void:
	var birds: Array = []
	var mid := Vector3.ZERO
	for p: Vector3 in spots:
		mid += p / spots.size()
	for p: Vector3 in spots:
		birds.append({"seat": p, "p": p, "v": Vector3.ZERO, "yaw": _rng.randf() * TAU, "wait": 0.0, "shut": 1.0, "beat": 0.0, "n": _rng.randf(), "off": Vector3(_rng.randf_range(-3.5, 3.5), _rng.randf_range(-1.6, 1.6), _rng.randf_range(-3.5, 3.5))})
	_flocks.append({"what": "sit", "mm": _batch(kind, spots.size()), "mid": mid, "birds": birds, "up": false, "t": 0.0, "high": up, "size": float(KINDS[kind].size) * BIGGER, "away": Vector3.RIGHT, "still": false})


## Spots for `count` birds about p, on the ground `floor_at(p) -> float`.
func about(p: Vector2, count: int, wide: float, floor_at: Callable) -> Array:
	var out: Array = []
	for k in count:
		var q := p + Vector2.from_angle(k * 2.4 + _rng.randf() * 0.5) * wide * sqrt((k + 0.5) / count)
		out.append(Vector3(q.x, floor_at.call(q), q.y))
	return out


func update(delta: float, car: Car, entries: Array, quiet: bool) -> void:
	_clock += delta
	for f: Dictionary in _flocks:
		if f.what == "round":
			_go_round(f)
		else:
			_sit(f, delta, car, entries, quiet)


func _go_round(f: Dictionary) -> void:
	var r: Vector2 = f.r
	var a0: float = f.from + _clock * float(f.speed) / maxf((r.x + r.y) * 0.5, 1.0)
	for k in f.n:
		var a := a0
		var side := 0.0
		var lift := sin(_clock * 0.7 + k * 1.7) * 0.7
		match f.form:
			"vee":
				var row: int = (k + 1) / 2
				a -= row * 2.3 / maxf(r.x, 1.0)
				side = row * 1.9 * (1.0 if k % 2 == 0 else -1.0)
				lift = sin(_clock * 1.1 + row) * 0.2
			"wheel":
				a += TAU * k / f.n + 0.4 * sin(k * 5.0)
				side = 4.0 * sin(_clock * 0.23 + k * 2.0)
				lift = 2.5 * sin(_clock * 0.31 + k * 1.9)
			_:
				a -= (k * 1.35 + sin(_clock * 0.6 + k * 2.2) * 0.6) / maxf(r.x, 1.0)
				side = sin(k * 12.7) * 3.2 + sin(_clock * 0.9 + k) * 0.7
		var out := Vector2(cos(a), sin(a))
		var p := Vector3(f.at.x + out.x * (r.x + side), f.at.y + lift, f.at.z + out.y * (r.y + side))
		var way := Vector3(-out.y * (r.x + side), cos(_clock * 0.7 + k * 1.7) * 0.5, out.x * (r.y + side)).normalized()
		var x := Basis.looking_at(way, Vector3.UP, true) * Basis(Vector3.BACK, 0.42 if f.form == "wheel" else 0.22)
		var beat := 0.0
		if f.form == "wheel":
			beat = smoothstep(0.86, 0.97, sin(_clock * 0.5 + k * 2.6))
		else:
			beat = lerpf(0.35, 1.0, smoothstep(-0.55, -0.1, sin(_clock * 0.8 + k * 1.1)))
		f.mm.set_instance_transform(k, Transform3D(x.scaled(Vector3.ONE * f.size), p))
		f.mm.set_instance_custom_data(k, Color(fposmod(k * 0.377, 1.0), beat, 0.0, 0.0))


func _sit(f: Dictionary, delta: float, car: Car, entries: Array, quiet: bool) -> void:
	f.t += delta
	var danger := INF
	var from := Vector3.ZERO
	for e in entries:
		var c: Car = e.car
		var d := Vector2(c.pos.x - f.mid.x, c.pos.y - f.mid.z).length()
		if d < danger and (c.speed() > 5.0 or c == car and d < 7.0):
			danger = d
			from = Vector3(c.pos.x, f.mid.y, c.pos.y)
	if not f.up and danger < SCARE:
		f.up = true
		f.t = 0.0
		f.still = false
		var off: Vector3 = f.mid - from
		f.away = Vector3(off.x, 0, off.z).normalized() if off.length() > 0.5 else Vector3.RIGHT
		for b: Dictionary in f.birds:
			b.wait = _rng.randf() * 0.35 + b.seat.distance_to(from) * 0.012
		if sfx and not quiet:
			sfx.play_at("flock", Vector2(f.mid.x, f.mid.z), car.pos, 60.0, -4.0, _rng.randf_range(0.92, 1.1))
	elif f.up and f.t > 13.0 and danger > SCARE * 1.7:
		f.up = false
		f.t = 0.0
	if f.still:
		return
	var all := true
	for k in f.birds.size():
		var b: Dictionary = f.birds[k]
		var flying := true
		if f.up:
			if f.t < b.wait:
				flying = false
			else:
				var a: float = 0.55 * f.t + atan2(f.away.z, f.away.x)
				var goal: Vector3 = f.mid + Vector3(cos(a) * 15.0, f.high, sin(a) * 15.0) * smoothstep(0.0, 1.6, f.t) + b.off * minf(f.t, 2.0)
				var want: Vector3 = ((goal - b.p) * 1.4).limit_length(11.0)
				b.v = b.v.lerp(want + Vector3.UP * (3.0 if f.t < 1.4 else 0.0), 1.0 - exp(-3.2 * delta))
		else:
			var gap: Vector3 = b.seat - b.p
			if gap.length() < 0.25:
				b.p = b.p.lerp(b.seat, 1.0 - exp(-10.0 * delta))
				b.v = Vector3.ZERO
				flying = false
			else:
				b.v = b.v.lerp((gap * 1.5).limit_length(minf(8.0, 1.2 + gap.length())), 1.0 - exp(-3.0 * delta))
		b.p += b.v * delta
		b.shut = move_toward(b.shut, 0.0 if flying else 1.0, delta * (7.0 if flying else 3.0))
		b.beat = move_toward(b.beat, 1.0 if flying and (f.t < 3.0 or not f.up or sin(f.t * 0.9 + k) > -0.4) else 0.25 if flying else 0.0, delta * 4.0)
		if flying or b.shut < 1.0:
			all = false
		var x: Basis
		if flying and b.v.length() > 0.4:
			b.yaw = lerp_angle(b.yaw, atan2(b.v.x, b.v.z), 1.0 - exp(-6.0 * delta))
			x = Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, -clampf(b.v.y * 0.09, -0.5, 0.7))
		else:      # perched, with now and then a hop and a peck at the ground
			var peck := smoothstep(0.88, 1.0, sin(_clock * 1.3 + b.n * 40.0)) * absf(sin(_clock * 9.0))
			x = Basis(Vector3.UP, b.yaw + 0.5 * sin(floorf(_clock * 0.4 + b.n * 9.0) * 2.4)) * Basis(Vector3.RIGHT, -0.62 + peck * 1.1)
			all = false
		f.mm.set_instance_transform(k, Transform3D(x.scaled(Vector3.ONE * f.size), b.p + Vector3(0, 0.17 * f.size * b.shut, 0)))
		f.mm.set_instance_custom_data(k, Color(b.n, b.beat, b.shut, 0.0))
	f.still = all


# --- the bird itself, a metre long from beak to the root of its tail, facing +z ---------------------------------------

static func mesh_of(kind: String) -> Mesh:
	if not _meshes.has(kind):
		_meshes[kind] = _fold(KINDS[kind])
	return _meshes[kind]


class Fold:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color, wing: float, up := Vector3.ZERO) -> void:
		var nn := (d - a).cross(b - a).normalized()
		if up != Vector3.ZERO and nn.dot(up) < 0.0:
			nn = -nn
			var t := b
			b = d
			d = t
			var tc := cb
			cb = cd
			cd = tc
		for q: Array in [[a, ca], [b, cb], [d, cd]]:
			st.set_normal(nn)
			st.set_color(q[1])
			st.set_uv2(Vector2(0.0, wing))
			st.add_vertex(q[0])

	## A feather with a fold down the middle, from `root` along `way`.
	func feather(root: Vector3, way: Vector3, long: float, wide: float, base: Color, tip: Color, wing: float) -> void:
		var side := way.cross(Vector3.UP).normalized() * wide * 0.5
		var ridge := Vector3(0, wide * 0.16, 0)
		var mid := root + way * long * 0.68
		var end := root + way * long
		for s: float in [-1.0, 1.0]:
			var shade := 1.10 if s > 0.0 else 0.84
			var c0 := PaperKit.lin(Color(base.r * shade, base.g * shade, base.b * shade))
			var c1 := PaperKit.lin(Color(tip.r * shade, tip.g * shade, tip.b * shade))
			var cm := c0.lerp(c1, 0.35)
			tri(root + ridge * 0.6, root + side * s * 0.6, mid + side * s, c0, c0, cm, wing, Vector3.UP)
			tri(root + ridge * 0.6, mid + side * s, mid + ridge, c0, cm, cm, wing, Vector3.UP)
			tri(mid + ridge, mid + side * s, end, cm, cm, c1, wing, Vector3.UP)

	## A tube through `rings`: [middle, half width, half height, colour above, colour below].
	func tube(rings: Array, sides := 8) -> void:
		for k in rings.size() - 1:
			for q in sides:
				var p: Array = []
				for e: Array in [[k, q], [k, q + 1], [k + 1, q + 1], [k + 1, q]]:
					var r: Array = rings[e[0]]
					var a := TAU * (float(e[1]) + 0.5) / sides
					p.append(r[0] + Vector3(cos(a) * r[1], sin(a) * r[2], 0))
				var up := sin(TAU * (q + 1.0) / sides)
				var ink: Color = (rings[k][3] if up > -0.15 else rings[k][4])
				var t := PaperKit.lin(ink.lightened(0.07) if q % 2 == 0 else ink.darkened(0.07))
				var out: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25 - (rings[k][0] + rings[k + 1][0]) * 0.5
				tri(p[0], p[1], p[2], t, t, t, 0.0, out)
				tri(p[0], p[2], p[3], t, t, t, 0.0, out)


static func _fold(how: Dictionary) -> Mesh:
	var f := Fold.new()
	var c: Array = (how.cols as Array).map(func(x: String) -> Color: return Color(x))
	var neck: float = how.get("neck", 0.0)
	var face := Vector3(0, 0.07 + neck * 0.10, 0.40 + neck)      # the middle of the head
	var body: Array = [[Vector3(0, 0.0, -0.46), 0.02, 0.02, c[0], c[1]], [Vector3(0, 0.0, -0.30), 0.09, 0.07, c[0], c[1]], [Vector3(0, -0.01, -0.05), 0.145, 0.13, c[0], c[1]], [Vector3(0, 0.0, 0.16), 0.13, 0.125, c[0], c[1]]]
	if neck > 0.05:
		body.append([Vector3(0, 0.03, 0.30), 0.055, 0.06, c[2] if neck < 0.5 else c[0], c[2] if neck < 0.5 else c[1]])
		body.append([face + Vector3(0, -0.01, -0.09), 0.045, 0.05, c[2], c[2]])
	else:
		body.append([Vector3(0, 0.04, 0.29), 0.095, 0.10, c[2], c[2]])
	body.append([face, 0.088 if neck < 0.3 else 0.062, 0.092 if neck < 0.3 else 0.064, c[2], c[2]])
	body.append([face + Vector3(0, 0.0, 0.075), 0.05, 0.05, c[2], c[2]])
	body.append([face + Vector3(0, -0.01, 0.10), 0.02, 0.02, c[2], c[2]])
	f.tube(body)
	for s: float in [-1.0, 1.0]:      # the face patch, and an eye in it
		var at := face + Vector3(s * 0.082, 0.02, 0.025) * (1.0 if neck < 0.3 else 0.72)
		for e: Array in [[0.052, c[3], 0.0], [0.021, Color("#17161a"), 0.008]]:
			for q in 6:
				var a := TAU * q / 6.0
				var b := TAU * (q + 1) / 6.0
				var lean := Vector3(s * float(e[2]), 0, 0)
				var ink := PaperKit.lin(e[1])
				f.tri(at + lean, at + lean + Vector3(0, sin(a), cos(a)) * e[0], at + lean + Vector3(0, sin(b), cos(b)) * e[0], ink, ink, ink, 0.0, Vector3(s, 0.4, 0))
	var nose := face + Vector3(0, 0.0, 0.07)
	match how.beak:
		"hook":
			f.tube([[nose, 0.042, 0.055, c[4], c[4]], [nose + Vector3(0, 0.0, 0.07), 0.032, 0.045, c[4], c[4]], [nose + Vector3(0, -0.045, 0.115), 0.016, 0.024, c[4], c[4]], [nose + Vector3(0, -0.10, 0.115), 0.003, 0.004, c[4], c[4]]], 6)
		"banana":
			var red := Color("#d8402a")
			f.tube([[nose - Vector3(0, 0, 0.02), 0.05, 0.07, c[4], c[4].darkened(0.15)], [nose + Vector3(0, 0.015, 0.12), 0.047, 0.068, c[4].lightened(0.12), c[4]], [nose + Vector3(0, 0.0, 0.25), 0.038, 0.055, red, c[4]], [nose + Vector3(0, -0.045, 0.34), 0.022, 0.032, Color("#22201f"), Color("#22201f")], [nose + Vector3(0, -0.09, 0.375), 0.004, 0.006, c[4], c[4]]], 6)
		"flat":
			f.tube([[nose, 0.036, 0.034, c[4], c[4]], [nose + Vector3(0, -0.02, 0.09), 0.042, 0.018, c[4], c[4]], [nose + Vector3(0, -0.025, 0.15), 0.02, 0.008, c[4], c[4]]], 6)
		"long":
			f.tube([[nose, 0.026, 0.026, c[4], c[4]], [nose + Vector3(0, -0.02, 0.28), 0.004, 0.004, c[4], c[4]]], 5)
		"short":
			f.tube([[nose, 0.03, 0.03, c[4], c[4]], [nose + Vector3(0, -0.012, 0.07), 0.022, 0.02, c[4], c[4]], [nose + Vector3(0, -0.03, 0.12), 0.003, 0.003, c[4], c[4]]], 5)
		_:      # a bat has ears in place of a beak
			for s: float in [-1.0, 1.0]:
				f.feather(face + Vector3(s * 0.05, 0.05, 0.0), Vector3(s * 0.35, 0.9, 0.1).normalized(), 0.16, 0.09, c[0], c[1], 0.0)
	# The tail, a fan.
	var tail: float = how.tail
	for k in [-2, 2, -1, 1, 0]:
		f.feather(Vector3(k * 0.018, 0.012 * (2 - absi(k)), -0.34), Vector3(k * (0.07 if tail > 0.8 else 0.17), -0.02, -1.0).normalized(), tail * (1.0 - 0.13 * absi(k)), 0.10, c[9], c[8].lerp(c[9], 0.45), 0.0)
	if how.has("legs"):
		for s: float in [-1.0, 1.0]:
			f.feather(Vector3(s * 0.045, -0.07, -0.24), Vector3(0, -0.10, -1.0).normalized(), how.legs, 0.03, Color("#4a4640"), Color("#4a4640"), 0.0)
	# The wings: long flight feathers fanned from the wrist, shorter ones along the arm, and two rows laid over them.
	var w: float = how.wing
	for s: float in [-1.0, 1.0]:
		var shoulder := Vector3(s * 0.10, 0.04, 0.15)
		var wrist := Vector3(s * (0.12 + 0.44 * w), 0.04, 0.24)
		for k in 7:
			var t := k / 6.0
			var root := wrist.lerp(Vector3(s * (0.12 + 0.62 * w), 0.04, 0.20), t)
			var a := lerpf(0.22, 1.18, t)
			f.feather(root + Vector3(0, -0.004 * k, 0), Vector3(s * sin(a), 0, -cos(a)), lerpf(0.52, 0.66, sin(t * PI * 0.8)) * w, 0.115 * w, c[7], c[8], 1.0)
		for k in 6:
			var t := k / 5.0
			f.feather(shoulder.lerp(wrist, t) + Vector3(0, 0.004, 0), Vector3(s * lerpf(0.02, 0.2, t), 0, -1).normalized(), lerpf(0.40, 0.50, t) * sqrt(w), 0.125 * w, c[7].lerp(c[6], 0.25), c[7], 1.0)
		for k in 6:
			var t := k / 5.0
			f.feather(shoulder.lerp(wrist, t * 1.08) + Vector3(0, 0.026, 0.015), Vector3(s * lerpf(0.05, 0.35, t), 0, -1).normalized(), 0.27, 0.13 * w, c[6], c[6].lightened(0.10), 1.0)
		for k in 5:
			var t := k / 4.0
			f.feather(shoulder.lerp(wrist, t * 1.02) + Vector3(0, 0.046, 0.045), Vector3(s * lerpf(0.05, 0.4, t), 0, -1).normalized(), 0.17, 0.14 * w, c[5], c[5].lightened(0.08), 1.0)
		var cap := PaperKit.lin(c[5].darkened(0.06))      # the leading edge
		f.tri(shoulder + Vector3(0, 0.05, 0.09), wrist + Vector3(0, 0.05, 0.05), shoulder + Vector3(0, 0.045, -0.02), cap, cap, cap, 1.0, Vector3.UP)
		f.tri(wrist + Vector3(0, 0.05, 0.05), wrist + Vector3(0, 0.045, -0.03), shoulder + Vector3(0, 0.045, -0.02), cap, cap, cap, 1.0, Vector3.UP)
		f.tri(wrist + Vector3(0, 0.05, 0.05), Vector3(s * (0.12 + 0.70 * w), 0.04, 0.15), wrist + Vector3(0, 0.045, -0.03), cap, cap, cap, 1.0, Vector3.UP)
	return f.st.commit()
