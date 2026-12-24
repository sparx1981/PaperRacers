class_name PaperFold
extends Node3D
## A car that is out of a knock-out race: it goes flat with a hop, turns out to be a printed sheet of paper, is folded in half
## three times and flutters away over the side of the road.

const FLAT := 0.32           # when it is flat
const FOLD := 0.32           # how long one fold takes
const AWAY := 2.4            # and the flight
const HALF := 1.05           # half the width of the sheet
const ROW := 1.1             # a quarter of its length
var _car: Car
var _out := Vector3.ZERO     # which way is off the road
var _sheet: Node3D
var _panels: Array = []      # [node, column 0-1, row 0-3]
var _t := 0.0
var _from := Vector3.ZERO


func setup(car: Car, mat: Material, out: Vector2) -> void:
	_car = car
	_out = Vector3(out.x, 0, out.y)
	_from = car.position
	position = _from
	rotation.y = car.h
	_sheet = Node3D.new()
	_sheet.visible = false
	add_child(_sheet)
	for col in 2:
		for row in 4:
			var m := MeshInstance3D.new()
			m.mesh = _panel(col, row)
			m.material_override = mat
			_sheet.add_child(m)
			_panels.append([m, col, row])


## One eighth of the sheet, printed on top with its share of the car as seen from above, bare card below.
func _panel(col: int, row: int) -> ArrayMesh:
	var b := PaperKit.Builder.new(col + row * 2)
	var mine := Rect2(-HALF + col * HALF, (row - 2) * ROW, HALF, ROW)
	var ink: Color = _car.stats.body
	var glass := Color("#33444f")
	var prints := [[Rect2(-HALF, -2 * ROW, HALF * 2, ROW * 4), Color("#f3e7cf")], [Rect2(-0.92, -2.05, 1.84, 4.1), ink],
		[Rect2(-0.2, -2.05, 0.4, 4.1), _car.stats.accent], [Rect2(-0.74, 0.35, 1.48, 0.62), glass], [Rect2(-0.68, -1.25, 1.36, 0.42), glass],
		[Rect2(-0.84, 1.85, 0.4, 0.16), Color("#fff3c4")], [Rect2(0.44, 1.85, 0.4, 0.16), Color("#fff3c4")],
		[Rect2(-0.84, -2.02, 0.4, 0.13), Color("#b3261f")], [Rect2(0.44, -2.02, 0.4, 0.13), Color("#b3261f")]]
	for k in prints.size():
		var r: Rect2 = mine.intersection(prints[k][0])
		if r.has_area():
			_flat(b, r, 0.004 * k, Vector3.UP, prints[k][1])
	_flat(b, mine, -0.004, Vector3.DOWN, Color("#d9bd8c"))
	return b.mesh()


func _flat(b: PaperKit.Builder, r: Rect2, y: float, up: Vector3, ink: Color) -> void:
	b.quad(Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), up, PaperKit.lin(ink, 1.0))


func _process(delta: float) -> void:
	_t += delta
	if _t < FLAT:      # up it goes, and comes down as a sheet
		var k := _t / FLAT
		_car.position = _from + Vector3.UP * sin(k * PI) * 0.7
		_car.scale = Vector3(1.0 + 0.12 * k, maxf(1.0 - k * k, 0.03), 1.0 + 0.05 * k)
		return
	if not _sheet.visible:
		_car.visible = false
		_car.scale = Vector3.ONE
		_sheet.visible = true
	var folds := []
	for k in 3:
		folds.append(smoothstep(0.0, 1.0, clampf((_t - FLAT - 0.12 - k * FOLD) / FOLD, 0.0, 1.0)))
	for p: Array in _panels:
		(p[0] as Node3D).transform = _folded(p[1], p[2], folds)
	var middle: Vector3 = Vector3(-HALF * 0.5 * folds[0], 0, -ROW * 0.5 * folds[2] - ROW * folds[1] * (1.0 - folds[2]))
	var gone := clampf((_t - FLAT - 0.12 - 3.0 * FOLD) / AWAY, 0.0, 1.0)
	# It turns about its own middle, swings from side to side as paper does. The smaller it is folded the nearer it comes, or nobody would see it.
	var turn := Basis.from_euler(Vector3(gone * 7.0, gone * 5.0, sin(gone * 17.0) * 0.8 * minf(gone * 4.0, 1.0)))
	turn = turn.scaled(Vector3.ONE * (1.0 + 0.35 * folds[0] + 0.45 * folds[1] + 0.4 * folds[2]) * lerpf(1.0, 0.6, gone * gone))
	_sheet.transform = Transform3D(turn, middle - turn * middle)
	var swing := Vector3(_out.z, 0, -_out.x) * sin(gone * 15.0) * 0.9 * gone
	position = _from + Vector3.UP * (0.12 + 1.5 * clampf((_t - FLAT) / 0.25, 0.0, 1.0) + folds[1] + sin(gone * PI * 0.8) * 5.0) + _out * (gone * gone * 6.0 + gone * 8.0) + swing
	if gone >= 1.0:
		queue_free()


## Right half under left, front half under back, and once more, so that the picture stays outside.
func _folded(col: int, row: int, folds: Array) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var lift := 0.0
	if col == 1:
		xf = Transform3D(Basis(Vector3.BACK, -PI * folds[0]), Vector3.ZERO)
		lift += 0.05 * folds[0]
	if row >= 2:
		xf = Transform3D(Basis(Vector3.RIGHT, PI * folds[1]), Vector3.ZERO) * xf
		lift = lerpf(lift, 0.15 - lift, folds[1])
	if row == 0 or row == 3:
		var hinge := Vector3(0, 0, -ROW)
		xf = Transform3D(Basis.IDENTITY, hinge) * Transform3D(Basis(Vector3.RIGHT, -PI * folds[2]), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -hinge) * xf
		lift = lerpf(lift, 0.35 - lift, folds[2])
	xf.origin.y -= lift
	return xf
