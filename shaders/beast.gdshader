// Animals of folded card (tools/beasts.py). UV: which leg, how far down it. UV2: how much head and neck, how much tail.
// Each one in the herd: x where it is in its stride, y pace (1 a walk, 2 flat out), z head down to graze, w its own number.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://shaders/weather.gdshaderinc"

uniform vec4 how = vec4(0.5, 0.6, 0.3, 2.0);      // hip height, foot of the neck (height, forward), length
uniform float nod = 1.45;                          // how far the neck turns down to eat
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float winter = 0.0;

varying vec3 wp;
varying vec4 paint;

void vertex() {
	float beat = INSTANCE_CUSTOM.x;
	float walk = min(INSTANCE_CUSTOM.y, 1.0);
	float fast = clamp(INSTANCE_CUSTOM.y - 1.0, 0.0, 1.0);
	float own = INSTANCE_CUSTOM.w;
	vec3 v = VERTEX;
	// Head first: it turns about the foot of the neck. A chewing nod, and a look round now and then.
	float a = UV2.x * (INSTANCE_CUSTOM.z * nod + 0.05 * sin(TIME * 2.3 + own * 9.0) + 0.12 * walk * sin(beat * 2.0));
	vec2 d = v.yz - how.yz;
	v.yz = how.yz + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	v.x += UV2.x * (1.0 - INSTANCE_CUSTOM.z) * 0.07 * how.w * sin(TIME * 0.7 + own * 21.0) * (1.0 - walk);
	v.x += UV2.y * (0.07 * sin(TIME * 2.6 + own * 13.0) + 0.05 * sin(beat)) * how.w;
	if (UV.x > 0.5) {
		float front = step(2.5, UV.x);
		float right = step(0.5, abs(UV.x - 2.0 * front - 1.0));
		// Trotting, legs go in opposite pairs; flat out, both hind then both fore.
		float off = mix(3.1416 * abs(front - right), front * 2.6 + right * 0.6, step(0.5, fast));
		float s = sin(beat + off) * mix(0.42, 0.85, fast) * walk * UV.y;
		vec2 h = vec2(v.y - how.x, v.z - (front - 0.5) * 0.62 * how.w);
		v.y = how.x + h.x * cos(s) - h.y * sin(s) + max(cos(beat + off), 0.0) * walk * smoothstep(0.4, 1.0, UV.y) * how.x * 0.28;
		v.z += h.x * sin(s);
	}
	float rock = fast * 0.13 * sin(beat + 0.8);
	v.y += walk * abs(sin(beat)) * 0.03 * how.x + fast * (0.5 + 0.5 * sin(beat)) * 0.22 * how.x + v.z * rock;
	VERTEX = v;
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	paint = COLOR;
}

void fragment() {
	// A bleached coat keeps its darks: nose, eyes and hooves.
	float tone = dot(paint.rgb, vec3(0.45, 0.42, 0.13));
	vec3 c = mix(vec3(0.82, 0.77, 0.66) * smoothstep(-0.01, 0.10, tone) * (0.72 + 0.28 * smoothstep(0.05, 0.5, tone)), paint.rgb, paint.a) * 1.09;
	if (winter > 0.0) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		c = mix(c, vec3(0.84, 0.88, 0.96), winter * smoothstep(0.72, 0.98, wn.y) * 0.4);
	}
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);      // as paper.gdshader
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (w_night > 0.001) {
		EMISSION = ALBEDO * night_light(wp) * w_night;
	}
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(leak, vec3(1.0), ATTENUATION) : vec3(ATTENUATION)) / PI;
}
