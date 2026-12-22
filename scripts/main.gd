extends Node3D
## Step 1 test drive: one circuit, one car, laps and times. Command-line (after --):
##   --auto         the car drives itself        --shots=DIR  save screenshots and quit
##   --laps-test    drive two laps flat out in the simulation, print the times and quit

const SMOKE_MAX := 160
const MARK_MAX := 1400

var track := Track.new()
var car: Car
var cam: RaceCamera
var scenery: Scenery
var touch: TouchPad
var auto := false
var lap_time := 0.0
var best := INF
var last := INF
var lap := 0
var _hud: Label
var _info: Label
var _steer := 0.0
var _smoke: MultiMesh
var _smoke_data: Array = []
var _smoke_i := 0
var _marks: MultiMesh
var _mark_i := 0
var _mark_prev: Array = [null, null]
var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _shot_dir := ""
var _t := 0.0
var _shot_i := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	auto = args.has("--auto") or args.has("--laps-test")
	for a in args:
		if a.begins_with("--shots="):
			_shot_dir = a.trim_prefix("--shots=")
			auto = true
	_inputs()
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://shaders/paper.gdshader")
	paper.set_shader_parameter("leak", Color("#a0602c"))
	var world := World.new()
	add_child(world)
	world.build(track, paper)
	scenery = Scenery.new()
	add_child(scenery)
	scenery.build(track, paper, 5.2)
	car = Car.new()
	add_child(car)
	var stats: Dictionary = Roster.cars().filter(func(c): return c.id == "comet")[0].duplicate()
	stats["drive"] = "rwd"
	stats["top"] = 0.95
	car.setup(stats, track, paper)
	car.fell.connect(func(): _respawn(Track.JUMP_LIP + Track.JUMP_GAP + 4.0))
	car.landed.connect(func(v): if v > 3.0: Input.vibrate_handheld(40))
	car.scraped.connect(func(v): if v > 6.0: Input.vibrate_handheld(25))
	cam = RaceCamera.new()
	add_child(cam)
	cam.current = true
	cam.snap(car)
	_effects()
	_ui()
	_audio()
	if args.has("--laps-test"):
		_laps_test()


func _inputs() -> void:
	var keys := {"accelerate": [KEY_W, KEY_UP], "brake": [KEY_S, KEY_DOWN], "steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT], "handbrake": [KEY_SPACE], "reset": [KEY_R], "zoom": [KEY_Z]}
	for name in keys:
		InputMap.add_action(name, 0.15)
		for k in keys[name]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(name, e)
	var pad := {"accelerate": JOY_BUTTON_A, "brake": JOY_BUTTON_X, "handbrake": JOY_BUTTON_B, "reset": JOY_BUTTON_Y, "zoom": JOY_BUTTON_BACK}
	for name in pad:
		var e := InputEventJoypadButton.new()
		e.button_index = pad[name]
		InputMap.action_add_event(name, e)
	for m in [["accelerate", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["brake", JOY_AXIS_TRIGGER_LEFT, 1.0], ["steer_left", JOY_AXIS_LEFT_X, -1.0], ["steer_right", JOY_AXIS_LEFT_X, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = m[1]
		e.axis_value = m[2]
		InputMap.action_add_event(m[0], e)


func _respawn(at_s: float) -> void:
	car.place(at_s)
	cam.snap(car)
	_mark_prev = [null, null]


func _drive(dt: float) -> void:
	if auto:
		autopilot(car)
		return
	var s := Input.get_axis("steer_left", "steer_right")
	var thr := Input.get_action_strength("accelerate")
	var brk := Input.get_action_strength("brake")
	var hb := Input.get_action_strength("handbrake")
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


## A simple driver used for testing: aim ahead along the road, slow for the sharpest bend coming up.
func autopilot(c: Car) -> void:
	var sp := c.speed()
	var aim := track.pos_at(c.s + 5.0 + sp * 0.28) - c.pos
	var err := wrapf(atan2(aim.x, aim.y) - c.h, -PI, PI)
	c.steer = clampf(-err * 2.6, -1.0, 1.0)
	var target := c.top_speed()
	for d in range(2, 45, 3):
		var k := absf(track.curvature(track.index_at(c.s + d)))
		if k > 0.01:
			target = minf(target, sqrt(9.5 / k + 2.0 * 12.0 * maxf(d - 6.0, 0.0)))
	# Full speed up to the jump.
	var to_lip := wrapf(Track.JUMP_LIP - c.s, -track.length * 0.5, track.length * 0.5)
	if to_lip > -16.0 and to_lip < 45.0:
		target = maxf(target, 26.0)
	c.throttle = 1.0 if sp < target else 0.0
	c.brake = clampf((sp - target - 1.0) / 4.0, 0.0, 1.0)
	c.handbrake = 0.0


func _physics_process(dt: float) -> void:
	_drive(dt)
	car.step(dt)
	lap_time += dt
	_check_lap()


func _check_lap() -> void:
	if car.progress >= track.length:
		car.progress -= track.length
		if lap > 0 or lap_time > 10.0:
			last = lap_time
			best = minf(best, lap_time)
			lap += 1
			lap_time = 0.0


func _process(delta: float) -> void:
	_t += delta
	if Input.is_action_just_pressed("reset") or touch.take_reset():
		_respawn(car.s if not track.in_gap(car.s) else Track.START_S)
	if Input.is_action_just_pressed("zoom") or touch.take_zoom():
		cam.zoom = (cam.zoom + 1) % RaceCamera.DISTANCES.size()
	car.sync_visual(delta)
	cam.follow(car, delta)
	scenery.update(cam.focus, 36.0 + cam.zoom * 12.0, delta)
	_update_effects(delta)
	_update_audio()
	_hud.text = "%s\nLap %d    Best %s    Last %s\n%d km/h" % [_clock(lap_time), lap + 1, _clock(best), _clock(last), roundi(car.speed() * Car.PACE * Car.DISPLAY_KPH)]
	_info.text = "%d fps   %d scenery pieces" % [Engine.get_frames_per_second(), scenery.total]
	if _shot_dir != "":
		_shots()


func _clock(t: float) -> String:
	return "--" if t == INF else "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]


func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(24, 16)
	_info = Label.new()
	_info.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_info.position = Vector2(540, 16)
	for l: Label in [_hud, _info]:
		l.add_theme_font_size_override("font_size", 28 if l == _hud else 20)
		l.add_theme_color_override("font_color", Color("#fff6e6"))
		l.add_theme_color_override("font_outline_color", Color("#2a1c12"))
		l.add_theme_constant_override("outline_size", 8)
		layer.add_child(l)
	touch = TouchPad.new()
	layer.add_child(touch)
	touch.visible = DisplayServer.is_touchscreen_available()


func _effects() -> void:
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.vertex_color_use_as_albedo = true
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 7
	puff.rings = 3
	puff.material = smoke_mat
	_smoke = _pool(puff, SMOKE_MAX)
	_smoke_data.resize(SMOKE_MAX)
	var mark_mat := StandardMaterial3D.new()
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
	mm.use_colors = mesh is SphereMesh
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
	var sliding := not car.airborne and car.speed() > 6.0 and (car.slip > 0.16 or car.rear_lock > 0.5)
	for w in 2:
		var side := -1.0 if w == 0 else 1.0
		var p2 := car.pos - car.fwd() * (car.half_len - 0.6) + car.right_axis() * side * car.half_wid * 0.8
		var p := Vector3(p2.x, car.y + 0.09, p2.y)
		if sliding:
			var prev = _mark_prev[w]
			if prev == null:
				_mark_prev[w] = p
			elif p.distance_to(prev) > 0.6:
				var d: Vector3 = p - prev
				var basis := Basis.looking_at(d.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, d.length() * 1.15))
				_marks.set_instance_transform(_mark_i, Transform3D(basis, (p + prev) * 0.5))
				_mark_i = (_mark_i + 1) % MARK_MAX
				_mark_prev[w] = p
			if randf() < delta * 22.0:
				_smoke_data[_smoke_i] = {"p": p + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3)), "age": 0.0}
				_smoke_i = (_smoke_i + 1) % SMOKE_MAX
		else:
			_mark_prev[w] = null
	for i in SMOKE_MAX:
		var d = _smoke_data[i]
		if d == null:
			continue
		d.age += delta
		if d.age > 1.3:
			_smoke_data[i] = null
			_smoke.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var k: float = d.age / 1.3
		_smoke.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.6 + k * 2.2)), d.p + Vector3.UP * k * 0.8))
		_smoke.set_instance_color(i, Color(0.93, 0.91, 0.88, 0.5 * (1.0 - k)))


func _loop(path: String) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = load(path)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var bytes := (2 if stream.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if stream.stereo else 1)
	stream.loop_end = stream.data.size() / bytes
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p


func _audio() -> void:
	_engine = _loop("res://audio/compact_power_2.wav")
	_skid = _loop("res://audio/gravel_scrub.wav")


func _update_audio() -> void:
	# Pitch rises through five gears.
	var frac := clampf(car.speed() / car.top_speed(), 0.0, 1.0) * 5.0
	var in_gear := frac - floorf(minf(frac, 4.999))
	_engine.pitch_scale = 0.6 + in_gear * 0.55 + frac * 0.07
	_engine.volume_db = linear_to_db(0.22 + car.throttle * 0.25)
	var skid := clampf((car.slip - 0.12) * 2.5, 0.0, 1.0) * (0.0 if car.airborne else 1.0)
	_skid.volume_db = linear_to_db(maxf(skid * 0.5, 0.001))


## Runs the physics without drawing, to check the autopilot can lap and how long a lap takes.
func _laps_test() -> void:
	var dt := 1.0 / 120.0
	var t := 0.0
	var falls := [0]
	car.fell.connect(func(): falls[0] += 1)
	var air := 0
	var top := 0.0
	while lap < 2 and t < 240.0:
		autopilot(car)
		car.step(dt)
		lap_time += dt
		_check_lap()
		t += dt
		air += 1 if car.airborne else 0
		top = maxf(top, car.speed())
	print("length %.0f m, laps %d, best %s, top %.1f m/s, airborne %.2f s, falls %d" % [track.length, lap, _clock(best), top, air * dt, falls[0]])
	get_tree().quit(0 if lap >= 2 and falls[0] == 0 else 1)


func _shots() -> void:
	var times := [1.0, 3.6, 4.4, 9.0, 16.0, 27.0]
	if _shot_i < times.size() and _t >= times[_shot_i]:
		get_viewport().get_texture().get_image().save_png("%s/shot%d.png" % [_shot_dir, _shot_i])
		print("shot %d at s=%.0f fps=%d" % [_shot_i, car.s, Engine.get_frames_per_second()])
		_shot_i += 1
		if _shot_i == times.size():
			get_tree().quit()
