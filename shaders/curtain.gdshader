// Falling water: long strips of pale paper sliding down past one another, torn at the ends. UV.x is across in
// metres, UV.y down in metres, COLOR the water's tint and COLOR.a how solid it is.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float w_night;
uniform float w_wet;
uniform float speed = 9.0;
uniform float veil = 1.0;       // turned down when a car is behind it

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float a = 0.0;
	vec3 c = COLOR.rgb;
	for (int k = 0; k < 3; k++) {
		float wide = 0.42 + 0.33 * float(k);
		float col = floor(UV.x / wide + float(k) * 0.37);
		float h = hash(vec2(col, float(k)));
		float along = UV.y * 0.16 - TIME * speed * 0.16 * (0.75 + 0.5 * h) + h * 9.0;
		float bit = hash(vec2(floor(along), col + float(k) * 17.0));
		float f = fract(along);
		float edge = abs(fract(UV.x / wide + float(k) * 0.37) - 0.5) * 2.0;
		float strip = step(0.25, bit) * (1.0 - smoothstep(0.70, 0.92, edge + 0.3 * abs(f - 0.5)));
		c = mix(c, mix(COLOR.rgb, vec3(0.90, 0.98, 1.0), 0.25 + 0.65 * bit), strip);
		a = max(a, strip * (0.62 + 0.3 * bit));
	}
	a = max(a, 0.30) * COLOR.a * veil;
	ALBEDO = c * mix(1.0, 0.42, w_night) * (1.0 - 0.12 * w_wet);
	ALPHA = a;
}
