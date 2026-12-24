class_name Stickers
extends RefCounted
## Paper stickers for the cars, cut out as shapes: [outline, colour] from the bottom up, one unit across, y upwards.
## The first layer is the white edge that is left round a sticker.

const INK := Color("#2e2a28")
const WHITE := Color("#fbf7ec")
const NAMES := {"star": "Star", "heart": "Heart", "bolt": "Lightning", "smiley": "Smiley", "duck": "Rubber duck", "paw": "Paw",
	"ghost": "Ghost", "eyes": "Googly eyes", "rocket": "Rocket", "crane": "Paper crane", "skull": "Skull", "snow": "Snowflake",
	"pizza": "Pizza", "crab": "Crab", "cactus": "Cactus", "crown": "Crown"}
static var _made := {}


static func layers(id: String) -> Array:
	if not _made.has(id):
		var art := _art(id)
		var whole: Array = []
		for part: Array in art:
			whole = _join(whole, part[0])
		var out: Array = []
		var wide: Array = []
		for p: PackedVector2Array in whole:
			for q: PackedVector2Array in Geometry2D.offset_polygon(p, 0.042, Geometry2D.JOIN_ROUND):
				if not Geometry2D.is_polygon_clockwise(q):
					wide = _join(wide, q)
		for q: PackedVector2Array in wide:
			if not Geometry2D.is_polygon_clockwise(q):
				out.append([_fewer(q), WHITE])
		_made[id] = out + art
	return _made[id]


static func _join(all: Array, one: PackedVector2Array) -> Array:
	var now := one
	var rest: Array = []
	for p: PackedVector2Array in all:
		var both := Geometry2D.merge_polygons(now, p).filter(func(q): return not Geometry2D.is_polygon_clockwise(q))
		if both.size() == 1:
			now = both[0]
		else:
			rest.append(p)
	rest.append(now)
	return rest


## Without the points that make no difference.
static func _fewer(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		if out.is_empty() or out[-1].distance_to(p[i]) > 0.018:
			out.append(p[i])
	return out


static func _oval(x: float, y: float, w: float, h: float, turn := 0.0, seg := 18) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in seg:
		var a := TAU * i / seg
		p.append(Vector2(x, y) + Vector2(cos(a) * w, sin(a) * h).rotated(turn))
	return p


static func _star(points: int, big: float, small: float, turn := PI * 0.5) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in points * 2:
		p.append(Vector2.from_angle(turn + PI * i / points) * (big if i % 2 == 0 else small))
	return p


static func _pts(flat: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		p.append(Vector2(flat[i], flat[i + 1]))
	return PaperKit.ccw(p)


static func _mirror(p: PackedVector2Array) -> PackedVector2Array:
	var q := PackedVector2Array()
	for v in p:
		q.append(v * Vector2(-1, 1))
	return PaperKit.ccw(q)


static func _smile(y: float, w: float, h: float, thick: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		p.append(Vector2(cos(a) * w, y + sin(a) * h))
	for i in range(8, -1, -1):
		var a := PI + PI * i / 8.0
		p.append(Vector2(cos(a) * (w - thick * 0.6), y + sin(a) * (h - thick)))
	return PaperKit.ccw(p)


static func _art(id: String) -> Array:
	match id:
		"star":
			return [[_star(5, 0.46, 0.2), Color("#e8a92c")], [_star(5, 0.33, 0.14), Color("#f7d154")]]
		"heart":
			var h := PackedVector2Array()
			for i in 26:
				var a := TAU * i / 26.0
				h.append(Vector2(pow(sin(a), 3.0) * 0.44, (13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)) * 0.027 + 0.03))
			return [[PaperKit.ccw(h), Color("#c8302d")], [_oval(-0.2, 0.2, 0.1, 0.06, 0.6, 12), Color("#ef8f80")]]
		"bolt":
			return [[_pts([0.08, 0.46, -0.28, -0.04, -0.04, -0.04, -0.12, -0.46, 0.28, 0.1, 0.04, 0.1, 0.24, 0.46]), Color("#f3c531")],
				[_pts([0.08, 0.46, -0.28, -0.04, -0.2, -0.04, 0.14, 0.46]), Color("#fbe58e")]]
		"smiley":
			return [[_oval(0, 0, 0.44, 0.44, 0, 24), Color("#f5cb3c")], [_oval(-0.15, 0.13, 0.05, 0.09, 0, 12), INK], [_oval(0.15, 0.13, 0.05, 0.09, 0, 12), INK],
				[_smile(-0.03, 0.29, 0.26, 0.09), INK]]
		"duck":
			return [[_pts([-0.46, 0.12, -0.36, -0.2, -0.16, -0.34, 0.16, -0.34, 0.34, -0.18, 0.34, 0.02, 0.1, 0.08, -0.2, 0.0]), Color("#f5c52f")],
				[_oval(0.14, 0.2, 0.2, 0.2), Color("#f5c52f")], [_pts([0.3, 0.26, 0.48, 0.2, 0.46, 0.12, 0.3, 0.1]), Color("#e2702f")],
				[_oval(0.2, 0.25, 0.035, 0.045, 0, 10), INK], [_pts([-0.26, -0.06, 0.12, -0.04, 0.06, -0.2, -0.12, -0.22]), Color("#dba11f")]]
		"paw":
			var brown := Color("#7a4a30")
			return [[_oval(0, -0.16, 0.25, 0.2), brown], [_oval(-0.33, 0.06, 0.09, 0.13, 0.35, 12), brown], [_oval(-0.13, 0.25, 0.095, 0.14, 0.1, 12), brown],
				[_oval(0.13, 0.25, 0.095, 0.14, -0.1, 12), brown], [_oval(0.33, 0.06, 0.09, 0.13, -0.35, 12), brown]]
		"ghost":
			var g := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				g.append(Vector2(cos(a) * 0.33, 0.12 + sin(a) * 0.33))
			for q: Array in [[-0.36, -0.42], [-0.2, -0.3], [-0.06, -0.43], [0.08, -0.3], [0.22, -0.43], [0.36, -0.36]]:
				g.append(Vector2(q[0], q[1]))
			return [[PaperKit.ccw(g), Color("#a9cbe0")], [_oval(-0.12, 0.14, 0.06, 0.09, 0, 12), INK], [_oval(0.13, 0.14, 0.06, 0.09, 0, 12), INK], [_oval(0.01, -0.08, 0.07, 0.09, 0, 12), INK]]
		"eyes":
			return [[_oval(-0.23, 0, 0.23, 0.3), INK], [_oval(0.23, 0, 0.23, 0.3), INK], [_oval(-0.23, 0, 0.19, 0.26), WHITE], [_oval(0.23, 0, 0.19, 0.26), WHITE],
				[_oval(-0.17, -0.09, 0.09, 0.12, 0, 12), INK], [_oval(0.17, 0.07, 0.09, 0.12, 0, 12), INK]]
		"rocket":
			return [[_pts([-0.1, -0.24, 0.1, -0.24, 0.0, -0.48]), Color("#f0902c")], [_pts([-0.15, 0.0, -0.32, -0.28, -0.12, -0.22]), Color("#c8302d")],
				[_mirror(_pts([-0.15, 0.0, -0.32, -0.28, -0.12, -0.22])), Color("#c8302d")], [_pts([-0.14, -0.24, -0.18, 0.08, -0.1, 0.32, 0.1, 0.32, 0.18, 0.08, 0.14, -0.24]), Color("#d9dee0")],
				[_pts([-0.1, 0.32, 0.0, 0.48, 0.1, 0.32]), Color("#c8302d")], [_oval(0, 0.1, 0.09, 0.09, 0, 14), Color("#2f6f9a")]]
		"crane":
			var red := Color("#c8553d")
			return [[_pts([-0.14, -0.12, -0.46, 0.18, -0.02, 0.02]), red.darkened(0.2)], [_pts([0.12, -0.12, 0.36, 0.26, 0.48, 0.14, 0.38, 0.18, 0.2, -0.16]), red.darkened(0.12)],
				[_pts([-0.2, -0.14, 0.0, -0.3, 0.2, -0.14, 0.0, 0.04]), red], [_pts([-0.16, -0.1, -0.12, 0.44, 0.1, -0.02]), Color("#e98a70")], [_pts([-0.02, -0.1, 0.16, 0.38, 0.18, -0.12]), red.lightened(0.12)]]
		"skull":
			var bone := Color("#e9dfc6")
			return [[_oval(0, 0.1, 0.36, 0.33, 0, 22), bone], [_pts([-0.2, -0.12, -0.18, -0.4, 0.18, -0.4, 0.2, -0.12]), bone], [_oval(-0.15, 0.06, 0.1, 0.11, 0, 14), INK], [_oval(0.15, 0.06, 0.1, 0.11, 0, 14), INK],
				[_pts([0.0, -0.05, -0.05, -0.16, 0.05, -0.16]), INK], [_pts([-0.08, -0.26, -0.05, -0.26, -0.05, -0.4, -0.08, -0.4]), INK], [_pts([0.05, -0.26, 0.08, -0.26, 0.08, -0.4, 0.05, -0.4]), INK]]
		"snow":
			var all: Array = [[_star(6, 0.16, 0.1), Color("#3f86b8")]]
			for i in 6:
				var turn := TAU * i / 6.0
				for part: Array in [[-0.035, 0.0, 0.035, 0.0, 0.035, 0.45, -0.035, 0.45], [0.0, 0.2, 0.0, 0.28, 0.15, 0.42, 0.18, 0.36], [0.0, 0.2, 0.0, 0.28, -0.15, 0.42, -0.18, 0.36]]:
					all.append([_pts(part) * Transform2D(turn, Vector2.ZERO), Color("#3f86b8")])
			return all
		"pizza":
			return [[_pts([-0.38, 0.3, 0.38, 0.3, 0.42, 0.4, 0.2, 0.47, -0.2, 0.47, -0.42, 0.4]), Color("#b9743a")], [_pts([-0.36, 0.31, 0.36, 0.31, 0.0, -0.47]), Color("#f3c14b")],
				[_oval(-0.12, 0.17, 0.09, 0.09, 0, 12), Color("#c23a2c")], [_oval(0.15, 0.19, 0.08, 0.08, 0, 12), Color("#c23a2c")], [_oval(0.02, -0.08, 0.085, 0.085, 0, 12), Color("#c23a2c")],
				[_oval(0.05, 0.06, 0.035, 0.05, 0.7, 8), Color("#4f8a3a")], [_oval(-0.06, -0.22, 0.03, 0.045, -0.6, 8), Color("#4f8a3a")]]
		"crab":
			var shell := Color("#e0592f")
			var side: Array = [_pts([0.2, 0.02, 0.32, 0.14, 0.38, 0.1, 0.24, -0.06]), _pts([0.27, 0.12, 0.26, 0.32, 0.36, 0.24, 0.42, 0.36, 0.48, 0.18, 0.38, 0.08]), _pts([0.2, -0.14, 0.42, -0.1, 0.46, -0.28, 0.38, -0.18, 0.2, -0.22])]
			var all: Array = []
			for p: PackedVector2Array in side:
				all.append([p, shell.darkened(0.1)])
				all.append([_mirror(p), shell.darkened(0.1)])
			return all + [[_oval(0, -0.1, 0.3, 0.2), shell], [_oval(-0.1, 0.13, 0.07, 0.08, 0, 12), Color("#f7efe0")], [_oval(0.1, 0.13, 0.07, 0.08, 0, 12), Color("#f7efe0")], [_oval(-0.09, 0.13, 0.03, 0.045, 0, 8), INK], [_oval(0.09, 0.13, 0.03, 0.045, 0, 8), INK],
				[_smile(-0.1, 0.13, 0.1, 0.045), INK]]
		"cactus":
			var green := Color("#3f8a4c")
			return [[_pts([-0.1, -0.24, -0.11, 0.36, -0.05, 0.45, 0.05, 0.45, 0.11, 0.36, 0.1, -0.24]), green], [_pts([-0.09, -0.02, -0.3, 0.0, -0.32, 0.22, -0.26, 0.28, -0.2, 0.22, -0.2, 0.1, -0.09, 0.1]), green.darkened(0.12)],
				[_pts([0.09, 0.08, 0.3, 0.1, 0.32, 0.32, 0.26, 0.38, 0.2, 0.32, 0.2, 0.2, 0.09, 0.2]), green.darkened(0.12)], [_pts([-0.24, -0.2, 0.24, -0.2, 0.17, -0.47, -0.17, -0.47]), Color("#c8693d")],
				[_pts([-0.27, -0.18, 0.27, -0.18, 0.27, -0.27, -0.27, -0.27]), Color("#dc8253")], [_star(5, 0.09, 0.045) * Transform2D(0.0, Vector2(0.0, -0.45)), Color("#e86a92")]]
		"crown":
			var gold := Color("#eab32e")
			return [[_pts([-0.4, -0.28, -0.46, 0.26, -0.2, 0.02, 0.0, 0.38, 0.2, 0.02, 0.46, 0.26, 0.4, -0.28]), gold], [_pts([-0.4, -0.28, -0.39, -0.16, 0.39, -0.16, 0.4, -0.28]), gold.darkened(0.22)],
				[_oval(0, -0.02, 0.07, 0.09, 0, 12), Color("#c8302d")], [_oval(-0.23, -0.07, 0.05, 0.06, 0, 10), Color("#2f6f9a")], [_oval(0.23, -0.07, 0.05, 0.06, 0, 10), Color("#2f6f9a")]]
	return []
