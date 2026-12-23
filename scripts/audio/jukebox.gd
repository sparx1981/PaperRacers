class_name Jukebox
extends Node
## One tune for the menus and one for each level. Each goes round for ever: when it reaches its end it goes back to
## the bar in LOOP (seconds), which was picked to sound like the bar that would have come next.

const LOOP := {
	"airfield": 4.3476, "beach": 7.1832, "blossom": 28.1869, "canyon": 11.9632, "city": 19.3232, "desk": 11.0232, "fair": 6.1832,
	"forest": 25.3032, "greek": 12.0432, "harbour": 26.7632, "hill": 7.9432, "jungle": 6.6432, "lake": 4.8707, "lakes": 6.5032, "mountain": 3.7432, "mud":
	32.8557, "quarry": 27.8232, "stadium": 22.2232, "title": 12.1632, "volcano": 32.9751,
}
const SHARED := {"aurora": "mountain"}      # levels that borrow another's tune
const LOUD := -3.0

var _now: LoopPlayer
var _name := ""
var _old: Array[LoopPlayer] = []
var _want := LOUD
var _wait := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Change the tune. The old one fades while the new one is read in, so the picture does not stop for it.
func play(name: String) -> void:
	name = SHARED.get(name, name)
	if name == _name or not LOOP.has(name):
		return
	_name = name
	if _now:
		_old.append(_now)
		_now = null
	_wait = "res://audio/music/%s.ogg" % name
	ResourceLoader.load_threaded_request(_wait)


## Quieter behind the pause page and the results.
func duck(on: bool) -> void:
	_want = LOUD - 11.0 if on else LOUD


func _process(delta: float) -> void:
	if _wait != "":
		var state := ResourceLoader.load_threaded_get_status(_wait)
		if state != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if state == ResourceLoader.THREAD_LOAD_LOADED:
				var tune: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(_wait)
				tune.loop = true
				tune.loop_offset = LOOP[_name]
				_now = LoopPlayer.new(tune, &"Music")
				add_child(_now)
				_now.loud = LOUD - 14.0
				_now.play()
			_wait = ""
	if _now:
		_now.loud = move_toward(_now.loud, _want, delta * 16.0)
	for p in _old.duplicate():
		p.loud = move_toward(p.loud, -60.0, delta * 45.0)
		if p.loud <= -59.0:
			_old.erase(p)
			p.queue_free()
