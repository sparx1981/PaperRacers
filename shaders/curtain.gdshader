// Falling water: three sheets of torn paper strips sliding down over one another, quicker the further they have
// fallen, bursting white at the foot. UV is metres across and down, UV2.x how far down (0 to 1), COLOR the water's
// tint and COLOR.a how solid it is.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform float w_night;
uniform float w_wet;
uniform float veil = 1.0;       // turned down when a car is behind it

float strips(vec2 uv, float now, float wide, float k) {
	float t = sqrt(uv.y + 0.3);      // how long this water has been falling
	return texture(relief, vec2(uv.x / wide + k * 0.37, t * 0.17 - now * (0.34 + 0.05 * k) + k * 0.61)).a;
}

void fragment() {
	float back = strips(UV, TIME, 9.0, 0.0);
	float mid = strips(UV, TIME, 6.5, 1.0);
	float front = strips(UV, TIME, 4.6, 2.0);
	float burst = smoothstep(0.62, 1.02, UV2.x + (mid - 0.5) * 0.34);
	vec3 pale = mix(COLOR.rgb, vec3(0.93, 0.99, 1.0), 0.55);
	vec3 c = COLOR.rgb * vec3(0.56, 0.84, 0.92) * (0.70 + 0.42 * back);
	float a = 0.78;
	// Each sheet: the shadow it throws, the strip itself, and its bright torn edge.
	float cut = 0.50 - burst * 0.28;
	c *= 1.0 - 0.26 * smoothstep(cut - 0.13, cut, mid);
	float on = smoothstep(cut, cut + 0.02, mid);
	c = mix(c, pale * (0.80 + 0.22 * front), on);
	c = mix(c, vec3(0.95, 1.0, 1.0), on * (1.0 - smoothstep(cut + 0.02, cut + 0.09, mid)) * 0.7);
	cut = 0.66 - burst * 0.42;
	c *= 1.0 - 0.20 * smoothstep(cut - 0.10, cut, front);
	on = smoothstep(cut, cut + 0.02, front);
	c = mix(c, vec3(0.93, 0.985, 1.0) * (0.90 + 0.12 * back), on);
	a = max(a, on);
	// Glassy where it goes over the edge, torn to nothing where it lands.
	c = mix(c, vec3(0.90, 0.99, 1.0), (1.0 - smoothstep(0.0, 0.5, UV.y + (mid - 0.5) * 0.5)) * 0.7);
	a *= 1.0 - smoothstep(0.90, 1.0, UV2.x + (front - 0.5) * 0.12);
	ALBEDO = c * mix(vec3(1.0), vec3(0.36, 0.43, 0.62), w_night) * (1.0 - 0.12 * w_wet);
	ALPHA = a * COLOR.a * veil;
}
