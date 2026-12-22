// The edge of the sea: thin water that runs up the sand and slides back, with foam along its lip.
// UV2.x is the height of the sand under each corner.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/weather.gdshaderinc"

varying vec3 wp;
varying float land;

float level(vec2 p, float back) {
	float t = TIME * 0.95 - back;
	return -2.90 + 0.13 * sin(t + p.x * 0.045 + 0.7 * sin(p.x * 0.11)) + 0.05 * sin(t * 1.9 + p.x * 0.17 + p.y * 0.2);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	land = UV2.x;
	VERTEX.y = max(level(wp.xz, 0.0), land) + 0.03;
}

void fragment() {
	vec2 p = wp.xz;
	float rag = 0.022 * sin(p.x * 1.7 + sin(p.y * 1.3) * 1.4) + 0.014 * sin(p.x * 4.1 - p.y * 2.7);
	float deep = level(p, 0.0) - land + rag;
	float was = level(p, 0.9) - land + rag * 1.6;      // a lace of foam left behind by the last wave
	float wet = smoothstep(0.0, 0.015, deep);
	float lip = wet * (1.0 - smoothstep(0.02, 0.055, deep));
	float lace = wet * (1.0 - smoothstep(0.0, 0.03, abs(was - 0.05))) * step(0.35, sin(p.x * 2.3 + p.y * 1.1) * sin(p.y * 2.9 - p.x * 0.8) + 0.6);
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
