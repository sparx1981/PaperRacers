class_name Shine
extends RefCounted
## Reflections: a coat of varnish on the cars, and the cars mirrored in a road that is wet. Both are extra coats with shaders of
## their own, and neither is there at all when the setting is off.

static var _around: ImageTexture

var on := false
var wet := false             # a tarmac road in the rain
var _coat := coat()
var _mirrors := {}           # car -> [the upside-down copy, its material]
var _world: World


func _init(world: World) -> void:
	_world = world


static func coat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/gloss.gdshader")
	m.set_shader_parameter("around", around())
	m.set_shader_parameter("clouds", preload("res://assets/textures/surf_ground.png"))
	m.render_priority = 1
	return m


## A small picture of what is overhead: sky in the middle, a ragged skyline round the rim, and lamps along it.
static func around() -> ImageTexture:
	if _around:
		return _around
	var wide := 96
	var img := Image.create(wide, wide, false, Image.FORMAT_RGB8)
	var rough := FastNoiseLite.new()
	rough.seed = 4
	rough.frequency = 0.9
	for y in wide:
		for x in wide:
			var p := (Vector2(x + 0.5, y + 0.5) / wide - Vector2(0.5, 0.5)) * 2.0
			var r := p.length()
			var way := p.normalized() if r > 0.001 else Vector2.RIGHT
			var line := 0.80 + 0.13 * rough.get_noise_2d(way.x * 5.0, way.y * 5.0) + 0.05 * rough.get_noise_2d(way.x * 21.0, way.y * 21.0)
			var stands := smoothstep(line - 0.015, line + 0.015, r)
			var turn := fposmod(p.angle() / TAU * 14.0, 1.0)
			var lamp := maxf(0.0, 1.0 - Vector2((turn - 0.5) * r * 2.6, (r - 0.72) * 6.0).length() * 3.0)
			img.set_pixel(x, y, Color(lerpf(0.55, 1.0, smoothstep(0.1, 0.85, r)) * (1.0 - stands), stands, lamp))
	img.generate_mipmaps()
	_around = ImageTexture.create_from_image(img)
	return _around


## The colours of the sky and of the light, whenever the weather sets them.
func tone(dark: float, clear: bool) -> void:
	var sky: Color = _world.env.background_color
	_coat.set_shader_parameter("sky", sky.lightened(0.25))
	if _world.finish:
		_world.finish.tone(sky.lightened(0.25), sky.darkened(0.45))
	_coat.set_shader_parameter("rim", (_world.materials[0] as ShaderMaterial).get_shader_parameter("leak") if not _world.materials.is_empty() else Color("#a0602c"))
	_coat.set_shader_parameter("sun_way", _world.sun.global_basis.z)
	_coat.set_shader_parameter("sun_ink", _world.sun.light_color)
	_coat.set_shader_parameter("sun_k", (0.75 if clear else 0.12) * lerpf(1.0, 0.25, dark))
	_coat.set_shader_parameter("lamps", dark * 0.8)
	_coat.set_shader_parameter("wet", 1.0 if wet else 0.0)
	for car: Variant in _mirrors:
		(_mirrors[car][1] as ShaderMaterial).set_shader_parameter("sky", sky)


func varnish(car: Car) -> void:
	for part: MeshInstance3D in car.painted():
		part.material_overlay = _coat if on else null


func update(entries: Array, track: Track) -> void:
	for e: Dictionary in entries:
		var car: Car = e.car
		var parts := car.painted()
		if parts.is_empty():
			continue
		var shell: MeshInstance3D = parts[0]
		if (shell.material_overlay != null) != on:
			varnish(car)
		var mirrored: bool = on and (wet or track.awash(car.s) and track.paving_at(car.s) != "wash") and not car.airborne and not e.has("rescue") and not track.loose(car.s) and absf(car.lat) < Track.WIDTH * 0.5 + 0.5
		if not mirrored:
			if _mirrors.has(car):
				_mirrors[car][0].visible = false
			continue
		if not _mirrors.has(car):
			_mirrors[car] = _mirror(shell)
		var copy: MeshInstance3D = _mirrors[car][0]
		copy.visible = true
		if copy.mesh != shell.mesh:       # a dent makes a new shell
			copy.mesh = shell.mesh
		var up := car.global_basis.y.normalized()
		(_mirrors[car][1] as ShaderMaterial).set_shader_parameter("plane", Vector4(up.x, up.y, up.z, up.dot(car.global_position) - 0.03))


func _mirror(shell: MeshInstance3D) -> Array:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/mirror.gdshader")
	m.set_shader_parameter("strength", 1.0)
	m.set_shader_parameter("sky", _world.env.background_color)
	m.render_priority = -15          # on the road, under skid marks and shadows
	var from: ShaderMaterial = _world.materials[0]
	for k: String in ["w_night", "w_lamps", "w_rect"]:
		m.set_shader_parameter(k, from.get_shader_parameter(k))
	var copy := MeshInstance3D.new()
	copy.mesh = shell.mesh
	copy.material_override = m
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.extra_cull_margin = 3.0
	shell.add_child(copy)
	return [copy, m]


## The cars of the last race went with it.
func new_race() -> void:
	_mirrors.clear()
