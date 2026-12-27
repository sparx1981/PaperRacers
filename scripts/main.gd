extends Node3D
## The game shell: title, the race in progress, HUD, effects and sound.
## Command-line (after --):
##   --race-test=LEVEL  simulate a 3-lap race with every car driven by the computer, print it, quit
##   --shots=DIR        play through the screens, save screenshots and quit (add --level=LEVEL)

const SMOKE_MAX := 320
const PUFF_LIFE := 1.7
const MARK_MAX := 3000

var track: Track
var track_id := "lake"
var race: Race
var car: Car                   # the player's
var cam: RaceCamera
var scenery: Scenery
var touch: TouchPad
var menu: Menu
var _cup := Championship.new()
var ghost := Ghost.new()
var mode := "title"            # title, race, trial
var _paper: ShaderMaterial
var _finish: CarFinish          # of the player's own car
var _plants: ShaderMaterial   # the scenery's card, swaying in the wind
var _scene: ShaderMaterial    # the scenery's card (cars, kerbs and barriers have their own)
var _weather: Weather
var _world: World
var _lights: CarLights
var _life: RoadLife
var weather := "clear"
var night := false
var _lake: Lake
var look := Look.new()
var quality := "high"      # of the scenery and the weather
var _buzz_until := 0
var _feel: PadFeel
var _view := 0
var _pad_way := 0
var _by_pad := false         # a controller was used last, not the screen
var _buzz_k := 0.0
var car_id := "comet"
var _props: Props
var _heaps: LeafHeaps          # only where leaves have been raked up
var _fx: ImpactFx
var _sfx: Sfx
var _ghost_car: Node3D
var minimap := true
var bend_cards := true
var haptics := true
var jump_zoom := true
var miles := false           # speed in mph
var popups := true           # scenery unfolds as it comes onto the screen
var haptic_strength := 0.7
var _box: BlackBox
var _hud: Hud
var _record_until := 0.0
var _record := ""
var _out_for := 0.0          # knock-out race: how long you have been out
var _leads_for := 0.0        # and how long somebody else than the car shown has been leading
var _ending := -1.0          # it is decided: this long until the results
var _tick := 0
var _info: Label
var _steer := 0.0
var _smoke: MultiMesh
var _smoke_data: Array = []
var _smoke_i := 0
var _marks: MultiMesh
var _mark_i := 0
var _mark_prev := {}
var _mark_mat: StandardMaterial3D
const BEDS := {"lake": [["birds", -9.0]], "lakes": [], "canyon": [["desert", -8.0]], "mountain": [["wind", -12.0]], "forest": [["forest", -4.0]], "harbour": [["harbour", -9.0]],
	"city": [["city", -8.0]], "desk": [["desk", -3.0]], "greek": [["cicadas", -12.0]], "hill": [["birds", -13.0]], "airfield": [], "blossom": [],
	"venice": [["harbour", -14.0]], "west": [["desert", -8.0]], "safari": [["cicadas", -11.0], ["birds", -15.0]], "polar": [["wind", -11.0]], "pyramid": [["desert", -9.0]], "turbine": [["works", -16.0]]}
var _engine: EngineSound
var _music: Jukebox
var _station := 0
var _bed: Array[LoopPlayer] = []      # the level's own air: birds, wind, traffic
var _count := 9
var _unsaved := 0
var volumes := Mixer.NORMAL.duplicate()
var _photo: PhotoMode
var _lenses: MeshInstance3D      # over the car's lamps while it is photographed
var _tape: ReplayTape         # the race as it is written down, for a replay
var _show: ReplayShow          # and while it is shown
var _rest := false             # a replay has been watched: its cars stand still behind the results
var _results: Callable         # the results page once more
var _bench: Benchmark          # while it runs: nothing is saved, and nothing shakes
var _looked := 0
var _held := false       # dust stands still, see _hold_dust()
var engine_choice := EngineSound.BY_CAR     # or one engine for every car, to compare them
var _auto := false
var _store: Unlock
var _art_frames := 0
var _shot_dir := ""
var _shot_level := "medium"
var _t := 0.0
var _shot_i := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var test_level := ""
	for a in args:
		if a.begins_with("--shots="):
			_shot_dir = a.trim_prefix("--shots=")
			_auto = true
		if a.begins_with("--level="):
			_shot_level = a.trim_prefix("--level=")
		if a.begins_with("--track="):
			track_id = a.trim_prefix("--track=")
		if a.begins_with("--race-test="):
			test_level = a.trim_prefix("--race-test=")
	_inputs()
	_paper = ShaderMaterial.new()
	_paper.shader = preload("res://shaders/paper.gdshader")
	_paper.set_shader_parameter("leak", Color("#a0602c"))
	if test_level != "":
		track = Track.new(track_id)
		_race_test(test_level)
		return
	_scene = ShaderMaterial.new()
	_scene.shader = preload("res://shaders/card.gdshader")
	_scene.set_shader_parameter("leak", Color("#a0602c"))
	_scene.set_shader_parameter("skins", preload("res://assets/textures/skins.png"))
	_plants = _scene.duplicate()
	_plants.set_shader_parameter("sway", 0.7)
	Boards.mat = ShaderMaterial.new()
	Boards.mat.shader = preload("res://shaders/leafcard.gdshader")
	Boards.mat.set_shader_parameter("leaves", preload("res://assets/textures/leafprint.png"))
	Boards.mat.set_shader_parameter("sway", 0.7)
	Boards.worn = ShaderMaterial.new()
	Boards.worn.shader = preload("res://shaders/worn.gdshader")
	Boards.worn.set_shader_parameter("skins", preload("res://assets/textures/skins.png"))
	Boards.worn.set_shader_parameter("worn", preload("res://assets/textures/worn.png"))
	_finish = CarFinish.new()
	if _shot_dir == "":
		_load_settings()
	_store = Unlock.new()
	add_child(_store)
	_free_choices()
	_sfx = Sfx.new()
	add_child(_sfx)
	_feel = PadFeel.new()
	_feel.way = _pad_way
	add_child(_feel)
	_feel.set_strength(haptics, haptic_strength)
	for group: String in volumes:
		Mixer.turn(group, volumes[group])
	_build_world()
	_fx = ImpactFx.new()
	add_child(_fx)
	_lights = CarLights.new()
	add_child(_lights)
	_life = RoadLife.new()
	add_child(_life)
	cam = RaceCamera.new()
	cam.set_view(_view)
	add_child(cam)
	cam.current = true
	cam.jump_zoom = jump_zoom
	_effects()
	_ui()
	_audio()
	_show_title(not _auto)
	_box = BlackBox.new()
	add_child(_box)
	if _box.report != "" and not _auto:
		menu.stopped(_box.report)


## Everything that belongs to one circuit.
func _build_world() -> void:
	track = Track.new(track_id)
	_lake = Lake.new(track)
	_world = World.new()
	add_child(_world)
	_world.build(track, _scene)
	_world.materials.append(_plants)
	_world.materials.append(_paper)
	_world.materials.append_array(_finish.materials())
	_world.finish = _finish
	_world.materials.append(Boards.mat)
	_world.materials.append(Boards.worn)
	_world.wintry.append(_plants)
	_world.wintry.append(Boards.mat)
	_world.wintry.append(Boards.worn)
	_props = Props.new()
	add_child(_props)
	_props.build(_world.bales, _world.tyres, _world.snowmen, _scene, "crate" if _world.harbour else "chair" if _world.beach else track.look.get("props", "straw"), _world.beach.huts if _world.beach else [], _world.fences, _world.place.smash if _world.place else [])
	_props.knocked.connect(_on_knocked)
	_heaps = null
	if track.def.has("heaps"):
		_heaps = LeafHeaps.new()
		_world.add_child(_heaps)
		_heaps.build(track, _scene, track.def.heaps.map(func(h: Array) -> Array: return [track.turned(h[0]), h[1] * track.hand, h[2]]))
	_weather = Weather.new()
	add_child(_weather)
	_weather.setup(track, _lake, _world, _sfx)
	_weather.wear(look)
	for place: Node in [_world.city, _world.stadium, _world.beach, _world.place]:
		if place:
			place.sounds(_sfx)
	_bed.clear()
	for spec: Array in BEDS.get(track.def.theme, []):
		var air := LoopPlayer.new(Sfx.loop(spec[0]))
		air.set_meta("loud", spec[1])
		_world.add_child(air)
		air.play()
		_bed.append(air)


## Clear one circuit away and build another. Takes a moment, so it is done behind the title picture.
func set_track(id: String) -> void:
	if id == track.key:
		return
	if race:
		race.free()
		race = null
		car = null
	if _ghost_car:
		_ghost_car.free()
		_ghost_car = null
	for old: Node in [scenery, _weather, _props, _world]:
		if old:
			old.free()
	scenery = null
	track_id = id
	_build_world()
	_hud.show_track(track)
	_save_settings()


## From the menus: change circuit first if need be.
func _start_race(kind: String, level: String, laps: int) -> void:
	if not Unlock.race_open(kind, car_id, menu.track_id, menu.reverse):
		menu.unlock_page(menu.title, "That race is part of the full game.")
		return
	await _go_to(menu.track_id + ("~" if menu.reverse else ""))
	_new_race(kind, level, laps)


func _go_to(key: String) -> void:
	if key == track.key:
		return
	menu.building(Tracks.by_id(key).name)
	for k in 3:
		await get_tree().process_frame
	set_track(key)


## A race of a cup: always the circuit's own layout, weather and time of day.
func _start_cup(n: int) -> void:
	if not Unlock.mode_open("cup"):
		menu.unlock_page(menu.title, "Championship is part of the full game.")
		return
	_cup.round = n
	await _go_to(Championship.track(_cup.cup, n))
	_new_race("cup", _cup.runs[_cup.cup].level, Championship.LAPS)


## The buttons on the screen are put away while a controller is in use, and come back with a touch.
func _input(e: InputEvent) -> void:
	var pad := e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.4
	if pad != _by_pad and (pad or e is InputEventScreenTouch):
		_by_pad = pad
		if race and not menu.visible:
			touch.release_all()
			touch.visible = _touch_wanted()


func _touch_wanted() -> bool:
	return DisplayServer.is_touchscreen_available() and not _is_out() and _bench == null and not (_by_pad and PadFeel.connected())


## Buttons and sticks count from any controller: one that drops out for a moment may come back with another number.
func _inputs() -> void:
	var keys := {"accelerate": [KEY_W, KEY_UP], "brake": [KEY_S, KEY_DOWN], "steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT], "handbrake": [KEY_SPACE], "reset": [KEY_R], "zoom": [KEY_Z], "radio": [KEY_M], "pause": [KEY_ESCAPE, KEY_P]}
	for name in keys:
		InputMap.add_action(name, 0.15)
		for k in keys[name]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(name, e)
	for d: Array in [["steer_left", JOY_BUTTON_DPAD_LEFT], ["steer_right", JOY_BUTTON_DPAD_RIGHT], ["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.device = -1
		e.button_index = d[1]
		InputMap.action_add_event(d[0], e)
	var pad := {"accelerate": JOY_BUTTON_A, "brake": JOY_BUTTON_X, "handbrake": JOY_BUTTON_B, "reset": JOY_BUTTON_Y, "zoom": JOY_BUTTON_LEFT_SHOULDER, "radio": JOY_BUTTON_RIGHT_SHOULDER, "pause": JOY_BUTTON_START}
	for name in pad:
		var e := InputEventJoypadButton.new()
		e.device = -1
		e.button_index = pad[name]
		InputMap.action_add_event(name, e)
	var view := InputEventJoypadButton.new()
	view.device = -1
	view.button_index = JOY_BUTTON_BACK
	InputMap.action_add_event("zoom", view)
	for m in [["accelerate", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["brake", JOY_AXIS_TRIGGER_LEFT, 1.0], ["steer_left", JOY_AXIS_LEFT_X, -1.0], ["steer_right", JOY_AXIS_LEFT_X, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.device = -1
		e.axis = m[1]
		e.axis_value = m[2]
		InputMap.action_add_event(m[0], e)


func _clear_race() -> void:
	if race:
		race.queue_free()
		race = null
	if _ghost_car:
		_ghost_car.queue_free()
		_ghost_car = null
	# The scenery is built once and folded flat again for each race.
	if scenery and scenery.quality != quality:
		scenery.queue_free()
		scenery = null
	if scenery == null:
		scenery = Scenery.new()
		add_child(scenery)
		scenery.city = _world.city
		scenery.stadium = _world.stadium
		scenery.beach = _world.beach
		scenery.place = _world.place
		scenery.prints = _world.prints
		scenery.still = _scene
		scenery.materials = _world.materials
		scenery.popups = popups
		scenery.world = _world
		scenery.build(track, _plants, quality, _lake)
		_world.sow(quality, scenery._keep_clear)
		_weather.relight()
	else:
		scenery.reset()
	_props.reset()
	if _heaps:
		_heaps.reset()
	_world.armco.reset()
	_lights.new_race()
	_life.new_race()
	if _world.stadium:
		_world.stadium.new_race()
	if _world.place:
		_world.place.new_race()
	_mark_prev.clear()
	for i in MARK_MAX:
		_marks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	for i in SMOKE_MAX:
		_smoke_data[i] = null
		_smoke.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))


func _new_race(kind: String, level: String, laps: int) -> void:
	_clear_race()
	_rest = false
	mode = kind
	race = Race.new()
	race.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(race)
	race.player_car = car_id
	race.props = _props
	race.knockout = kind == "knockout"
	_out_for = 0.0
	_ending = -1.0
	_tick = 0
	_record_until = 0.0
	_hud.watch("")
	if kind == "cup":
		race.player_car = _cup.runs[_cup.cup].car
		race.day = _cup.cup * 10 + _cup.round
		_set_weather(track.def.weather, track.def.get("night", false), track.def.get("dusk", false))
	else:
		_set_weather(menu.weather, menu.night, menu.dusk)
	race.finish = _finish if look.has("car") else null
	if kind != "trial":
		race.setup(track, _paper, level, laps if kind != "knockout" else 0, Race.FIELD, _auto or _bench != null)
	else:
		race.setup(track, _paper, level, 0, 1, _auto)
		car = race.player.car
		# Each weather keeps its own best lap: the grip is not the same.
		ghost.load_best(track.key.replace("~", "_back"), car_id if weather == "clear" and not night else "%s_%s%s" % [car_id, weather, "_night" if night else ""])
		_ghost_car = _make_ghost()
	car = race.player.car
	if _world.place:
		_world.place.laps = laps if laps > 0 and kind != "knockout" else 3
	for e: Dictionary in race.entries:
		e.car.surface_grip = _weather.grip
	_wire_cars()
	race.put_out.connect(_on_put_out)
	if _show == null:
		race.player_finished.connect(_show_results)
		race.decided.connect(_on_decided)
		_tape = null
		if kind in ["race", "knockout", "cup"]:
			_tape = ReplayTape.new()
			_tape.start(race, kind, level, laps)
	race.lap_done.connect(_on_lap)
	race.respawned.connect(_on_respawn)
	race.splashed.connect(_on_splashed)
	race.thumped.connect(_on_thumped)
	cam.snap(car)
	_note("%s %s %d laps, %s%s, %s, scenery %s" % [track.key, kind, laps, weather, " night" if night else "", car_id, quality])
	_steer = 0.0
	if _show:
		return
	menu.visible = false
	touch.release_all()
	touch.visible = _touch_wanted()
	get_tree().paused = false


func _set_weather(kind: String, at_night: bool, at_dusk := false) -> void:
	weather = kind
	_weather.apply(kind, at_night, quality, at_dusk)
	_weather.darken(0.0, 0.0, true)
	night = _weather.night
	# Skid marks: black on dry tarmac, faint on wet, and left to the grooves in the snow.
	var ink := {"clear": 0.55, "fog": 0.45, "rain": 0.25, "snow": 0.3 if quality == "low" else 0.0}
	_mark_mat.albedo_color = Color(0.3, 0.36, 0.5, ink[kind if not _weather.snowy else "snow"]) if _weather.snowy else Color(0.05, 0.04, 0.05, ink[kind])
	# Paper scraps and smoke are unlit, so they are dimmed by hand after dark.
	_fx.tint(0.45 if night else 1.0)


## A race that starts at sunset ends after dark, however many laps it has.
func _nightfall(delta: float) -> void:
	var laps: int = race.laps_total if race.laps_total > 0 else 3
	var gone := clampf(car.progress / (track.length * laps * 0.45), 0.0, 1.0) if mode != "title" else 0.62
	if mode == "knockout":
		gone = clampf(race.time / 95.0, 0.0, 1.0)
	_weather.darken(gone, delta, mode == "title")
	if _weather.night != night:
		night = _weather.night
		_fx.tint(0.45 if night else 1.0)


func _wire_cars() -> void:
	for e: Dictionary in race.entries:
		var c: Car = e.car
		c.struck.connect(_on_hit.bind(c))
		c.landed.connect(_on_landed.bind(c))


## A wall or another car: scraps fly, a hard hit dents the bodywork, and the player feels it.
func _on_hit(at: Vector2, strength: float, c: Car) -> void:
	if strength < 2.0:
		return
	if strength > 2.5:
		var near := track.index_at(c.s)
		var way := signf(c.lat)
		var edge: float = Track.WIDTH * 0.5 + track.extra[0 if way >= 0.0 else 1][near]
		var at_edge := absf(c.lat + (at - c.pos).dot(track.nrm[near])) > edge - 0.6
		var fence: int = track.kind[0 if way >= 0.0 else 1][near]
		_fx.burst(Vector3(at.x, c.level_at(at) + 0.6, at.y), strength, "snow" if at_edge and fence == Track.BANK else "paper")
		if at_edge and _world.bends(fence):
			_world.armco.bend(at, c.y, track.nrm[near] * way, strength)
	c.add_damage(at, strength, c.struck_by)
	if strength > 4.0:
		var i := track.index_at(c.s)
		var side := 0 if c.lat >= 0.0 else 1
		if track.kind[side][i] == Track.TYRES and absf(c.lat) > Track.WIDTH * 0.5 - c.half_wid - 0.6:
			_props.blast(at, -track.nrm[i] * signf(c.lat), strength)
	if c != car:
		return
	var k := clampf(strength / 14.0, 0.15, 1.0)
	_sfx.impact(k)
	cam.kick(k)
	_buzz(k)


func _on_knocked(at: Vector3, strength: float, what: String) -> void:
	_fx.burst(at + Vector3.UP * 0.3, strength, {"straw": "straw", "snow": "snow", "wood": "wood"}.get(what, "paper"))
	if car and Vector2(at.x, at.z).distance_to(car.pos) < 6.0:
		var k := clampf(strength / 25.0, 0.15, 0.7)
		_sfx.impact(k, what if what in ["tyre", "wood"] else "card")
		cam.kick(k * 0.6)
		_buzz(k)


func _on_landed(strength: float, c: Car) -> void:
	if c == car and strength > 3.0:
		var k := clampf(strength / 12.0, 0.2, 1.0)
		_sfx.land(k)
		cam.kick(k * k * 0.7)     # a hop over a hump barely stirs the view
		_buzz(k * k)


func _on_splashed(entry: Dictionary, at: Vector3, strength: float) -> void:
	_life.splash(at, strength)
	_mark_prev.erase(entry.car)
	if entry == race.player:
		_sfx.play("splash", 0.0)
		cam.kick(0.6)
		_buzz(0.8)


func _on_thumped(entry: Dictionary, at: Vector3, strength: float) -> void:
	_fx.burst(at, strength)
	_mark_prev.erase(entry.car)
	entry.car.add_damage(entry.car.pos + entry.car.fwd() * entry.car.half_len, 10.0)
	if entry == race.player:
		_sfx.impact(0.9, "card")
		cam.kick(0.9)
		_buzz(0.9)


func _buzz(k: float, always := false) -> void:
	if (_is_out() or _show or _bench) and not always:
		return
	_feel.hit(k)
	var now := Time.get_ticks_msec()      # scraping a wall asks for this over and over; the motor takes one at a time
	if now < _buzz_until and k <= _buzz_k:
		return
	if (haptics or always) and DisplayServer.is_touchscreen_available():
		_buzz_until = now + 70
		_buzz_k = k + 0.1
		Input.vibrate_handheld(int(30 + k * 90), clampf(haptic_strength * (0.45 + 0.55 * k), 0.02, 1.0))


func _make_ghost() -> Node3D:
	var m := CarModel.build(car.stats, 1, _paper)
	var see := StandardMaterial3D.new()
	see.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	see.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	see.albedo_color = Color(0.55, 0.85, 1.0, 0.38)
	for node in (m.root as Node3D).find_children("*", "MeshInstance3D", true, false):
		node.material_override = see
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m.root)
	m.root.visible = false
	return m.root


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		look.read(cfg)
		_view = cfg.get_value("graphics", "view", 0)
		minimap = cfg.get_value("graphics", "map", minimap)
		bend_cards = cfg.get_value("graphics", "cards", bend_cards)
		haptics = cfg.get_value("feel", "vibration", haptics)
		jump_zoom = cfg.get_value("feel", "jump_zoom", jump_zoom)
		miles = cfg.get_value("graphics", "miles", miles)
		popups = cfg.get_value("graphics", "popups", popups)
		haptic_strength = clampf(cfg.get_value("feel", "strength", haptic_strength), 0.05, 1.0)
		_pad_way = cfg.get_value("sound", "pad_way", 0)
		_station = clampi(cfg.get_value("sound", "station", 0), 0, 2)
		for group: String in volumes:
			volumes[group] = clampf(cfg.get_value("sound", group, volumes[group]), 0.0, 1.0)
		engine_choice = cfg.get_value("sound", "engine", engine_choice)
		if not Engines.PACKS.has(engine_choice):
			engine_choice = EngineSound.BY_CAR
		car_id = cfg.get_value("player", "car", car_id)
		track_id = cfg.get_value("player", "track", track_id)
	quality = look.scenery()


func _set_graphics(to: String) -> void:
	look.graphics = to
	_relook()


## One effect, or how much scenery there is.
func _set_effect(what: String, to: Variant) -> void:
	look.change(what, to)
	_relook()


func _relook() -> void:
	_save_settings()
	_weather.wear(look)
	if quality != look.scenery():
		quality = look.scenery()
		TitleDust.few = quality == "low"
		_show_title()
	menu.settings()


## The picture settings `to`, without saving them or showing a page.
func wear(to: String) -> void:
	look.graphics = to
	quality = look.scenery()
	TitleDust.few = quality == "low"
	_weather.wear(look)


## The one offer of the full game, between a finished race and what comes next. False when it is not the time.
func _offer(then: Callable) -> bool:
	if not Unlock.offer_due():
		return false
	menu.unlock_page(func():
		menu.hide()
		then.call(), "Enjoying Paper Racers? The full game adds every car and track.")
	return true


## A free game never starts on a car or a track that has to be bought (after a refund, or the test switch).
func _free_choices() -> void:
	if not Unlock.car_open(car_id):
		car_id = Unlock.FREE_CARS[0]
		if menu:
			menu.car_id = car_id
	var id := (menu.track_id if menu else track_id).trim_suffix("~")
	var back := menu.reverse if menu else track_id.ends_with("~")
	if not Unlock.track_open(id, back):
		id = id if Unlock.track_open(id) else Unlock.FREE_TRACKS[0]
		if menu:
			menu.track_id = id
			menu.reverse = false
			menu.weather = Tracks.by_id(id).weather
			menu.night = Tracks.by_id(id).get("night", false)
			menu.dusk = Tracks.by_id(id).get("dusk", false)
		else:
			track_id = id


func _benchmark() -> void:
	_note("benchmark")
	_bench = Benchmark.new(self)
	_bench.over.connect(func(finished: bool):
		_bench.queue_free()
		_bench = null
		_show_title()
		menu.benchmark("" if finished else "Stopped early, so nothing was kept."))
	add_child(_bench)
	_bench.run()


func _set_view(to: int) -> void:
	cam.set_view(to)
	menu.view = to
	_save_settings()
	menu.settings()


## Back to how a page of the settings was when the game was new.
func _reset_page(page: String) -> void:
	if page == "sound":
		for group: String in Mixer.NORMAL:
			volumes[group] = Mixer.NORMAL[group]
			menu.volumes[group] = volumes[group]
			Mixer.turn(group, volumes[group])
		engine_choice = EngineSound.BY_CAR
		menu.engine = engine_choice
		_engine.choice = engine_choice
		_save_settings()
		menu.settings()
	elif page == "look":
		look.custom = Look.MIXES.high.duplicate()
		if not menu.paused:
			look.graphics = "high"
		cam.set_view(0)
		menu.view = 0
		popups = true
		menu.popups = true
		if scenery:
			scenery.popups = true
		_relook()


func _set_car(id: String) -> void:
	_engine.stop_show()
	car_id = id
	_save_settings()


func _set_cards(on: bool) -> void:
	bend_cards = on
	menu.bend_cards = on
	_save_settings()


func _set_map(on: bool) -> void:
	minimap = on
	_save_settings()
	menu.minimap = on
	menu.settings()


func _set_miles(on: bool) -> void:
	miles = on
	_save_settings()
	menu.miles = on
	if _hud:
		_hud.miles = on
	menu.settings()


func _set_popups(on: bool) -> void:
	popups = on
	_save_settings()
	menu.popups = on
	if scenery:
		scenery.popups = on
	menu.settings()


func _set_jump_zoom(on: bool) -> void:
	jump_zoom = on
	_save_settings()
	menu.jump_zoom = on
	cam.jump_zoom = on
	menu.settings()


## Heard at once, written down when the slider has come to rest.
func _set_volume(group: String, k: float) -> void:
	volumes[group] = k
	menu.volumes[group] = k
	Mixer.turn(group, k)
	_unsaved += 1
	var mine := _unsaved
	await get_tree().create_timer(0.7).timeout
	if mine == _unsaved:
		_save_settings()


func _try_volume(group: String) -> void:
	if group == "World":
		_sfx.play("splash", -2.0)
	elif group == "Engine":
		_engine.taste(_own_engine())


func _own_engine() -> String:
	return Engines.of(Roster.by_id(car_id)) if engine_choice == EngineSound.BY_CAR else engine_choice


func _set_engine(to: String) -> void:
	engine_choice = to
	menu.engine = to
	_engine.choice = to
	_save_settings()
	menu.settings()


## Turning it on, or letting go of the slider, gives a taste of it.
func _set_haptics(on: bool, strength: float) -> void:
	var switched := on != haptics
	haptics = on
	haptic_strength = strength
	_save_settings()
	menu.haptics = on
	menu.haptic_strength = strength
	_feel.set_strength(on, strength)
	_buzz(0.6)
	if switched:
		menu.settings()


func _save_settings() -> void:
	if _bench:
		return
	var cfg := ConfigFile.new()
	look.write(cfg)
	cfg.set_value("graphics", "view", cam.zoom)
	cfg.set_value("graphics", "map", minimap)
	cfg.set_value("graphics", "cards", bend_cards)
	cfg.set_value("feel", "vibration", haptics)
	cfg.set_value("feel", "jump_zoom", jump_zoom)
	cfg.set_value("graphics", "miles", miles)
	cfg.set_value("graphics", "popups", popups)
	cfg.set_value("feel", "strength", haptic_strength)
	cfg.set_value("sound", "pad_way", _feel.way)
	cfg.set_value("sound", "station", _station)
	cfg.set_value("sound", "engine", engine_choice)
	for group: String in volumes:
		cfg.set_value("sound", group, volumes[group])
	cfg.set_value("player", "car", car_id)
	cfg.set_value("player", "track", track_id)
	cfg.save("user://settings.cfg")


func _note(what: String) -> void:
	if _box:
		_box.note(what)


func _show_title(first := false) -> void:
	_note("title page")
	_tape = null
	_rest = false
	get_tree().paused = false
	_clear_race()
	mode = "title"
	race = Race.new()
	add_child(race)
	race.player_car = car_id
	_set_weather(track.def.weather, false, track.def.get("dusk", false))
	race.finish = _finish if look.has("car") else null
	race.setup(track, _paper, "medium", 3, Race.FIELD)
	car = race.player.car
	cam.snap(car)
	touch.visible = false
	if first:
		menu.tap_screen()
	else:
		menu.title()


func _show_pause() -> void:
	if _bench:
		_bench.stop()
		return
	if mode == "title" or menu.visible:
		return
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	menu.pause()


func _open_photo() -> void:
	_photo = PhotoMode.new(menu, cam, car, track.def.name, _sfx)
	_photo.closed.connect(_close_photo)
	menu.hand_over(_photo)
	_survey(true)
	_lenses = car.show_glass(1.0 if night or weather != "clear" else 0.0)


func _close_photo() -> void:
	car.hide_glass(_lenses)
	_photo.leave()
	_photo = null
	_survey(true)
	_weather.haze_from(RaceCamera.VIEWS[cam.zoom][2])
	menu.pause()


## What depends on where the camera is, while the race stands still for photo mode.
func _survey(all := false) -> void:
	_looked += 1
	if all or _looked % 6 == 0:
		scenery.survey(cam)
	_lights.update(0.0, race.entries, cam, track, "snow" if _weather.snowy else weather, night)
	var far := cam.position.distance_to(Vector3(car.pos.x, car.y, car.pos.y))
	_weather.haze_from(maxf(far, 30.0))
	_weather.glare(cam, 0.0 if track.in_tunnel(car.s, 3.0) else 1.0, 0.2 if not all else 5.0)
	_world.sun.directional_shadow_max_distance = clampf(far * 1.6 + 40.0, 60.0, 170.0)


## Dust, spray and sparks hang in the air while the race is paused.
func _hold_dust(still: bool) -> void:
	_held = still
	for p: CPUParticles3D in find_children("*", "CPUParticles3D", true, false):
		if still:
			p.set_meta("pace", p.speed_scale)
			p.speed_scale = 0.0
		elif p.has_meta("pace"):
			p.speed_scale = p.get_meta("pace")


func _resume() -> void:
	menu.visible = false
	touch.visible = _touch_wanted()
	get_tree().paused = false


## Knocked out, and only looking on.
func _is_out() -> bool:
	return race != null and race.player.has("out")


func _on_put_out(entry: Dictionary) -> void:
	if entry.car == car and _show:
		_sfx.play("unfold", -2.0)
	_mark_prev.erase(entry.car)
	_weather.leave(entry.car)
	_life.leave(entry.car)
	var mine: bool = entry == race.player
	_note("%s is out at %.0f s" % [entry.name, race.time])
	if menu.visible and _show == null:
		return
	_fx.burst(entry.car.position + Vector3.UP * 0.5, 9.0)
	if _show:
		return
	_sfx.play("unfold", -2.0 if mine else -8.0)
	_record = "YOU ARE OUT: %s" % _ordinal(race.position_of(entry)).to_upper() if mine else "%s IS OUT" % String(entry.name).to_upper()
	_record_until = _t + (2.4 if mine else 1.5)
	if mine:
		_buzz(1.0, haptics)
		touch.release_all()
		touch.visible = false


func _on_decided() -> void:
	if menu.visible:
		return
	_ending = 3.0
	if not _is_out():
		_record = "YOU WIN!"
		_record_until = _t + 3.0


## A knock-out race, every frame: the last seconds are counted, whoever is out watches the leader, and in the end come the results.
func _knockout(delta: float) -> void:
	if _is_out():
		_out_for += delta
		if _out_for > 2.6:
			var first: Dictionary = race.order()[0]
			_leads_for = _leads_for + delta if first.car != car else 0.0
			if _leads_for > 1.5 or not race.entries.any(func(e): return e.car == car):
				car = first.car
				cam.snap(car)
				_leads_for = 0.0
				_hud.watch(first.name)
	if menu.visible:
		return
	if _ending >= 0.0:
		_ending -= delta
		if _ending < 0.0:
			_show_results()
		return
	if _is_out() and _out_for > 2.6 and Input.is_action_just_pressed("reset"):
		_show_results()
		return
	var left := ceili(race.knock_in())
	if left != _tick and left <= 5 and left > 0 and race.time > 1.0:
		var last: bool = not _is_out() and race.position_of(race.player) == race.entries.size()
		_sfx.play("beep", -6.0 if last else -14.0)
		if last:
			_record = str(left)
			_record_until = _t + 0.8
	_tick = left


func _show_results() -> void:
	_note("you finished: results page")
	_sfx.play("fanfare", -4.0)
	touch.release_all()
	touch.visible = false
	var rows: Array = []
	var list := race.order()
	for i in list.size():
		var e: Dictionary = list[i]
		var how := _clock(e.finish) if e.finish != INF else "still racing"
		if mode == "knockout":
			how = "out at %s" % _clock(e.out) if e.has("out") else "winner" if e.finish != INF else "still racing"
		rows.append(["%d." % (i + 1), e.name, how])
	var place := race.position_of(race.player)
	var heading := "You won!" if place == 1 else "You finished %s" % _ordinal(place)
	if _tape:
		_tape.until = race.time + 5.0
	menu.can_replay = _tape != null
	var had := PaintJob.open_ones()
	if place == 1 and mode != "trial":
		PaintJob.wins += 1
		PaintJob.save_book()
	var counts := mode == "cup" and _cup.record(list.map(func(e): return e.name))
	menu.prizes = PaintJob.open_ones().filter(func(id): return not id in had)
	if mode == "cup":
		_results = menu.cup_results.bind(heading, rows, place - 1, counts)
	else:
		_results = menu.results.bind(heading, rows, place - 1)
	_results.call()
	_note("results page is up")


# --- replays ---------------------------------------------------------------------------------------------------

func _open_replay() -> void:
	if _tape == null or _tape.length() < 2.0:
		return
	_tape.until = minf(_tape.until, race.time)
	_note("replay, %.0f s" % _tape.length())
	_show = ReplayShow.new(menu, cam, _tape)
	_show.closed.connect(_close_replay)
	_show.sought.connect(_seek)
	_show.who = _tape.cars.size() - 1
	_show.stadium = _world.stadium
	_seek(-Race.COUNTDOWN)
	menu.hand_over(_show)


## Forward is quick. Back means setting it all up afresh, as nothing that was bent or knocked over can be undone.
func _seek(to: float) -> void:
	for event: Array in _tape.events:      # not into the middle of a fall: that is shown from where it starts
		if event[1] == "fell" and event[2] == _show.who and to > event[0] - 0.6 and to < event[0] + 4.0:
			to = event[0] - 0.6
			break
	if _show.race == null or to < race.time:
		var was_paused := get_tree().paused
		_new_race(_tape.kind, _tape.level, _tape.laps)
		get_tree().paused = was_paused
		_show.show_race(race)
	race.skip(_tape, to)
	_show.fresh = true
	_mark_prev.clear()
	car = _show.car()


func _close_replay() -> void:
	_show.leave()
	_show = null
	_rest = true
	for e: Dictionary in race.entries:
		e.car.vel = Vector2.ZERO
		e.car.v_long = 0.0
		e.car.throttle = 0.0
		e.car.slip = 0.0
	car = race.order()[0].car
	cam.snap(car)
	_results.call()


func _on_lap(entry: Dictionary, time: float) -> void:
	if entry == race.player and entry.finish == INF:
		_sfx.play("chime", -9.0)
	if entry.finish == INF and mode != "trial":
		_note("%s lap %d at %.0f s" % [entry.name, entry.laps, race.time])
	if mode == "trial" and entry == race.player:
		var record := time < ghost.best_time
		ghost.finish_lap(time)
		if record:
			_record = "NEW BEST  %s" % _clock(time)
			_record_until = _t + 2.5


func _on_respawn(entry: Dictionary) -> void:
	_mark_prev.erase(entry.car)
	if entry == race.player:
		cam.snap(car)


func _notification(what: int) -> void:
	# Android back button, or leaving the app, pauses.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if menu:
			if what == NOTIFICATION_WM_GO_BACK_REQUEST and menu.visible and _bench == null:
				if not menu.back():
					get_tree().quit()
				return
			_show_pause()


func _drive(dt: float) -> void:
	if race.player.driver != null:
		return
	var s := Input.get_axis("steer_left", "steer_right")
	var thr := Input.get_action_strength("accelerate")
	var brk := Input.get_action_strength("brake")
	var hb := Input.get_action_strength("handbrake")
	var hands := _feel.hands() if _by_pad else []
	if not hands.is_empty():
		s = hands[0]
		thr = hands[1]
		brk = hands[2]
		hb = hands[3]
	if touch.visible:
		thr = maxf(thr, touch.throttle)
		brk = maxf(brk, touch.brake)
		hb = maxf(hb, touch.handbrake)
		if touch.steer != 0.0:
			s = touch.steer
	# Keys and touch buttons ramp in; a stick passes straight through.
	if absf(s) > 0.0 and absf(s) < 0.98:
		_steer = s
	else:
		_steer = move_toward(_steer, s, (6.0 if absf(s) > absf(_steer) else 10.0) * dt)
	car.steer = _steer
	car.throttle = thr
	car.brake = brk
	car.handbrake = hb


func _physics_process(dt: float) -> void:
	if race == null or mode == "title" or get_tree().paused:
		return
	if _show or _rest:
		return
	if _is_out():
		pass      # nobody at the wheel
	elif race.player.finish != INF and race.player.driver == null:
		car.throttle = 0.0
		car.brake = 0.4
		car.steer = 0.0
	else:
		_drive(dt)
	for e: Dictionary in race.entries:
		e.car.remember()
	race.step(dt)
	if _tape:
		_tape.write(race)


func _process(delta: float) -> void:
	# The race is drawn for a few frames under the title picture, so its shaders are ready, then rested.
	_art_frames = _art_frames + 1 if menu.visible and menu.showing_art else 0
	get_viewport().disable_3d = _art_frames > 20
	_world.grade.offset.x = 0.0 if _art_frames <= 20 else 9999.0      # nothing there to colour
	if race == null:
		return
	if _show and Input.is_action_just_pressed("pause"):
		_show.toggle()
	elif Input.is_action_just_pressed("pause") or touch.take_menu():
		_show_pause()
	var paused := get_tree().paused
	if paused != _held:
		_hold_dust(paused)
	if _photo:
		_survey()
	if _show and paused and _show.fresh:      # another camera or another moment, standing still
		for e: Dictionary in race.entries:
			e.car.sync_visual(0.0)
		_show.aim(0.0)
		car = _show.car()
		_survey(true)
		_show.fresh = false
	if not paused:
		_t += delta
		if mode == "knockout" and not _show and not _rest:
			_knockout(delta)
		if mode != "title" and race.started() and not _is_out() and not _show and not _rest:
			if Input.is_action_just_pressed("reset") or touch.take_reset():
				race.respawn(race.player, track.safe_s(car.s))
		if _show and Input.is_action_just_pressed("zoom"):
			_show.next_view()
		elif Input.is_action_just_pressed("zoom") or touch.take_zoom():
			_hud.note(cam.turn())
			menu.view = cam.zoom
			_save_settings()
		if mode != "title" and (Input.is_action_just_pressed("radio") or touch.take_radio()):
			_hud.note(_music.turn())
			_station = _music.station
			touch.show_station((_station + 1) % 3)
			_save_settings()
		var part := Engine.get_physics_interpolation_fraction()
		if _show:
			race.play(_tape, delta)
			car = _show.car()
		for e: Dictionary in race.entries:
			if not _show:
				e.car.lend(part)
			e.car.sync_visual(delta)
		if _show:
			_show.aim(delta)
			car = _show.car()
			if _show.fresh:      # after a cut everything stands already
				scenery.survey(cam)
				_show.fresh = false
		else:
			cam.follow(car, delta)
		scenery.update(cam, delta)
		if scenery.shows:
			scenery.shows.update(delta, car, _sfx, mode == "title")
		if _world.mountain:
			_world.mountain.chased = cam.low()
			_world.mountain.update(delta, car)
		if _world.harbour:
			_world.harbour.update(delta, car, night)
			_world.harbour.breaker.update(delta, car, race.entries, _sfx, mode == "title")
		if _heaps:
			_heaps.visible = not _weather.snowy
			_heaps.update(delta, race.entries, car, _sfx, mode == "title")
		if _weather.dusk:
			_nightfall(delta)
		if _world.city:
			_world.city.update(delta, car, race.entries, _weather.dark, mode == "title")
		if _world.stadium:
			_world.stadium.update(delta, car, race, mode)
		if _world.beach:
			_world.beach.update(delta, car, mode == "title")
		_world.sun.directional_shadow_max_distance = cam.reach()
		_world.birds.sfx = _sfx
		_world.birds.update(delta, car, race.entries, mode == "title")
		if _world.meadow:
			_world.meadow.mat.set_shader_parameter("car", Vector3(car.pos.x, car.y, car.pos.y))
		if _world.place:
			_world.place.chased = cam.low()
			_world.place.update(delta, car, race.entries, _weather.dark, mode == "title")
		var underfoot := "snow" if _weather.snowy else "sand" if _world.beach and weather == "clear" else weather   # no leaves or wet shine on the mountain
		_lights.update(delta, race.entries, cam, track, underfoot, night)
		_life.update(delta, race.entries, car, cam, _lake, underfoot, night, quality)
		_update_effects(delta)
		_update_ghost()
	_weather.update(delta, race.entries, cam, car, mode == "title", paused)
	if _show:
		_weather.haze_from(maxf(cam.position.distance_to(car.position), 30.0))
		if not paused and race.time >= _tape.length():
			_show.over()
	_world.heavens.follow(cam, _world.env, track.look, _weather.dark, weather != "clear")
	_update_audio(delta)
	_update_hud()
	for e: Dictionary in race.entries:
		e.car.take_back()
	if _shot_dir != "":
		_shots(delta)


func _update_ghost() -> void:
	if mode != "trial":
		return
	var lap_time := maxf(race.time - race.player.lap_start, 0.0)
	if race.started():
		ghost.record(car, lap_time)
	_ghost_car.visible = race.started() and ghost.pose(_ghost_car, lap_time)


func _update_hud() -> void:
	_info.text = "%d fps" % Engine.get_frames_per_second()
	_hud.visible = mode != "title" and not menu.visible
	if mode == "title":
		_hud.shout("")
		return
	if _hud.visible:
		_hud.show_map = minimap
		_hud.show_cards = bend_cards
		_hud.miles = miles
		_hud.drive(car, race, mode == "trial", ghost.best_time)
	_hud.shout(str(int(ceil(-race.time))) if race.time < 0.0 else "GO!" if race.time < 0.8 else _record if _t < _record_until else "")


func _ordinal(n: int) -> String:
	return str(n) + ({1: "st", 2: "nd", 3: "rd"}.get(n, "th"))


func _clock(t: float) -> String:
	return "--" if t == INF else "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]


func _label(layer: Node, size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("#fff6e6"))
	l.add_theme_color_override("font_outline_color", Color("#2a1c12"))
	l.add_theme_constant_override("outline_size", maxi(8, size / 6))
	layer.add_child(l)
	return l


func _ui() -> void:
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hud = Hud.new()
	layer.add_child(_hud)
	_hud.show_track(track)
	_hud.skipped.connect(_show_results)
	_info = _hud.fps
	touch = TouchPad.new()
	layer.add_child(touch)
	menu = Menu.new()
	menu.look = look
	menu.view = cam.zoom
	TitleDust.few = quality == "low"
	menu.minimap = minimap
	menu.bend_cards = bend_cards
	menu.haptics = haptics
	menu.jump_zoom = jump_zoom
	menu.miles = miles
	menu.popups = popups
	menu.haptic_strength = haptic_strength
	menu.volumes = volumes.duplicate()
	menu.pad_feel = _feel
	_feel.changed.connect(func():
		if menu.visible and menu.on_page("pad"):
			menu.settings())
	menu.pad_way_changed.connect(func(to: int):
		_feel.way = to
		_feel.look()
		_save_settings()
		menu.settings())
	menu.car_id = car_id
	menu.store = _store
	_cup.load_book()
	PaintJob.load_book(_cup)
	menu.cup = _cup
	menu.track_id = track.id
	menu.reverse = track.back
	menu.weather = track.def.weather
	menu.dusk = track.def.get("dusk", false)
	menu.mat = _paper
	menu.sfx = _sfx
	layer.add_child(menu)
	menu.car_changed.connect(_set_car)
	menu.graphics_changed.connect(_set_graphics)
	menu.effect_changed.connect(_set_effect)
	menu.view_changed.connect(_set_view)
	menu.reset_page.connect(_reset_page)
	menu.map_changed.connect(_set_map)
	menu.cards_changed.connect(_set_cards)
	menu.haptics_changed.connect(_set_haptics)
	menu.volume_changed.connect(_set_volume)
	menu.volume_tried.connect(_try_volume)
	menu.engine = engine_choice
	menu.engine_changed.connect(_set_engine)
	menu.engine_tried.connect(func(pack: String): _engine.show_off(_own_engine() if pack == EngineSound.BY_CAR else pack))
	menu.haptics_tried.connect(func(what: String): _buzz({"bump": 0.15, "landing": 0.5, "crash": 1.0}[what], true))
	menu.jump_zoom_changed.connect(_set_jump_zoom)
	menu.miles_changed.connect(_set_miles)
	menu.popups_changed.connect(_set_popups)
	menu.start.connect(_start_race)
	menu.start_cup.connect(_start_cup)
	menu.resume.connect(_resume)
	menu.photo.connect(_open_photo)
	menu.replay.connect(_open_replay)
	menu.benchmark_wanted.connect(_benchmark)
	menu.restart.connect(func():
		if mode == "race" and race and race.player.finish != INF and _offer(_new_race.bind(mode, menu.level, menu.laps)):
			return
		if mode == "cup":
			_start_cup(_cup.round)
		else:
			_new_race(mode, menu.level, menu.laps))
	menu.quit_to_title.connect(func():
		if race and race.player.finish != INF and _offer(_show_title):
			return
		_show_title())
	menu.test_version.connect(func(full: bool):
		_store.set_full(full, "debug")
		_free_choices())


func _effects() -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2(1.35, 1.35)
	puff.material = Weather.puff_mat()
	_smoke = _pool(puff, SMOKE_MAX)
	_smoke_data.resize(SMOKE_MAX)
	_mark_mat = StandardMaterial3D.new()
	var mark_mat := _mark_mat
	mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark_mat.albedo_color = Color(0.05, 0.04, 0.05, 0.55)
	mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := PlaneMesh.new()
	strip.size = Vector2(0.34, 1.0)
	strip.material = mark_mat
	_marks = _pool(strip, MARK_MAX)


func _pool(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = mesh is QuadMesh       # puffs of smoke
	mm.use_custom_data = mesh is QuadMesh
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(500, 40, 500))
	add_child(node)
	return mm


func _update_effects(delta: float) -> void:
	_fx.drag(race.entries.map(func(e: Dictionary) -> Car: return e.car), cam.global_position)
	for e: Dictionary in race.entries:
		var c: Car = e.car
		var sliding := not c.airborne and c.speed() > 6.0 and (c.slip > 0.16 or c.rear_lock > 0.5) and race.started()
		var off := absf(c.lat) > Track.WIDTH * 0.5 + 0.3
		var loose := track.loose(c.s)
		var muddy := loose and not track.dirt and not off
		var dusty := (off or loose) and not track.awash(c.s) and track.paving_at(c.s) != "wash" and not c.airborne and c.speed() > 5.0 and not _weather.snowy and not e.has("rescue") and not (track.dirt and not off and weather == "rain")
		# On a dirt road everyone trails dust, thickest when sliding and thin for cars far from the player.
		var dust := 1.0 if off or not loose else (0.30 + clampf(c.slip * 2.0, 0.0, 0.7)) * (1.0 if c == car else 0.6)
		if c.damage.smoking > 0.0 and randf() < delta * (5.0 + 7.0 * c.damage.smoking):
			var grey := 0.80 - 0.18 * c.damage.smoking + randf() * 0.08      # pale wisps, a shade darker once the engine is really done for
			_puff(c.position + Vector3(c.fwd().x, 0, c.fwd().y) * c.half_len * 0.6 + Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.3, 0.3)), _airy(Color(grey, grey, grey * 1.03), 0.24 + 0.08 * c.damage.smoking), 0.8, 2.6, c)
		if not _mark_prev.has(c):
			_mark_prev[c] = [null, null]
		for w in 2:
			var side := -1.0 if w == 0 else 1.0
			var p2 := c.pos - c.fwd() * (c.half_len - 0.6) + c.right_axis() * side * c.half_wid * 0.8
			var p := Vector3(p2.x, c.level_at(p2) + 0.09, p2.y)
			if dusty and randf() < delta * (12.0 + c.speed()) * dust:
				_puff(p + Vector3(randf_range(-0.4, 0.4), 0.2, randf_range(-0.4, 0.4)), _dust(c), 0.9 if not muddy else 0.55, 1.3 if not muddy else 0.7, c)
			if not sliding or (loose and quality != "low") or (off and not _weather.snowy and quality != "low"):   # off the road wheels dig ruts instead
				_mark_prev[c][w] = null
				continue
			var prev = _mark_prev[c][w]
			if prev == null:
				_mark_prev[c][w] = p
			elif p.distance_to(prev) > 0.6:
				var d: Vector3 = p - prev
				var basis := Basis.looking_at(d.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, d.length() * 1.15))
				_marks.set_instance_transform(_mark_i, Transform3D(basis, (p + prev) * 0.5))
				_mark_i = (_mark_i + 1) % MARK_MAX
				_mark_prev[c][w] = p
			if randf() < delta * 24.0:
				if weather != "rain":
					_puff(p + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3)), _airy(Color("#eef4ff") if _weather.snowy else Color("#f4f0ea"), 0.5), 1.1, 0.9, c)
	for i in SMOKE_MAX:
		var d = _smoke_data[i]
		if d == null:
			continue
		d.age += delta
		if d.age > PUFF_LIFE:
			_smoke_data[i] = null
			_smoke.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var k: float = d.age / PUFF_LIFE
		var gone := 1.0 - (1.0 - k) * (1.0 - k)       # quick at first, then it hangs in the air
		_smoke.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.7 + gone * 2.5) * d.size), d.p + d.v * gone + Vector3.UP * (0.3 + gone * d.rise)))
		_smoke.set_instance_color(i, Color(d.c, minf(d.c.a * 1.6, 0.95) * minf(k * 10.0, 1.0) * pow(1.0 - k, 1.25)))


## A puff of dust or smoke, carried a little way along with the car that made it. None for cars too far off to be seen.
func _puff(at: Vector3, colour: Color, size: float, rise: float, by: Car = null) -> void:
	if car and Vector2(at.x, at.z).distance_squared_to(car.pos) > 100.0 * 100.0:
		return
	var v := Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
	if by:
		v += Vector3(by.vel.x, 0.0, by.vel.y) * randf_range(0.05, 0.16)
	_smoke_data[_smoke_i] = {"p": at, "age": 0.0, "c": colour, "size": size * randf_range(0.8, 1.25), "rise": rise, "v": v}
	_smoke.set_instance_custom_data(_smoke_i, Color(0, 0, randf(), 0))
	_smoke_i = (_smoke_i + 1) % SMOKE_MAX


## Pale off the gravel, browner off the grass, and dark mud in the rain.
func _dust(c: Car) -> Color:
	var gravel: bool = absf(c.lat) < Track.WIDTH * 0.5 + track.extra[0 if c.lat >= 0.0 else 1][c.ti]
	var col := Color("#cdb491") if gravel else Color("#a58a60")
	if track.look.has("dust"):
		col = track.look.dust
	elif track.dirt:
		col = Color("#e3c79c") if _world.stadium == null else Color("#cfa878")
	elif _world.beach:
		col = Color("#f0dcae")
	elif track.on_mud(c.s):
		col = Color("#6d4c30")
	if weather == "rain":
		col = Color("#5b4633")
	return _airy(col.lightened(0.15), 0.55)       # dust in the air is paler than the ground it came from


## The colour of a puff that hangs in the light: brighter than the same colour on the ground, dimmer and bluer at night.
func _airy(col: Color, thick: float) -> Color:
	var c := col.srgb_to_linear() * 1.45
	if night:
		c *= Color(0.95, 0.9, 0.85) if _world.stadium else Color(0.50, 0.60, 0.70)      # floodlights light the dust too
	return Color(c.r, c.g, c.b, thick)


func _audio() -> void:
	_engine = EngineSound.new()
	add_child(_engine)
	_engine.setup(_sfx)
	_engine.choice = engine_choice
	_engine.crackled = func():
		if mode != "title" and car:
			_lights.flame(car)
	_music = Jukebox.new()
	_music.station = _station
	touch.show_station((_station + 1) % 3)
	add_child(_music)
	_lights.popped = func(c: Car):
		if c == car and mode != "title":
			_engine.bang(-7.0)
		elif car and mode != "title":
			_sfx.play_at("pop", c.pos, car.pos, 40.0, -14.0, randf_range(0.9, 1.2))


func _update_audio(delta: float) -> void:
	var paused := get_tree().paused
	var quiet := paused or mode == "title"
	_music.play("title" if mode == "title" else track.def.theme)
	_music.duck(mode != "title" and menu.visible and not _show or _engine.showing())
	if quiet:
		_engine.hush(delta)
		_feel.hush()
	else:
		_engine.update(delta, car, track, race.entries, weather, _weather.snowy)
		if _is_out() or _show or _rest or _bench:
			_feel.hush()
		else:
			_feel.update(car, track, _weather.snowy)
	for air in _bed:
		air.loud = LoopPlayer.SILENT if quiet else float(air.get_meta("loud"))
	# Three, two, one, go.
	var left := ceili(-race.time) if race.time < 0.0 else 0
	if not quiet and left != _count:
		if left == 0 and _count == 1:
			_sfx.play("go", -5.0)
		elif left > 0 and left < 4:
			_sfx.play("beep", -5.0)
	_count = left


## Simulates a whole race without drawing, so the levels can be compared.
func _race_test(level: String) -> void:
	var r := Race.new()
	add_child(r)
	r.setup(track, _paper, level, 3, Race.FIELD, true)
	var dt := 1.0 / 120.0
	while r.time < 400.0 and r.entries.any(func(e): return e.finish == INF):
		r.step(dt)
	var best := INF
	var falls := 0
	var resets := 0
	for e: Dictionary in r.order():
		best = minf(best, e.best)
		falls += e.falls
		resets += e.resets
		print("  %-14s finish %s  best lap %s  falls %d  resets %d" % [e.name, _clock(e.finish), _clock(e.best), e.falls, e.resets])
	var unfinished: int = r.entries.filter(func(e): return e.finish == INF).size()
	print("%s: best lap %s, unfinished %d, falls %d, resets %d" % [level, _clock(best), unfinished, falls, resets])
	get_tree().quit(0 if unfinished == 0 else 1)


## Screenshot tour: title, grid, early race, later race, pause.
func _shots(delta: float) -> void:
	_shot_i += 1
	var want := {20: "title", 150: "grid", 330: "racing", 700: "later"}
	if _shot_i == 30:
		_new_race("race", _shot_level, 3)
	if want.has(_shot_i):
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, want[_shot_i]])
		print("shot ", want[_shot_i])
	if _shot_i == 701:
		_show_results()
	if _shot_i == 710:
		get_viewport().get_texture().get_image().save_png("%s/results.png" % _shot_dir)
		get_tree().quit()


func _exit_tree() -> void:
	DentJob.close()
