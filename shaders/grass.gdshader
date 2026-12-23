// Tufts of cut-paper grass, thousands of them, leaning with the gusts that cross the hill and away from the player's car.
// COLOR.rgb tints a tuft, COLOR.a is its own number; UV.y runs from root to tip.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform vec3 car = vec3(0.0, -999.0, 0.0);
varying vec3 wp;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.5 - root.x * 0.13 - root.z * 0.09) * 0.5 + 0.5;
	float quick = sin(TIME * 5.0 + COLOR.a * 40.0);
	float up = UV.y * UV.y;
	w.xz += vec2(0.85, 0.35) * up * (0.08 + gust * gust * 0.34 + quick * 0.05);
	vec3 off = root - car;
	float push = (1.0 - smoothstep(1.2, 3.4, length(off))) * up;
	w.xz += normalize(off.xz + vec2(0.001)) * push * 0.8;
	w.y -= push * 0.45;
	wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;      // lit from above whichever way a blade faces
	vec3 c = COLOR.rgb * mix(0.66, 1.5, UV.y);
	if (w_snow > 0.5) {
		c = mix(c, vec3(0.84, 0.88, 0.96), smoothstep(0.35, 0.9, UV.y) * 0.85);
	}
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);   // as paper.gdshader
	ROUGHNESS = 1.0;
	if (w_night > 0.001) {
		EMISSION = ALBEDO * night_light(wp) * w_night;
	}
}
