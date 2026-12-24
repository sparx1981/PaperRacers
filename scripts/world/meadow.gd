class_name Meadow
extends Node3D
## Grass of cut paper: thousands of tufts that lean with the wind and away from the player's car. It grows wherever the
## land itself is painted green, in the land's own colours, and keeps clear of whatever stands there.

const PATCH := 28.0      # tufts are drawn in squares this wide, so only those in view cost anything
const STEP := 2.0

static var _tufts := {}
var mat: ShaderMaterial


func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/grass.gdshader")


## How green a colour is: 0 for earth, stone, sand and snow, 1 for a lawn.
static func green(c: Color) -> float:
	return smoothstep(-0.02, 0.25, minf(c.g - c.r * 0.90, c.g - c.b * 1.35) / maxf(c.g, 0.01))


## `keep` holds [centre, radius] of things that stand on the grass. `how` may hold
##   {"gap", "reach", "tall", "tone": Callable(p) -> Color (alpha is height, 0 for none), "wild": 0 to 1 how patchy}, or be false for no grass.
func sow(track: Track, quality: String, keep: Array, tones: Callable, how: Variant = {}) -> void:
	for n in get_children():
		n.queue_free()
	if quality == "low" or how is bool:
		return
	var high := quality == "high"
	var gap: float = float(how.get("gap", 0.70)) * (1.0 if high else 1.7)
	var reach: float = how.get("reach", 36.0)
	var tall: float = how.get("tall", 0.8)
	var wild: float = how.get("wild", 0.55)
	var own: Callable = how.get("tone", tones)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var drifts := FastNoiseLite.new()
	drifts.seed = 12
	drifts.frequency = 0.045
	# What stands on the grass, sorted into squares.
	var things := {}
	for k: Array in keep:
		var r := float(k[1]) * 0.72
		if not is_finite(k[0].x) or r < 0.5:
			continue
		var lo := (((k[0] as Vector2) - Vector2(r, r)) / 8.0).floor()
		var hi := (((k[0] as Vector2) + Vector2(r, r)) / 8.0).floor()
		for x in range(int(lo.x), int(hi.x) + 1):
			for y in range(int(lo.y), int(hi.y) + 1):
				var key := Vector2i(x, y)
				if not things.has(key):
					things[key] = []
				things[key].append([k[0], r * r])
	var area: Rect2 = track.terrain.area if track.terrain else track.bounds.grow(reach + 4.0)
	var each := maxi(1, int(round(STEP * STEP / (gap * gap))))
	var edge := Track.WIDTH * 0.5 + 0.9
	var patches := {}
	for zi in int(area.size.y / STEP):
		for xi in int(area.size.x / STEP):
			var o := area.position + Vector2(xi, zi) * STEP
			var mid := o + Vector2(STEP, STEP) * 0.5
			var near := track.clearance(mid)
			if near < edge - 1.5 or near > reach:
				continue
			var c: Color = own.call(mid)
			if c.a <= 0.02:
				continue
			var thick := drifts.get_noise_2d(mid.x, mid.y) * 1.7      # it grows in drifts, with short turf between
			if thick < -0.75 * wild and rng.randf() < 0.8:
				continue
			var list: Array = things.get(Vector2i((mid / 8.0).floor()), [])
			var sum := each + int(rng.randf() < 0.5) - int(rng.randf() < 0.5)
			sum = int(ceilf(sum * clampf(1.15 - (near - reach * 0.6) / (reach * 0.4), 0.2, 1.0)))      # thinner far from the road
			for k in sum:
				var p := o + Vector2(rng.randf(), rng.randf()) * STEP
				if near < edge + 1.6 and track.clearance(p) < edge:
					continue
				var free := true
				for q: Array in list:
					if p.distance_squared_to(q[0]) < q[1]:
						free = false
						break
				if not free:
					continue
				var key := Vector2i((p / PATCH).floor())
				if not patches.has(key):
					patches[key] = PackedFloat32Array()
				var size := rng.randf_range(0.75, 1.35) * c.a * tall * (1.0 + clampf(thick, -0.5, 0.6) * wild)
				var a := rng.randf() * TAU
				var s := sin(a) * size
				var t := cos(a) * size
				var dim := 1.06 - rng.randf() * 0.2
				var buf: PackedFloat32Array = patches[key]
				buf.append_array([t, 0.0, s, p.x, 0.0, size, 0.0, track.ground(p) - (0.09 if track.terrain == null else 0.0), -s, 0.0, t, p.y, c.r * dim, c.g * dim, c.b * dim, rng.randf()])
				patches[key] = buf
	var tuft := _tuft(15 if high else 9)
	for key: Vector2i in patches:
		var buf: PackedFloat32Array = patches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = tuft
		mm.instance_count = buf.size() / 16
		mm.buffer = buf
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 210.0      # further than the widest view reaches: only a chase under a bridge looks out this far
		add_child(node)


static func _tuft(blades: int) -> Mesh:
	if _tufts.has(blades):
		return _tufts[blades]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in blades:
		var a := k * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * (0.08 + 0.55 * sqrt(float(k) / blades))
		var tip := foot * 1.7 + Vector3(0, 0.62 + 0.34 * sin(k * 2.7) * 0.6 + 0.12, 0)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.085
		for q: Array in [[foot - side, 0.0], [foot + side, 0.0], [tip, 1.0]]:
			st.set_uv(Vector2(0.5, q[1]))
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0] - Vector3(0, 0.05, 0))
	_tufts[blades] = st.commit()
	return _tufts[blades]
