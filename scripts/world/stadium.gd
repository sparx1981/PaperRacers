class_name Stadium
extends Node3D
## The arena: tiers of people all round the outside, floodlights, giant screens that follow the race, flames at
## the jumps and fireworks. It works out where everything stands; Scenery unfolds it.

const WIDE := 12.0                     # one block of seats
const RISE := 0.62                     # each row
const RUN := 1.0
const CARD := Color("#d8ae74")
const DARK := Color("#2f3138")
const STEEL := Color("#5d6873")
const SEATS := [Color("#c4433a"), Color("#2f7f8c"), Color("#e2a33c"), Color("#4a6fae")]
const CLOTH := [Color("#e85a48"), Color("#3f8fc4"), Color("#f2b63c"), Color("#5fae72"), Color("#9a62bc"), Color("#f4ecdc"), Color("#ef8fb0"), Color("#303a4c")]
const SKIN := [Color("#efbf98"), Color("#b87d54"), Color("#7a4f38"), Color("#dba47c")]
const GOLDEN := Color("#e2a33c")
const SCREEN := Vector2(13.0, 6.5)
const CALM := [Rect2(6, 12, 66, 18), Rect2(52, 164, 36, 26), Rect2(-94, -30, 34, 24)]     # kept free of seats: the pits, and two of the screens

var bays: Array = []                   # {at, yaw, y, rows, seed, high}
var masts: Array = []                  # [place, turn]
var screens: Array = []                # [place, turn]
var glows: Array = []                  # [place, radius, colour]
var halos: Array = []
var crowd: ShaderMaterial
var halo: ShaderMaterial
var face: ShaderMaterial               # the giant screens' picture
var fireworks: Fireworks

var _track: Track
var _world: World
var _rng := RandomNumberGenerator.new()
var _made := {}
var barrels: Array = []                # [place, radius]: no plants here
var _pots: PaperKit.Builder
var _jets: Array = []                  # {at, before, after, mat, light, nodes, burn}
var _view: SubViewport
var _back: ColorRect
var _small: Label
var _large: Label
var _said := ""
var _hold := 0.0                       # seconds a message stays up
var _cheer := 0.0
var _show := 0.0                       # until the next firework
var _done := false
var _was_lap := 0
var _off := false
var _tick := 0.0
var _sounds := {}
var _sfx: Sfx


func build(world: World, track: Track) -> void:
	_world = world
	_track = track
	_rng.seed = 61
	crowd = ShaderMaterial.new()
	crowd.shader = preload("res://shaders/crowd.gdshader")
	world.materials.append(crowd)
	halo = ShaderMaterial.new()
	halo.shader = preload("res://shaders/halo.gdshader")
	halo.set_shader_parameter("spread", 4.2)
	world.materials.append(halo)
	_seats()
	_land()
	masts = [[Vector2(30, 68), 0.0], [Vector2(112, 50), 0.4], [Vector2(-92, 60), 1.57], [Vector2(-92, 138), 1.9], [Vector2(48, -20), 0.0], [Vector2(134, -22), -0.4], [Vector2(192, 50), -1.57], [Vector2(150, 116), 2.6], [Vector2(88, 142), -1.9], [Vector2(-20, 177), 3.1]]
	screens = [[Vector2(108, 25), -PI * 0.5 + 0.3], [Vector2(70, 175), PI], [Vector2(-75, -17), 0.0]]
	var s := 0.0
	while s < track.length:       # floodlit all the way round
		glows.append([track.pos_at(s), 13.0, Color(1.0, 0.95, 0.88) * 0.24])
		s += 11.0
	for x in 22:                  # and the whole floor of the arena, less brightly
		for z in 14:
			var p := Vector2(-110 + x * 16.0, -30 + z * 16.0)
			if inside(p):
				glows.append([p, 19.0, Color(1.0, 0.93, 0.82) * 0.36])
	for bay: Dictionary in bays:
		glows.append([bay.at, 9.0, Color(1.0, 0.94, 0.86) * 0.32])
	for m: Array in masts + screens:
		glows.append([m[0], 15.0, Color(1.0, 0.95, 0.86) * 0.5])
	_picture()
	_flames()
	fireworks = Fireworks.new()
	add_child(fireworks)
	fireworks.burst.connect(_on_burst)
	var ink := Chalk.new()
	ink.on_road(track)
	ink.finish(self)


## Within the arena, as against the car parks round it.
func inside(p: Vector2) -> bool:
	if p.x > 122.0:
		return p.distance_to(Vector2(122, 50)) < 76.0
	return p.x > -100.0 and p.y > -26.0 and p.y < (184.0 if p.x < 92.0 else 126.0)


## Blocks of seats along the outside of the road, wherever a whole one fits.
func _seats() -> void:
	var half := Track.WIDTH * 0.5
	var deep := 6 * RUN + 1.2
	var last := Vector2(999, 999)
	var s := 1.0
	while s < _track.length:
		var i := _track.index_at(s)
		s += 0.5
		if _track.on_card(s) and _track.elev[i] > 0.3:
			continue
		var out := _track.nrm[i]
		var edge: float = half + _track.extra[0][i] + _track.soft[0][i] + 2.0
		var front := _track.pts[i] + out * edge
		if front.distance_to(last) < WIDE + 0.15 or CALM.any(func(r): return r.has_point(front + out * 3.0)):
			continue
		var side := out.orthogonal()
		var inner := _track.clearance(front + out * (deep + 9.0), true) < 15.0
		var rows := 4 if inner else 7
		var back := rows * RUN + 0.8
		var fits := true
		for a in 5:
			for d in 3:
				var p := front + side * (a - 2) * WIDE * 0.25 + out * (back * d * 0.5)
				if _track.clearance(p, true) < half + 1.7 or bays.any(func(o): return _within(o, p)):
					fits = false
		if not fits:
			continue
		var up := _track.lean(i, half)
		bays.append({"at": front, "yaw": atan2(-out.x, -out.y), "y": -0.2 if up < 0.4 else up - 0.9, "rows": rows, "seed": bays.size() % 5, "tint": int(bays.size() / 4) % 4, "high": up >= 0.4, "back": back})
		last = front


func _within(bay: Dictionary, p: Vector2) -> bool:
	var q: Vector2 = (p - bay.at).rotated(bay.yaw)
	return absf(q.x) < WIDE * 0.5 - 0.1 and q.y < 0.1 and q.y > -float(bay.back) - 0.2


func _land() -> void:
	var dirt := [Color("#9a7a56"), Color("#a48460"), Color("#90714f")]
	var turf := [Color("#6f9148"), Color("#648640")]
	var tar := [Color("#6d6b70"), Color("#646268"), Color("#757277")]
	var far := [Color("#5f7a3c"), Color("#6d863f")]
	var patch := FastNoiseLite.new()
	patch.seed = 8
	patch.frequency = 0.02
	_track.terrain.build_mesh(self, _world.sand(), func(at: Vector3, _n: Vector3) -> Color:
		var p := Vector2(at.x, at.z)
		var dim := _rng.randf() * 0.06
		if not inside(p):
			return PaperKit.lin((tar[_rng.randi() % 3] if at.y < 0.2 and patch.get_noise_2d(p.x, p.y) < 0.25 else far[_rng.randi() % 2]).darkened(dim))
		if _track.clearance(p, true) > 15.0:      # mown in stripes
			return PaperKit.lin((turf[posmod(int(floorf((p.x + p.y) / 9.0)), 2)] as Color).darkened(dim * 0.5))
		return PaperKit.lin((dirt[_rng.randi() % 3] as Color).darkened(dim)), Callable(), func(p: Vector2) -> bool: return inside(p) and _track.clearance(p, true) <= 15.0)


# --- what stands in it --------------------------------------------------------------------------------

static func _block(st: SurfaceTool, at: Vector3, size: Vector3, col: Color, who: float, low: float, high: float, arm := Vector3.ZERO) -> void:
	var h := size * 0.5
	var c := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x * h.x, y * h.y, z * h.z)
	for f: Array in [[1.12, [-1, 1, 1], [1, 1, 1], [1, 1, -1], [-1, 1, -1]], [1.0, [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]], [0.80, [1, -1, 1], [1, -1, -1], [1, 1, -1], [1, 1, 1]],
			[0.74, [-1, -1, -1], [-1, -1, 1], [-1, 1, 1], [-1, 1, -1]]]:
		var ink := PaperKit.lin(Color(minf(col.r * f[0], 1.0), minf(col.g * f[0], 1.0), minf(col.b * f[0], 1.0)))
		for k: int in [1, 2, 3, 1, 3, 4]:
			var q: Array = f[k]
			st.set_color(ink)
			st.set_uv(Vector2(who, high if q[1] > 0 else low))
			st.set_uv2(Vector2(arm.y if q[1] > 0 else arm.x, arm.z))      # how far down the arm its foot and its top are, and which arm
			st.add_vertex(c.call(q[0], q[1], q[2]))


const HAIR := [Color("#2e2320"), Color("#6b4428"), Color("#c99a4e"), Color("#8a8580"), Color("#1f1c22"), Color("#a5482c")]


## Somebody in the stands: legs, a jumper, a head with hair or a cap, two arms, and perhaps a flag, scarf or card.
static func _person(st: SurfaceTool, at: Vector3, rng: RandomNumberGenerator, team: Color) -> void:
	var who := rng.randf()
	var cloth: Color = team if rng.randf() < 0.30 else CLOTH[rng.randi() % CLOTH.size()]
	var skin: Color = SKIN[rng.randi() % 4]
	var tall := rng.randf_range(0.92, 1.10)
	_block(st, at + Vector3(0, 0.20, 0.10), Vector3(0.40, 0.40, 0.44), [Color("#38425a"), Color("#4a3f3a"), Color("#6b7486"), Color("#2c2c34")][rng.randi() % 4], who, 0.0, 0.6)
	_block(st, at + Vector3(0, 0.40 + 0.29 * tall, 0), Vector3(0.46, 0.58 * tall, 0.30), cloth, who, 0.6, 1.0)
	var neck := 0.40 + 0.58 * tall
	_block(st, at + Vector3(0, neck + 0.15, 0), Vector3(0.26, 0.28, 0.26), skin, who, 1.0, 1.0)
	var cap := rng.randf() < 0.38
	_block(st, at + Vector3(0, neck + 0.32, 0.05 if cap else -0.03), Vector3(0.30, 0.10, 0.40 if cap else 0.30), team.lightened(0.1) if cap else HAIR[rng.randi() % 6], who, 1.0, 1.0)
	for side: float in [-1.0, 1.0]:
		_block(st, at + Vector3(side * 0.29, neck + 0.22, 0.04), Vector3(0.12, 0.52, 0.13), cloth, who, 1.0, 1.0, Vector3(0.0, 0.85, side))
		_block(st, at + Vector3(side * 0.29, neck + 0.54, 0.04), Vector3(0.12, 0.13, 0.13), skin, who, 1.0, 1.0, Vector3(0.85, 1.0, side))
	var held := rng.randf()
	if held < 0.10:            # a flag on a stick
		_block(st, at + Vector3(0.29, neck + 0.95, 0.04), Vector3(0.05, 0.8, 0.05), Color("#c9a071"), who, 1.0, 1.0, Vector3(1.0, 1.4, 1.0))
		_block(st, at + Vector3(0.64, neck + 1.16, 0.04), Vector3(0.66, 0.40, 0.04), CLOTH[rng.randi() % 7], who, 1.0, 1.0, Vector3(1.25, 1.5, 1.0))
	elif held < 0.19:          # a scarf stretched out
		_block(st, at + Vector3(0, neck + 0.58, 0.06), Vector3(0.86, 0.17, 0.05), team, who, 1.0, 1.0, Vector3(1.0, 1.0, 2.0))
		_block(st, at + Vector3(0, neck + 0.58, 0.075), Vector3(0.30, 0.17, 0.05), Color("#f4ecdc"), who, 1.0, 1.0, Vector3(1.0, 1.0, 2.0))
	elif held < 0.27:          # a card with a number on
		_block(st, at + Vector3(0, neck + 0.80, 0.06), Vector3(0.74, 0.54, 0.05), Color("#f6eedd"), who, 1.0, 1.0, Vector3(1.0, 1.0, 2.0))
		_block(st, at + Vector3(0, neck + 0.80, 0.09), Vector3(0.16, 0.38, 0.04), Color("#c4302b"), who, 1.0, 1.0, Vector3(1.0, 1.0, 2.0))


## One block of seats and the people in it, its front edge along x and climbing away toward -z.
func bay(rows: int, seed_v: int, tint: int, high: bool) -> Node3D:
	var key := "%d_%d_%d_%s" % [rows, seed_v, tint, high]
	if not _made.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + seed_v
		var b := PaperKit.Builder.new(seed_v)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var I := Transform3D()
		var seat: Color = SEATS[tint]
		for r in rows:
			var top := 1.0 + r * RISE
			var z := -(r + 0.5) * RUN
			b.box(Vector3(0, top * 0.5, z), Vector3(WIDE, top, RUN), I, CARD.darkened(0.12), CARD.darkened(0.25))
			b.box(Vector3(0, top - 0.04, z + RUN * 0.5 + 0.01), Vector3(WIDE, 0.09, 0.03), I, Color("#b5a88c"))      # the edge of the step
			var x := -WIDE * 0.5 + 0.45
			while x < WIDE * 0.5 - 0.3:
				if absf(x) > 0.75:      # every seat has a back; most have somebody in
					var tone := seat.lightened(0.08) if (int(x * 3.0) + r) % 7 != 0 else Color("#f0e4cf")
					b.box(Vector3(x, top + 0.24, z - 0.02), Vector3(0.52, 0.09, 0.42), I, tone)
					b.box(Vector3(x, top + 0.46, z - 0.27), Vector3(0.52, 0.48, 0.08), I, tone.darkened(0.12))
					if rng.randf() < 0.84:
						_person(st, Vector3(x + rng.randf_range(-0.04, 0.04), top, z + 0.02), rng, seat)
				x += 0.70
			for k in 2:          # steps up the gangway
				b.box(Vector3(0, top - 0.02 + k * RISE * 0.5, z + 0.25 - k * 0.5), Vector3(1.1, 0.06 + k * RISE, 0.46), I, Color("#8f8570"), Color("#a89d86"))
		for side: float in [-0.68, 0.68]:
			Harbour._strut(b, Vector3(side, 1.95, -0.3), Vector3(side, 1.9 + rows * RISE - RISE, -rows * RUN + 0.6), 0.07, GOLDEN)
		var deep := rows * RUN
		var tall := 1.0 + rows * RISE + (2.2 if rows > 5 else 0.6)
		b.box(Vector3(0, tall * 0.5, -deep - 0.12), Vector3(WIDE, tall, 0.2), I, CARD.darkened(0.3))
		for k in 5:              # ribs down the back
			b.box(Vector3(-WIDE * 0.5 + 0.2 + k * (WIDE - 0.4) / 4.0, tall * 0.5, -deep - 0.3), Vector3(0.24, tall, 0.24), I, STEEL)
		b.box(Vector3(0, 0.72, 0.06), Vector3(WIDE, 1.05, 0.12), I, DARK)
		for k in 7:              # a rail along the front
			b.box(Vector3(-WIDE * 0.5 + 0.1 + k * (WIDE - 0.2) / 6.0, 1.5, 0.04), Vector3(0.07, 0.6, 0.07), I, STEEL)
		b.box(Vector3(0, 1.82, 0.04), Vector3(WIDE, 0.08, 0.08), I, Color("#d9dde0"))
		var ads := Neon.sheet()
		for k in 3:              # adverts along the wall below it
			Neon.poster(ads, [0, 1, 2, 3, 4, 5, 6, 7][(seed_v * 3 + k + tint) % 8], Transform3D(Basis(), Vector3(-4.0 + k * 4.0, 0.72, 0.135)), 3.9, 0.98, 0.35)
		if rows > 5:      # a roof over the last rows only, so the people are seen from above
			var roof := Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, tall + 0.05, -deep + 0.9))
			b.box(Vector3.ZERO, Vector3(WIDE + 0.1, 0.14, 2.6), roof, Color("#a9a294"))
			b.box(Vector3(0, -0.02, 1.32), Vector3(WIDE + 0.1, 0.34, 0.08), roof, seat)
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(side * (WIDE * 0.5 - 0.3), tall * 0.5, -deep + 1.8), Vector3(0.16, tall, 0.16), I, STEEL)
		if high:          # what it stands on, beside the banking
			b.box(Vector3(0, -3.0, -deep * 0.5), Vector3(WIDE, 6.0, deep), I, CARD.darkened(0.22))
		_made[key] = [b.mesh(), st.commit(), ads.commit()]
	var node := MeshInstance3D.new()
	node.mesh = _made[key][0]
	node.material_override = _world.mat
	var people := MeshInstance3D.new()
	people.mesh = _made[key][1]
	people.material_override = crowd
	people.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(people)
	node.add_child(Neon.node(_made[key][2], _world.prints))
	return node


## A tall mast with a tilted rack of floodlights.
func mast() -> Node3D:
	if not _made.has("mast"):
		var b := PaperKit.Builder.new(5)
		for x: float in [-0.7, 0.7]:
			b.box(Vector3(x, 7.0, 0), Vector3(0.26, 14.0, 0.26), Transform3D(), STEEL)
		for k in 8:
			var lean := Transform3D(Basis(Vector3.BACK, 0.7 if k % 2 == 0 else -0.7), Vector3(0, 1.2 + k * 1.7, 0))
			b.box(Vector3.ZERO, Vector3(1.9, 0.14, 0.14), lean, STEEL.lightened(0.12))
		var rack := Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 15.0, 0.3))
		b.box(Vector3.ZERO, Vector3(5.4, 3.4, 0.24), rack, DARK)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in 3:
			for c in 4:
				b.box(Vector3(-1.95 + c * 1.3, -1.05 + r * 1.05, 0.16), Vector3(0.95, 0.78, 0.12), rack, Color("#fff4d8"), Color(-1, 0, 0), true)
		_made["mast"] = [b.mesh(), glow_card(Transform3D(rack.basis, rack * Vector3(0, 0, 0.4)), Vector2(5.0, 3.0), Color("#ffe9b8"), 4.2)]
	return _lit(_made["mast"], _world.mat)


## A soft light round something flat, lying just in front of it.
static func glow_card(at: Transform3D, size: Vector2, col: Color, reach: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var r := h + Vector2.ONE * reach
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_color(Color(col, 0.0))
		st.set_uv(q * r)
		st.set_uv2(h)
		st.set_normal(at.basis.z)
		st.add_vertex(at * Vector3(q.x * r.x, q.y * r.y, 0))
	return st.commit()


func _lit(made: Array, mat: Material) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = made[0]
	node.material_override = mat
	var g := MeshInstance3D.new()
	g.mesh = made[1]
	g.material_override = halo
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(g)
	halos.append(g)
	return node


## A giant screen on two legs, leaning back to face the camera.
func screen() -> Node3D:
	var b := PaperKit.Builder.new(6)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 4.4, 2.0, -0.9), Vector3(0.6, 4.4, 0.6), Transform3D(), STEEL)
	var tip := Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 6.6, -0.4))
	b.box(Vector3(0, 0, -0.35), Vector3(SCREEN.x + 0.9, SCREEN.y + 0.9, 0.6), tip, DARK)
	for k in 9:
		b.box(Vector3(-SCREEN.x * 0.5 + 0.2 + k * (SCREEN.x - 0.4) / 8.0, SCREEN.y * 0.5 + 0.6, -0.25), Vector3(0.34, 0.34, 0.34), tip, Color("#ffd98a"), Color(-1, 0, 0), true)
	var node := _lit([b.mesh(), glow_card(Transform3D(tip.basis, tip * Vector3(0, 0, 0.12)), SCREEN, Color("#7fb4ff"), 3.6)], _world.mat)
	var pane := MeshInstance3D.new()
	var flat := QuadMesh.new()
	flat.size = SCREEN
	pane.mesh = flat
	pane.material_override = face
	pane.transform = Transform3D(tip.basis, tip * Vector3(0, 0, 0.02))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(pane)
	return node


## Where each vehicle stands under the first jump: [kind, place, turn, seed].
func parked() -> Array:
	var out: Array = []
	var jump: Dictionary = _track.jumps[0]
	for d: Array in [["bus", 2.4], ["bus", 5.2], ["bus", 8.0], ["wreck", 10.6], ["wreck", 12.8], ["wreck", 15.0], ["wreck", 17.2], ["wreck", 19.4]]:
		var i := _track.index_at(jump.lip + float(d[1]))
		var yaw := atan2(_track.nrm[i].x, _track.nrm[i].y)
		if d[0] == "bus":
			out.append(["bus", _track.pts[i] + _track.nrm[i] * sin(float(d[1])) * 0.5, yaw, out.size()])
		else:
			for side: float in [-1.0, 1.0]:
				out.append(["wreck", _track.pts[i] + _track.nrm[i] * side * 2.45, yaw + (PI if side * sin(float(d[1]) * 3.0) > 0.0 else 0.0), out.size() * 5 + 1])
	return out


# --- what moves ---------------------------------------------------------------------------------------

func _picture() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(256, 128)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_back = ColorRect.new()
	_back.size = Vector2(256, 128)
	_view.add_child(_back)
	_small = _words(4, 46, 34)
	_large = _words(40, 86, 72)
	face = ShaderMaterial.new()
	face.shader = preload("res://shaders/screen.gdshader")
	face.set_shader_parameter("picture", _view.get_texture())
	_say("PAPER", "RACERS", Color("#b3261f"))


func _words(top: float, tall: float, size: int) -> Label:
	var l := Label.new()
	l.position = Vector2(0, top)
	l.size = Vector2(256, tall)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", PaperCraft.font("big"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	_view.add_child(l)
	return l


func _say(small: String, large: String, back: Color, stay := 0.0) -> void:
	_hold = maxf(_hold, stay)
	if small + large == _said:
		return
	_said = small + large
	_small.text = small
	_large.text = large
	var wide := _large.get_theme_font("font").get_string_size(large, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	_large.add_theme_font_size_override("font_size", int(72.0 * minf(1.0, 236.0 / maxf(wide, 1.0))))
	_back.color = back
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Jets of fire in groups that go off together as a car comes by: at the ramps and landings, in pairs down the main
## straight, along the top of the banking and round the last bend. And fire-barrels that burn all race.
func _flames() -> void:
	_pots = PaperKit.Builder.new(8)
	for jump: Dictionary in _track.jumps:
		var up: Array = []
		var down: Array = []
		for side: float in [-1.0, 1.0]:
			for back: float in [0.6, 5.0, 9.4]:
				up.append(_nozzle(jump.lip - back, side, _track.height(jump.lip - back)))
			for on: float in [2.0, 7.0, 12.0]:
				down.append(_nozzle(jump.lip + jump.gap + on, side, _track.height(jump.lip + jump.gap + on)))
		_burner(up, jump.lip, 9.0, 5.0, 7.0)
		_burner(down, jump.lip + jump.gap + 4.0, 16.0, 6.0, 5.5)
	for x: float in [24.0, 40.0, 56.0, 72.0, 88.0, 104.0]:      # each pair a beat after the last
		var s := _track._nearest_s_of(Vector2(x, 0))
		_burner([_nozzle(s, -1.0), _nozzle(s, 1.0)], s, 9.0, 7.0, 6.0)
	for z: float in [22.0, 36.0, 50.0, 64.0, 78.0]:
		var s := _track._nearest_s_of(Vector2(172, z))
		_burner([_nozzle(s, 1.0)], s, 12.0, 8.0, 7.5)
	for at: Vector2 in [Vector2(-74, 24), Vector2(-74, 62), Vector2(-74, 104), Vector2(-40, 68)]:
		var s := _track._nearest_s_of(at)
		_burner([_nozzle(s, -1.0), _nozzle(s, 1.0)], s, 9.0, 7.0, 6.0)
	_barrels()
	var cans := MeshInstance3D.new()
	cans.mesh = _pots.mesh()
	cans.material_override = _world.mat
	add_child(cans)


## Where a nozzle stands: just outside whatever lines the road there.
func _nozzle(s: float, side: float, y := -99.0) -> Vector3:
	var i := _track.index_at(s)
	var k := 0 if side > 0.0 else 1
	var p: Vector2 = _track.pts[i] + _track.nrm[i] * side * (Track.WIDTH * 0.5 + 1.5 + _track.extra[k][i] + _track.soft[k][i])
	if y < -90.0:
		y = maxf(_track.deck(s), _track.ground(p)) + (0.42 * (Track.WIDTH + 1.5) * 0.5 if _track.pts[i].x > 124.0 else 0.0)
	return Vector3(p.x, y, p.y)


func _burner(places: Array, s: float, before: float, after: float, tall: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lights := SurfaceTool.new()
	lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	for base: Vector3 in places:
		_pots.box(base + Vector3(0, -0.1, 0), Vector3(0.9, 0.7, 0.9), Transform3D(), DARK)
		_pots.box(base + Vector3(0, 0.28, 0), Vector3(0.62, 0.14, 0.62), Transform3D(), GOLDEN)
		if base.y > 1.0:
			_pots.box(base * Vector3(1, 0.5, 1), Vector3(0.4, base.y, 0.4), Transform3D(), STEEL)
		for k in 3:
			var side := Vector3(cos(PI * k / 3.0), 0, sin(PI * k / 3.0)) * 1.25
			for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
				st.set_uv(Vector2(q[0] * 0.5 + 0.5, q[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(base + Vector3(0, 0.2, 0) + side * q[0] + Vector3(0, q[1] * tall, 0))
		lights.append_from(glow_card(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), Vector2(1, 1), Color("#ff8a30"), 6.5), 0, Transform3D(Basis(), base + Vector3(0, 0.35, 0)))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/flame.gdshader")
	var light := ShaderMaterial.new()
	light.shader = preload("res://shaders/halo.gdshader")
	light.set_shader_parameter("spread", 6.5)
	light.set_shader_parameter("w_night", 0.0)
	var nodes: Array = []
	for spec: Array in [[st.commit(), mat], [lights.commit(), light]]:
		var node := MeshInstance3D.new()
		node.mesh = spec[0]
		node.material_override = spec[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		nodes.append(node)
	_jets.append({"at": s, "before": before, "after": after, "mat": mat, "light": light, "nodes": nodes, "burn": 0.0})


## Oil drums alight on the infield and between the stands.
func _barrels() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: Array = []
	var s := 6.0
	while s < _track.length:
		var i := _track.index_at(s)
		s += 13.0
		for side: float in [-1.0, 1.0]:
			var k := 0 if side > 0.0 else 1
			var p: Vector2 = _track.pts[i] + _track.nrm[i] * side * (Track.WIDTH * 0.5 + 4.2 + _track.extra[k][i] + _track.soft[k][i])
			if not inside(p) or _track.clearance(p) < Track.WIDTH * 0.5 + 3.0 or made.any(func(q): return (q as Vector2).distance_to(p) < 22.0) or bays.any(func(q): return (q.at as Vector2).distance_to(p) < 7.5) or CALM.any(func(r): return r.has_point(p)):
				continue
			made.append(p)
			var y := _track.ground(p)
			var at := Folds.at(p.x, y, p.y, s)
			var paint: Color = [Color("#c4433a"), Color("#2f7f8c"), Color("#4a4d55")][made.size() % 3]
			Folds.lathe(_pots, at, [[0.62, 0.0], [0.62, 0.5], [0.67, 0.54], [0.62, 0.6], [0.62, 1.05], [0.67, 1.1], [0.62, 1.16], [0.62, 1.6], [0.54, 1.6], [0.52, 1.2], [0.0, 1.2]], [paint, STEEL, STEEL, paint.lightened(0.1), STEEL, STEEL, paint, DARK, DARK, Color("#ff6a1e")], 10, 0.1)
			for f: Array in [[Vector3(0, 1.3, 0), 1.35, 2.5], [Vector3(0.2, 1.3, 0.15), 0.9, 1.7], [Vector3(-0.2, 1.3, -0.1), 0.85, 1.5]]:
				st.set_color(Color(_rng.randf(), 0, 0))
				st.set_uv2(Vector2(f[1], f[2]))
				st.set_normal(Vector3.UP)
				for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					st.set_uv(c)
					st.add_vertex(at * (f[0] as Vector3))
			glows.append([p, 8.0, Color(1.0, 0.55, 0.2) * 0.9])
			barrels.append([p, 1.6])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blaze.gdshader")
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 4.0
	add_child(node)


func sounds(sfx: Sfx) -> void:
	_sfx = sfx
	var p := LoopPlayer.new(Sfx.loop("crowd"))
	add_child(p)
	p.play()
	_sounds["crowd"] = p


## Ready for another race.
func new_race() -> void:
	fireworks.clear()
	_done = false
	_off = false
	_was_lap = 0
	_hold = 0.0
	_cheer = 0.0
	_show = 0.0


func _on_burst(at: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if _sfx and cam and not _off and at.distance_to(cam.global_position) < 170.0:
		_sfx.play("firework", -8.0, randf_range(0.8, 1.25))


func _shell(car: Car, wait: float) -> void:
	var f := car.fwd()
	var side := car.right_axis()
	var p := car.pos + f * randf_range(4.0, 34.0) + side * randf_range(-24.0, 24.0)
	fireworks.launch(Vector3(p.x, randf_range(8.0, 14.0), p.y), randf_range(11.0, 18.0), wait)


func update(delta: float, car: Car, race: Race, mode: String) -> void:
	_off = mode == "title"
	for jet: Dictionary in _jets:
		var lit := false
		for e: Dictionary in race.entries:
			var past := wrapf(e.car.s - float(jet.at), -_track.length * 0.5, _track.length * 0.5)
			if past > -float(jet.before) and past < float(jet.after) and not e.has("rescue"):
				lit = true
		if lit and jet.burn <= 0.05 and car.pos.distance_to(_track.pos_at(jet.at)) < 70.0 and _sfx and not _off:
			_sfx.play("whoosh", -7.0, randf_range(0.9, 1.1))
		jet.burn = move_toward(jet.burn, 1.0 if lit else 0.0, delta * (7.0 if lit else 1.6))
		jet.mat.set_shader_parameter("power", jet.burn)
		jet.light.set_shader_parameter("w_night", 1.0 if jet.burn > 0.3 else 0.0)
		for node: Node3D in jet.nodes:
			node.visible = jet.burn > 0.01
	fireworks.update(delta)
	_story(delta, car, race, mode)
	crowd.set_shader_parameter("cheer", _cheer)
	crowd.set_shader_parameter("star", car.pos)
	if _sounds.has("crowd"):
		(_sounds["crowd"] as LoopPlayer).loud = -80.0 if _off else lerpf(-24.0, -10.0, _cheer)


## What the screens say, how loud the crowd is, and when the fireworks go up.
func _story(delta: float, car: Car, race: Race, mode: String) -> void:
	_hold = maxf(_hold - delta, 0.0)
	_show -= delta
	var me: Dictionary = race.player
	var over: bool = me.finish != INF
	_cheer = lerpf(_cheer, 1.0 if over else 0.85 if car.airborne else 0.25, 1.0 - exp(-(5.0 if car.airborne or over else 0.9) * delta))
	if _off:
		_say("PAPER", "RACERS", Color("#b3261f"))
		if _show <= 0.0:
			_show = randf_range(1.6, 4.0)
			_shell(car, 0.0)
		return
	if over:
		if not _done:
			_done = true
			for k in 9:
				_shell(car, 0.15 + k * 0.22 + randf() * 0.1)
			_show = 2.4
		elif _show <= 0.0:
			_show = randf_range(0.25, 0.75)
			_shell(car, 0.0)
		var place := race.position_of(me)
		_say("WINNER!" if place == 1 else "FINISHED", "P%d" % place, Color("#c98a10") if place == 1 else Color("#2b5f9e"))
		return
	_tick -= delta
	if car.airborne and car.y > _track.height(car.s) + 1.2 and _hold <= 0.0:
		_say("BIG", "AIR!", Color("#d9541e"), 1.5)
	elif not race.started():
		_say("GET", "READY", Color("#b3261f"))
	elif me.laps > _was_lap:
		_was_lap = me.laps
		if race.laps_total > 0 and me.laps == race.laps_total - 1:
			_say("FINAL", "LAP!", Color("#7a2a8c"), 3.5)
			for k in 3:
				_shell(car, 0.2 + k * 0.3)
		else:
			_tick = 0.0
	elif _hold <= 0.0 and _tick <= 0.0:
		_tick = 0.3
		if mode == "race":
			_say("LAP %d/%d" % [mini(me.laps + 1, race.laps_total), race.laps_total], "P%d" % race.position_of(me), Color("#1f4f86"))
		else:
			_say("LAP %d" % (me.laps + 1), "TRIAL" if me.best == INF else "%.1f" % me.best, Color("#1f6a5a"))


func show_halos(on: bool) -> void:
	for k in range(halos.size() - 1, -1, -1):
		if is_instance_valid(halos[k]):
			(halos[k] as Node3D).visible = on
		else:
			halos.remove_at(k)
