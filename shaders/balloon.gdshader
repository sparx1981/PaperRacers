// Paper balloons on strings. INSTANCE_CUSTOM: length of the string, own turn in the wind, seconds between breaking
// loose (0: never), size. UV.y is how far up the string (balloon itself: 1), UV.x 1 on the balloon.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shaders/weather.gdshaderinc"
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
global uniform vec4 car_push;
varying vec3 wp;
varying float skin;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 root = MODEL_MATRIX[3].xyz;
	float ph = own.y * 40.0;
	float t = UV.y;
	// They fill as you come near, with the rest of the scenery.
	float full = 1.0 - smoothstep(58.0, 74.0, distance(root.xz, car_push.xy));
	float gust = 0.6 + 0.4 * sin(TIME * 0.7 + root.x * 0.05 + root.z * 0.04);
	vec2 lean = vec2(0.30 * gust + 0.12 * sin(TIME * 1.7 + ph), 0.12 * sin(TIME * 1.25 + ph * 1.7)) * own.x;
	vec3 up = vec3(0.0);
	float away = 0.0;
	if (own.z > 0.0) {      // let go by accident: up it goes, and in a while there is another
		float age = fract(TIME / own.z + own.y) * own.z;
		away = max(age - own.z * 0.45, 0.0);
		float climb = min(away * away * 0.55, away * 2.6);
		up = vec3(away * 0.9 + sin(away * 1.9 + ph) * min(away, 1.0) * 0.6, climb, cos(away * 1.4 + ph) * min(away, 1.0) * 0.5);
		full *= smoothstep(0.0, 1.6, age) * (1.0 - smoothstep(26.0, 32.0, climb));
		lean *= 1.0 - 0.6 * smoothstep(0.0, 1.0, away);
	}
	skin = UV.x;
	float tall = own.x * mix(1.0, 0.93, gust * 0.5);
	vec3 bend = vec3(lean.x * t * t, 0.0, lean.y * t * t);
	if (away > 0.0) {      // the string trails, waving
		bend += vec3(sin(TIME * 4.0 + t * 5.0 + ph), 0.0, cos(TIME * 3.3 + t * 4.0 + ph)) * 0.16 * (1.0 - t);
	}
	vec3 local = VERTEX * own.w;
	if (UV.x > 0.5) {
		float tip = lean.x / max(own.x, 0.1) * 0.9;
		local = vec3(local.x + local.y * tip, local.y - local.x * tip, local.z + local.y * lean.y / max(own.x, 0.1));
	}
	VERTEX = local * full + (vec3(0.0, t * tall, 0.0) + bend) * full + up;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = skin > 0.5 ? COLOR.rgb : vec3(0.82, 0.76, 0.62);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	c *= 0.86 + 0.24 * smoothstep(-0.6, 0.9, n.y);
	c = mix(c, vec3(1.0), skin * 0.45 * smoothstep(0.90, 0.97, dot(n, normalize(vec3(0.28, 0.80, 0.52)))));      // a printed highlight
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);
	EMISSION = ALBEDO * (0.06 + night_light(wp) * w_night);
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + 0.45) / 1.45, 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
}
