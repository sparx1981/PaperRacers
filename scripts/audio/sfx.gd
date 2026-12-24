class_name Sfx
extends Node
## Short sounds: crashes, landings, splashes, bangs, buttons. All were made for this game with ElevenLabs, see
## audio/ATTRIBUTION.md. A sound with several takes (impact.ogg, impact2.ogg...) picks one at random each time.

const HITS := {"impact": 3, "land": 2, "tyres": 2, "crunch": 3, "click": 1, "unfold": 1, "splash": 2, "puddle": 2, "firework": 2, "boom": 1,
	"whoosh": 2, "rustle": 2, "thunder": 2, "beep": 1, "go": 1, "chime": 1, "fanfare": 1, "turbo": 1, "pop": 2, "eruption": 2, "rockfall": 2,
	"ship_horn": 1, "whistle": 1, "wave": 2, "flock": 2, "avalanche": 1, "jet": 1, "timber": 1, "fence": 1, "shift": 2, "bang": 3, "shutter": 1, "collapse": 1}
const ENGINE := ["turbo", "pop", "shift", "bang"]      # these go up and down with the engine

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Mixer.open()
	for id: String in HITS:
		var takes: Array[AudioStream] = []
		for k in int(HITS[id]):
			takes.append(load("res://audio/hits/%s%s.ogg" % [id, "" if k == 0 else str(k + 1)]))
		_streams[id] = takes
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func has(id: String) -> bool:
	return _streams.has(id)


func play(id: String, db := 0.0, pitch := 1.0) -> void:
	if db < -45.0:
		return
	# The first one that has finished, or else the one started longest ago.
	var p := _players[_next]
	for k in _players.size():
		var q := _players[(_next + k) % _players.size()]
		if not q.playing:
			p = q
			break
	_next = (_players.find(p) + 1) % _players.size()
	p.stop()      # so that nothing is playing when its volume changes: see LoopPlayer
	var takes: Array = _streams[id]
	p.stream = takes[_rng.randi() % takes.size()]
	p.bus = &"Engine" if id in ENGINE else &"World"
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## The same, but fainter the further off it is: nothing at all beyond `reach`.
func play_at(id: String, from: Vector2, ear: Vector2, reach: float, db := 0.0, pitch := 1.0) -> void:
	var k := 1.0 - from.distance_to(ear) / reach
	if k > 0.0:
		play(id, db + lerpf(-30.0, 0.0, sqrt(k)), pitch)


## A hit of strength k (0 to 1). `on` is what was hit: "metal", "card" or "tyre".
func impact(k: float, on := "metal") -> void:
	var db := linear_to_db(clampf(k, 0.15, 1.0))
	if on == "tyre":
		play("tyres", db - 1.0, _rng.randf_range(0.85, 1.1))
		return
	if on == "wood":
		play("fence", db, _rng.randf_range(0.82, 1.2))
		return
	play("impact", db - (3.0 if on == "metal" else 9.0), _rng.randf_range(0.88, 1.08) - k * 0.08)
	if on == "card":
		play("crunch", db - 2.0, _rng.randf_range(0.8, 1.15))


func land(k: float) -> void:
	play("land", linear_to_db(clampf(k, 0.2, 1.0)) - 1.0, _rng.randf_range(0.85, 1.0))


## A sound that goes round and round, for a LoopPlayer.
static func loop(name: String) -> AudioStream:
	var path := "res://audio/loops/%s.ogg" % name
	if ResourceLoader.exists(path):
		var s: AudioStreamOggVorbis = load(path)
		s.loop = true
		return s
	var w: AudioStreamWAV = load("res://audio/loops/%s.wav" % name)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = roundi(w.get_length() * w.mix_rate) - 1     # the mixer reads one sample on
	return w
