class_name World
extends Node3D
## Road, kerbs, walls, ground, jump water and light for one circuit.

var track: Track
var mat: ShaderMaterial
var bales: Array = []    # Transform3D of every straw bale
var tyres: Array = []    # [position, colour] of every loose tyre
var snowmen: Array = []  # [place, turn]
var fences: Array = []   # [style, Transform3D] of every panel of wooden fence
var _fence_line: Array = [[], []]      # on either side: [i, from, to, inward]
var sun: DirectionalLight3D
var env: Environment
var grade: Grade
var finish: CarFinish      # of the player's own car: it mirrors this sky
var materials: Array = []   # every material here, so the weather can tint their shadows
var wintry: Array = []      # the card ones that snow settles on
var _tarmac: ShaderMaterial
var _gravel: ShaderMaterial
var _grass: ShaderMaterial
var card_ground: ShaderMaterial   # the torn patches of coloured ground
var armco := Armco.new()
var _flanks: Flanks      # the walls under the road and along it
var meadow: Meadow
var birds: Birds
var heavens: Heavens
var _turf: Callable                # the colour of the turf where the land is flat
var snowfield: ShaderMaterial     # hills and rock under snow
var wood: ShaderMaterial          # card that never gets snowed on
var mountain: Mountain            # only on the snowy pass
var canyon: Canyon                # only in the desert
var forest: Forest                # only in the woods
var prints: ShaderMaterial        # printed adverts and road signs
var neon: ShaderMaterial          # glowing tubes
var harbour: Harbour              # only at the docks
var city: City                    # only in town
var stadium: Stadium              # only at the arena
var beach: Beach                  # only by the sea
var place: Place                  # on a level with a script of its own
var _dirt: ShaderMaterial         # a loose road
var _setts: ShaderMaterial        # cobbles
var _beds: Array                  # which of them each step of the road is laid with


## One of the textured surfaces: which relief and grain, how strong, and tarmac wear or grass patches.
func _surface(relief: String, grain: String, channel: Vector4, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/surface.gdshader")
	m.set_shader_parameter("leak", mat.get_shader_parameter("leak"))
	m.set_shader_parameter("relief_tex", load("res://assets/textures/%s.png" % relief))
	m.set_shader_parameter("grain_tex", load("res://assets/textures/%s.png" % grain))
	m.set_shader_parameter("decal_tex", load("res://assets/textures/fx_roaddecals.png"))
	m.set_shader_parameter("grain_channel", channel)
	if channel.x > 0.5:      # earth, sand and shingle: sharpened too much they turn to cobbles
		m.set_shader_parameter("crisp", 0.45)
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	materials.append(m)
	return m


## The same surface, spilling over its neighbour with a ragged edge.
func _spill(of: ShaderMaterial) -> ShaderMaterial:
	var m: ShaderMaterial = of.duplicate()
	m.shader = preload("res://shaders/spill.gdshader")
	m.render_priority = -20      # under skid marks, prints and shadows
	materials.append(m)
	return m


## Where one kind of the same surface follows another (dry sand, damp sand) its colour drifts over `reach` steps each way.
func _ease(cols: PackedColorArray, sorts: PackedStringArray, reach: int, lay: Array = []) -> void:
	var n := cols.size()
	var was := cols.duplicate()
	for i in n:
		var j := (i + 1) % n
		if sorts[i] == sorts[j] or sorts[i] == "" or sorts[j] == "" or not lay.is_empty() and (lay[i] == null or lay[j] == null or lay[i][0] != lay[j][0]):
			continue
		for way: int in [1, -1]:
			var other := was[i] if way > 0 else was[j]
			for k in reach:
				var here := posmod((j if way > 0 else i) + k * way, n)
				if sorts[here] != sorts[j if way > 0 else i]:
					break
				cols[here] = cols[here].lerp(other, 0.5 * (1.0 - smoothstep(0.0, 1.0, (k + 0.5) / reach)))


## The joins along the road. `lay` holds [builder, colour] for each stretch and `rank` how loose each builder's surface is:
## [material, rank, how far it is dragged].
func _joins(lay: Array, rank: Dictionary, spills: Spills) -> void:
	var n := lay.size()
	var half := Track.WIDTH * 0.5 - 0.03
	for i in n:
		var j := (i + 1) % n
		if lay[i] == null or lay[j] == null or lay[i][0] == lay[j][0] or not rank.has(lay[i][0]) or not rank.has(lay[j][0]):
			continue
		var ahead: bool = rank[lay[i][0]][1] > rank[lay[j][0]][1]      # which way it is dragged
		var from: Array = lay[i] if ahead else lay[j]
		var over: Variant = (lay[j] if ahead else lay[i])[0]
		var what: Array = rank[from[0]]
		if what[0] == null or what[1] == rank[over][1]:
			continue
		var steps := maxi(2, int(float(what[2]) * (0.6 if rank[over][1] == 0 else 1.0) * n / track.length))
		# No farther than what it lies on goes, or it would end in a line there.
		for k in steps:
			var here := posmod(j + (k if ahead else -1 - k), n)
			if lay[here] == null or lay[here][0] != over:
				steps = maxi(k, 1)
				break
		# It rises out of its own surface a step before the join, so no crack shows there.
		var start := posmod(i if ahead else j + 1, n)
		var ha := track.height(start * track.length / n) + 0.021
		var hb := track.height(j * track.length / n) + 0.036
		spills.piece(what[0], _v(start, -half, ha), _v(start, half, ha), _v(j, half, hb), _v(j, -half, hb), 1.0, 1.0, from[1])
		for k in steps:
			var here := posmod(j + (k if ahead else -1 - k), n)
			var near := here if ahead else (here + 1) % n
			var far := (here + 1) % n if ahead else here
			var h0 := track.height(near * track.length / n) + 0.036
			var h1 := track.height(far * track.length / n) + 0.036
			spills.piece(what[0], _v(near, -half, h0), _v(near, half, h0), _v(far, half, h1), _v(far, -half, h1), 1.0 - float(k) / steps, 1.0 - float(k + 1) / steps, from[1])


## What the ground of each level is made of: two reliefs that take turns in patches, as [name, tiles to a metre, depth].
const GROUND := {
	"lake": [["litter", 0.21, 0.7], ["moss", 0.17, 0.8]], "forest": [["litter", 0.17, 0.8], ["moss", 0.19, 0.9]],
	"lakes": [["moss", 0.17, 0.8], ["dirt", 0.22, 0.5]], "blossom": [["moss", 0.17, 0.8], ["litter", 0.30, 0.45]],
	"mud": [["dirt", 0.20, 0.7], ["cracked", 0.12, 0.8]], "hill": [["moss", 0.17, 0.8], ["pebbles", 0.17, 0.6]],
	"volcano": [["dirt", 0.20, 0.6], ["crust", 0.10, 1.0]], "quarry": [["slate", 0.085, 0.8], ["pebbles", 0.17, 0.8]],
	"mountain": [["drift", 0.06, 1.6], ["moss", 0.17, 0.8]], "aurora": [["drift", 0.06, 1.6], ["moss", 0.17, 0.8]],
	"canyon": [["ripples", 0.10, 0.45], ["cracked", 0.11, 0.8]], "beach": [["ripples", 0.10, 0.42], ["dirt", 0.20, 0.25]],
	"greek": [["dirt", 0.17, 0.5], ["pebbles", 0.19, 0.65]], "jungle": [["litter", 0.13, 0.8], ["moss", 0.17, 0.9]],
	"harbour": [["moss", 0.17, 0.6], ["setts", 0.22, 0.9]], "city": [["moss", 0.17, 0.8], ["dirt", 0.22, 0.4]],
	"stadium": [["dirt", 0.20, 0.5], ["pebbles", 0.26, 0.5]], "fair": [["moss", 0.17, 0.6], ["setts", 0.22, 0.8]],
	"airfield": [["moss", 0.17, 0.8], ["dirt", 0.22, 0.5]],
	"venice": [["setts", 0.22, 0.8], ["moss", 0.17, 0.5]], "west": [["dirt", 0.20, 0.5], ["cracked", 0.11, 0.8]],
	"safari": [["dirt", 0.20, 0.5], ["cracked", 0.12, 0.7]], "polar": [["drift", 0.06, 1.5], ["crust", 0.08, 0.35]],
	"pyramid": [["ripples", 0.10, 0.45], ["dirt", 0.20, 0.3]], "turbine": [["dirt", 0.20, 0.5], ["pebbles", 0.24, 0.5]],
}


## What lies on the ground besides colour: a relief map (see tools/reliefs.py) flat on the land, another up its cliffs, and
## torn sheets of paper. A level names its own cliff in look(): "cliff": ["slate", strength].
func _land(values: Dictionary, relief := ["moss", 0.17, 0.7], cliff := ["slate", 0.9], sheets := 0.8) -> ShaderMaterial:
	var here: Array = GROUND.get(track.def.theme, [relief])
	relief = here[0]
	cliff = track.look.get("cliff", cliff)
	var all := {"relief_scale": relief[1], "relief_k": relief[2], "cliff_k": cliff[1], "sheets": track.look.get("sheets", sheets)}
	all.merge(values)
	var m := _surface("relief_" + relief[0], "surf_ground", Vector4(1, 0, 0, 0), all)
	m.set_shader_parameter("cliff_tex", load("res://assets/textures/relief_%s.png" % cliff[0]))
	m.set_shader_parameter("sheets_tex", preload("res://assets/textures/sheets.png"))
	m.set_shader_parameter("wander", 7.0)
	return _mixed(m, here)


func _mixed(m: ShaderMaterial, here: Array) -> ShaderMaterial:
	if here.size() > 1:
		m.set_shader_parameter("other_tex", load("res://assets/textures/relief_%s.png" % here[1][0]))
		m.set_shader_parameter("other_scale", here[1][1])
		m.set_shader_parameter("other_k", here[1][2])
	return m


var _bed: ImageTexture
var _lake: Lake


## Water lying at `level`. It is told how high the land is, for the shallows and the foam along the shore; `flow` is the
## current, in metres a second. `depth`, where the land's own heights are not the bed, gives the bed's height at a point.
func sea(level: float, flow := Vector2.ZERO, depth := Callable()) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("relief", preload("res://assets/textures/relief_water.png"))
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("level", level)
	var land := track.terrain      # none on a flat level
	var area := land.area if land else track.bounds.grow(90.0)
	var cell := 1.5 if land and not land.quays.is_empty() else Terrain.CELL
	var size := Vector2i((area.size / cell).ceil()) + Vector2i.ONE
	if not _bed:
		var high := PackedFloat32Array()
		if land and land.quays.is_empty() and not depth.is_valid() and land.heights.size() == (land.nx + 1) * (land.nz + 1):
			high = land.heights
			size = Vector2i(land.nx + 1, land.nz + 1)
		else:
			for j in size.y:
				for i in size.x:
					var p := area.position + Vector2(i, j) * cell
					high.append(depth.call(p) if depth.is_valid() else land.at(p))
		var im := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, high.to_byte_array())
		im.convert(Image.FORMAT_RH)
		_bed = ImageTexture.create_from_image(im)
	var n := Vector2(_bed.get_size())
	# Texel centres lie on the grid's corners.
	var from := area.position - Vector2.ONE * cell * 0.5
	m.set_shader_parameter("bed", _bed)
	m.set_shader_parameter("bed_rect", Vector4(from.x, from.y, 1.0 / (n.x * cell), 1.0 / (n.y * cell)))
	materials.append(m)      # the weather hands it the lamp map
	return m


## Soft round drops for spray. The node is the caller's to place, and rides on the world.
func puffs(amount: int, size: float, life: float) -> CPUParticles3D:
	var p := Weather.puff_kit(amount, size, life)
	add_child(p)
	return p


func build(trk: Track, paper: ShaderMaterial) -> void:
	track = trk
	mat = paper
	materials.append(mat)
	wintry.append(mat)
	_tarmac = _surface("subcraft_fine_tarmac", "surf_road", Vector4(0, 1, 0, 0), {"grain": 0.75, "relief_k": 0.7, "wear": 1.0, "snow_tint": Color(0.5, 0.56, 0.68)})
	_gravel = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.55, "relief_k": 1.0, "relief_scale": 0.26, "rut": Color("#43332a"), "snow_tint": Color(0.68, 0.72, 0.82)})
	Boards.grit = _gravel
	_grass = _land({"grain": 0.6, "patchy": 0.6}, ["litter", 0.21, 0.7])
	card_ground = _surface("relief_dirt", "surf_ground", Vector4(1, 0, 0, 0), {"grain": 0.35, "relief_k": 0.3, "relief_scale": 0.21})
	_light()
	Crowd._groups.clear()
	materials.append(Crowd.fresh())
	materials.append(Chalk.fresh())
	prints = ShaderMaterial.new()
	prints.shader = preload("res://shaders/print.gdshader")
	prints.set_shader_parameter("sheet", preload("res://assets/textures/boards.png"))
	materials.append(prints)
	neon = ShaderMaterial.new()
	neon.shader = preload("res://shaders/neon.gdshader")
	materials.append(neon)
	var own := Places.script_of(track.def.theme)
	if own:
		var rut: Color = track.look.get("rut", Color("#3a2718"))
		_dirt = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.5, "relief_k": 0.9, "relief_scale": 0.21, "rut": rut, "snow_tint": Color(0.62, 0.64, 0.72)})
		_setts = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.5, "relief_k": 1.3, "relief_scale": 0.35, "wear": 0.35, "snow_tint": Color(0.62, 0.66, 0.76)})
		snowfield = _land({"grain": 0.6, "strata": 0.3, "snow_tint": Color(0.70, 0.76, 0.88)}, ["drift", 0.07, 0.5], ["slate", 1.0], 0.5)
		place = own.new()
		add_child(place)
		place.build(self, track)
	elif track.def.theme == "canyon":
		_dirt = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.42, "relief_k": 0.7, "relief_scale": 0.21, "rut": Color("#4d3322"), "snow_tint": Color(0.62, 0.64, 0.72)})
		canyon = Canyon.new()
		add_child(canyon)
		canyon.build(self, track)
	elif track.def.theme == "forest":
		_dirt = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.6, "relief_k": 1.0, "relief_scale": 0.21, "rut": Color("#2b1b11"), "snow_tint": Color(0.62, 0.64, 0.72)})
		forest = Forest.new()
		add_child(forest)
		forest.build(self, track)
	elif track.def.theme == "harbour":
		_setts = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.5, "relief_k": 1.3, "relief_scale": 0.35, "wear": 0.35, "snow_tint": Color(0.62, 0.66, 0.76)})
		harbour = Harbour.new()
		add_child(harbour)
		harbour.build(self, track)
	elif track.def.theme == "city":
		city = City.new()
		add_child(city)
		city.build(self, track)
	elif track.def.theme == "stadium":
		_dirt = _surface("subcraft_fine_gravel", "surf_road", Vector4(1, 0, 0, 0), {"grain": 0.55, "relief_k": 0.9, "relief_scale": 0.21, "rut": Color("#3a2718"), "snow_tint": Color(0.62, 0.64, 0.72)})
		stadium = Stadium.new()
		add_child(stadium)
		stadium.build(self, track)
	elif track.def.theme == "beach":
		_dirt = _surface("relief_dirt", "surf_ground", Vector4(1, 0, 0, 0), {"grain": 0.35, "relief_k": 0.8, "relief_scale": 0.21, "rut": Color("#b08a55"), "snow_tint": Color(0.62, 0.64, 0.72)})
		beach = Beach.new()
		add_child(beach)
		beach.build(self, track)
	elif track.terrain:
		snowfield = _land({"grain": 0.6, "strata": 0.3, "snow_tint": Color(0.70, 0.76, 0.88)}, ["drift", 0.07, 0.5], ["slate", 1.0], 0.5)
		wood = mat.duplicate()
		materials.append(wood)
		mountain = Mountain.new()
		add_child(mountain)
		mountain.build(self, track)
	else:
		_ground()
		_lake = Lake.new(track)
		Dressing.new().build(self, track, mat, _lake)
	_road()
	_start_line()
	materials.append_array(Chalk.on_road(track, _beds, self))
	heavens = Heavens.new()
	add_child(heavens)
	birds = Birds.new()
	add_child(birds)
	birds.settle(track)
	materials.append_array(birds.materials)
	for m: Array in track.def.get("snowmen", []):
		var i := track.nearest(Vector2(m[0], m[1]))
		var lat := float(m[2]) * track.hand
		var p := track.pts[i] + track.nrm[i] * lat
		var on_edge := absf(m[2]) < Track.WIDTH * 0.5 + 1.2
		var look := -track.tang[i] - track.nrm[i] * signf(lat) * 0.7      # half toward the cars, half toward the road
		snowmen.append([Vector3(p.x, track.elev[i] if on_edge else track.ground(p), p.y), atan2(look.x, look.y)])


## Ground that takes ruts, for land whose colours are painted on. It wears a pale rut: sand, not earth.
func sand() -> ShaderMaterial:
	return _land({"grain": 0.4, "strata": 0.8 if canyon else track.look.get("strata", 0.0), "rut": Color("#a87a48")}, ["ripples", 0.10, 0.45], ["strata", 0.8], 0.6)


## Quays and decks: puddles stand on it, and it shines under the lamps.
func concrete() -> ShaderMaterial:
	var m := _surface("subcraft_fine_tarmac", "surf_road", Vector4(0, 1, 0, 0), {"grain": 0.55, "relief_k": 0.5, "wear": 0.7, "snow_tint": Color(0.66, 0.70, 0.80)})
	return _mixed(m, GROUND[track.def.theme] if track.def.theme in ["harbour", "fair"] else [])


## Mossy ground: wheels turn up dark earth.
func woodland() -> ShaderMaterial:
	return _land({"grain": 0.55, "patchy": track.look.get("patchy", 0.45), "strata": track.look.get("strata", 0.0) * 0.6, "rut": track.look.get("rut", Color("#4a3322")), "snow_tint": Color(0.68, 0.74, 0.86)}, ["litter" if forest else "moss", 0.17, 0.8])


## Grass, once the scenery stands: `keep` is where.
func sow(quality: String, keep: Array) -> void:
	if meadow == null:
		meadow = Meadow.new()
		add_child(meadow)
		materials.append(meadow.mat)
	var how: Variant = place.grass() if place else track.look.get("grass", {})
	if track.look.get("snow", false) or mountain or canyon:
		how = false
	var tone := (func(p: Vector2) -> Color:      # none in the lake
		var c: Color = _turf.call(p)
		c.a *= 1.0 - smoothstep(-1.7, -1.1, _lake.field(p)) if _lake else 1.0
		return c) if track.terrain == null else func(p: Vector2) -> Color:
		var c := track.terrain.tone(p)
		c.a *= Meadow.green(c)
		return c
	meadow.sow(track, quality, keep, tone, how)


func _light() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_color = Color("#ffe2bb")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL      # one map: everything in view is about as far away
	sun.directional_shadow_fade_start = 0.9
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.0
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8ccbd0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff0da")
	env.ambient_light_energy = 0.38
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	grade = Grade.new()
	add_child(grade)


func _add(b: PaperKit.Builder, shadows := true, with: Material = null) -> void:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = with if with else mat
	if not shadows:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## The same faces sorted into squares, so only those near the view are drawn.
func _squares(b: PaperKit.Builder, wide: float) -> Array:
	var parts := {}
	for t in range(0, b.v.size(), 3):
		var key := Vector2i((Vector2(b.v[t].x, b.v[t].z) / wide).floor())
		if not parts.has(key):
			parts[key] = PaperKit.Builder.new(1)
		var part: PaperKit.Builder = parts[key]
		for k in range(t, t + 3):
			part.v.append(b.v[k])
			part.n.append(b.n[k])
			part.c.append(b.c[k])
	return parts.values()


func _flat(b: PaperKit.Builder, a: Vector3, c: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	var nn := (c - a).cross(e - a).normalized()
	if nn.y < 0.0:
		nn = -nn
	b.quad(a, c, d, e, nn, PaperKit.lin(col))


func _ground() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.04
	var b := PaperKit.Builder.new(1)
	var cell := 5.0
	var cols := [Color("#5f8434"), Color("#789343"), Color("#98963f"), Color("#ae8238")]
	var tone := func(p: Vector2) -> Color:
		var k := clampf((noise.get_noise_2d(p.x, p.y) + 0.45) * 1.1, 0.0, 0.999) * (cols.size() - 1)
		return PaperKit.lin((cols[int(k)] as Color).lerp(cols[int(k) + 1], k - floorf(k)))
	var area := track.bounds.grow(140.0)
	cell = 6.0
	for gx in int(area.size.x / cell) + 1:
		for gz in int(area.size.y / cell) + 1:
			var p := area.position + Vector2(gx, gz) * cell
			var q := p + Vector2(cell, cell)
			b.quad4(Vector3(p.x, -0.12, p.y), Vector3(q.x, -0.12, p.y), Vector3(q.x, -0.12, q.y), Vector3(p.x, -0.12, q.y), Vector3.UP,
				tone.call(p), tone.call(Vector2(q.x, p.y)), tone.call(q), tone.call(Vector2(p.x, q.y)))
	_add(b, false, _grass)
	_turf = func(p: Vector2) -> Color: return tone.call(p)


func _v(i: int, lat: float, yy: float) -> Vector3:
	var p := track.pts[i] + track.nrm[i] * lat
	return Vector3(p.x, yy + track.lean(i, lat), p.y)


func _road() -> void:
	var road := PaperKit.Builder.new(2)
	var wall := PaperKit.Builder.new(3)
	var tarmac := PaperKit.Builder.new(4)
	var gravel := PaperKit.Builder.new(5)
	var banks := PaperKit.Builder.new(7)
	var muck := PaperKit.Builder.new(6)
	var woods: bool = track.def.theme == "forest"
	var docks: bool = track.def.theme == "harbour"
	var setts := PaperKit.Builder.new(8)
	var civic: bool = track.def.theme == "city"
	var arena: bool = track.def.theme == "stadium"
	var shore: bool = track.def.theme == "beach"
	var paved := PaperKit.Builder.new(9)      # tarmac on a dirt track
	var look := track.look
	var own := not look.is_empty()
	var styles: Dictionary = look.get("paving", {})
	var spare: bool = own or track.dirt or woods or docks or civic or shore      # kerbs only round the bends
	var n := track.pts.size()
	var half := Track.WIDTH * 0.5
	var under := [Color("#6d6f7a"), Color("#7d7c84")] if not track.dirt else [Color("#b5683f"), Color("#a65b36")]
	_flanks = Flanks.new(track.def.theme, look)
	_flanks.mat.set_shader_parameter("leak", mat.get_shader_parameter("leak"))
	materials.append(_flanks.mat)
	wintry.append(_flanks.mat)
	var spills := Spills.new()
	var stones := _spill(_gravel)
	var lay: Array = []      # what each stretch is laid with, for the joins between
	lay.resize(n)
	var decks: Array = []      # the plain pieces of the road, coloured once it is known what lies on either side of each
	var tars := PackedColorArray()
	tars.resize(n)
	var sorts := PackedStringArray()
	sorts.resize(n)
	var bends := PackedByteArray()     # where a bend is near enough to want kerbs
	bends.resize(n)
	if woods:
		under = [Color("#75695a"), Color("#685d50")]
	if docks:
		under = [Color("#7f7c76"), Color("#74716b")]
	if civic:
		under = [Color("#8f8b86"), Color("#827e7a")]
	if arena:
		under = [Color("#7d6046"), Color("#73573f")]
	if own:
		under = look.get("under", under)
	if spare:
		for i in n:
			if absf(track.curvature(i)) > 0.018:
				for k in range(-14, 15):
					bends[posmod(i + k, n)] = 1
	var loams := PackedColorArray()      # the run-off beside each stretch
	var earths := PackedStringArray()
	for i in n:
		var at := (i + 0.5) * track.length / n
		var loam := Color("#93816a") if not spare else Color("#c2a272") if track.dirt else Color("#8a7350") if woods else Color("#7d7a74")
		if own:
			loam = look.get("loam", loam)
		elif arena:
			loam = Color("#a98660")
		elif shore:
			loam = Color("#a0825a") if track.paving_at(at) == "wash" else Color("#dfc28d") if track.on_mud(at) else Color("#cdb596")
		loams.append(loam)
		earths.append(loam.to_html())
	_ease(loams, earths, int(10.0 * n / track.length))
	for i in n:
		var j := (i + 1) % n
		var s0 := i * track.length / n
		var s1 := (i + 1) * track.length / n
		var mid := (s0 + s1) * 0.5
		if track.in_gap(mid):
			continue
		var h0 := track.height(s0) + 0.02
		var h1 := h0 if track.in_gap(s1) else track.height(s1) + 0.02
		if track.in_gap(s0):
			h0 = h1
		if shore:      # sand below the dunes, stone where it stands in the sea
			under = [Color("#d8bd8b"), Color("#ceb27f")] if track.on_mud(mid) or track.paving_at(mid) == "wash" or h0 > -0.3 and track.pts[i].y < 110.0 else [Color("#8f897e"), Color("#827c72")]
		var bridge: bool = track.kind[0][i] == Track.RAIL and not civic
		var deck := road if bridge else tarmac
		var grade := 0.0
		var tar: Color = Color("#6b6a6e") if not spare else look.get("road", Color("#56555b"))
		if own or woods or docks or civic or arena or shore:    # humps and drops are hard to read from above, so the climb is drawn lighter and the far side darker
			grade = clampf((h1 - h0) / (s1 - s0), -0.6, 0.6)
			tar = tar.lightened(grade * 0.55) if grade > 0.0 else tar.darkened(-grade * 0.75)
		var logs := track.jumps.any(func(q): return q.get("logs", false) and track.past_lip(mid, q) > -float(q.ramp_len) and track.past_lip(mid, q) <= 0.0)
		var muddy := track.on_mud(mid)
		if muddy:
			deck = muck
			tar = look.get("mud", Color("#7b5a3a")) if not shore else Color("#b99d74")
			tar = tar.lightened(grade * 0.4) if grade > 0.0 else tar.darkened(minf(-grade * 0.9, 0.5))
		var made := track.paving_at(mid)
		match made:
			"boards":
				deck = road
				tar = [Color("#8f6642"), Color("#84593a"), Color("#966c47"), Color("#895f3d"), Color("#7c5436")][(i * 7 + i / 5) % 5]
			"boxes":      # along the roofs of containers, ribbed, with a gap between one and the next
				var paint: Color = Harbour.PAINT[int(mid / Harbour.BOX.x) % Harbour.PAINT.size()]
				tar = paint.lerp(Color("#6b6a6e"), 0.45).darkened((0.12 if i % 2 == 0 else 0.0) + clampf(-grade, 0.0, 0.4) * 0.6)
				if fposmod(mid, Harbour.BOX.x) < 0.5:
					tar = Color("#2a2b30")
			"steel":
				tar = (Color("#66757c") if int(mid / 3.0) % 2 == 0 else Color("#5d6c74")).darkened(clampf(-grade, 0.0, 0.4))
			"roof":
				tar = (Color("#8a8480") if int(mid / 5.5) % 2 == 0 else Color("#817b78")).darkened(clampf(-grade, 0.0, 0.4) * 0.6)
			"wash":      # sand the sea has just left
				deck = muck
				tar = Color("#a4865c")
			"deck":
				tar = tar.lightened(0.05) if fposmod(mid, 12.0) > 0.5 else Color("#2f2f35")
		if bridge and look.has("boards"):
			tar = look.boards[(i * 7 + i / 5) % look.boards.size()]
		elif bridge:
			tar = [Color("#8f6642"), Color("#84593a"), Color("#966c47"), Color("#895f3d"), Color("#7c5436")][(i * 7 + i / 5) % 5]
		var style: Dictionary = styles.get(made, {})
		if not style.is_empty():
			deck = road if style.get("card", false) else muck if style.get("loose", false) else tarmac
			tar = style.cols[int(mid / float(style.get("long", 3.0))) % style.cols.size()]
			if style.has("joint") and fposmod(mid, float(style.long)) < 0.5:
				tar = style.joint
			tar = tar.lightened(grade * 0.4) if grade > 0.0 else tar.darkened(minf(-grade * 0.6, 0.45))
		var card := track.on_card(mid) or track.jumps.any(func(q): return absf(track.past_lip(mid, q) + q.ramp_len * 0.5) < q.ramp_len * 0.5) if track.dirt else false
		if track.dirt and not own:
			tar = Color("#b08a63") if card else Color("#8f6c4c")
		if arena:
			if made == "tar":
				deck = paved
				tar = Color("#56555b")
			elif not card:
				tar = Color("#94704b") if not muddy else Color("#5d412a")
				tar = tar.lightened(grade * 0.5) if grade > 0.0 else tar.darkened(minf(-grade * 0.8, 0.5))
		if not logs and made not in ["steel", "boxes", "roof", "deck"]:
			lay[i] = [setts if made == "cobbles" else deck, tar]
		if logs:   # the ramp is felled trunks laid side by side, a metre apart
			var log := int(mid / 1.0)
			var hump := 0.16
			var g0 := h0 + (0.0 if i % 2 == 0 else hump)
			var g1 := h1 + (hump if i % 2 == 0 else 0.0)
			var bark: Color = [Color("#8a6038"), Color("#765030"), Color("#9a6d42"), Color("#6b482b")][log % 4]
			_flat(road, _v(i, -half, g0), _v(j, -half, g1), _v(j, half, g1), _v(i, half, g0), bark.darkened(0.0 if i % 2 == 0 else 0.22))
			if i % 2 == 0:
				for side: float in [-1.0, 1.0]:
					var at := _v(j, side * (half + 0.12), h1 - 0.28)
					var face := Vector3(track.nrm[i].x, 0, track.nrm[i].y) * side
					var along := Vector3(track.tang[i].x, 0, track.tang[i].y)
					for w in 6:
						var p := at + (along * cos(TAU * w / 6.0) + Vector3.UP * sin(TAU * w / 6.0)) * 0.46
						var q := at + (along * cos(TAU * (w + 1) / 6.0) + Vector3.UP * sin(TAU * (w + 1) / 6.0)) * 0.46
						road.tri3(at, p, q, face, PaperKit.lin(Color("#d8ae74")), PaperKit.lin(Color("#c4935a")), PaperKit.lin(Color("#c4935a")))
		elif made == "cobbles":      # setts in rows, each row half a stone along from the last
			for w in 13:
				var l0 := -half + 0.9 + (w - (0.5 if i % 2 == 0 else 0.0)) * 0.85
				var l1 := minf(l0 + 0.85, half - 0.9)
				l0 = maxf(l0, -half + 0.9)
				if l1 > l0:
					var tone := fposmod(sin(i * 12.9 + w * 78.2) * 437.5, 1.0)
					_flat(setts, _v(i, l0, h0), _v(j, l0, h1), _v(j, l1, h1), _v(i, l1, h0), Color("#5d5a5c").lerp(Color("#8a8178"), tone))
		else:
			decks.append([deck, _v(i, -half + 0.9, h0), _v(j, -half + 0.9, h1), _v(j, half - 0.9, h1), _v(i, half - 0.9, h0), i])
			tars[i] = tar
			sorts[i] = "%s %s %s" % [made, muddy, card] if deck != road and not style.has("joint") else ""
		for jump: Dictionary in track.jumps:
			var d: float = track.past_lip(mid, jump)
			if d > -2.4 and d <= 0.0 and not logs:   # orange stripes at the lip
				_flat(road, _v(i, -half + 0.9, h0 + 0.02), _v(j, -half + 0.9, h1 + 0.02), _v(j, half - 0.9, h1 + 0.02), _v(i, half - 0.9, h0 + 0.02), Color("#e8862c") if not spare else (Color("#c4302b") if i % 2 == 0 else Color("#f0e4cf")))
		var kerb: Color = look.get("kerb", [Color("#c4302b"), Color("#f4ede0")])[int(mid / 2.0) % 2]
		for side: float in [-1.0, 1.0]:
			var si := 0 if side > 0.0 else 1
			var type: int = track.kind[si][i]
			var e0: float = half + track.extra[si][i]
			var e1: float = half + track.extra[si][j]
			if logs:
				pass
			elif spare and not bends[i]:   # on the straights only a painted line marks the edge
				if made == "cobbles":
					_flat(deck, _v(i, side * (half - 0.9), h0), _v(j, side * (half - 0.9), h1), _v(j, side * half, h1), _v(i, side * half, h0), tar)
				else:
					decks.append([deck, _v(i, side * (half - 0.9), h0), _v(j, side * (half - 0.9), h1), _v(j, side * half, h1), _v(i, side * half, h0), i])
				_flat(road, _v(i, side * (half - 0.75), h0 + 0.03), _v(j, side * (half - 0.75), h1 + 0.03), _v(j, side * (half - 0.45), h1 + 0.03), _v(i, side * (half - 0.45), h0 + 0.03), look.get("line", Color("#e6d6bb")))
			else:
				_kerb(road, i, j, side, h0, h1, kerb)
				track.kerbed[si][i] = 1
			if e0 > half + 0.15:   # run-off: trodden earth and gravel
				var sink := 0.012 - 0.01 * float(i) / n
				var loam := loams[i]
				_flat(gravel, _v(i, side * half, h0 - sink), _v(j, side * half, h1 - sink), _v(j, side * e1, h1 - sink), _v(i, side * e0, h0 - sink), loam)
				if type != Track.RAIL and type != Track.WALL:      # and it thins out into whatever grows beyond
					var row: Array = []
					for w in 4:
						for q: Array in [[i, e0, h0], [j, e1, h1]]:
							var at := _v(q[0], side * (float(q[1]) - 0.5 + w * 1.1), 0.0)
							var low: float = track.ground(Vector2(at.x, at.z)) if track.terrain else -0.045
							row.append(Vector3(at.x, (float(q[2]) + 0.01 if w == 0 else maxf(low, -99.0) + 0.05), at.z))
					if absf(row[2].y - h0) < 0.55 and absf(row[6].y - h0) < 0.9:
						for w in 3:
							spills.piece(stones, row[w * 2], row[w * 2 + 1], row[w * 2 + 3], row[w * 2 + 2], [1.0, 0.86, 0.45][w], [0.86, 0.45, 0.0][w], loam)
			var inward := Vector3(track.nrm[i].x, 0, track.nrm[i].y) * -side
			var a := _v(i, side * e0, h0)
			var c := _v(j, side * e1, h1)
			_barrier(armco.at(si, mid) if bends(type) else wall, type, i, a, c, inward, mid, s0)
			# Below a raised road: a grass bank where there is room, a card face where there is not.
			var bank: float = track.slope[si][i]
			var o0 := _v(i, side * (e0 + 0.45), h0)
			var o1 := _v(j, side * (e1 + 0.45), h1)
			var n0 := Vector3(track.nrm[i].x, 0, track.nrm[i].y) * side
			var n1 := Vector3(track.nrm[j].x, 0, track.nrm[j].y) * side
			if track.on_card(mid):
				if not civic:
					_folded_side(wall, o0, o1, -inward, mid)
			elif civic and type == Track.RAIL:      # the edge of the motorway's concrete deck
				wall.quad(o0 - Vector3(0, 1.0, 0), o1 - Vector3(0, 1.0, 0), o1, o0, -inward, PaperKit.lin(Color("#a19d98") if int(mid / 6.0) % 2 == 0 else Color("#96928e")))
			elif style.has("side"):
				wall.quad(o0 - Vector3(0, 1.0, 0), o1 - Vector3(0, 1.0, 0), o1, o0, -inward, PaperKit.lin((style.side as Color).darkened(0.12 * (int(mid / 3.0) % 2))))
				if style.get("legs", false) and i % 16 == 0:
					_trestle(wall, i, side, o0)
			elif made == "boards":
				wall.quad(o0 - Vector3(0, 0.55, 0), o1 - Vector3(0, 0.55, 0), o1, o0, -inward, PaperKit.lin(Color("#6f4a2c")))
				if i % 14 == 0:
					_trestle(wall, i, side, o0)
			elif made == "boxes":
				_stacked_side(wall, i, o0, o1, -inward, mid)
			elif made == "steel":
				if track.ground(Vector2(o0.x, o0.z)) < h0 - 0.6:      # the boarding ramp, hung over the water
					wall.quad(o0 - Vector3(0, 1.1, 0), o1 - Vector3(0, 1.1, 0), o1, o0, -inward, PaperKit.lin(Harbour.YELLOW if int(mid) % 2 == 0 else Harbour.DARK))
			elif track.terrain and type != Track.RAIL:   # down to the hillside, however far below it is
				var g0 := track.ground(Vector2(o0.x, o0.z))
				var g1 := track.ground(Vector2(o1.x, o1.z))
				var b0 := Vector3(o0.x, minf(g0 - 1.0, h0 - 0.8), o0.z)
				var b1 := Vector3(o1.x, minf(g1 - 1.0, h1 - 0.8), o1.z)
				if logs and h0 - g0 > 0.5:   # long trunks stacked under the ramp
					var rows := maxi(int((o0.y - b0.y) / 0.9), 1)
					for r in rows:
						wall.quad(b0.lerp(o0, float(r) / rows), b1.lerp(o1, float(r) / rows), b1.lerp(o1, float(r + 1) / rows), b0.lerp(o0, float(r + 1) / rows), -inward, PaperKit.lin([Color("#80582f"), Color("#5f4126"), Color("#946a3d")][(r + int(mid / 6.0)) % 3]))
				else:
					_flanks.wall(i, o0, o1, b0, b1, n0, n1, s0, under[0])
			elif type == Track.RAIL and look.get("legs", "") in ["stone", "none"]:
				_bridge_side(wall, i, o0, o1, n0, n1, mid)
			elif type == Track.RAIL:
				wall.quad(o0 - Vector3(0, 0.55, 0), o1 - Vector3(0, 0.55, 0), o1, o0, -inward, PaperKit.lin(look.get("leg_col", Color("#6f4a2c"))))
				if track.terrain:
					if i % 16 == 0:
						_trestle(wall, i, side, o0)
				elif i % 12 == 0 and h0 > 0.4:
					wall.box(Vector3(o0.x, h0 * 0.5 - 0.3, o0.z), Vector3(0.45, h0, 0.45), Transform3D(), Color("#5a3b28"))
			elif h0 > 0.08:
				if bank > 0.3:
					var f0 := _v(i, side * (e0 + 0.45 + bank), -0.12)
					var f1 := _v(j, side * (e1 + 0.45 + track.slope[si][j]), -0.12)
					_flat(banks, o0, o1, f1, f0, Color("#83913c"))
				else:
					_flanks.wall(i, o0, o1, Vector3(o0.x, -0.13, o0.z), Vector3(o1.x, -0.13, o1.z), n0, n1, s0, Color("#8a8278"))
	_fence_off()
	# End faces of the road slabs at each jump.
	for jump: Dictionary in track.jumps:
		for s: float in [jump.lip - 0.05, jump.lip + jump.gap + 0.3]:
			var i := track.index_at(s)
			var dir := Vector3(track.tang[i].x, 0, track.tang[i].y) * (1.0 if s <= jump.lip else -1.0)
			var top := track.height(s)
			var base := (-0.05 if not docks and not shore else float(jump.floor) - 0.3) if jump.water and not own else (float(jump.floor) - 0.3 if jump.get("gorge", false) or track.dirt or own else top - 0.9)
			if civic and not jump.water:
				continue      # the buildings under the road have walls of their own
			if civic:
				base = -3.6
			var folded: bool = track.dirt and not look.get("plain_ends", false)
			var end: Color = look.ends if look.has("ends") else Color("#3b3734") if not track.terrain else (Color("#b07d4c") if track.dirt else Color("#6f4a2c") if shore else Color("#5b5f6e"))
			if folded:
				wall.quad(_v(i, -half, base), _v(i, half, base), _v(i, half, top + 0.03), _v(i, -half, top + 0.03), dir, PaperKit.lin(end))
			else:
				var made := PaperKit.ROCK if jump.get("gorge", false) and not track.dirt else PaperKit.PLANKS if shore else -1.0
				_flanks.face(_v(i, -half, top + 0.03), _v(i, half, top + 0.03), _v(i, -half, base), _v(i, half, base), dir, dir, 0.0, end.lightened(0.08), made)
			if folded:
				_folded_end(wall, i, half, base, top, dir)
			elif not jump.water and not jump.get("gorge", false):   # piers holding up the flyover
				for side: float in [-1.0, 1.0]:
					var p := _v(i, side * (half - 0.8), top * 0.5 - 0.3)
					wall.box(p, Vector3(1.2, top - 0.6, 1.2), Transform3D(), look.get("pier", Color("#8d8a86")))
	var hard := _dirt if track.dirt else _tarmac
	var rank := {tarmac: [_spill(hard), 2 if track.dirt else 1, 13.0 if track.dirt else 6.0], setts: [null, 0, 0.0], road: [null, 0, 0.0], paved: [null, 1, 0.0]}
	if _dirt:
		rank[muck] = [_spill(_dirt), 3, 15.0]
	_joins(lay, rank, spills)
	_ease(tars, sorts, int(9.0 * n / track.length), lay)
	for q: Array in decks:
		_flat(q[0], q[1], q[2], q[3], q[4], tars[q[5]])
	_beds = lay.map(func(what: Variant) -> Variant: return {tarmac: hard, muck: _dirt, paved: _tarmac, setts: _setts}.get(what[0]) if what else null)
	spills.finish(self)
	_add(tarmac, false, hard)
	if not track.mud.is_empty():
		_add(muck, false, _dirt)
	if arena:
		_add(paved, false, _tarmac)
	if docks or not setts.v.is_empty():
		_add(setts, false, _setts)
	_add(gravel, false, _gravel)
	_add(banks, false, _grass)
	# Kerbs and bridge boards keep their colour under snow, so the road's edge stays clear.
	var kerbs := _paper()
	materials.append(kerbs)
	_add(road, false, kerbs)
	# Barriers get Paper Rally's corrugated Armco. Their own copy, so cars stay plain.
	var barrier := _paper()
	barrier.set_shader_parameter("relief", 1.0)
	materials.append(barrier)
	wintry.append(barrier)
	for part: PaperKit.Builder in _squares(wall, 72.0):
		_add(part, true, barrier)
	_flanks.finish(self)
	add_child(armco)
	armco.finish(barrier)


## Cars, kerbs and barriers are drawn with the plain card.
func _paper() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/paper.gdshader")
	m.set_shader_parameter("leak", mat.get_shader_parameter("leak"))
	return m


## Barriers of steel, which a car can dent: the Armco, and the painted steel rails of the Funfair, the Desk and Turbine Hall.
func bends(type: int) -> bool:
	return type == Track.ARMCO or type == Track.RAIL and city == null and track.look.get("rail", "") == "steel"


## One half-metre of barrier from a to c.
func _barrier(b: PaperKit.Builder, type: int, i: int, a: Vector3, c: Vector3, inward: Vector3, mid: float, s0: float) -> void:
	var up := Vector3.UP
	var out := -inward * 0.45
	var j := (i + 1) % track.pts.size()
	var side := signf(Vector3(track.nrm[i].x, 0, track.nrm[i].y).dot(inward))
	var n0 := Vector3(track.nrm[i].x, 0, track.nrm[i].y) * side      # facing the road at either end, so that pieces meet on a bend
	var n1 := Vector3(track.nrm[j].x, 0, track.nrm[j].y) * side
	match type:
		Track.WALL:   # stacked stone card
			var made_of: Array = track.look.get("wall", [Color("#a39a8c"), Color("#8f887b"), Color("#c9c4ba")])
			_flanks.face(a + up * 0.72, c + up * 0.72, a, c, n0, n1, s0, made_of[0])
			_flanks.face(a + out + up * 0.72, c + out + up * 0.72, a + out - up * 0.1, c + out - up * 0.1, -n0, -n1, s0, (made_of[1] as Color).darkened(0.06))
			_coping(b, a, c, n0, n1, out, 0.72, 0.14, made_of[2])
		Track.ARMCO:   # two silver rails on dark posts
			for y: float in [0.28, 0.68]:
				b.quad(a + up * y, c + up * y, c + up * (y + 0.24), a + up * (y + 0.24), inward, PaperKit.lin(Color("#b4b8bb")))
				_flat(b, a + up * (y + 0.24), c + up * (y + 0.24), c + out * 0.4 + up * (y + 0.24), a + out * 0.4 + up * (y + 0.24), Color("#e4e9ec"))
			if i % 6 == 0:
				var p := a + out * 0.5
				b.box(p + up * 0.45, Vector3(0.18, 0.95, 0.18), Transform3D(), Color("#4a4d52"))
		Track.TYRES:
			if i % 3 == 0:
				# The bottom tyre is part of the wall; the two on top can be knocked flying.
				var top := Color("#c4302b") if int(mid / 4.5) % 2 == 0 else Color("#f4ede0")
				var p := a + out * 1.3
				_drum(b, p, 0.66, 0.32, Color("#2b2829"))
				tyres.append([p + up * 0.34, Color("#2b2829"), p.y])
				tyres.append([p + up * 0.68, top, p.y])
		Track.OPEN:   # straw bales mark the edge of the run-off; drive through them if you must
			# Spaced by real distance, so they do not heap up round the inside of a bend.
			var at := a + out
			if not bales.any(func(q): return at.distance_squared_to(q.origin) < 6.5):
				var along := (c - a).normalized()
				bales.append(Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), at))
		Track.BANK:   # snow thrown up by the plough, in lumps two metres long
			var lump := func(at_s: float, k: float) -> float: return 0.5 + 0.5 * sin(at_s * 1.9 + k) * cos(at_s * 0.83 + k * 2.0)
			var prev: Array = []
			for q: Array in [[a, mid - 0.25, n0], [c, mid + 0.25, n1]]:
				var h: float = 0.75 + 0.5 * lump.call(q[1], 0.0)
				var w: float = 0.55 + 0.35 * lump.call(q[1], 2.0)
				var to: Vector3 = q[2]
				var row := [q[0] + to * 0.25 * lump.call(q[1], 4.0), q[0] - to * w * 0.6 + up * h * 0.8, q[0] - to * (w + 0.55) + up * h, q[0] - to * (w + 2.3) - up * 0.9]
				if not prev.is_empty():
					for k in 3:
						var n: Vector3 = (row[k] - prev[k]).cross(prev[k + 1] - prev[k]).normalized()
						if n.y < 0.0:
							n = -n
						b.quad(prev[k], row[k], row[k + 1], prev[k + 1], n, PaperKit.lin([Color("#cfdaea"), Color("#eef3fa"), Color("#dbe5f2")][k]))
				prev = row
		Track.DROP when harbour != null or beach != null:   # a striped edge, and the sea
			_flat(b, a, c, c + out, a + out, Harbour.YELLOW if int(mid) % 2 == 0 else Harbour.DARK)
			if i % 14 == 0:
				_drum(b, a + out * 0.6, 0.2, 0.45, Harbour.DARK)
		Track.DROP:   # only marker canes between you and the valley
			_flat(b, a, c, c + out, a + out, track.look.get("edge", Color("#eef3fa")))
			if i % 14 == 0:
				var p := a + out * 0.5
				b.box(p + up * 0.35, Vector3(0.14, 0.7, 0.14), Transform3D(), Color("#f4ede0"))
				b.box(p + up * 0.95, Vector3(0.15, 0.5, 0.15), Transform3D(), Color("#c4302b"))
		Track.FENCE:   # loose boards, for Props to stand up and cars to smash
			_fence_line[0 if inward.dot(Vector3(track.nrm[i].x, 0, track.nrm[i].y)) < 0.0 else 1].append([i, a + out * 0.4, c + out * 0.4, inward])
		Track.RAIL when city != null:   # a concrete parapet with a painted rail
			b.quad(a, c, c + up * 0.7, a + up * 0.7, inward, PaperKit.lin(Color("#b9b4ad") if int(mid / 4.0) % 2 == 0 else Color("#aca7a1")))
			_flat(b, a + up * 0.7, c + up * 0.7, c + out + up * 0.7, a + out + up * 0.7, Color("#d6d1c9"))
			b.quad(a + out - up * 0.1, c + out - up * 0.1, c + out + up * 0.7, a + out + up * 0.7, -inward, PaperKit.lin(Color("#8f8b86")))
			b.quad(a + out * 0.4 + up * 0.92, c + out * 0.4 + up * 0.92, c + out * 0.4 + up * 1.08, a + out * 0.4 + up * 1.08, inward, PaperKit.lin(Color("#4a9aa0")))
			_flat(b, a + out * 0.4 + up * 1.08, c + out * 0.4 + up * 1.08, c + out * 0.7 + up * 1.08, a + out * 0.7 + up * 1.08, Color("#6fb8bb"))
			if i % 8 == 0:
				b.box(a + out * 0.55 + up * 0.85, Vector3(0.16, 0.45, 0.16), Transform3D(), Color("#56606c"))
		Track.RAIL when track.look.get("rail", "timber") != "timber":
			_own_rail(b, i, a, c, inward, out, mid)
		Track.RAIL:   # timber bridge rail
			for y: float in [0.55, 0.95]:
				b.quad(a + up * y, c + up * y, c + up * (y + 0.16), a + up * (y + 0.16), inward, PaperKit.lin(Color("#8a5a3b")))
				_flat(b, a + up * (y + 0.16), c + up * (y + 0.16), c + out * 0.4 + up * (y + 0.16), a + out * 0.4 + up * (y + 0.16), Color("#b07d4f"))
			if i % 5 == 0:
				b.box(a + out * 0.4 + up * 0.6, Vector3(0.3, 1.25, 0.3), Transform3D(), Color("#5a3b28"))


## The flat stones on top of a wall `out` thick, a little wider than it is.
func _coping(b: PaperKit.Builder, a: Vector3, c: Vector3, n0: Vector3, n1: Vector3, out: Vector3, foot: float, thick: float, col: Color) -> void:
	var lift := Vector3.UP * foot
	var top := Vector3.UP * (foot + thick)
	var l0 := n0 * 0.07
	var l1 := n1 * 0.07
	_flat(b, a + l0 + top, c + l1 + top, c + out - l1 + top, a + out - l0 + top, col)
	b.quad(a + l0 + lift, c + l1 + lift, c + l1 + top, a + l0 + top, n0, PaperKit.lin(col.darkened(0.12)))
	b.quad(a + out - l0 + lift, c + out - l1 + lift, c + out - l1 + top, a + out - l0 + top, -n0, PaperKit.lin(col.darkened(0.16)))


## Half a metre of rumble strip: cast blocks that rise from the road in saw teeth to a hand's breadth, and stop dead on the outside.
func _kerb(b: PaperKit.Builder, i: int, j: int, side: float, h0: float, h1: float, col: Color) -> void:
	var half := Track.WIDTH * 0.5
	var row := func(at: int, h: float, up: float) -> Array:
		return [_v(at, side * (half - 0.9), h + 0.015), _v(at, side * (half - 0.52), h + 0.05 + up * 0.8), _v(at, side * (half - 0.1), h + 0.075 + up), _v(at, side * half, h + 0.04 + up), _v(at, side * (half + 0.03), h - 0.03)]
	var a: Array = row.call(i, h0, 0.015)
	var c: Array = row.call(j, h1, 0.06)
	var next: Array = row.call(j, h1, 0.015)      # the foot of the next tooth
	var tones := [col.darkened(0.10), col, col.darkened(0.06), col.darkened(0.34)]
	for k in 4:
		var n := (c[k] - a[k] as Vector3).cross(a[k + 1] - a[k]).normalized()
		if n.y < 0.0 and k < 3 or k == 3 and n.dot(Vector3(track.nrm[i].x, 0, track.nrm[i].y) * side) < 0.0:
			n = -n
		b.quad(a[k], c[k], c[k + 1], a[k + 1], n, PaperKit.lin(tones[k]))
	var way := Vector3(track.tang[i].x, 0, track.tang[i].y)
	for k in [1, 2]:
		b.quad(next[k], next[k + 1], c[k + 1], c[k], way, PaperKit.lin(col.darkened(0.3)))


## Cut each unbroken stretch of fence into panels.
func _fence_off() -> void:
	var runs := 0
	for list: Array in _fence_line:
		var line := PackedVector3Array()
		var inward := Vector3.ZERO
		for k in list.size():
			if line.is_empty():
				line.append(list[k][1])
				inward = list[k][3]
			line.append(list[k][2])
			if k == list.size() - 1 or list[k + 1][0] != list[k][0] + 1 or (line.size() > 40 and (list[k][3] as Vector3).dot(inward) < 0.2):
				fences += Fences.along(track.id, runs, line, list[k][3])
				line = PackedVector3Array()
				runs += 1
		list.clear()


## The sides of a bridge in the level's own manner.
func _own_rail(b: PaperKit.Builder, i: int, a: Vector3, c: Vector3, inward: Vector3, out: Vector3, mid: float) -> void:
	var up := Vector3.UP
	var cols: Array = track.look.get("rail_cols", [Color("#b9b4ad"), Color("#aca7a1"), Color("#d6d1c9")])
	match track.look.rail:
		"stone":      # a parapet with a coping, thicker every few metres
			_flanks.face(a + up * 0.82, c + up * 0.82, a, c, inward, inward, mid - 0.25, cols[0], PaperKit.STONE)
			_flanks.face(a + out + up * 0.82, c + out + up * 0.82, a + out - up * 0.1, c + out - up * 0.1, -inward, -inward, mid - 0.25, (cols[1] as Color).darkened(0.05), PaperKit.STONE)
			_coping(b, a, c, inward, inward, out, 0.82, 0.14, cols[2])
			if i % 16 == 0:
				var turn := Transform3D(Basis(up, atan2(c.x - a.x, c.z - a.z)), a + out * 0.5)
				b.box(up * 0.55, Vector3(0.85, 1.3, 0.85), turn, cols[0], cols[2])
				b.box(up * 1.26, Vector3(0.6, 0.16, 0.6), turn, cols[2])
		"rope":      # two ropes, sagging between posts, with knotted strings to the deck
			var part := fposmod(i, 8.0) / 8.0
			var next := part + 0.125
			var sag0 := 0.30 * 4.0 * part * (1.0 - part)
			var sag1 := 0.30 * 4.0 * next * (1.0 - next)
			for y: float in [0.62, 1.12]:
				b.quad(a + up * (y - sag0), c + up * (y - sag1), c + up * (y - sag1 + 0.1), a + up * (y - sag0 + 0.1), inward, PaperKit.lin(cols[0]))
				_flat(b, a + up * (y - sag0 + 0.1), c + up * (y - sag1 + 0.1), c + out * 0.25 + up * (y - sag1 + 0.1), a + out * 0.25 + up * (y - sag0 + 0.1), cols[2])
			b.box(a + out * 0.12 + up * (0.55 - sag0 * 0.5), Vector3(0.07, 1.1 - sag0, 0.07), Transform3D(), cols[1])
			if i % 8 == 0:
				b.box(a + out * 0.3 + up * 0.55, Vector3(0.26, 1.7, 0.26), Transform3D(), track.look.get("leg_col", Color("#5a3b28")))
				b.box(a + out * 0.3 + up * 1.2, Vector3(0.34, 0.16, 0.34), Transform3D(), cols[2])
		_:      # "steel" and "lacquer": posts, two rails and a cap
			for y: float in [0.42, 0.86]:
				b.quad(a + up * y, c + up * y, c + up * (y + 0.14), a + up * (y + 0.14), inward, PaperKit.lin(cols[0]))
				_flat(b, a + up * (y + 0.14), c + up * (y + 0.14), c + out * 0.35 + up * (y + 0.14), a + out * 0.35 + up * (y + 0.14), cols[2])
			if i % 6 == 0:
				b.box(a + out * 0.3 + up * 0.55, Vector3(0.24, 1.2, 0.24), Transform3D(), cols[1])
				if track.look.rail == "lacquer":
					b.box(a + out * 0.3 + up * 1.24, Vector3(0.32, 0.18, 0.32), Transform3D(), cols[2])


## The outer face of a stone or arched bridge: a band of stone, and arches springing from piers that go down to the
## water or the ground.
func _bridge_side(b: PaperKit.Builder, i: int, o0: Vector3, o1: Vector3, out: Vector3, n1: Vector3, mid: float) -> void:
	var cols: Array = track.look.get("rail_cols", [Color("#b9b4ad"), Color("#aca7a1"), Color("#d6d1c9")])
	var base: Color = track.look.get("leg_col", cols[1])
	var span := 11.0
	var foot := func(p: Vector3) -> float: return track.ground(Vector2(p.x, p.z)) - 0.4
	var arch := func(s: float) -> float:      # how much solid stone hangs below the deck
		var u := absf(2.0 * fposmod(s / span, 1.0) - 1.0)
		return INF if u > 0.86 else 0.75 + 3.4 * (1.0 - sqrt(maxf(1.0 - pow(u / 0.86, 2.0), 0.0)))
	var d0: float = arch.call(mid - 0.25) if track.look.legs == "stone" else 0.7
	var d1: float = arch.call(mid + 0.25) if track.look.legs == "stone" else 0.7
	var f0: float = foot.call(o0)
	var f1: float = foot.call(o1)
	var y0 := maxf(o0.y - d0, minf(f0, o0.y - 0.3))
	var y1 := maxf(o1.y - d1, minf(f1, o1.y - 0.3))
	_flanks.face(o0, o1, Vector3(o0.x, y0, o0.z), Vector3(o1.x, y1, o1.z), out, n1, mid - 0.25, base, PaperKit.STONE if track.look.legs == "stone" else -1.0)
	var lift := out * 0.06
	b.quad(o0 - Vector3(0, 0.35, 0) + lift, o1 - Vector3(0, 0.35, 0) + lift, o1 + lift, o0 + lift, out, PaperKit.lin(cols[2]))
	# The underside of the arch, seen against the light.
	if is_finite(d0) and is_finite(d1) and track.look.legs == "stone":
		var over := -out * 1.6
		b.quad(Vector3(o0.x, y0, o0.z), Vector3(o1.x, y1, o1.z), Vector3(o1.x, y1, o1.z) + over, Vector3(o0.x, y0, o0.z) + over, Vector3.DOWN, PaperKit.lin(base.darkened(0.4)))


## Under a road that runs over containers: rows of them, end to end, with pleated sides.
func _stacked_side(b: PaperKit.Builder, i: int, o0: Vector3, o1: Vector3, out: Vector3, mid: float) -> void:
	var tall := Harbour.BOX.y
	var y := track.ground(Vector2(o0.x, o0.z))
	var row := 0
	while y < o0.y - 0.02 and row < 4:
		var at := mid + row * 5.0
		var paint: Color = Harbour.PAINT[(int(at / Harbour.BOX.x) * 2 + row * 3) % Harbour.PAINT.size()]
		if fposmod(at, Harbour.BOX.x) < 0.5:
			paint = Color("#2a2b30")
		var y0 := minf(y + 0.07, o0.y)
		var t0 := minf(y + tall, o0.y)
		var t1 := minf(y + tall, o1.y)
		b.quad(Vector3(o0.x, y0, o0.z), Vector3(o1.x, minf(y0, o1.y), o1.z), Vector3(o1.x, t1, o1.z), Vector3(o0.x, t0, o0.z), out, PaperKit.lin(paint.darkened(0.16 if i % 2 == 0 else 0.0)))
		y += tall
		row += 1


## The side of a structure folded out of card: a corrugated edge along the deck, and struts showing as dark
## triangles beneath it.
func _folded_side(b: PaperKit.Builder, o0: Vector3, o1: Vector3, out: Vector3, mid: float) -> void:
	var g0 := track.ground(Vector2(o0.x, o0.z)) - 0.3
	var g1 := track.ground(Vector2(o1.x, o1.z)) - 0.3
	if o0.y - g0 < 0.35:
		return
	b.quad(Vector3(o0.x, g0, o0.z), Vector3(o1.x, g1, o1.z), o1, o0, out, PaperKit.lin(Color("#bd8d5a") if int(mid / 9.0) % 2 == 0 else Color("#b58351")))
	var lift := out * 0.03
	var drop := Vector3(0, 0.3, 0)
	b.quad(o0 - drop + lift, o1 - drop + lift, o1 + lift, o0 + lift, out, PaperKit.lin(Color("#e2bb86") if int(mid / Track.STEP) % 2 == 0 else Color("#855a33")))
	var tall := (o0.y - g0) - 1.15
	if tall < 0.7:
		return
	var edge := func(s: float) -> float: return 1.0 - absf(2.0 * fposmod(s / 4.5, 1.0) - 1.0)
	var e0: float = edge.call(mid - 0.25)
	var e1: float = edge.call(mid + 0.25)
	b.quad(Vector3(o0.x, g0 + 0.55, o0.z) + lift, Vector3(o1.x, g1 + 0.55, o1.z) + lift, Vector3(o1.x, g1 + 0.55 + tall * e1, o1.z) + lift, Vector3(o0.x, g0 + 0.55 + tall * e0, o0.z) + lift, out, PaperKit.lin(Color("#5e3f26")))


## The open end of a ramp, with the same struts across it.
func _folded_end(b: PaperKit.Builder, i: int, half: float, base: float, top: float, out: Vector3) -> void:
	var lift := out * 0.04
	var foot := maxf(base, top - 7.5) + 0.7
	var head := top - 0.65
	var dark := PaperKit.lin(Color("#5e3f26"))
	for k in 4:
		var x0 := -half + 0.6 + k * (half * 2.0 - 1.2) / 4.0
		var x1 := x0 + (half * 2.0 - 1.2) / 4.0 - 0.35
		var peak := (x0 + x1) * 0.5
		b.tri3(_v(i, x0, foot) + lift, _v(i, x1, foot) + lift, _v(i, peak, head) + lift, out, dark, dark, dark)
	var teeth := 40
	for k in teeth:
		var x0 := -half + k * half * 2.0 / teeth
		b.quad(_v(i, x0, top - 0.3) + lift, _v(i, x0 + half * 2.0 / teeth, top - 0.3) + lift, _v(i, x0 + half * 2.0 / teeth, top + 0.02) + lift, _v(i, x0, top + 0.02) + lift, out, PaperKit.lin(Color("#e2bb86") if k % 2 == 0 else Color("#855a33")))


## A leg of the high bridge, crossed with braces, wherever it would not stand on the road below.
func _trestle(b: PaperKit.Builder, i: int, side: float, top: Vector3) -> void:
	var p := Vector2(top.x, top.z)
	var g := track.ground(p)
	if track.clearance(p, true) < Track.WIDTH * 0.5 + 1.2 or top.y - g < 0.8:
		return
	var tall := top.y - g
	var post: Color = track.look.get("leg_col", Color("#5a3b28"))
	b.box(Vector3(top.x, g + tall * 0.5 - 0.6, top.z), Vector3(0.55, tall + 0.6, 0.55), Transform3D(), post)
	if side < 0.0:
		return
	var over := track.nrm[i] * -(Track.WIDTH + 0.9)
	var far := Vector3(p.x + over.x, g, p.y + over.y)
	var near := Vector3(p.x, g, p.y)
	var thick := Vector3(0, 0.38, 0)
	var face := Vector3(track.tang[i].x, 0, track.tang[i].y)
	for e: Array in [[near + Vector3.UP * 0.6, far + Vector3.UP * (tall - 0.9)], [far + Vector3.UP * 0.6, near + Vector3.UP * (tall - 0.9)]]:
		b.quad(e[0], e[1], e[1] + thick, e[0] + thick, face, PaperKit.lin(track.look.get("leg_col", Color("#6f4a2c"))))
		b.quad(e[0], e[1], e[1] + thick, e[0] + thick, -face, PaperKit.lin(track.look.get("leg_col", Color("#6f4a2c"))))


func _drum(b: PaperKit.Builder, at: Vector3, r: float, h: float, col: Color) -> void:
	var c := PaperKit.lin(col)
	var side := PaperKit.lin(col.darkened(0.18))
	var seg := 8
	var mid := at + Vector3(0, h, 0)
	var up := Vector3(0, h, 0)
	for k in seg:
		var a := TAU * k / seg
		var d := TAU * (k + 1) / seg
		var pa := at + Vector3(cos(a), 0, sin(a)) * r
		var pd := at + Vector3(cos(d), 0, sin(d)) * r
		b.quad(pa, pd, pd + up, pa + up, Vector3(cos((a + d) * 0.5), 0, sin((a + d) * 0.5)), side)
		b.quad(mid, pa + up, pd + up, pd + up, Vector3.UP, c)


func _start_line() -> void:
	var b := PaperKit.Builder.new(6)
	var half := Track.WIDTH * 0.5 - 0.9
	for row in 2:
		var i := track.index_at(Track.START_S + 2.5 + row * 1.0)
		var j := track.index_at(Track.START_S + 3.5 + row * 1.0)
		var cells := 10
		for c in cells:
			var a := -half + c * half * 2.0 / cells
			var d := a + half * 2.0 / cells
			_flat(b, _v(i, a, 0.06), _v(j, a, 0.06), _v(j, d, 0.06), _v(i, d, 0.06), Color("#f4ede0") if (c + row) % 2 == 0 else Color("#242226"))
	var plain: ShaderMaterial = mat.duplicate()
	materials.append(plain)
	_add(b, false, plain)
