class_name Jukebox
extends Node
## The car radio: one tune for the menus and two for each level, one on each station, or none. Each goes round for ever:
## when it reaches its end it goes back to the bar in LOOP (seconds), which was picked to sound like the bar that would
## have come next.

const LOOP := {
	"airfield": 4.3445, "airfield_b": 17.9354, "aurora_b": 9.8832, "beach": 12.9852, "beach_b": 22.4032,
	"blossom": 13.7838, "blossom_b": 18.2832, "canyon": 28.4849, "canyon_b": 27.2605, "city": 19.8694,
	"city_b": 6.0632, "desk": 15.4048, "desk_b": 4.6032, "fair": 9.4651, "fair_b": 23.0771, "forest": 25.3032,
	"forest_b": 7.6242, "greek": 18.8057, "greek_b": 20.2232, "harbour": 8.4499, "harbour_b": 4.2632,
	"hill": 7.2658, "hill_b": 28.3632, "jungle": 10.5847, "jungle_b": 6.0832, "lake": 18.3877, "lake_b": 18.7232,
	"lakes": 20.6847, "lakes_b": 20.3432, "mountain": 11.1651, "mountain_b": 3.8632, "mud": 17.1726,
	"mud_b": 24.6348, "polar": 26.1432, "polar_b": 4.3632, "pyramid": 6.0032, "pyramid_b": 15.5490,
	"quarry": 27.8232, "quarry_b": 4.8832, "safari": 3.9232, "safari_b": 28.3632, "stadium": 22.1247,
	"stadium_b": 4.8232, "title": 12.2847, "turbine": 23.5432, "turbine_b": 20.7202, "venice": 7.4032, "venice_b": 31.5855, "volcano": 31.2397,
	"volcano_b": 25.9432, "west": 26.5232, "west_b": 26.3432,
}
const SHARED := {"aurora": "mountain"}      # levels that borrow another's tune on the first station
const OFF := 2
const TITLES := {      # what each tune is called on the radio
	"lake": "Golden Leaves", "lake_b": "Boathouse Radio", "mountain": "Sleigh Bell Express", "mountain_b": "Fresh Powder",
	"canyon": "Dust Devil", "canyon_b": "Hot Asphalt", "forest": "Owl Hours", "forest_b": "Agent Pine",
	"harbour": "Haul Away", "harbour_b": "Black Sails", "city": "Paper Neon", "city_b": "Midnight Run",
	"stadium": "Floodlights", "stadium_b": "Drumline", "beach": "Pier Pressure", "beach_b": "Steel Sunshine",
	"hill": "Over the Tops", "hill_b": "Flat Out in Fourth", "greek": "Harbour Dance", "greek_b": "White Walls",
	"lakes": "Café Musette", "lakes_b": "Riviera Touch", "mud": "Bog Stomp", "mud_b": "Bar Room Boogie",
	"jungle": "Canopy", "jungle_b": "River Trucks", "volcano": "Pressure", "volcano_b": "Molten",
	"venice": "Gondola Allegro", "venice_b": "Tarantella Turbo", "west": "High Noon Handbrake", "west_b": "Saloon Stomp",
	"safari": "Savannah Swing", "safari_b": "Waterhole", "polar": "Thin Ice", "polar_b": "Penguin Shuffle",
	"pyramid": "Sphinx Nose Dive", "pyramid_b": "Sandstorm Surf", "turbine": "Full Steam", "turbine_b": "Works Band Boogie",
	"blossom": "Petal Storm", "blossom_b": "Spring Tuning", "fair": "Round and Round", "fair_b": "Brass Carousel",
	"quarry": "Hammer and Chain", "quarry_b": "Acid Digger", "airfield": "Sonic Eighty", "airfield_b": "Squadron Swing",
	"desk": "Paperclip Parade", "desk_b": "Rubber Band", "aurora_b": "Green Fire",
}
const LOUD := -3.0

var station := 0         # 0, 1 or OFF
var _level := ""
var _now: LoopPlayer
var _name := ""
var _old: Array[LoopPlayer] = []
var _want := LOUD
var _wait := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Change the tune. The old one fades while the new one is read in, so the picture does not stop for it.
func play(level: String) -> void:
	_level = level
	var name: String = SHARED.get(level, level)
	if level != "title" and station > 0:
		name = level + "_b" if station == 1 else ""
	if name == _name or name != "" and not LOOP.has(name):
		return
	_name = name
	if _now:
		_old.append(_now)
		_now = null
	_wait = ""
	if name != "":
		_wait = "res://audio/music/%s.ogg" % name
		ResourceLoader.load_threaded_request(_wait)


## On to the next station. Gives back what to call it.
func turn() -> String:
	station = (station + 1) % 3
	play(_level)
	return "Radio off" if station == OFF else "Radio %d: %s" % [station + 1, TITLES.get(_name, "")]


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
