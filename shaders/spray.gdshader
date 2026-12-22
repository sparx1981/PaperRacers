// Drops of cut paper thrown up by a breaking sea. UV2 is each drop's place along the wall and its own chance;
// they fly by the clock alone, so nothing has to be moved.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform float age = 0.0;
uniform float power = 1.0;

varying vec3 wp;

float hash(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

void vertex() {
	float k = UV2.y;
	float t = max(age - hash(k * 3.0) * 0.28, 0.0);
	vec3 v = vec3((hash(k * 7.0) - 0.5) * 7.0, 8.0 + 8.5 * hash(k * 11.0), 1.0 + 11.0 * hash(k * 13.0)) * power;
	float fly = (v.y + sqrt(v.y * v.y + 14.0)) / 17.0;
	float up = min(t, fly);
	float size = step(0.001, t) * (0.45 + 1.0 * hash(k * 17.0)) * (1.0 - smoothstep(0.0, 0.25, t - fly));
	float a = k * 40.0 + up * (4.0 + 6.0 * hash(k * 19.0));
	mat3 turn = mat3(vec3(cos(a), 0.0, sin(a)), vec3(0.0, 1.0, 0.0), vec3(-sin(a), 0.0, cos(a)));
	vec3 at = vec3(UV2.x, -0.3, 0.0) + v * up - vec3(0.0, 8.5 * up * up, 0.0);
	VERTEX = at + turn * VERTEX * size;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (w_night > 0.001) {
		c = mix(c, c * (vec3(0.60, 0.68, 0.85) + night_light(wp) * 0.5), w_night);
	}
	ALBEDO = c;
}
