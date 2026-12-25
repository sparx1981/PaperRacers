class_name PanelCut
extends MeshInstance3D
## A door, a bonnet or a boot lid that has sprung open: cut out of the dented bodywork along its panel gaps, hung on its
## hinge and swinging with the wind, the bumps and the bends. From Paper Rally's scripts/car/panel_cut.gd. The cutting itself
## is done in dent_job.gd, away from the frame.

const Coach := preload("res://scripts/car/coachwork.gd")


## Where the cut goes, and nothing that belongs to the scene, so the other thread may have it.
class Seam:
	var bounds: AABB
	var pivot: Vector3
	var axis: Vector3
	var outward := Vector3.UP
	var rear_edge: Vector3        # of a door's window: the glass behind this stays on the car
	var rear_normal := Vector3.ZERO


var seam := Seam.new()
var zone := ""
var limit := 0.0             # degrees
var twist := 0.0
var bare := true             # it has still to be cut out and furnished
var side_glass: MeshInstance3D
var _rate := 0.0
var _angle := 0.0
var _clock := 0.0


## False if a car of this shape has nothing there to open.
func configure(style: String, where: String, p: Dictionary) -> bool:
	if CarModel.has_open_wheels(style) or not CarModel.STYLES.has(style):
		return false
	zone = where
	var end: float = p.L * 0.5
	var top: float = p.ride + p.low
	var w: float = p.W * 0.5
	if zone in ["left", "right"]:
		var opening: float = end - 0.875 - p.wr
		var side := 1.0 if zone == "right" else -1.0
		var front := minf(opening - 0.055, p.cab_f)
		var rear := maxf(-opening + 0.048, (p.cab_f + p.cab_r) * 0.5 - 0.326)
		seam.outward = Vector3.RIGHT * side
		seam.pivot = Vector3(side * w, top, front)
		seam.axis = -side * Vector3.UP
		limit = 46.0
		seam.bounds = AABB(Vector3(w - 0.19 if side > 0 else -w - 0.09, p.ride + 0.113, rear), Vector3(0.28, p.low - 0.143, front - rear))
		var edges := _window(seam, style, p)
		seam.rear_edge = edges[0]
		seam.rear_normal = (edges[3] - edges[0]).cross(Vector3.LEFT).normalized()
	elif zone == "front":
		var pod: bool = p.get("pod", false) and style != "truck"      # stop before a fixed light bar and its feet
		var lip := end - (0.515 if pod else 0.262)
		var start := maxf(p.cab_f + 0.04, minf(end - p.bon + 0.035, lip - 0.48))
		seam.pivot = Vector3(0, top, start)
		seam.axis = Vector3.LEFT
		limit = 26.0 if lip - start < 0.45 else 19.0
		seam.bounds = AABB(Vector3(-w * 0.54, top - 0.23, start), Vector3(w * 1.08, 0.40, lip - start))
	elif zone == "rear" and style != "truck" and p.deck >= 0.30:
		var start: float = p.cab_r - (0.16 if style == "stratos" else 0.04)
		seam.pivot = Vector3(0, top, start)
		seam.axis = Vector3.RIGHT
		limit = 52.0
		if p.wing not in ["none", "roof", "boot"]:
			limit = 14.0 if p.wing == "ducktail" else 28.0      # it has to clear the wing
		seam.bounds = AABB(Vector3(-w * 0.56, top - 0.26, -end + 0.13), Vector3(w * 1.12, 0.33, start + end - 0.13))
	else:
		return false
	_angle = limit * 0.24
	_rate = limit * 4.0
	return true


## The door's part of the side window, as [rear foot, front foot, front top, rear top].
static func _window(seam: Seam, style: String, p: Dictionary) -> Array[Vector3]:
	var sill: float = p.ride + p.low - 0.01
	var roof: float = p.ride + p.low + p.cab_h
	var w: float = p.W * 0.42
	var upper: float = w * Coach.SECTIONS.get(style, Vector3(0.85, 0.075, 0.06)).x
	var front := Vector3(0, sill, p.cab_f) + seam.outward * w
	var rear := Vector3(0, sill, p.cab_r) + seam.outward * w
	var header := Vector3(0, roof, p.cab_f - p.rake) + seam.outward * upper
	var rail := Vector3(0, roof, p.cab_r + p.back) + seam.outward * upper
	var share := 0.5
	if style in ["estate", "suv", "integrale"]:
		share = 2.0 / 3.0
	elif style in ["classic", "stratos", "groups", "truck"]:
		share = clampf(inverse_lerp(rear.z, front.z, seam.bounds.position.z), 0.0, 0.65)
	return [rear.lerp(front, share), front, header, rail.lerp(header, share)]


## Struck again: it flies open.
func kick() -> void:
	_rate = limit * 4.0


func rattle(dt: float, speed: float, shock: float, sideways: float) -> void:
	_clock = fmod(_clock + dt, TAU * 100.0)
	var air := smoothstep(2.0, 38.0, speed)
	var pull := -0.047 * sideways * seam.outward.x if seam.outward.x != 0.0 else 0.43 * air
	var rest := 0.31 + pull - 0.19 * air * absf(seam.outward.x)
	var flutter := (0.07 * air + 0.19 * clampf(shock * 0.21, 0.0, 1.0)) * sin(_clock * 14.0)
	var target := limit * clampf(rest + flutter, 0.045, 0.97)
	var left := minf(dt, 0.1)
	while left > 0.0:
		var step := minf(left, 0.012)
		_rate += ((target - _angle) * 62.0 - _rate * 5.0) * step
		_angle += _rate * step
		if _angle > limit or _angle < 0.6:
			_angle = clampf(_angle, 0.6, limit)
			_rate *= -0.28
		left -= step
	var turn := Basis(seam.axis, deg_to_rad(_angle))
	var rise := Vector3.ZERO
	if seam.outward.x != 0.0:      # a door sags at its latch
		turn = Basis(Vector3.LEFT, 0.018) * turn
	else:      # a lid sits crooked, without its other corner going through the bay
		turn = Basis(Vector3.BACK, twist) * turn
		rise.y = absf(twist) * seam.bounds.size.x * 0.5
	transform = Transform3D(turn, seam.pivot - turn * seam.pivot + rise)


## What is seen once it is open, as [cards, glass or null]: a door brings its window frame, glass and lining; under a lid there
## is a bay with something in it. Touches nothing of the scene: it is called on the other thread.
static func insides(seam: Seam, zone: String, car: Dictionary, p: Dictionary) -> Array:
	var trim := PaperKit.Builder.new(17)
	if seam.outward.x == 0.0:
		_bay(trim, seam, zone, car)
		return [trim, null]
	var w := _window(seam, car.style, p)
	var lip := seam.outward * 0.009
	var pane := PaperKit.Builder.new(18)
	var corners: Array[Vector3] = [w[0] + lip, w[1] + lip, w[2] + lip, w[3] + lip]
	Coach.window(trim, pane, corners, seam.outward, car.body, Vector2(0.036, 0.056))
	var left := Vector3(seam.outward.x * (p.W * 0.5 + 0.006), p.ride + p.low - 0.035, seam.bounds.position.z)
	var right := Vector3(left.x, left.y, seam.pivot.z)
	Coach.panel(trim, left, right, w[1] + lip, w[0] + lip, Vector3.UP, car.body)
	Coach.panel(trim, left, w[0] + lip, w[0] - seam.outward * 0.035, left - seam.outward * 0.04, Vector3.FORWARD, Color("#211f20"))
	# The door card: a dark pad, an arm rest, a pull strap and the window winder.
	var pad := Vector3(seam.pivot.x, left.y - seam.bounds.size.y * 0.5, (left.z + right.z) * 0.5) - seam.outward * 0.104
	var I := Transform3D.IDENTITY
	var deep := seam.bounds.size
	trim.box(pad - seam.outward * 0.02, Vector3(0.012, deep.y * 0.91, deep.z * 0.93), I, Color("#262327"))
	trim.box(pad - seam.outward * 0.024 + Vector3.UP * 0.045, Vector3(0.035, 0.041, deep.z * 0.56), I, Color("#493f36"))
	trim.box(pad - seam.outward * 0.03 + Vector3(0, deep.y * 0.28, -deep.z * 0.30), Vector3(0.018, 0.025, 0.15), I, car.accent)
	trim.box(pad - seam.outward * 0.03 + Vector3(0, -deep.y * 0.12, deep.z * 0.25), Vector3(0.022, 0.018, 0.09), I, Color("#99988f"))
	trim.box(pad - seam.outward * 0.028 + Vector3(0, -deep.y * 0.36, 0), Vector3(0.03, 0.05, deep.z * 0.7), I, Color("#1b191b"))
	for edge: Array in [[w[0], w[3]], [w[3], w[2]], [w[2], w[1]]]:
		Coach.panel(trim, edge[0] + lip, edge[1] + lip, edge[1] - lip, edge[0] - lip, Vector3.UP, Color("#211f20"))
	return [trim, pane]


## Hangs them in it (a bay stays with the car, a mirror goes with its door). Returns the nodes, in the same order.
func furnish(cards: ArrayMesh, pane: ArrayMesh, model: Dictionary) -> Array[MeshInstance3D]:
	bare = false
	var frame := MeshInstance3D.new()
	frame.mesh = cards
	frame.material_override = material_override
	if seam.outward.x == 0.0:
		get_parent().add_child(frame)
		return [frame]
	add_child(frame)
	var mirror := model.detach.get("mr" if seam.outward.x > 0 else "ml") as MeshInstance3D
	if mirror and mirror.visible:
		mirror.reparent(self, false)
	if model.glazing == null:
		return [frame]
	side_glass = MeshInstance3D.new()
	side_glass.mesh = pane
	side_glass.material_override = (model.glazing as MeshInstance3D).material_override
	side_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(side_glass)
	return [frame, side_glass]


## An engine under the bonnet, a fuel cell and a spare strap in the boot: a few small cards that catch the eye.
static func _bay(b: PaperKit.Builder, seam: Seam, zone: String, car: Dictionary) -> void:
	var I := Transform3D.IDENTITY
	var size := seam.bounds.size
	var floor_y := seam.bounds.position.y + 0.018
	var mid := seam.bounds.get_center()
	mid.y = floor_y
	var ink := Color("#272429")
	var steel := Color("#99988f")
	b.box(mid, Vector3(size.x + 0.008, 0.028, size.z + 0.008), I, ink)
	for i in range(-3, 4):
		b.box(mid + Vector3(i * size.x * 0.113, 0.021, 0), Vector3(0.032, 0.019, size.z * 0.94), I, Color("#413e3d"))
	var y := floor_y + 0.03
	if zone == "front":
		var block := minf(size.z * 0.62, 0.50)
		b.box(Vector3(0, y + 0.035, mid.z), Vector3(size.x * 0.44, 0.07, block), I, Color("#5d5a57"))
		for side: float in [-1.0, 1.0]:      # a cam cover on each side, in the car's own colour, with its leads
			b.box(Vector3(side * size.x * 0.13, y + 0.082, mid.z), Vector3(size.x * 0.13, 0.026, block * 0.86), I, car.accent)
			for k in 4:
				b.box(Vector3(side * size.x * 0.13, y + 0.10, mid.z + (k - 1.5) * block * 0.2), Vector3(0.028, 0.016, 0.028), I, ink)
			b.box(Vector3(side * size.x * 0.43, y + 0.05, mid.z - size.z * 0.18), Vector3(0.10, 0.10, 0.10), I, steel)      # the strut towers
		b.box(Vector3(0, y + 0.112, mid.z - size.z * 0.18), Vector3(size.x * 0.84, 0.018, 0.026), I, steel)      # and the brace between them
		b.box(Vector3(size.x * 0.34, y + 0.045, mid.z + size.z * 0.24), Vector3(size.x * 0.17, 0.09, minf(0.17, size.z * 0.3)), I, Color("#2f4a63"))
		b.box(Vector3(size.x * 0.30, y + 0.096, mid.z + size.z * 0.24), Vector3(0.024, 0.014, 0.024), I, Color("#c8553d"))
		b.box(Vector3(-size.x * 0.34, y + 0.045, mid.z + size.z * 0.22), Vector3(size.x * 0.15, 0.09, minf(0.2, size.z * 0.34)), I, PaperKit.CREAM)
		b.box(Vector3(0, y + 0.06, mid.z + size.z * 0.44), Vector3(size.x * 0.72, 0.11, 0.035), I, Color("#1b191b"))
	else:
		b.box(Vector3(-size.x * 0.2, y + 0.06, mid.z), Vector3(size.x * 0.40, 0.12, minf(size.z * 0.6, 0.42)), I, Color("#8d8b84"))
		for k: float in [-0.32, -0.08]:
			b.box(Vector3(size.x * k, y + 0.064, mid.z), Vector3(0.030, 0.13, minf(size.z * 0.62, 0.435)), I, Color("#c8553d"))
		b.box(Vector3(size.x * 0.26, y + 0.045, mid.z), Vector3(size.x * 0.26, 0.09, minf(size.z * 0.5, 0.32)), I, Color("#3d4a3a"))
		b.box(Vector3(size.x * 0.26, y + 0.095, mid.z), Vector3(size.x * 0.10, 0.012, 0.03), I, steel)
