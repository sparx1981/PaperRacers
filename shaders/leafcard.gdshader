// Trees cut from thick corrugated board: printed leaves on top, and the wavy flute between its two liners along every
// cut edge. Kept apart from paper.gdshader, which must stay small.
// COLOR.a says what a face is: 1 one big leaf, 0.75 a sheet of many small leaves, 0.5 a cut edge, 0.25 bark.
// UV: on a big leaf, across from its rib and along to its tip; on an edge, along in flutes and down through the board.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D leaves : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // rg slope, b shade, a which leaf
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float winter = 0.0;
uniform float sway = 0.0;
global uniform vec4 car_push;

varying vec3 wp;
varying vec3 op;

void vertex() {
	op = VERTEX;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y, 0.0);
	float ph = origin.x * 0.7 + origin.z * 0.9;
	float gust = sin(TIME * 1.5 + ph) + 0.5 * sin(TIME * 3.1 + ph * 1.7);
	gust += smoothstep(0.2, 1.0, sin(dot(origin.xz, vec2(0.8, 0.6)) * 0.07 - TIME * 1.3)) * 1.6;
	VERTEX.x += gust * 0.009 * h * min(h, 6.0) * sway;
	VERTEX.z += sin(TIME * 1.2 + ph * 1.3) * 0.005 * h * min(h, 6.0) * sway;
	// Every sheet lifts and dips a little on its own.
	VERTEX.y += sin(TIME * 2.3 + ph + h * 2.1) * 0.02 * length(VERTEX.xz) * sway;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (COLOR.a > 0.88) {
		// A big leaf: a pale rib down the middle, veins slanting off it, and a light cut lip.
		float aa = fwidth(UV.x) + 0.001;
		float rib = 1.0 - smoothstep(0.035, 0.035 + aa * 1.5, UV.x);
		float v = (UV.y - UV.x * 0.32) * 7.0;
		float va = fwidth(v) + 0.001;
		float d = abs(fract(v) - 0.5) / va;
		float vein = (1.0 - smoothstep(0.4, 1.6, d)) * (1.0 - smoothstep(0.25, 0.6, va));
		c *= 1.0 - 0.16 * smoothstep(0.0, 1.0, fract(v)) * (1.0 - smoothstep(0.25, 0.6, va));
		c = mix(c, c * 1.5 + 0.03, max(rib * 0.8, vein * 0.4));
	} else if (COLOR.a > 0.62) {
		vec4 t = texture(leaves, op.xz * 0.36 + op.y * 0.21);
		float near = 1.0 - smoothstep(0.02, 0.12, length(fwidth(op.xz)));
		c *= mix(1.0, 0.45 + t.b * 0.95, 0.5 + 0.5 * near);
		c *= 0.86 + 0.28 * t.a;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 g = (t.rg - 0.5) * 1.5 * near;
		vec3 dir = mat3(MODEL_MATRIX) * vec3(g.x, 0.0, g.y);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + dir), 0.0)).xyz);
	} else if (COLOR.a > 0.38) {
		// Corrugated board, cut through.
		float aa = max(fwidth(UV.y), 0.001);
		float wave = 0.5 + 0.30 * sin(UV.x * 6.2832);
		float steep = sqrt(1.0 + pow(1.885 * cos(UV.x * 6.2832), 2.0) * 0.5);
		float flute = 1.0 - smoothstep(0.07, 0.07 + aa * 1.4, abs(UV.y - wave) / steep);
		float liner = 1.0 - smoothstep(0.13, 0.13 + aa * 1.4, min(UV.y, 1.0 - UV.y));
		float blur = smoothstep(0.35, 0.9, fwidth(UV.x));
		float card = max(liner, mix(flute, 0.42, blur));
		c = mix(vec3(0.115, 0.055, 0.026), c, card) * (1.06 - 0.22 * UV.y);
	} else {
		float g1 = fract(sin(dot(floor(vec2(atan(op.x, op.z) * 5.0, op.y * 1.6 + floor(atan(op.x, op.z) * 5.0) * 0.37)), vec2(12.9898, 78.233))) * 43758.5453);
		c *= 0.82 + 0.36 * g1;
	}
	c *= 1.09;
	if (winter > 0.0 && COLOR.a > 0.62) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		c = mix(c, vec3(0.84, 0.88, 0.96), winter * smoothstep(0.35, 0.85, wn.y) * 0.92);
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
