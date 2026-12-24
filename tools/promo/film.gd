extends SceneTree
## Films one scene of the marketing video in the real game, driven by the computer, with a camera of its own.
##
##   xvfb-run godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1920x1080 \
##       --script tools/promo/film.gd -- <scene> <folder for the pictures> [every] [from] [to]
##
## Scenes are in shots.gd. The picture is 60 frames a second whatever this machine manages. Moments between the pictures asked for are
## worked out but not drawn, so a slow-motion scene or a look at every 20th frame costs only what is saved. Slow motion must come out in
## whole steps for each picture, or every few pictures one moves twice as far: at --fixed-fps 600 any speed in tenths does.

const OUT_FPS := 60.0

var m                    # the game
var book                 # shots.gd, kept: the scenes call back into it
var shot: Dictionary
var rig: Lens
var out := ""
var every := 1
var first := 0
var last := 0
var n := 0
var at := 0.0            # seconds since the scene began, as the game's clock has it
var step := 1.0 / 60.0
var due: Array = []      # the frames of the game to keep: [frame number of the game, number of the picture]
var holding := -1        # the picture now being drawn
var kept := 0
var clock: Array = []     # the game's clock at each picture of the film
var mem := {}             # what a scene wants to remember from one picture to the next


## The game's own camera, except that a scene may put it anywhere.
class Lens extends RaceCamera:
	var film
	var wide := 90.0
	var sees_low := false

	func low() -> bool:
		return sees_low

	func sees_sky() -> bool:
		return true

	func spread() -> float:
		return wide

	func reach() -> float:
		return wide * 1.25

	func follow(who: Car, dt: float) -> void:
		var z := zoom
		super(who, dt)
		zoom = z
		film.aim(self, who, dt)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	seed(11)
	book = load("res://tools/promo/shots.gd").new()
	shot = book.scout(a[0]) if a[0].begins_with("scout_") else book.all()[a[0]]
	out = a[1]
	every = int(a[2]) if a.size() > 2 else 1
	var frames := int(round(float(shot.long) * OUT_FPS))
	first = int(a[3]) if a.size() > 3 else 0
	last = mini(int(a[4]), frames) if a.size() > 4 else frames
	Engine.max_physics_steps_per_frame = 40
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	m = load("res://scenes/main.tscn").instantiate()
	m.track_id = shot.track
	root.add_child(m)


## Which moment of the game each picture shows. `pace` is a list of [second of the film, speed of the game], joined by straight lines.
func _plan(warm: float) -> void:
	var t := warm
	var pace: Array = shot.get("pace", [[0.0, 1.0]])
	for k in range(0, last):
		if k >= first and (k - first) % every == 0:
			due.append([int(round(t / step)), k])
		clock.append(t - warm)
		var now := k / OUT_FPS
		var speed: float = pace[-1][1]
		for i in range(pace.size() - 1, 0, -1):
			if now < pace[i][0]:
				speed = lerpf(pace[i - 1][1], pace[i][1], smoothstep(0.0, 1.0, clampf((now - pace[i - 1][0]) / (pace[i][0] - pace[i - 1][0]), 0.0, 1.0)))
		t += speed / OUT_FPS


func _set_up() -> void:
	if m.track.key != shot.track:
		m.set_track(shot.track)
	m._auto = true
	m.car_id = shot.get("car", "comet")
	m._set_popups(shot.get("popups", shot.get("own", false)))
	m.menu.weather = shot.get("weather", "clear")
	m.menu.night = shot.get("night", false)
	m.menu.dusk = shot.get("dusk", false)
	if shot.get("own", false):      # as the player sees it, race screen and all
		rig = null
		m.cam.set_view(shot.get("view", 0))
	else:
		var game_cam: RaceCamera = m.cam
		rig = Lens.new()
		rig.film = self
		m.add_child(rig)
		m.cam = rig
		rig.set_view(shot.get("view", 5))
		rig.near = shot.get("near", 0.4)
		rig.wide = shot.get("wide", 90.0)
		rig.sees_low = shot.get("low", false)
		rig.jump_zoom = false
		rig.current = true
		game_cam.queue_free()
	var all_cars: Array = Roster.cars().duplicate()
	if shot.has("field"):      # just these cars: [player, rivals...]
		var some: Array = shot.field.map(func(id): return Roster.by_id(id))
		Roster._cars = some
		m.car_id = shot.field[0]
	m._new_race("race", shot.get("level", "hard"), 3)
	Roster._cars = all_cars
	m.race.time = shot.get("clock", 10.0)
	m._hud.get_parent().visible = shot.get("own", false)
	m._hud.fps.visible = false
	var i := 0
	var line: Array = shot.get("cars", [[0.0, 0.0], [9.0, 2.2], [17.0, -2.0], [27.0, 1.5], [38.0, -1.0], [50.0, 2.0], [62.0, -2.0], [75.0, 0.0]])
	var order: Array = m.race.entries.duplicate()
	order.sort_custom(func(a, b): return _place_of(a) < _place_of(b))
	for e: Dictionary in order:
		e.car.frozen = false
		var spot: Array = line[i] if i < line.size() else [-200.0 - i * 9.0, 0.0]
		e.car.place(fposmod(float(shot.s) + spot[0], m.track.length), spot[1])
		e.car.vel = e.car.fwd() * float(shot.get("speed", 18.0))
		i += 1
	if not shot.get("popups", shot.get("own", false)):
		_stand_all()
	if shot.has("begin"):
		shot.begin.call(self)
	m.cam.snap(m.car)


## The player's car comes first, then the rivals as the scene lists them.
func _place_of(e: Dictionary) -> int:
	if e == m.race.player:
		return -1
	var id: String = e.car.stats.get("id", "")
	var field: Array = shot.get("field", [])
	return field.find(id) if id in field else m.race.entries.find(e) + 100


## Everything on the level stands, however far off: this camera looks along the land, not down at it.
func _stand_all() -> void:
	var sc = m.scenery
	for piece: Dictionary in sc._pieces:
		if not piece.up:
			sc._fold(piece, true, 0.0)
			sc._up.append(piece)
	sc._since = -1.0e9


func aim(cam: Lens, who: Car, dt: float) -> void:
	shot.cam.call(self, cam, who, film_time(at), dt)


## Seconds of film gone by when the game's clock says `t`: not the same thing in slow motion.
func film_time(t: float) -> float:
	var k := clock.bsearch(t)
	if k <= 0:
		return 0.0
	if k >= clock.size():
		return clock.size() / OUT_FPS
	return (k - 1 + (t - clock[k - 1]) / maxf(clock[k] - clock[k - 1], 0.0001)) / OUT_FPS


func _process(d: float) -> bool:
	n += 1
	if n < 3:
		return false
	if n == 3:
		step = d
		_plan(shot.get("warm", 1.5))
		_set_up()
		n = 1000
		return false
	var frame := n - 1000
	if holding >= 0:
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [out, holding], 0.97)
		kept += 1
		holding = -1
		if due.is_empty():
			print("FILM %s: %d pictures" % [shot.track, kept])
			return true
	at = frame * step - float(shot.get("warm", 1.5))
	var draw := false
	if not due.is_empty() and due[0][0] <= frame:
		holding = due.pop_front()[1]
		draw = true
		while not due.is_empty() and due[0][0] <= frame:      # slower than the game was run for: the same moment again
			due.pop_front()
	if shot.has("tick"):
		shot.tick.call(self, at)
	RenderingServer.render_loop_enabled = draw or frame < 3
	return false


# ---- what scenes are described with ----

## A point `lat` metres to the side of the middle of the road and `up` above it.
## The track knows itself in half metres; a camera that glides needs what lies between.
func spot(s: float, lat: float, up: float) -> Vector3:
	var long: float = m.track.length
	var a := floorf(s * 2.0) * 0.5
	var k := (s - a) * 2.0
	var p: Vector2 = (m.track.pos_at(fposmod(a, long), lat) as Vector2).lerp(m.track.pos_at(fposmod(a + 0.5, long), lat), k)
	return Vector3(p.x, lerpf(m.track.height(fposmod(a, long)), m.track.height(fposmod(a + 0.5, long)), k) + up, p.y)


func where(c: Car, up := 0.8) -> Vector3:
	return Vector3(c.pos.x, c.y + up, c.pos.y)


func rival(k: int) -> Car:
	return m.race.entries[k].car


static func ease_in_out(t: float, a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - a) / (b - a), 0.0, 1.0))
