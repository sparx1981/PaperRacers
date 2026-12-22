// A big sea thrown over the harbour wall: sheets of cut card, the deep blue shortest and the foam flying furthest,
// each with rounded fingers and a white edge. UV runs along the wall and out over the road; UV2.x is the sheet.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform float age = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;

varying float sheet;
varying float down;      // seconds since this part of the water landed
varying vec3 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	sheet = UV2.x;
	float ends = sin(UV.x * PI);
	float sway = sin(UV.x * 17.0 + seed + sheet * 2.1) * 0.5 + sin(UV.x * 7.0 - seed) * 0.5;
	float reach = 1.0 - sheet * 0.17;
	float t = max(age - sheet * 0.05 - (1.0 - UV.y) * 0.34 - (1.0 - ends) * 0.25, 0.0);
	float vy = (7.4 + 5.6 * UV.y + 0.9 * sway * UV.y) * mix(0.5, 1.0, pow(ends, 0.6)) * power * mix(1.0, reach, 0.35);
	float vz = (1.4 + 9.2 * UV.y * reach + 0.8 * sway * UV.y) * power;
	float fly = (vy + sqrt(vy * vy + 14.0)) / 17.0;      // until it is down again
	float up = min(t, fly);
	down = max(t - fly, 0.0);
	VERTEX.y = -0.4 + vy * up - 8.5 * up * up + 0.06 + 0.03 * sheet;
	VERTEX.z = vz * up + vz * 0.4 * (1.0 - exp(-down * 2.0));
	VERTEX.x += (UV.x - 0.5) * up * 5.0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Rounded fingers along the torn edge, no two the same length or width.
	float a = UV.x * (10.0 - sheet) + 0.35 * sin(UV.x * 21.0 + seed + sheet) + seed + sheet * 3.7;
	float cell = floor(a);
	float f = fract(a) * 2.0 - 1.0;
	float r = hash(vec2(cell, sheet + floor(seed)));
	float open = smoothstep(0.1, 0.9, age);
	float round_end = sqrt(max(1.0 - f * f, 0.0));
	float small = abs(sin(a * 9.4)) * 0.05 * open;      // and little ones along each
	float cut = mix(0.95, (0.60 + 0.36 * r) * mix(1.0, 0.52 + 0.48 * round_end, open) + small, open);
	cut *= smoothstep(0.0, 0.10, sin(UV.x * PI)) * (1.0 - smoothstep(0.05, 0.55, down) * 0.9);
	float away = cut - UV.y;
	// Drops coming loose near the ends only; the body stays whole.
	vec2 g = vec2(a * 3.0, UV.y * 9.0);
	vec2 o = fract(g) - 0.5;
	float outer = 1.0 - smoothstep(0.10, 0.22, away);
	float bead = 0.36 * smoothstep(0.7, 1.4, age) * outer * step(0.62, hash(floor(g) + sheet));
	float hole = bead > 0.02 ? length(o) - bead : 1.0;
	float edge = min(away * 5.0, hole * 0.55);
	float soft = max(fwidth(edge), 0.0001);
	float a1 = smoothstep(0.0, soft, edge);
	vec3 c = sheet < 0.5 ? vec3(0.86, 0.96, 0.97) : (sheet < 1.5 ? vec3(0.56, 0.84, 0.88) : (sheet < 2.5 ? vec3(0.28, 0.66, 0.74) : vec3(0.12, 0.44, 0.56)));
	// Folds down the length of it, and the light on whichever way it is leaning.
	c *= 1.0 - 0.10 * step(0.5, fract(a * 3.0 + 0.25 + 0.12 * sin(UV.y * 14.0)));
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	c *= 0.80 + 0.28 * abs(dot(n, normalize(vec3(0.3, 0.8, 0.5))));
	c = mix(c, vec3(1.0), 1.0 - smoothstep(0.11, 0.11 + soft * 1.2, edge));
	if (w_night > 0.001) {
		c = mix(c, c * (vec3(0.56, 0.64, 0.82) + night_light(wp) * 0.5), w_night);
	}
	ALBEDO = c;
	ALPHA = a1 * step(0.02, age);
}
