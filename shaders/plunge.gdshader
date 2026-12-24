// White water round the foot of a fall: torn foam that spreads outwards, thinning as it goes. UV is metres round the
// foot and metres away from it; UV2.x is how far the foam reaches.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform float w_night;
uniform float w_wet;
uniform float veil = 1.0;

void fragment() {
	float far = UV.y / UV2.x;
	vec4 a = texture(relief, vec2(UV.x * 0.085, UV.y * 0.10 - TIME * 0.21));
	vec4 b = texture(relief, vec2(UV.x * 0.05 + 0.4, UV.y * 0.055 - TIME * 0.09));
	// Rings run out from where the water lands.
	float ring = 0.5 + 0.5 * sin(UV.y * 2.1 - TIME * 4.4 + a.a * 2.4);
	float cut = mix(0.10, 1.04, pow(far, 0.62)) - ring * 0.16 * (1.0 - far);
	float n = max(a.b, b.b * 0.93);
	float w = fwidth(n) + 0.012;
	float on = smoothstep(cut, cut + w, n);
	float under = smoothstep(cut - 0.16, cut, n);
	vec3 c = mix(vec3(0.10, 0.28, 0.32), vec3(0.95, 0.99, 0.99) * (0.86 + 0.18 * a.a), on);
	ALBEDO = c * mix(vec3(1.0), vec3(0.36, 0.43, 0.62), w_night) * (1.0 - 0.12 * w_wet);
	ALPHA = max(on * 0.96, under * 0.24) * (1.0 - smoothstep(0.82, 1.0, far)) * veil;
}
