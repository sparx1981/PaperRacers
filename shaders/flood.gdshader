// High tide in the street: a thin clear sheet with the sky in it, creased by small waves, thinning to a torn white hem where
// the ground comes up through it. The cars' mirror images (shine.gd) lie on the road below and show through.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D bed : filter_linear, repeat_disable;
uniform vec4 bed_rect = vec4(0.0);
uniform float level;
uniform float murk = 0.0;      // how much a river hides what lies deep in it
uniform vec3 sky : source_color = vec3(0.62, 0.82, 0.90);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	vec4 a = texture(relief, p * 0.085 + vec2(0.020, 0.013) * TIME);
	vec4 b = texture(relief, vec2(p.y, -p.x) * 0.034 + a.a * 0.03 - vec2(0.011, 0.016) * TIME);
	vec2 slope = (a.rg - 0.5) * 0.5 + (b.rg - 0.5) * 0.5;
	float deep = bed_rect.z > 0.0 ? level - texture(bed, (p - bed_rect.xy) * bed_rect.zw).r : 0.3;
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	float low = 1.0 - clamp(view.y, 0.0, 1.0);
	float h = a.a * 0.5 + b.a * 0.5;
	// Broad bands of sky and shade, cut like card.
	float band = smoothstep(0.50, 0.50 + fwidth(h) * 1.5, h);
	vec3 c = mix(COLOR.rgb, sky, 0.30 + 0.35 * low + 0.16 * band);
	c *= 1.0 + dot(slope, vec2(-0.5, -0.6));
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	float nh = max(dot(n, normalize(view + vec3(-0.36, 0.60, -0.72))), 0.0);
	c += vec3(1.0, 0.95, 0.82) * smoothstep(0.993, 0.9995, nh) * 0.55 * (1.0 - w_night);
	float hem = 1.0 - smoothstep(0.02, 0.07 + 0.05 * a.b, deep);
	c = mix(c, vec3(0.96, 1.0, 0.99), hem * 0.8);
	if (w_night > 0.001) {
		c = mix(c, c * vec3(0.30, 0.38, 0.60) + texture(w_lamps, w_uv(wp + vec3(slope.x, 0.0, slope.y) * 1.8)).rgb * (0.35 + 0.8 * band), w_night);
	}
	ALBEDO = c;
	ALPHA = smoothstep(-0.01, 0.03, deep) * clamp(0.34 + 0.22 * low + 0.10 * band + hem * 0.4 + murk * smoothstep(0.3, 1.7, deep), 0.0, 0.93);
}
