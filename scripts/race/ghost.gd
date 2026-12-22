class_name Ghost
extends RefCounted
## Time trial: records the current lap and replays the best one as a see-through car. Kept on disk.

const RATE := 1.0 / 30.0

var best_time := INF
var best: Array = []          # [x, y, z, heading] every RATE seconds
var _now: Array = []
var _path := ""


## Each car keeps its own best lap on each track.
func load_best(track_id: String, car_id: String) -> void:
	_path = "user://timetrial_%s_%s.dat" % [{"lake": "lake4", "pass": "pass1"}.get(track_id, track_id), car_id]
	best_time = INF
	best = []
	_now = []
	if not FileAccess.file_exists(_path):
		return
	var f := FileAccess.open(_path, FileAccess.READ)
	var data = f.get_var()
	if data is Dictionary:
		best_time = data.time
		best = data.frames


func record(car: Car, lap_time: float) -> void:
	while _now.size() * RATE <= lap_time:
		_now.append([car.position.x, car.position.y, car.position.z, car.h])


func finish_lap(time: float) -> void:
	if time < best_time:
		best_time = time
		best = _now
		var f := FileAccess.open(_path, FileAccess.WRITE)
		if f:
			f.store_var({"time": best_time, "frames": best})
	_now = []


func restart() -> void:
	_now = []


## Places `node` where the best lap was at this point in the lap. False if there is nothing to show.
func pose(node: Node3D, lap_time: float) -> bool:
	if best.size() < 2:
		return false
	var x := lap_time / RATE
	var i := int(x)
	if i >= best.size() - 1:
		return false
	var a: Array = best[i]
	var b: Array = best[i + 1]
	var k := x - i
	node.position = Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), k)
	node.rotation.y = lerp_angle(a[3], b[3], k)
	return true
