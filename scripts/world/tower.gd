class_name Tower
extends RefCounted
## The city's buildings, folded out of card: flats with balconies, offices, thin blocks hung with neon from top
## to bottom, and little shops. Front is +z; `way` is the side (+x or -x) the cars come from, which gets the signs.

const FLOOR := 2.3
const SHEET := [Color("#ff4a38"), Color("#ff3c96"), Color("#ff8a5a"), Color("#28d2ff"), Color("#8a6cff"), Color("#ffba32"), Color("#2ee08c"), Color("#b460ff"),
	Color("#ff3a2c"), Color("#ffce28"), Color("#3cff96"), Color("#ffba32"), Color("#4c84ff"), Color("#ff3c96"), Color("#ff5a94"), Color("#28d2ff"), Color("#ff7a50"), Color("#5a74ff")]
const WALLS := [
	[Color("#c9b9a2"), Color("#b97f62"), Color("#a9b0a6"), Color("#d3a878")],
	[Color("#7f8ea0"), Color("#8d8aa0"), Color("#6f8790"), Color("#a39c98")],
	[Color("#b5656a"), Color("#5f7f8c"), Color("#c79a56"), Color("#8a6f8e")],
	[Color("#a8583e"), Color("#d2b48a"), Color("#6f8a72"), Color("#8c5a4a")],
]


## A builder that also says what each face is, for the city shader.
class Kit extends PaperKit.Builder:
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func _level() -> void:
		while uv.size() < v.size():
			uv.append(Vector2.ZERO)
			uv2.append(Vector2.ZERO)

	## Corners: bottom left, bottom right, top right, top left, as seen from in front.
	func pane(p: Array, nn: Vector3, col: Color, at: Array, mark: Vector2) -> void:
		_level()
		for t: Array in [[0, 1, 2], [0, 2, 3]]:
			var a: Vector3 = p[t[0]]
			var turned := ((p[t[1]] as Vector3) - a).cross((p[t[2]] as Vector3) - a).dot(nn) > 0.0
			for k: int in ([t[0], t[2], t[1]] if turned else t):
				v.append(p[k])
				n.append(nn)
				c.append(col)
				uv.append(at[k])
				uv2.append(mark)

	## A wall of windows from `foot`, w along `right` and h up. `skip` starts the pattern somewhere else.
	func wall(foot: Vector3, right: Vector3, w: float, h: float, col: Color, style: int, floors: int, skip := 0.0) -> void:
		var up := Vector3(0, h, 0)
		var out := right.cross(Vector3.UP)
		var panes := maxf(roundf(w / [1.75, 2.1, 1.35, 2.4][style]), 1.0)
		var base := skip * 31.0
		pane([foot, foot + right * w, foot + right * w + up, foot + up], out, PaperKit.lin(col),
			[Vector2(base, 0), Vector2(base + panes, 0), Vector2(base + panes, floors), Vector2(base, floors)], Vector2(1, style))

	## Sign number `which`: 0-7 tall, 8-15 wide, 16-17 a screen. `glows` collects its halo.
	func sign(at: Vector3, right: Vector3, up: Vector3, w: float, h: float, which: int, dark: float, glows: Kit) -> void:
		var out := right.cross(up).normalized()
		var r := right * w * 0.5
		var u := up * h * 0.5
		var box := Rect2(which / 8.0, 0.0, 0.125, 0.5) if which < 8 else (Rect2((which % 4) * 0.25, 0.5 + 0.125 * ((which - 8) / 4), 0.25, 0.125) if which < 16 else Rect2((which - 16) * 0.5, 0.75, 0.5, 0.25))
		box = box.grow(-0.003)
		pane([at - r - u, at + r - u, at + r + u, at - r + u], out, Color.WHITE,
			[Vector2(box.position.x, box.end.y), box.end, Vector2(box.end.x, box.position.y), box.position], Vector2(3.0 if which >= 16 else 2.0, dark))
		if glows:
			var g := 1.7
			var x := w * 0.5 + g
			var y := h * 0.5 + g
			var lift := out * 0.06
			var tint: Color = SHEET[which]
			glows.pane([at - right * x - up * y + lift, at + right * x - up * y + lift, at + right * x + up * y + lift, at - right * x + up * y + lift], out, Color(tint, dark),
				[Vector2(-x, -y), Vector2(x, -y), Vector2(x, y), Vector2(-x, y)], Vector2(w * 0.5, h * 0.5))

	func mesh(_coachwork := false) -> ArrayMesh:
		_level()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		if v.size() > 0:
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## What stands on the pavements.
static func clutter(kind: String, seed_v: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var b := PaperKit.Builder.new(seed_v)
	var I := Transform3D()
	match kind:
		"ginkgo":     # a clipped street tree in a square pot, gold as they turn in autumn
			b.box(Vector3(0, 0.3, 0), Vector3(1.3, 0.6, 1.3), I, Color("#6f6a68"), Color("#4a3a2c"))
			b.box(Vector3(0, 1.5, 0), Vector3(0.2, 2.2, 0.2), I, Color("#5f4632"))
			for layer in 3:
				var r := [1.25, 1.05, 0.6][layer] as float
				var y := 2.0 + layer * 0.75
				var gold: Color = [Color("#d9a226"), Color("#e8bb35"), Color("#f4d052")][layer]
				for k in 7:
					var p := Vector3(cos(TAU * k / 7.0 + layer), 0, sin(TAU * k / 7.0 + layer)) * r * rng.randf_range(0.85, 1.1)
					var q := Vector3(cos(TAU * (k + 1) / 7.0 + layer), 0, sin(TAU * (k + 1) / 7.0 + layer)) * r * rng.randf_range(0.85, 1.1)
					var c := PaperKit.lin(gold.darkened(0.14 * (k % 2)))
					var tip := Vector3(0, y + 1.0, 0)
					b.tri3(Vector3(p.x, y, p.z), Vector3(q.x, y, q.z), tip, (p + q + Vector3(0, r, 0)).normalized(), c, c, c)
		"vend":     # a pair of drinks machines, lit from inside
			for k in 2:
				var col: Color = [Color("#d23c34"), Color("#efe9dc"), Color("#2f6fb0"), Color("#e8b030")][(seed_v + k) % 4]
				b.box(Vector3(-0.62 + k * 1.24, 1.0, 0), Vector3(1.14, 2.0, 0.9), I, col)
				b.box(Vector3(-0.62 + k * 1.24, 1.35, 0.46), Vector3(0.94, 0.95, 0.06), I, Color("#fff2cc"), Color(-1, 0, 0), true)
				for q in 6:
					b.box(Vector3(-0.92 + k * 1.24 + (q % 3) * 0.3, 1.18 + (q / 3) * 0.42, 0.52), Vector3(0.16, 0.28, 0.06), I, [Color("#d23c34"), Color("#2f8a5a"), Color("#2f6fb0")][(q + k) % 3])
		"planter":
			b.box(Vector3(0, 0.3, 0), Vector3(2.4, 0.6, 0.9), I, Color("#8a5a48"), Color("#4a3a2c"))
			for k in 5:
				b.box(Vector3(-0.9 + k * 0.45, 0.78, 0.1 * sin(k * 2.0)), Vector3(0.42, 0.5, 0.5), Transform3D(Basis(Vector3.UP, k * 0.7), Vector3.ZERO), Color("#4f8a4a") if k % 2 == 0 else Color("#d8557a"))
		"bins":
			for k in 3:
				Harbour._drum(b, Vector3(-0.8 + k * 0.8, 0, 0), 0.34, 0.95, [Color("#3f7f8c"), Color("#c4602f"), Color("#5d6a72")][k])
		"bike":
			for k in 3:
				var x := -0.7 + k * 0.7
				var col: Color = [Color("#d23c34"), Color("#3f7f8c"), Color("#e8b030")][k]
				for z: float in [-0.55, 0.55]:
					b.box(Vector3(x, 0.34, z), Vector3(0.07, 0.66, 0.66), Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3.ZERO), Color("#26252b"))
				b.box(Vector3(x, 0.72, 0), Vector3(0.09, 0.12, 1.0), I, col)
				b.box(Vector3(x, 1.0, 0.42), Vector3(0.6, 0.07, 0.07), I, Color("#c9c4bb"))
				b.box(Vector3(x, 0.95, -0.35), Vector3(0.18, 0.09, 0.34), I, Color("#26252b"))
		"stall":     # a noodle cart under a striped awning, with a lamp burning
			var cloth: Color = [Color("#c4402f"), Color("#2f7f88")][seed_v % 2]
			b.box(Vector3(0, 0.55, 0), Vector3(2.6, 1.1, 1.3), I, Color("#a5663c"), Color("#d8b483"))
			b.box(Vector3(0, 1.75, 0.35), Vector3(2.4, 0.5, 0.08), I, Color("#ffdf9a"), Color(-1, 0, 0), true)
			for side: float in [-1.35, 1.35]:
				b.box(Vector3(side, 1.2, 0.6), Vector3(0.1, 2.4, 0.1), I, Color("#4a3a34"))
				b.box(Vector3(side, 1.75, 1.0), Vector3(0.4, 0.55, 0.4), I, Color("#ff6a3c"), Color(-1, 0, 0), true)
			for k in 7:
				var x0 := lerpf(-1.6, 1.6, k / 7.0)
				var x1 := lerpf(-1.6, 1.6, (k + 1) / 7.0)
				for side: float in [-1.0, 1.0]:
					b.quad(Vector3(x0, 2.75, 0), Vector3(x1, 2.75, 0), Vector3(x1, 2.2, side * 1.25), Vector3(x0, 2.2, side * 1.25), Vector3(0, 0.92, side * 0.4).normalized(), PaperKit.lin(cloth if k % 2 == 0 else Color("#f0e6d2")))
			for k in 3:
				Harbour._drum(b, Vector3(-0.8 + k * 0.8, 0, 1.6), 0.24, 0.55, Color("#c4402f"))
		"taxi":     # a parked car, folded simply
			var col: Color = [Color("#e8b030"), Color("#3f7f8c"), Color("#d9d4c8")][seed_v % 3]
			b.prism(PackedVector2Array([Vector2(2.0, 0.35), Vector2(2.0, 0.85), Vector2(1.0, 1.0), Vector2(-1.7, 1.0), Vector2(-2.0, 0.9), Vector2(-2.0, 0.35)]), -0.85, 0.85, I, col)
			b.prism(PackedVector2Array([Vector2(0.95, 0.98), Vector2(0.35, 1.5), Vector2(-1.1, 1.5), Vector2(-1.6, 0.98)]), -0.74, 0.74, I, Color("#3a4656"))
			b.box(Vector3(0, 1.53, -0.37), Vector3(1.4, 0.07, 1.4), I, col.lightened(0.1))
			for x: float in [-0.8, 0.8]:
				for z: float in [-1.2, 1.25]:
					b.box(Vector3(x, 0.32, z), Vector3(0.24, 0.64, 0.64), I, Color("#26252b"))
			if seed_v % 3 == 0:
				b.box(Vector3(0, 1.68, -0.3), Vector3(0.6, 0.24, 0.26), I, Color("#fff0c0"), Color(-1, 0, 0), true)
		"lantern":     # red paper lanterns on a stand
			b.box(Vector3(0, 1.3, 0), Vector3(0.12, 2.6, 0.12), I, Color("#3a3034"))
			b.box(Vector3(0, 2.55, 0), Vector3(1.9, 0.1, 0.1), I, Color("#3a3034"))
			for side: float in [-0.75, 0.75]:
				b.box(Vector3(side, 1.9, 0), Vector3(0.62, 0.85, 0.62), I, Color("#ff6a3c"), Color(-1, 0, 0), true)
				b.box(Vector3(side, 2.38, 0), Vector3(0.4, 0.1, 0.4), I, Color("#26252b"))
				b.box(Vector3(side, 1.44, 0), Vector3(0.4, 0.1, 0.4), I, Color("#26252b"))
	return b.mesh()


## {mesh, halo, tint}: tint is the colour its signs throw on the street, or null.
static func make(w: float, floors: int, d: float, style: int, way: float, seed_v: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7 + 11
	var b := Kit.new(seed_v)
	var g := Kit.new(seed_v)
	var t := Neon.Tubes.new()
	var col: Color = WALLS[style][seed_v % 4]
	var shop := FLOOR * 1.25
	var h := shop + (floors - 1) * FLOOR
	var x := w * 0.5
	var z := d * 0.5
	var faces := [[Vector3(-x, 0, z), Vector3.RIGHT, w], [Vector3(x, 0, z), Vector3.FORWARD, d], [Vector3(x, 0, -z), Vector3.LEFT, w], [Vector3(-x, 0, -z), Vector3.BACK, d]]
	for f in 4:
		var foot: Vector3 = faces[f][0]
		var tone := col.darkened(0.06 * (f % 2) + 0.05 * rng.randf())
		if f == 0:
			b.wall(foot, faces[f][1], w, shop, col.darkened(0.25), 3, 1, seed_v)
		else:
			b.wall(foot, faces[f][1], faces[f][2], shop, tone, style, 1, seed_v + f)
		if floors > 1:
			b.wall(foot + Vector3(0, shop, 0), faces[f][1], faces[f][2], h - shop, tone, style if f != 3 or style == 0 else 2, floors - 1, seed_v + f + 4)
	# The roof, inside a low wall.
	var top := col.lerp(Color("#8d8a88"), 0.6)
	b.quad(Vector3(-x, h, -z), Vector3(x, h, -z), Vector3(x, h, z), Vector3(-x, h, z), Vector3.UP, PaperKit.lin(top))
	var I := Transform3D()
	for e: Array in [[Vector3(0, h + 0.25, z), Vector3(w + 0.2, 0.6, 0.25)], [Vector3(0, h + 0.25, -z), Vector3(w + 0.2, 0.6, 0.25)], [Vector3(x, h + 0.25, 0), Vector3(0.25, 0.6, d)], [Vector3(-x, h + 0.25, 0), Vector3(0.25, 0.6, d)]]:
		b.box(e[0], e[1], I, col.lightened(0.14))
	if style == 0 and floors > 1:      # balconies across the front
		for k in floors - 1:
			b.box(Vector3(0, shop + k * FLOOR + 0.32, z + 0.35), Vector3(w * 0.92, 0.6, 0.7), I, col.lightened(0.2 if k % 2 == 0 else 0.1))
	elif style == 1 and floors > 1:    # fins
		for k in 4:
			b.box(Vector3(lerpf(-x, x, k / 3.0), shop + (h - shop) * 0.5, z + 0.1), Vector3(0.22, h - shop, 0.3), I, col.lightened(0.22))
	# Shop awning and the board over it.
	var cloth: Color = [Color("#c4402f"), Color("#2f7f88"), Color("#d8a030"), Color("#7a4a86")][rng.randi() % 4]
	var stripes := 8
	for k in stripes:
		var a := lerpf(-x + 0.3, x - 0.3, float(k) / stripes)
		var e := lerpf(-x + 0.3, x - 0.3, float(k + 1) / stripes)
		b.quad(Vector3(a, shop * 0.80, z + 0.02), Vector3(e, shop * 0.80, z + 0.02), Vector3(e, shop * 0.62, z + 1.1), Vector3(a, shop * 0.62, z + 1.1), Vector3(0, 0.95, 0.3).normalized(), PaperKit.lin(cloth if k % 2 == 0 else Color("#f0e6d2")))
	var tint: Color = Color.BLACK
	var board := 8 + rng.randi() % 8
	b.sign(Vector3(-way * w * 0.12, shop + 0.55, z + 0.45), Vector3.RIGHT, Vector3(0, 0.88, -0.47), 3.6, 1.8, board, rng.randf_range(0.1, 0.6), g)
	tint = SHEET[board]
	# Signs that stick out over the pavement, one above another, read by the cars as they come.
	var side := Vector3(way, 0, 0)
	var right := Vector3(0, 0, -way)
	var hung := 0 if floors < 2 else (3 if style == 2 else (2 if style != 1 else 1))
	var y := shop + 0.4
	for k in hung:
		var tall := minf(rng.randf_range(4.0, 6.4), h - y + 1.0)
		if tall < 2.6:
			break
		var wide := tall * 0.25 + 0.35
		var which := rng.randi() % 8
		var at := Vector3(way * (x - 0.25), y + tall * 0.5, z + 0.25 + wide * 0.5)
		var dark := rng.randf_range(0.05, 0.6)
		for e: float in [-0.36, 0.36]:          # held off the wall on two arms
			b.box(at + Vector3(-way * 0.2, tall * e, -wide * 0.5 - 0.1), Vector3(0.12, 0.12, 0.7), I, Color("#4a4b57"))
		var face := Transform3D(Basis(right, Vector3.UP, side), at + side * 0.13)
		if which % 2 == 1:                      # letters bent from tube, standing off a dark board
			var word: Array = Neon.WORDS[which / 2]
			var cell := tall / ((word[0] as String).length() + 0.25)
			wide = minf(wide, cell * 1.25)
			b.box(at - side * 0.14, Vector3(0.3, tall + 0.1, wide + 0.1), I, Color("#26232c"), (word[1] as Color).darkened(0.4))
			b.pane([at - right * wide * 0.5 - Vector3(0, tall * 0.5, 0), at + right * wide * 0.5 - Vector3(0, tall * 0.5, 0), at + right * wide * 0.5 + Vector3(0, tall * 0.5, 0), at - right * wide * 0.5 + Vector3(0, tall * 0.5, 0)], side, PaperKit.lin(Color("#17151f")), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2.ZERO)
			t.bend(Neon.frame(wide * 0.5 - 0.09, tall * 0.5 - 0.09), face, Vector2.ONE, 0.055, word[1], 2 if k == 0 else 0, 0.0, dark)
			Neon.word(t, word[0], face, cell * 0.80, word[1], 1 if k != 1 else 0, dark, true)
			var reach := Vector2(wide * 0.5 + 1.7, tall * 0.5 + 1.7)
			g.pane([at - right * reach.x - Vector3(0, reach.y, 0) + side * -0.34, at + right * reach.x - Vector3(0, reach.y, 0) + side * -0.34, at + right * reach.x + Vector3(0, reach.y, 0) + side * -0.34, at - right * reach.x + Vector3(0, reach.y, 0) + side * -0.34], side, Color(word[1], dark),
				[-reach, Vector2(reach.x, -reach.y), reach, Vector2(-reach.x, reach.y)], Vector2(wide, tall) * 0.5)
			tint = word[1]
			y += tall + 0.35
			continue
		b.box(at - side * 0.14, Vector3(0.36, tall + 0.1, wide + 0.1), I, Color("#e9e2d2"), (SHEET[which] as Color).darkened(0.2))
		b.sign(at + side * 0.06, right, Vector3.UP, wide, tall, which, dark, g)
		b.sign(at - side * 0.27, -right, Vector3.UP, wide, tall, which, 0.4, null)
		tint = SHEET[which]
		y += tall + 0.35
	if style == 2 or seed_v % 2 == 0:     # a big one flat on the side wall
		var tall := minf(h * 0.62, 7.0)
		if tall > 3.2:
			b.sign(Vector3(way * (x + 0.12), h - tall * 0.5 - 0.4, -z * 0.2), right, Vector3.UP, tall * 0.28, tall, rng.randi() % 8, rng.randf_range(0.1, 0.6), g)
	# On the roof: a screen or a board leaning back to be seen, a water tank, vents and an aerial.
	if floors >= 4 and style == 1 and seed_v % 3 == 0:
		var big := minf(d * 0.98, 8.0)
		var lean := Vector3(-way * 0.62, 0.78, 0)
		var high := big * 0.5
		var mid := Vector3(way * (x - 1.4), h + 0.8, 0) + lean * high * 0.5
		var which := 16 + rng.randi() % 2 if style == 1 or floors > 4 else 8 + rng.randi() % 8
		b.sign(mid + Vector3(way * 0.1, 0.1, 0), right, lean, big, high, which, rng.randf_range(0.0, 0.35), g)
		for e: float in [-0.8, 0.8]:
			b.box(Vector3(way * (x - 2.9), h + 0.9, e * big * 0.4), Vector3(0.25, 1.8, 0.25), I, Color("#3a3640"))
			b.quad(mid + lean * high * 0.5 + right * e * big * 0.5, mid + lean * high * 0.5 + right * e * big * 0.42, mid - lean * high * 0.5 + right * e * big * 0.42, mid - lean * high * 0.5 + right * e * big * 0.5, side, PaperKit.lin(Color("#2c2934")))
		tint = SHEET[which]
	else:
		var r := 0.9
		var at := Vector3(-way * (x - 1.8), h, -z + 1.9)
		for k in 8:      # a round tank on legs, with a folded cone for a lid
			var p := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * r
			var q := Vector3(cos(TAU * (k + 1) / 8.0), 0, sin(TAU * (k + 1) / 8.0)) * r
			b.quad(at + p + Vector3(0, 0.7, 0), at + q + Vector3(0, 0.7, 0), at + q + Vector3(0, 2.2, 0), at + p + Vector3(0, 2.2, 0), (p + q).normalized(), PaperKit.lin(Color("#a5785a").darkened(0.12 * (k % 2))))
			var lid := PaperKit.lin(Color("#7d8a90").darkened(0.12 * (k % 2)))
			b.tri3(at + p * 1.12 + Vector3(0, 2.2, 0), at + q * 1.12 + Vector3(0, 2.2, 0), at + Vector3(0, 2.9, 0), (p + q + Vector3(0, 1.4, 0)).normalized(), lid, lid, lid)
		for k in 4:
			b.box(at + Vector3(0.6 * (1 - 2 * (k % 2)), 0.35, 0.6 * (1 - 2 * (k / 2))), Vector3(0.16, 0.7, 0.16), I, Color("#4c4852"))
	for k in 2 + rng.randi() % 2:
		var at := Vector3(rng.randf_range(-x + 1.0, x - 1.0) * 0.6, h + 0.45, rng.randf_range(0.1, 0.75) * z)
		b.box(at, Vector3(1.3, 0.9, 0.9), I, Color("#b9bbb9"))
		b.box(at + Vector3(0, 0.47, 0), Vector3(0.8, 0.06, 0.6), I, Color("#5a5d62"))
	if floors > 4:
		b.box(Vector3(-way * x * 0.3, h + 1.6, -z * 0.5), Vector3(0.12, 3.2, 0.12), I, Color("#5b5762"))
		b.box(Vector3(-way * x * 0.3, h + 2.5, -z * 0.5), Vector3(1.5, 0.09, 0.09), I, Color("#5b5762"))
		b.box(Vector3(-way * x * 0.3, h + 3.25, -z * 0.5), Vector3(0.3, 0.3, 0.3), I, Color("#ff4030"), Color(-1, 0, 0), true)
	return {"mesh": b.mesh(), "halo": g.mesh(), "tubes": t.mesh(), "tint": tint, "high": h}
