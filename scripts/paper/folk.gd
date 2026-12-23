class_name Folk
extends RefCounted
## People who stand about the scenery: folded from card, round at the shoulders and in the face, with hands, shoes, hair and
## something on their heads, each in a pose of their own. They face +z and are about 1.75 m tall. (Those in the stands, who
## move, are Crowd.)

const SKINS := [Color("#f0c8a2"), Color("#e2ad82"), Color("#b97f57"), Color("#8a5a3c"), Color("#f4d3b4")]
const HAIR := [Color("#3a2a20"), Color("#6b4527"), Color("#c89a4e"), Color("#22201f"), Color("#a34a28"), Color("#9a948c")]
## Each pose: where the elbows and the hands are (for the right-hand side of a figure looking at you; the left has its own).
const POSES := {
	"stand": [Vector3(0.30, 1.10, 0.0), Vector3(0.31, 0.84, 0.08), Vector3(0.30, 1.10, 0.0), Vector3(0.31, 0.84, 0.08)],
	"wave": [Vector3(0.40, 1.44, 0.04), Vector3(0.46, 1.78, 0.08), Vector3(0.30, 1.10, 0.0), Vector3(0.30, 0.84, 0.08)],
	"cheer": [Vector3(0.38, 1.58, 0.06), Vector3(0.32, 1.90, 0.10), Vector3(0.38, 1.58, 0.06), Vector3(0.36, 1.88, 0.04)],
	"hips": [Vector3(0.43, 1.12, -0.04), Vector3(0.23, 0.98, 0.10), Vector3(0.43, 1.12, -0.04), Vector3(0.23, 0.98, 0.10)],
	"folded": [Vector3(0.32, 1.10, 0.10), Vector3(-0.06, 1.16, 0.23), Vector3(0.32, 1.08, 0.10), Vector3(-0.08, 1.10, 0.25)],
	"point": [Vector3(0.36, 1.32, 0.20), Vector3(0.44, 1.38, 0.50), Vector3(0.30, 1.10, 0.0), Vector3(0.30, 0.84, 0.08)],
	"phone": [Vector3(0.32, 1.12, 0.14), Vector3(0.10, 1.34, 0.32), Vector3(0.32, 1.12, 0.14), Vector3(0.06, 1.30, 0.32)],
	"chat": [Vector3(0.33, 1.12, 0.08), Vector3(0.24, 1.18, 0.34), Vector3(0.30, 1.10, 0.0), Vector3(0.30, 0.84, 0.08)],
	"hold": [Vector3(0.31, 1.12, 0.10), Vector3(0.20, 1.02, 0.36), Vector3(0.31, 1.12, 0.10), Vector3(0.20, 1.02, 0.36)],      # a wheel, reins, a rod, a safety bar
}
const EASY := ["stand", "hips", "folded", "chat", "phone", "wave", "point"]


## `how`: pose, sit (true), hat ("cap", "hard", "wool", "sun", "helmet", "top", "cowboy", "pith", "wrap", "none"), hat_col, bib (a coloured vest), light (fewer folds, for a throng).
static func add(b: PaperKit.Builder, xf: Transform3D, coat: Color, legs: Color, skin: Color, how := {}) -> void:
	var was := b.skin
	var wear := b.wear
	b.skin = PaperKit.CARD
	b.wear = minf(b.wear, 0.25)
	var o := xf.origin
	var own := absi(hash(Vector3i((o * 37.0).round())))
	var many := 6 if how.get("light", false) else 8
	var sit: bool = how.get("sit", false)
	var drop := 0.42 if sit else 0.0      # hips at the height of a seat
	var up := xf * Transform3D(Basis(), Vector3(0, -drop, 0))
	var pose: Array = POSES[how.get("pose", EASY[own % EASY.size()])]
	var flip := -1.0 if own % 3 == 0 else 1.0
	var hair: Color = HAIR[(own / 7) % HAIR.size()]
	# legs and shoes
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(s * 0.095, 0.84, 0)
		var knee := Vector3(s * 0.12, 0.82, 0.40) if sit else Vector3(s * 0.115, 0.46, 0.03 if s * flip > 0.0 else 0.0)
		var foot := Vector3(s * 0.12, 0.46, 0.44) if sit else Vector3(s * 0.135, 0.09, 0.05 if s * flip > 0.0 else -0.02)
		_limb(b, up, hip, knee, 0.098, 0.078, legs, 6)
		_limb(b, up, knee, foot, 0.078, 0.060, legs.darkened(0.06), 6)
		var shoe := Transform3D(Basis(Vector3.UP, s * 0.16), foot + Vector3(0, -0.035, 0.04))
		_loft(b, up * shoe, [[-0.055, 0.062, 0.13, 0.0], [0.0, 0.060, 0.125, 0.0], [0.05, 0.045, 0.06, -0.05]], [Color("#2f2a2a"), Color("#4a4240")], 6)
	# the coat: hem, waist, chest, shoulders, collar
	var trim := coat.darkened(0.20)
	_loft(b, up, [[0.76, 0.185, 0.125, 0.0], [0.84, 0.190, 0.130, 0.0], [1.02, 0.170, 0.115, 0.0], [1.22, 0.205, 0.130, 0.0], [1.36, 0.190, 0.112, 0.0], [1.43, 0.085, 0.080, 0.0]], [trim, coat, coat.lightened(0.05), coat, coat.lightened(0.08)], many)
	_loft(b, up, [[1.41, 0.088, 0.082, 0.0], [1.475, 0.092, 0.088, 0.0]], [trim], many)
	b.box(Vector3(0, 1.10, 0.122), Vector3(0.018, 0.50, 0.012), up, trim)
	if how.has("bib"):
		var bib: Color = how.bib
		_loft(b, up, [[0.90, 0.196, 0.137, 0.0], [1.10, 0.182, 0.126, 0.0], [1.30, 0.206, 0.134, 0.0]], [bib, bib.lightened(0.1)], many)
		_loft(b, up, [[1.02, 0.186, 0.131, 0.0], [1.07, 0.186, 0.131, 0.0]], [Color("#f4f0dc")], many)
	else:
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(s * 0.10, 0.93, 0.125), Vector3(0.09, 0.016, 0.014), up, trim)
	# arms: shoulder, elbow, hand
	for s: float in [-1.0, 1.0]:
		var k := 0 if s * flip > 0.0 else 2
		var elbow: Vector3 = pose[k] * Vector3(s, 1, 1)
		var hand: Vector3 = pose[k + 1] * Vector3(s, 1, 1)
		_limb(b, up, Vector3(s * 0.185, 1.335, 0), elbow, 0.074, 0.058, coat.lightened(0.03), 6)
		_limb(b, up, elbow, elbow.lerp(hand, 0.88), 0.058, 0.048, coat.darkened(0.05), 6)
		var way := (hand - elbow).normalized()
		_limb(b, up, elbow.lerp(hand, 0.84), hand + way * 0.045, 0.040, 0.028, skin, 5)
	if how.get("pose", EASY[own % EASY.size()]) == "phone":
		b.box(Vector3(0.0, 1.38, 0.35), Vector3(0.14, 0.09, 0.02), up, Color("#26262c"))
	# head: neck, chin, cheeks, brow, crown
	var nod := Basis(Vector3.UP, (own % 9 - 4) * 0.09)
	var head := up * Transform3D(nod, Vector3(0, 1.45, 0.012))
	_loft(b, head, [[0.0, 0.052, 0.050, -0.01], [0.06, 0.056, 0.056, -0.005], [0.075, 0.078, 0.086, 0.01], [0.145, 0.112, 0.118, 0.0], [0.235, 0.118, 0.124, 0.0], [0.305, 0.092, 0.098, -0.005], [0.335, 0.03, 0.03, -0.01]], [skin.darkened(0.12), skin.darkened(0.05), skin, skin.lightened(0.03), hair, hair], many)
	b.box(Vector3(0, 0.17, 0.128), Vector3(0.034, 0.05, 0.036), head, skin.darkened(0.07))
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(s * 0.045, 0.205, 0.117), Vector3(0.020, 0.024, 0.012), head, Color("#2a2320"))
	# hair down the back and sides, longer on some
	var long := 0.02 if own % 2 else 0.12
	if how.get("hat", "") != "helmet":
		_loft(b, head, [[long, 0.120, 0.122, -0.014], [0.235, 0.123, 0.129, -0.004], [0.312, 0.090, 0.098, -0.008]], [hair, hair.lightened(0.06)], many, 0.62)
	# and something on it
	var hat: String = how.get("hat", ["cap", "none", "wool", "cap", "none", "sun"][(own / 11) % 6])
	var felt: Color = how.get("hat_col", coat.lightened(0.25) if own % 2 else Color("#4a4440"))
	match hat:
		"cap":
			_loft(b, head, [[0.235, 0.128, 0.134, 0.0], [0.30, 0.118, 0.122, -0.004], [0.348, 0.05, 0.05, -0.01]], [felt, felt.lightened(0.07)], many)
			b.box(Vector3(0, 0.245, 0.185), Vector3(0.19, 0.018, 0.13), head, felt.darkened(0.12))
		"hard":
			_loft(b, head, [[0.232, 0.165, 0.180, 0.012], [0.250, 0.165, 0.180, 0.012]], [felt.darkened(0.1)], many)
			_loft(b, head, [[0.245, 0.136, 0.142, 0.0], [0.32, 0.120, 0.124, 0.0], [0.375, 0.05, 0.055, 0.0]], [felt, felt.lightened(0.12)], many)
			b.box(Vector3(0, 0.345, 0), Vector3(0.035, 0.05, 0.22), head, felt.lightened(0.15))
		"wool":
			_loft(b, head, [[0.215, 0.132, 0.138, 0.0], [0.262, 0.132, 0.138, 0.0], [0.33, 0.106, 0.110, 0.0], [0.375, 0.035, 0.035, 0.0]], [felt.lightened(0.28), felt, felt.lightened(0.06)], many)
			_loft(b, head, [[0.360, 0.02, 0.02, 0.0], [0.395, 0.042, 0.042, 0.0], [0.435, 0.012, 0.012, 0.0]], [felt.lightened(0.3), felt.lightened(0.4)], 6)
		"sun":
			_loft(b, head, [[0.238, 0.205, 0.215, 0.0], [0.256, 0.200, 0.210, 0.0]], [felt.lightened(0.05)], many + 2)
			_loft(b, head, [[0.250, 0.126, 0.130, 0.0], [0.275, 0.124, 0.128, 0.0], [0.345, 0.100, 0.104, 0.0], [0.355, 0.02, 0.02, 0.0]], [Color("#7a3b30"), felt, felt.lightened(0.1)], many)
		"top":
			_loft(b, head, [[0.238, 0.185, 0.195, 0.0], [0.256, 0.185, 0.195, 0.0]], [felt], many)
			_loft(b, head, [[0.250, 0.118, 0.122, 0.0], [0.285, 0.118, 0.122, 0.0], [0.46, 0.126, 0.130, 0.0], [0.465, 0.02, 0.02, 0.0]], [Color("#c8a23c"), felt, felt.lightened(0.08)], many)
		"cowboy":      # a wide brim, a pinched crown and a band
			_loft(b, head, [[0.236, 0.235, 0.215, 0.0], [0.262, 0.250, 0.225, 0.0], [0.252, 0.125, 0.130, 0.0]], [felt.darkened(0.1), felt], many + 2)
			_loft(b, head, [[0.250, 0.124, 0.128, 0.0], [0.285, 0.122, 0.126, 0.0], [0.385, 0.088, 0.110, 0.0], [0.365, 0.02, 0.05, 0.0]], [felt.darkened(0.4), felt.lightened(0.05), felt.lightened(0.12)], many)
		"pith":      # what explorers wear
			_loft(b, head, [[0.215, 0.180, 0.200, 0.004], [0.258, 0.150, 0.160, 0.0]], [felt.darkened(0.06)], many + 2)
			_loft(b, head, [[0.255, 0.140, 0.146, 0.0], [0.33, 0.116, 0.120, 0.0], [0.385, 0.05, 0.055, 0.0], [0.41, 0.015, 0.015, 0.0]], [felt.darkened(0.25), felt, felt.lightened(0.1)], many)
		"wrap":      # cloth wound round and round against the sun
			_loft(b, head, [[0.200, 0.138, 0.142, 0.0], [0.245, 0.172, 0.176, 0.0], [0.285, 0.150, 0.154, 0.0], [0.330, 0.158, 0.160, 0.0], [0.385, 0.06, 0.065, 0.0]], [felt, felt.lightened(0.14), felt, felt.lightened(0.14)], many)
		"helmet":
			_loft(b, head, [[0.09, 0.128, 0.128, -0.022], [0.22, 0.146, 0.146, -0.010], [0.31, 0.118, 0.122, -0.006], [0.36, 0.045, 0.05, -0.006]], [felt, felt.lightened(0.06), felt.lightened(0.12)], many, 0.62)
			b.box(Vector3(0, 0.205, 0.128), Vector3(0.20, 0.075, 0.03), head, Color("#2f3a46"))
	b.skin = was
	b.wear = wear


## For the picture of them all.
static func one(seed_v: int, how := {}) -> Mesh:
	var b := PaperKit.Builder.new(seed_v)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 91
	add(b, Transform3D(Basis(), Vector3(seed_v * 0.0271, 0, 0)), Crowd.CLOTH[rng.randi() % Crowd.CLOTH.size()], [Color("#3b4252"), Color("#5a4a3c"), Color("#38425a")][rng.randi() % 3], SKINS[rng.randi() % SKINS.size()], how)
	return b.mesh()


## Rings of card one over the other: [height, half as wide, half as deep, how far forward]. `round`: only this much of the
## circle, about the back.
static func _loft(b: PaperKit.Builder, xf: Transform3D, rings: Array, cols: Array, sides: int, round_ := 1.0) -> void:
	var at := func(r: Array, k: int) -> Vector3:
		var a := PI + (float(k) / sides - 0.5) * TAU * round_ + (PI / sides if round_ == 1.0 else 0.0)
		return xf * Vector3(sin(a) * r[1], r[0], cos(a) * r[2] + r[3])
	for q in rings.size() - 1:
		var col := PaperKit.lin(cols[mini(q, cols.size() - 1)])
		var mid := xf * Vector3(0, (rings[q][0] + rings[q + 1][0]) * 0.5, (rings[q][3] + rings[q + 1][3]) * 0.5)
		for k in sides:
			var p: Vector3 = at.call(rings[q], k)
			var e: Vector3 = at.call(rings[q], k + 1)
			var g: Vector3 = at.call(rings[q + 1], k + 1)
			var h: Vector3 = at.call(rings[q + 1], k)
			var n := (g - p).cross(h - e).normalized()
			if n.dot((p + g) * 0.5 - mid) < 0.0:
				n = -n
			b.quad(p, e, g, h, n, col)
	if round_ == 1.0:
		for end: Array in [[rings[0], -1.0, cols[0]], [rings[-1], 1.0, cols[-1]]]:
			if end[0][1] > 0.03:
				var c := PaperKit.lin(end[2])
				var mid := xf * Vector3(0, end[0][0], end[0][3])
				for k in sides:
					b.tri3(mid, at.call(end[0], k), at.call(end[0], k + 1), xf.basis.y.normalized() * end[1], c, c, c)


static func _limb(b: PaperKit.Builder, xf: Transform3D, from: Vector3, to: Vector3, r0: float, r1: float, col: Color, sides: int) -> void:
	var way := to - from
	var y := way.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
	var turn := Transform3D(Basis(x, y, x.cross(y)), from)
	_loft(b, xf * turn, [[-r0 * 0.2, r0 * 0.9, r0 * 0.9, 0.0], [way.length(), r1, r1, 0.0], [way.length() + r1 * 0.4, r1 * 0.3, r1 * 0.3, 0.0]], [col, col.darkened(0.05)], sides)
