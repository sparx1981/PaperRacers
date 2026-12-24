class_name Weather
extends Node3D
## The sky over a level: clear, rain, fog or snow, by day or night. Sets the light and the shared shader
## values, drops the rain and snow, lights the lamps and headlights, and keeps the puddles and the grooves
## cut in the snow. Each track names its own weather, which can be changed before the race.

const PUFFS := preload("res://assets/textures/puffs.png")
const KINDS := {
	"clear": {"name": "Clear", "grip": 1.0},
	"rain": {"name": "Rain", "grip": 0.82},
	"fog": {"name": "Fog", "grip": 1.0},
	"snow": {"name": "Snow", "grip": 0.7},
}
const SKIES := {   # sun colour and strength, sky light and strength, background, shadow tint
	"clear": [Color("#ffe2bb"), 0.95, Color("#fff0da"), 0.38, Color("#8ccbd0"), Color("#a0602c")],
	"rain": [Color("#c3cede"), 0.55, Color("#b4c2da"), 0.46, Color("#77899c"), Color("#666880")],
	"fog": [Color("#f4e6cf"), 0.55, Color("#e4e2da"), 0.52, Color("#c9ccca"), Color("#8a8478")],
	"snow": [Color("#fff0e0"), 0.48, Color("#c2d2f2"), 0.34, Color("#c4d6e6"), Color("#7d8ec0")],
	"night": [Color("#8ea6ff"), 0.3, Color("#5a6ec0"), 0.5, Color("#161d38"), Color("#2e386c")],
}
## A race that starts at sunset and ends in the dark passes through these.
const DUSK := [
	[Color("#ffcb92"), 1.08, Color("#cbc8ec"), 0.40, Color("#e6b08c"), Color("#5c5494")],
	[Color("#e09ab0"), 0.40, Color("#a298d4"), 0.46, Color("#62507e"), Color("#4a4084")],
	[Color("#a8b0f0"), 0.24, Color("#8a83b4"), 0.42, Color("#1a1730"), Color("#3c3560")],
]
const NIGHTFALL := 0.30     # how dark it is when the lamps come on
const NEON := ["#ff3c96", "#28d2ff", "#ffb028", "#ff4632", "#46ff96", "#3caaff", "#ffc83c", "#be5aff"]     # the signs on the sheet
const DIRT := 0.86     # grip on a dirt road, next to tarmac
const MAP_PIXELS := 512
const DROPS := {"low": 500, "medium": 900, "high": 1400}

var kind := "clear"
var night := false
var dusk := false     # the light is going as the race goes on
var dark := 0.0       # 0 broad day, 1 night
var snowy := false    # snow on the ground: always so on the mountain, whatever the sky does
var grip := 1.0
var glow := true
var colour := true
var sunny := true

var _track: Track
var _lake: Lake
var _world: World
var _sfx: Sfx
var _area := Rect2()
var _quality := "high"
var _lamp_node: MeshInstance3D
var _bulbs: MeshInstance3D
var _lamp_halos: MultiMeshInstance3D
var _flare: LensFlare
var _shown := -1.0            # the darkness last given to the shaders
var _lamp_texture: ImageTexture
var _lamp_data := PackedByteArray()      # the same before a level's own lights are added
var _puddles: Array = []      # [centre, radius]
var _rain: MultiMeshInstance3D
var _snow: MultiMeshInstance3D
var _mists: Array = []
var _lies := false            # the mist follows the land, and stays where it is
var _lie := PackedFloat32Array()
var _lie_w := 0
var _lie_d := 0
const LIE := 3                # in cells of the terrain
var _banks: Array = []        # fog lying in the hollows: {node, at, r}
var _shine: Shine
var _beams: Sunbeams
var _haze := Vector2(100, 400)
var _thick := 0.0             # how deep in one of them the view is, 0 to 1
var _field: SnowField
var _sprays := {}             # car -> CPUParticles3D
var _splashes: Array[CPUParticles3D] = []
var _wake: Wake              # what cars throw up where water lies over the road
var _splash_i := 0
var _wet_cars := {}           # car -> the puddle it is in
var _wheels := {}             # car -> where its wheels last cut
var _lamp_quads := {}         # car -> its head and tail lamps
var _head_mat: StandardMaterial3D
var _tail_mat: StandardMaterial3D
var _bolt := 8.0              # seconds to the next flash
var _flash := 0.0
var _rumble := -1.0
var _sun := 0.95
var _ambient := 0.38
var _rain_sound: LoopPlayer
var _rng := RandomNumberGenerator.new()


func setup(track: Track, lake: Lake, world: World, sfx: Sfx) -> void:
	_track = track
	_lake = lake
	_world = world
	_sfx = sfx
	_rng.seed = 12
	var b := track.bounds.grow(30.0)
	var side := maxf(b.size.x, b.size.y)
	_area = Rect2(b.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	_build_maps()
	_field = SnowField.new()
	add_child(_field)
	_rain = _falling(1400)
	_snow = _falling(1400)
	_mist_sheets()
	for i in 4:
		var p := _puffs(26, 0.55, 0.45)
		p.one_shot = true
		p.explosiveness = 0.95
		p.direction = Vector3.UP
		p.spread = 55.0
		p.initial_velocity_min = 4.0
		p.initial_velocity_max = 8.0
		p.gravity = Vector3(0, -22, 0)
		p.color = Color(0.86, 0.94, 1.0, 0.8)
		_splashes.append(p)
	_wake = Wake.new()
	add_child(_wake)
	var over := CanvasLayer.new()
	over.layer = 0
	add_child(over)
	_flare = LensFlare.new()
	over.add_child(_flare)
	_flare.visible = false
	_shine = Shine.new(world)
	_beams = Sunbeams.new()
	add_child(_beams)
	_beams.build(track)
	_head_mat = _unshaded(Color("#fff3c4"))
	_tail_mat = _unshaded(Color("#ff3b2a"))
	_rain_sound = LoopPlayer.new(Sfx.loop("rain"))
	add_child(_rain_sound)
	_rain_sound.play()


## Change the weather. `quality` decides how much falls and how the snow takes wheel tracks.
func apply(weather_kind: String, at_night: bool, quality: String, at_dusk := false) -> void:
	kind = weather_kind if KINDS.has(weather_kind) else "clear"
	dusk = at_dusk
	night = at_night and not dusk
	dark = 1.0 if night else 0.0
	_shown = -1.0
	_quality = quality
	_wake.setup(quality)
	snowy = kind == "snow" or _track.def.theme == "mountain" or _track.look.get("snow", false)
	grip = minf(KINDS[kind].grip, KINDS["snow"].grip) if snowy else KINDS[kind].grip * (DIRT if _track.dirt else 1.0)
	var sky: Array = (SKIES["night"] if night else SKIES[kind]).duplicate()
	var own: Dictionary = _track.look.get("sky", {})
	if own.has("night" if night else kind):
		sky = own["night" if night else kind].duplicate()
	if snowy and kind != "snow" and not night:   # bright enough already with snow to throw the light back
		sky[1] *= 0.68
		sky[2] = Color("#c6d6f4")
		sky[3] *= 0.85
		sky[5] = Color("#7387c4")
	if _track.dirt and kind == "clear" and not night and _track.look.is_empty():   # the sand is warm already, so the sun is whiter and softer
		sky[0] = Color("#fff0dc")
		sky[1] = 0.80
		sky[2] = Color("#f3ecec")
		sky[3] = 0.36
		sky[5] = Color("#8a5a48")
	if night and _world.city:     # streets this bright are never quite blue
		sky = DUSK[2].duplicate()
	if night and snowy:   # snow doubles the blue, so it is greyed a little
		sky[1] = 0.26
		sky[2] = Color("#6e7cae")
		sky[3] = 0.4
		sky[5] = Color("#444c72")
	_sun = sky[1]
	_ambient = sky[3]
	_world.sun.light_color = sky[0]
	_world.sun.light_energy = _sun
	_world.env.ambient_light_color = sky[2]
	_world.env.ambient_light_energy = _ambient
	_world.env.background_color = sky[4]
	for m: ShaderMaterial in _world.materials:
		m.set_shader_parameter("leak", sky[5])
	_share("w_lamps", _lamp_texture)
	_share("w_rect", Vector4(_area.position.x, _area.position.y, 1.0 / _area.size.x, 1.0 / _area.size.y))
	for i in 8:
		_share("w_head%d" % i, Vector4.ZERO)
	for m: ShaderMaterial in _world.wintry:
		m.set_shader_parameter("winter", 0.92 if snowy else 0.0)
	_world.env.fog_enabled = kind != "clear"
	_world.env.fog_mode = Environment.FOG_MODE_DEPTH
	var haze: Color = sky[4]
	_world.env.fog_light_color = haze.lerp(Color("#e8e8e4"), 0.35) if not night else haze.lightened(0.08)
	_world.env.fog_sky_affect = 1.0
	_share("w_night", 1.0 if night else 0.0)
	_share("w_wet", 1.0 if kind == "rain" and not snowy else 0.0)
	_share("w_snow", 1.0 if snowy else 0.0)
	# Snow takes wheel tracks everywhere; in other weather only the soft ground beside the road does.
	var detail := 0 if quality == "low" else (1 if quality == "medium" else 2)
	var pixels := 2048 if detail == 2 else 1024
	if detail > 0:
		if _field.get_child_count() == 0:
			_field.setup(_area, pixels)
		elif _field.size.x != pixels:
			_resize_field(pixels)
		_share("w_grooves", _field.get_texture())
	_share("w_groove", Vector4(detail, 1.6 / pixels, _area.size.x / pixels, 0))
	_rain.visible = kind == "rain"
	_snow.visible = kind == "snow"
	_dress_fall(_rain, DROPS[quality], 30.0, Vector2(4.0, 2.0), 0.0, Vector2(0.06, 1.5), true, Color(0.75, 0.83, 0.95, 0.5 if not night else 0.36))
	var drift: Dictionary = _track.look.get("fall", {})
	if kind == "clear" and not snowy and not drift.is_empty():      # ash, blossom, leaves
		_snow.visible = true
		_dress_fall(_snow, int(DROPS[quality] * float(drift.share)), drift.speed, Vector2(1.4, 0.6), drift.sway, drift.size, false, drift.ink)
	else:
		_dress_fall(_snow, DROPS[quality], 3.6, Vector2(1.2, 0.5), 0.55, Vector2(0.17, 0.17), false, Color(1.0, 1.0, 1.0, 0.95 if not night else 0.75))
	for i in _mists.size():
		var mist: MeshInstance3D = _mists[i]
		mist.visible = kind == "fog" and _banks.is_empty() and (i == 0 or quality != "low")
		var tint := Color("#d9dcd8") if not night else Color("#4a557c")
		(mist.material_override as ShaderMaterial).set_shader_parameter("ink", Color(tint, 0.46 - 0.2 * i))
	for bank: Dictionary in _banks:
		bank.node.visible = (kind == "fog" or bank.river) and (bank.layer < 2 or quality != "low")
		var tint := Color("#e6ebe4") if not night else Color("#4a557c")
		(bank.node.material_override as ShaderMaterial).set_shader_parameter("ink", Color(tint, (0.44 - 0.06 * bank.layer) * (1.0 if kind == "fog" else 0.6)))
	_lamp_node.visible = night or dusk
	_world.sun.rotation_degrees = Vector3(-50, 35, 0)
	_shine.wet = kind == "rain" and not snowy
	_shine.tone(dark, kind == "clear")
	_beam_light()
	_lamps_lit()
	_regrade()
	new_race()


## Which of the effects are wanted.
func wear(look: Look) -> void:
	glow = look.has("glow")
	colour = look.has("colour")
	sunny = look.has("sun")
	_shine.on = look.has("shine")
	_beam_light()
	_lamps_lit()
	_regrade()


func _regrade() -> void:
	_world.grade.use(Mood.table(_track.look.get("mood", kind) if kind == "clear" else kind, night, dusk or (night and _world.city != null)) if colour else null)


func _lamps_lit() -> void:
	_bulbs.visible = night
	_lamp_halos.visible = night and glow
	for place: Node in [_world.city, _world.stadium, _world.beach, _world.place]:
		if place:
			place.show_halos(glow and dark > 0.02)
			if place is Place:
				place.show_lanterns(glow)


## How far the light has gone, 0 at sunset to 1 at night. `now` jumps there instead of easing.
func darken(want: float, delta: float, now := false) -> void:
	if not dusk:
		return
	want *= float(_track.look.get("dusk_ends", 1.0))      # on some levels the sun never quite goes down
	dark = clampf(want, 0.0, 1.0) if now else move_toward(dark, clampf(want, 0.0, 1.0), delta * 0.08)
	if absf(dark - _shown) < 0.004 and _shown >= 0.0:
		return
	_shown = dark
	var part := dark * 2.0
	var a: Array = _dusk()[mini(int(part), 1)]
	var b: Array = _dusk()[mini(int(part), 1) + 1]
	var k := clampf(part - mini(int(part), 1), 0.0, 1.0)
	var dull := 1.0 if kind == "clear" else 0.7
	# The sun sinks in the east-side sky the race sets off toward; then the moon takes over from where it always is.
	var sunset := dark < 0.55
	_sun = lerpf(a[1], b[1], k) * dull * smoothstep(0.0, 0.10, absf(dark - 0.55))
	_ambient = lerpf(a[3], b[3], k)
	_world.sun.rotation_degrees = Vector3(lerpf(-27.0, -13.0, dark / 0.55), 72, 0) if sunset else Vector3(-50, 35, 0)
	_world.sun.light_color = (a[0] as Color).lerp(b[0], k)
	_world.sun.light_energy = _sun
	_world.env.ambient_light_color = (a[2] as Color).lerp(b[2], k)
	_world.env.ambient_light_energy = _ambient
	var sky := (a[4] as Color).lerp(b[4], k)
	_world.env.background_color = sky
	_world.env.fog_light_color = sky.lightened(0.08)
	var leak := (a[5] as Color).lerp(b[5], k)
	for m: ShaderMaterial in _world.materials:
		m.set_shader_parameter("leak", leak)
	_share("w_night", dark)
	_shine.tone(dark, kind == "clear")
	_beam_light()
	var was := night
	night = dark > NIGHTFALL
	if was != night or dark < 0.1:
		_lamps_lit()


## Give a weather value or map to every material that reads it.
func _share(param: String, value: Variant) -> void:
	for m: ShaderMaterial in _world.materials:
		m.set_shader_parameter(param, value)


func _resize_field(pixels: int) -> void:
	_field.queue_free()
	_field = SnowField.new()
	add_child(_field)
	_field.setup(_area, pixels)


## Fresh snow, and nothing left over from the last race.
func new_race() -> void:
	if _shine:
		_shine.new_race()
	if _wake:
		_wake.new_race()
	if _field == null:
		return
	if _field.get_child_count() > 0:
		_field.clear()
	for p: CPUParticles3D in _sprays.values():
		p.queue_free()
	_sprays.clear()
	_wet_cars.clear()
	_wheels.clear()
	_lamp_quads.clear()   # they belong to the cars and go with them
	_bolt = 5.0
	_flash = 0.0
	_rumble = -1.0


## The sun in the lens, if the camera looks its way.
func glare(cam: Camera3D, share: float, delta: float) -> void:
	var up := _world.sun.global_basis.z
	var look := -cam.global_basis.z
	var k: float = {"clear": 0.62, "fog": 0.30}.get(kind, 0.0) if not snowy or kind == "clear" else 0.0
	if dusk:
		k = clampf(1.0 - dark * 2.1, 0.0, 1.0) if kind != "rain" else 0.0
	elif night:
		k = 0.0
	_flare.shine(Vector2(up.x, up.z).normalized(), atan2(look.x, look.z), k * share if sunny else 0.0, delta, 1.0 if dusk else 0.0)


## Shafts of light between the trees: strongest in mist, gone after dark and in rain or snow.
func _beam_light() -> void:
	var k: float = {"clear": 0.55, "fog": 0.7}.get(kind, 0.0) if sunny and not (night or snowy) and _quality != "low" else 0.0
	_beams.light(_world.sun.global_basis.z, _world.sun.light_color, k * (1.0 - dark))


## The mist starts beyond the car, however far off that is.
func haze_from(reach: float) -> void:
	_world.env.fog_depth_begin = reach + _haze.x
	_world.env.fog_depth_end = reach + _haze.y


## Called every frame with the race's entries and the camera.
func update(delta: float, entries: Array, cam: RaceCamera, player: Car, quiet: bool, paused: bool) -> void:
	if _field == null:
		return
	_rain_sound.loud = -60.0 if kind != "rain" or paused else (-17.0 if quiet else -11.0)
	if paused:
		return
	var reach: float = RaceCamera.VIEWS[cam.zoom][2]      # as far away as the car
	var focus := Vector3(cam.focus.x, cam.ground, cam.focus.y)
	var span := cam.spread() * 0.85 + 18.0
	for fall: MultiMeshInstance3D in [_rain, _snow]:
		var m := fall.material_override as ShaderMaterial
		m.set_shader_parameter("center", focus + Vector3(0, 0.5, 0))
		m.set_shader_parameter("box", Vector3(span, 22.0, span))
	for i in _mists.size() if not _lies else 0:
		(_mists[i] as MeshInstance3D).position = focus + Vector3(0, 2.2 + i * 2.8, 0)
	var far := {"fog": [-4.0, 34.0], "rain": [15.0, 190.0], "snow": [10.0, 130.0], "clear": [100.0, 400.0]}
	var haze: Array = far[kind]
	if kind == "fog" and not _banks.is_empty():   # clear between the hollows, thick inside them
		var deep := 0.0
		for bank: Dictionary in _banks:
			deep = maxf(deep, 1.0 - smoothstep(bank.r * 0.55, bank.r * 1.25, bank.at.distance_to(cam.focus)))
		_thick = lerpf(_thick, deep, 1.0 - exp(-2.5 * delta))
		haze = [lerpf(12.0, -8.0, _thick), lerpf(130.0, 30.0, _thick)]
	_haze = Vector2(haze[0], haze[1])
	haze_from(reach)
	_lightning(delta)
	glare(cam, 0.0 if quiet or _track.in_tunnel(player.s, 3.0) else 1.0, delta)
	_shine.update(entries, _track)
	_headlights(entries)
	for e: Dictionary in entries:
		var c: Car = e.car
		var moving := not c.airborne and not e.has("rescue") and c.speed() > 6.0
		var wading := _track.awash(c.s) and not (snowy and _track.paving_at(c.s) == "wash") and not c.airborne and not e.has("rescue")
		if (kind == "rain" and not snowy) or (snowy and _quality == "high") or _sprays.has(c):
			_spray(c, moving and kind != "clear" and kind != "fog" and not wading)
		if _wake.update(c, wading, _track.water_at(c.s) if wading else 0.0, 1.0 if night else dark, delta) and c == player and not quiet:
			_sfx.play("splash", -5.0, _rng.randf_range(1.0, 1.15))
		if kind == "rain" and not snowy and not _track.dirt:
			_puddle_splash(c, moving, c == player)
		if _quality != "low":
			_grooves(c, not c.airborne and not e.has("rescue"))
	if _quality != "low":
		_field.flush()


# --- snow, puddles, spray ------------------------------------------------------------------------

func _grooves(c: Car, down: bool) -> void:
	if not _wheels.has(c):
		_wheels[c] = [null, null]
	for w in 2:
		var side := -1.0 if w == 0 else 1.0
		var p := c.pos - c.fwd() * (c.half_len - 0.6) + c.right_axis() * side * c.half_wid * 0.8
		var prev = _wheels[c][w]
		# Out of the snow, tarmac and bridges take no mark.
		var out := absf(c.lat + (p - c.pos).dot(_track.nrm[c.ti]))
		if (not snowy and not _track.loose(c.s) and out < Track.WIDTH * 0.5 + 0.1) or (_track.terrain and _bare(c, out)):
			_wheels[c][w] = null
			continue
		if not down or (prev != null and p.distance_to(prev) > 6.0):
			_wheels[c][w] = null
		elif prev == null:
			_wheels[c][w] = p
		elif p.distance_to(prev) > 0.45:
			_field.cut(prev, p, _quality == "high")
			_wheels[c][w] = p


## On the mountain: the bridge, the tunnel floor and the ice hold no tracks.
func _bare(c: Car, out: float) -> bool:
	if _world.city and City.urban(c.pos) and not City.suburb(c.pos):
		return true
	if out < Track.WIDTH * 0.5 and _track.paving_at(c.s) == "tar":
		return true
	return _track.kind[0][c.ti] == Track.RAIL or _track.in_tunnel(c.s) or _track.on_card(c.s) or (out < Track.WIDTH * 0.5 and _track.on_ice(c.s, c.lat))


## A car that is no longer in the race leaves nothing hanging behind it.
func leave(c: Car) -> void:
	if _sprays.has(c):
		(_sprays[c] as CPUParticles3D).emitting = false
	for k in 40:
		_wake.update(c, false, 0.0, 0.0, 0.05)


func _spray(c: Car, moving: bool) -> void:
	if not _sprays.has(c):
		var p := _puffs({"low": 8, "medium": 14, "high": 22}[_quality], 0.9 if not snowy else 0.4, 0.55)
		p.direction = Vector3(0, 0.55, -1)
		p.spread = 28.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.5
		p.gravity = Vector3(0, -6, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(c.half_wid * 0.8, 0.1, 0.2)
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = fade
		var shade := 0.45 if night else 1.0
		p.color = Color(0.82 * shade, 0.88 * shade, 0.95 * shade, 0.36) if not snowy else Color(shade, shade, shade, 0.85)
		_sprays[c] = p
	var spray: CPUParticles3D = _sprays[c]
	spray.position = c.position - Vector3(sin(c.h), -0.3, cos(c.h)) * Vector3(c.half_len, 1.0, c.half_len)
	spray.rotation.y = c.h
	spray.emitting = moving


func _puddle_splash(c: Car, moving: bool, is_player: bool) -> void:
	var inside := -1
	if moving:
		for i in _puddles.size():
			if c.pos.distance_squared_to(_puddles[i][0]) < pow(float(_puddles[i][1]) + 0.3, 2.0) and absf(c.y - _track.height(c.s)) < 0.5:
				inside = i
				break
	if inside >= 0 and _wet_cars.get(c, -1) != inside:
		var p := _splashes[_splash_i]
		_splash_i = (_splash_i + 1) % _splashes.size()
		p.position = c.position + Vector3(0, 0.15, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 1.2
		p.restart()
		if is_player:
			_sfx.play("puddle", -6.0, _rng.randf_range(0.85, 1.2))
	_wet_cars[c] = inside


# --- night ---------------------------------------------------------------------------------------

func _headlights(entries: Array) -> void:
	if not night:
		return   # they were cleared when the weather was set
	for i in 8:
		var v := Vector4.ZERO
		if i < entries.size() and not entries[i].has("rescue"):
			var c: Car = entries[i].car
			var f := c.fwd()
			var at := c.pos + f * (c.half_len - 0.2)
			v = Vector4(at.x, at.y, f.x, f.y)
			if not _lamp_quads.has(c):
				_lamp_quads[c] = _car_lamps(c)
			if not c.lost.is_empty():
				for k in 4:
					_lamp_quads[c][k].visible = not c.lost.has(["head-1", "head1", "tail-1", "tail1"][k])
		_share("w_head%d" % i, v)


func _car_lamps(c: Car) -> Array:
	var out: Array = []
	for end: float in [1.0, -1.0]:
		for side: float in [-1.0, 1.0]:
			var m := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.34, 0.16, 0.08)
			m.mesh = box
			m.material_override = _head_mat if end > 0.0 else _tail_mat
			m.position = Vector3(side * c.half_wid * 0.62, 0.62, end * (c.half_len + 0.02))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.add_child(m)
			out.append(m)
	return out


# --- lightning -----------------------------------------------------------------------------------

func _lightning(delta: float) -> void:
	if kind != "rain":
		return
	_bolt -= delta
	if _bolt <= 0.0:
		_bolt = _rng.randf_range(7.0, 17.0)
		_flash = 0.45
		_rumble = _rng.randf_range(0.25, 1.3)
	_flash = maxf(_flash - delta, 0.0)
	# Two quick beats of light.
	var k := 0.0
	if _flash > 0.32:
		k = 1.0
	elif _flash > 0.0 and _flash < 0.22:
		k = _flash * 4.0
	_world.sun.light_energy = _sun + k * 0.7
	_world.env.ambient_light_energy = _ambient + k * (1.3 if night else 0.7)
	if _rumble >= 0.0:
		_rumble -= delta
		if _rumble < 0.0:
			_sfx.play("thunder", -3.0, _rng.randf_range(0.8, 1.1))


# --- building ------------------------------------------------------------------------------------

static func _unshaded(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m


## A soft round puff of spray or snow.
func _puffs(amount: int, size: float, life: float) -> CPUParticles3D:
	var p := puff_kit(amount, size, life)
	add_child(p)
	return p


## What every soft puff is drawn with.
static func puff_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/puff.gdshader")
	m.set_shader_parameter("sheet", PUFFS)
	return m


static func puff_kit(amount: int, size: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.anim_offset_max = 1.0      # each at its own moment of the churning
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 1.35
	q.material = puff_mat()
	p.mesh = q
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	return p


func _falling(count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(_rng.randf(), _rng.randf(), _rng.randf())))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/precip.gdshader")
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 120, 1000))
	node.visible = false
	add_child(node)
	return node


func _dress_fall(node: MultiMeshInstance3D, count: int, speed: float, drift: Vector2, sway: float, size: Vector2, streak: bool, ink: Color) -> void:
	node.multimesh.visible_instance_count = count
	var m := node.material_override as ShaderMaterial
	for p: Array in [["fall", speed], ["drift", drift], ["sway", sway], ["size", size], ["streak", streak], ["ink", ink]]:
		m.set_shader_parameter(p[0], p[1])


func _mist_sheets() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 8
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	_lies = _track.terrain != null and not _track.terrain.heights.is_empty()
	if _lies:
		_lay()
	for i in 2:
		var plane := PlaneMesh.new()
		plane.size = Vector2(230, 230)
		var m := MeshInstance3D.new()
		m.mesh = _veil(2.4 + i * 2.6) if _lies else plane
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/mist.gdshader")
		mat.set_shader_parameter("noise", tex)
		mat.set_shader_parameter("drift", Vector2(0.012 - 0.02 * i, 0.005 + 0.004 * i))
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_mists.append(m)
	for h: Array in _track.def.get("hollows", []):
		var at := Vector2(h[0], h[1])
		var i := _track.nearest(at)
		var river := _track.jumps.any(func(j): return absf(_track.past_lip(i * _track.length / _track.pts.size(), j) - j.gap * 0.5) < j.gap)
		for layer in (3 if not river else 4):
			var mat := (_mists[layer % 2].material_override as ShaderMaterial).duplicate() as ShaderMaterial
			var m := MeshInstance3D.new()
			mat.set_shader_parameter("even", 0.8)
			var lies := _lies and not river
			m.mesh = _round_sheet(float(h[2]) * (1.0 - 0.12 * layer), at, 1.7 + layer * 1.5 if lies else -1.0)
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Over a river it lies down in the gorge, and only wisps come up as high as the road.
			var low: float = _track.elev[i] + 1.9 + layer * 1.5 if not river else lerpf(2.0, _track.elev[i] - 0.8, layer / 3.0)
			m.position = Vector3(at.x, 0.0 if lies else low, at.y)
			add_child(m)
			_banks.append({"node": m, "at": at, "r": float(h[2]), "layer": layer, "river": river})


## How high mist lies over every ninth metre: no lower than anything within ten metres, and smoothed, so that no slope
## cuts through a sheet of it in a straight line.
func _lay() -> void:
	var land: Terrain = _track.terrain
	_lie_w = land.nx / LIE
	_lie_d = land.nz / LIE
	var high := PackedFloat32Array()
	for j in _lie_d + 1:
		for i in _lie_w + 1:
			var h := -INF
			for y in range(-3, 4):
				for x in range(-3, 4):
					h = maxf(h, land.heights[clampi(j * LIE + y, 0, land.nz) * (land.nx + 1) + clampi(i * LIE + x, 0, land.nx)])
			high.append(h)
	for j in _lie_d + 1:
		for i in _lie_w + 1:
			var sum := 0.0
			for y in range(-1, 2):
				for x in range(-1, 2):
					sum += high[clampi(j + y, 0, _lie_d) * (_lie_w + 1) + clampi(i + x, 0, _lie_w)]
			_lie.append(maxf(sum / 9.0, high[j * (_lie_w + 1) + i]))


func _lie_at(p: Vector2) -> float:
	var q := (p - _track.terrain.area.position) / (LIE * Terrain.CELL)
	var i := clampi(int(q.x), 0, _lie_w - 1)
	var j := clampi(int(q.y), 0, _lie_d - 1)
	var f := Vector2(clampf(q.x - i, 0.0, 1.0), clampf(q.y - j, 0.0, 1.0))
	var w := _lie_w + 1
	return lerpf(lerpf(_lie[j * w + i], _lie[j * w + i + 1], f.x), lerpf(_lie[(j + 1) * w + i], _lie[(j + 1) * w + i + 1], f.x), f.y)


func _veil(up: float) -> ArrayMesh:
	var w := _lie_w + 1
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := PackedInt32Array()
	for j in _lie_d + 1:
		for i in w:
			var h := _lie[j * w + i]
			var steep := 0.0
			for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				steep = maxf(steep, absf(_lie[clampi(j + q.y, 0, _lie_d) * w + clampi(i + q.x, 0, _lie_w)] - h))
			var p := _track.terrain.area.position + Vector2(i, j) * LIE * Terrain.CELL
			v.append(Vector3(p.x, h + up, p.y))
			c.append(Color(1, 1, 1, clampf(minf(minf(i, _lie_w - i), minf(j, _lie_d - j)) / 4.0, 0.0, 1.0) * (1.0 - smoothstep(4.0, 11.0, steep))))
			if i < _lie_w and j < _lie_d:
				var a := j * w + i
				n.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
	return _mesh_of(v, c, n)


## A disc of it round `at`, thinning out to nothing at its rim, over the land or (without `up`) flat.
func _round_sheet(r: float, at := Vector2.ZERO, up := -1.0) -> ArrayMesh:
	const SIDES := 32
	const RINGS := 8
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := PackedInt32Array()
	for q in RINGS + 1:
		var far := float(q) / RINGS
		for k in SIDES:
			var p := Vector2(cos(TAU * k / SIDES), sin(TAU * k / SIDES)) * r * far
			v.append(Vector3(p.x, _lie_at(at + p) + up if up >= 0.0 else 0.0, p.y))
			c.append(Color(1, 1, 1, 1.0 - smoothstep(0.45, 1.0, far)))
			if q < RINGS:
				var a := q * SIDES + k
				var b := q * SIDES + (k + 1) % SIDES
				n.append_array([a, a + SIDES, b + SIDES, a, b + SIDES, b])
	return _mesh_of(v, c, n)


func _mesh_of(v: PackedVector3Array, c: PackedColorArray, n: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Add the lights a level put up along with its scenery.
func relight() -> void:
	if _world.place == null:
		return
	var data := _lamp_data.duplicate()
	for g: Array in _world.place.glows:
		_stamp(data, g[0], g[1], 0, (g[2] as Color) * 0.62)
	_lamp_texture.update(Image.create_from_data(MAP_PIXELS, MAP_PIXELS, false, Image.FORMAT_RGBA8, data))


## The lamp posts, the map of the light they throw, and where the puddles lie.
func _build_maps() -> void:
	var data := PackedByteArray()
	data.resize(MAP_PIXELS * MAP_PIXELS * 4)
	var half := Track.WIDTH * 0.5
	var posts := PaperKit.Builder.new(91)
	var glows := PaperKit.Builder.new(92)
	var heads: Array = []
	var town := _world.city != null
	var s := 6.0 if _world.stadium == null and _track.look.get("lamps", true) else INF      # the arena has floodlights
	var side := 1.0
	while s < _track.length:
		var i := _track.index_at(s)
		var k := 0 if side > 0.0 else 1
		var off: float = half + _track.extra[k][i] + _track.soft[k][i] + 1.3
		var raised: bool = town and (_track.kind[k][i] == Track.RAIL or (_track.on_card(s) and _track.elev[i] > 0.4))
		if raised:
			off = half + 0.3
		var p := _track.pts[i] + _track.nrm[i] * side * off
		var made := _track.paving_at(s)
		if made not in ["boards", "steel", "boxes"] and not _track.over_water(p) and not _track.in_gap(s) and (_track.kind[k][i] != Track.RAIL or raised) and _track.kind[k][i] != Track.DROP and not _track.in_tunnel(s, 3.0) and _lake.field(p) < -0.7 and (raised or _track.clearance(p) > half + 0.6):
			var base := Vector3(p.x, maxf(_track.height(s), -0.1) if town else _track.height(s), p.y)
			var inward := Vector3(_track.nrm[i].x, 0, _track.nrm[i].y) * -side
			posts.box(base + Vector3(0, 2.0, 0), Vector3(0.22, 4.0, 0.22), Transform3D(), Color("#3a3532"))
			posts.box(base + Vector3(0, 3.95, 0) + inward * 0.45, Vector3(maxf(absf(inward.x), 0.14), 0.14, maxf(absf(inward.z), 0.14)), Transform3D(), Color("#3a3532"))
			var head := base + Vector3(0, 3.85, 0) + inward * 0.8
			glows.box(head, Vector3(0.6, 0.3, 0.6), Transform3D(), Color("#ffd98a"))
			heads.append(head)
			# The pool lies under the lamp and reaches out over the road.
			var pool := p + Vector2(inward.x, inward.z) * (off - half * 0.45)
			_stamp(data, pool, 12.0, 0, Color(1.0, 0.72, 0.4) * 0.5)
			_stamp(data, p + Vector2(inward.x, inward.z) * 1.2, 4.5, 0, Color(1.0, 0.75, 0.45) * 0.4)
		side = -side
		s += 24.0 if _world.harbour == null else 19.0
	# Warm light spilling from the cabins.
	for at: Array in _track.def.cabins:
		_stamp(data, Vector2(at[0], at[1]), 11.0, 0, Color(1.0, 0.6, 0.25) * 0.55)
	for place: Node in [_world.city, _world.stadium, _world.beach]:
		if place:
			for g: Array in place.glows:
				_stamp(data, g[0], g[1], 0, (g[2] as Color) * 0.62)
	for g: Array in _track.def.get("glows", []):
		_stamp(data, Vector2(g[0], g[1]), g[2], 0, Color(g[3]) * 0.5)
	for at: Vector2 in (Harbour.masts(_track) if _world.harbour else []):
		posts.box(Vector3(at.x, 3.6, at.y), Vector3(0.26, 7.6, 0.26), Transform3D(), Color("#3a3f45"))
		posts.box(Vector3(at.x, 7.4, at.y), Vector3(2.2, 0.2, 0.2), Transform3D(), Color("#3a3f45"))
		for x: float in [-0.8, 0.8]:
			glows.box(Vector3(at.x + x, 7.25, at.y), Vector3(0.7, 0.32, 0.6), Transform3D(), Color("#ffe6b0"))
		heads.append(Vector3(at.x, 7.4, at.y))
		_stamp(data, at, 17.0, 0, Color(1.0, 0.80, 0.52) * 0.42)
	for boat: Array in _track.def.get("boats", []):
		_stamp(data, Vector2(boat[1], boat[2]), 12.0, 0, Color(1.0, 0.7, 0.35) * 0.55)
	for shed: Array in _track.def.get("sheds", []):     # a warm glow at the doors, and the colour of its sign
		var front := Vector2(shed[0], shed[1]) + Vector2(0, 7.0).rotated(-deg_to_rad(shed[3]))
		_stamp(data, front, 10.0, 0, Color(1.0, 0.66, 0.32) * 0.35)
		if int(shed[4]) >= 0:
			_stamp(data, front + Vector2(0, 2.0).rotated(-deg_to_rad(shed[3])), 11.0, 0, Color(NEON[int(shed[4])]) * 0.5)
	# Puddles on the tarmac, away from the jumps.
	var at_s := 40.0
	while at_s < _track.length - 10.0:
		var near_jump := _track.jumps.any(func(j): return absf(_track.past_lip(at_s, j)) < 30.0)
		var i := _track.index_at(at_s)
		if not near_jump and _track.kind[0][i] != Track.RAIL and not _track.in_tunnel(at_s):
			var lat := _rng.randf_range(-3.6, 3.6)
			var r := _rng.randf_range(1.3, 2.6)
			for n in 3:   # a few overlapping blots along the road
				var p := _track.pos_at(at_s + n * r * 0.8, lat + _rng.randf_range(-0.7, 0.7))
				_stamp(data, p, r * _rng.randf_range(0.8, 1.2), 3, Color(0, 0, 0, 1.0))
				_puddles.append([p, r * 0.7])
		at_s += _rng.randf_range(14.0, 34.0)
	_lamp_data = data
	_lamp_texture = ImageTexture.create_from_image(Image.create_from_data(MAP_PIXELS, MAP_PIXELS, false, Image.FORMAT_RGBA8, data))
	_lamp_node = MeshInstance3D.new()
	_lamp_node.mesh = posts.mesh()
	_lamp_node.material_override = _world.mat
	_lamp_node.visible = false
	add_child(_lamp_node)
	var bulbs := MeshInstance3D.new()
	bulbs.mesh = glows.mesh()
	bulbs.material_override = _unshaded(Color("#ffdf9a"))
	bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_node.add_child(bulbs)
	_bulbs = bulbs
	# The soft glow round each lamp: one flat round of light apiece, all in one draw.
	var round_mesh := PlaneMesh.new()
	round_mesh.size = Vector2(4.4, 4.4)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = round_mesh
	many.instance_count = heads.size()
	for i in heads.size():
		many.set_instance_transform(i, Transform3D(Basis(), heads[i] + Vector3(0, 0.25, 0)))
		many.set_instance_color(i, Color(1.0, 0.74, 0.40, 0.62))
	_lamp_halos = MultiMeshInstance3D.new()
	_lamp_halos.multimesh = many
	var soft := ShaderMaterial.new()
	soft.shader = preload("res://shaders/flare.gdshader")
	_lamp_halos.material_override = soft
	_lamp_halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_node.add_child(_lamp_halos)


## Adds a soft round blot to the map: lamp light into red, green and blue, or (channel 3) a puddle into alpha.
func _stamp(data: PackedByteArray, at: Vector2, radius: float, channel: int, col: Color) -> void:
	var scale := MAP_PIXELS / _area.size.x
	var c := (at - _area.position) * scale
	var r := radius * scale
	for y in range(maxi(0, int(c.y - r)), mini(MAP_PIXELS, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(MAP_PIXELS, int(c.x + r) + 1)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			if d >= 1.0:
				continue
			var k := (1.0 - d * d) * (1.0 - d * d)
			var o := (y * MAP_PIXELS + x) * 4
			if channel == 3:
				data[o + 3] = maxi(data[o + 3], int(minf(k * 1.6, 1.0) * 255.0))
			else:
				for n in 3:
					data[o + n] = mini(255, data[o + n] + int([col.r, col.g, col.b][n] * k * 255.0))


## The three skies of a sunset: the level's own if it has them.
func _dusk() -> Array:
	return _track.look.get("dusk", DUSK)
