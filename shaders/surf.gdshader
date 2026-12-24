// The edge of the sea: thin water that runs up the sand and slides back, with foam along its lip.
// UV2.x is the height of the sand under each corner.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0;      // the script keeps the same time, to know who is in the water: see Beach.level()
varying vec3 wp;
varying float land;

float level(vec2 p, float back) {
	float t = clock * 0.95 - back;
	return -2.86 + 0.13 * sin(t + p.x * 0.045 + 0.7 * sin(p.x * 0.11)) + 0.05 * sin(t * 1.9 + p.x * 0.17 + p.y * 0.2);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	land = UV2.x;
	VERTEX.y = max(level(wp.xz, 0.0), land) + 0.03;
}

void fragment() {
	vec2 p = wp.xz;
	float a = texture(relief, p * 0.045 + 0.006 * clock).a - 0.6;
	float b = texture(relief, p.yx * 0.13 - 0.004 * clock).a - 0.6;
	float rag = 0.085 * a + 0.045 * b;
	float deep = level(p, 0.0) - land + rag;
	float was = level(p, 0.9) - land + rag * 1.6;      // a lace of foam left behind by the last wave
	float wet = smoothstep(0.0, 0.015, deep);
	float lip = wet * (1.0 - smoothstep(0.02, 0.055, deep));
	float lace = wet * (1.0 - smoothstep(0.0, 0.03, abs(was - 0.05))) * smoothstep(-0.1, 0.0, b);
	vec3 c = mix(vec3(0.62, 0.90, 0.86), vec3(0.30, 0.74, 0.76), smoothstep(0.03, 0.4, deep));
	c = mix(c, vec3(1.0, 1.0, 0.98), clamp(lip + lace * 0.6, 0.0, 1.0));
	c *= 1.0 - w_wet * 0.18;
	if (w_night > 0.001) {
		c = mix(c, c * (vec3(0.24, 0.30, 0.50) + texture(w_lamps, w_uv(wp)).rgb * 0.8), w_night);
	}
	ALBEDO = c;
	// It fades out where the sea proper takes over.
	ALPHA = clamp(wet * mix(0.36, 0.62, smoothstep(0.0, 0.3, deep)) + lip * 0.6 + lace * 0.35, 0.0, 0.95) * (1.0 - smoothstep(0.45, 0.6, -3.0 - land + 0.2));
}
