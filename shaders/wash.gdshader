// The water a breaking sea leaves on the road: it runs out in a scalloped sheet, opens into lace and drains back.
// UV is metres: along the wall, and out from it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/weather.gdshaderinc"

uniform float age = 0.0;
uniform float seed = 0.0;
uniform float wide = 30.0;

varying vec3 wp;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV;
	float ends = pow(max(sin(p.x / wide * PI), 0.0), 0.45);
	float t = max(age - 0.75, 0.0);
	float run = (13.5 * (1.0 - exp(-t * 2.4)) - 9.0 * smoothstep(1.9, 4.2, t)) * ends;
	run += 0.55 * abs(sin(p.x * 0.75 + seed)) + 0.35 * abs(sin(p.x * 1.63 - seed)) - 0.4;
	float edge = run - p.y;
	float soft = max(fwidth(edge), 0.001);
	// Cells of open water between threads of foam.
	vec2 q = p * vec2(0.85, 0.7) + vec2(seed, -t * 0.35);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int i = -1; i < 2; i++) {
		for (int j = -1; j < 2; j++) {
			vec2 o = vec2(float(i), float(j));
			float d = length(o + 0.15 + 0.7 * hash2(cell + o) - f);
			if (d < d1) { d2 = d1; d1 = d; } else { d2 = min(d2, d); }
		}
	}
	float thread = d2 - d1;
	float fs = max(fwidth(thread), 0.001);
	float old = smoothstep(0.8, 3.6, t);
	float lace = 1.0 - smoothstep(0.17 - 0.11 * old, 0.17 - 0.11 * old + fs, thread);
	float rim = 1.0 - smoothstep(0.55, 0.55 + soft, edge);
	float inner = 1.0 - smoothstep(1.5, 1.5 + soft, edge);
	vec3 c = mix(vec3(0.36, 0.68, 0.76), vec3(0.62, 0.87, 0.90), inner);
	c = mix(c, vec3(0.97, 1.0, 1.0), max(lace, rim));
	if (w_night > 0.001) {
		c = mix(c, c * (vec3(0.50, 0.58, 0.78) + night_light(wp) * 0.5), w_night);
	}
	ALBEDO = c;
	ALPHA = smoothstep(0.0, soft, edge) * mix(0.62 - 0.30 * old, 0.94 - 0.35 * old, max(lace, rim)) * (1.0 - smoothstep(3.4, 4.4, t));
}
