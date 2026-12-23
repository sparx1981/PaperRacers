// The faces below a raised road and the walls along it: masonry, planks, rock or steel piling, laid along the road so the courses run
// on round a bend. UV: metres along, metres down from the top. UV2: metres up from the foot, and which way "along" runs.
// COLOR.a says what it is made of, as in card.gdshader; plain board here is concrete, cast three metres at a time.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D skins : hint_default_white, filter_linear_mipmap;
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float winter = 0.0;
uniform vec3 moss : source_color = vec3(0.30, 0.34, 0.16);
varying vec3 wp;
varying vec3 out_way;
varying flat vec2 how;

void vertex() {
	float skin = clamp(floor((1.0 - COLOR.a) * 10.0 + 0.5), 0.0, 7.0);
	how = vec2(skin, skin < 0.5 ? 0.3 : skin < 1.5 ? 0.5 : skin < 2.5 ? 0.42 : skin < 3.5 ? 0.5 : skin < 4.5 ? 0.36 : skin < 5.5 ? 0.5 : skin < 6.5 ? 0.22 : 0.34);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = NORMAL;
}

void fragment() {
	vec3 c = COLOR.rgb * 1.09;
	vec3 n = normalize(out_way);
	vec2 uv = UV * how.y;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float k = 1.0 - smoothstep(0.02, 0.09, max(length(dx), length(dy)));
	const vec2 room = vec2(0.203125, 0.40625);
	vec2 at = (vec2(mod(how.x, 4.0), floor(how.x * 0.25)) + 0.09375) * vec2(0.25, 0.5) + fract(uv) * room;
	vec4 r = textureGrad(skins, at, dx * room, dy * room);
	vec3 along = normalize(vec3(n.z, 0.0, -n.x)) * UV2.y;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + (along * (r.r - 0.5) + vec3(0.0, 0.5 - r.g, 0.0)) * 2.0 * k), 0.0)).xyz);
	c *= 1.0 + (r.b - 0.5) * 1.35 * k;
	vec2 block = floor(uv * (how.x < 1.5 ? vec2(6.0, 1.0) : how.x < 3.5 ? vec2(2.5, 10.0) : vec2(2.5, 7.0)));
	c *= 1.0 + (fract(sin(dot(block, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.13 * k;
	if (how.x < 0.5) {      // the joints of the shuttering
		vec2 seam = abs(fract(UV * vec2(0.3333, 0.5) + vec2(0.0, 0.5)) - 0.5) * vec2(6.0, 4.0);
		c *= 1.0 - 0.34 * (1.0 - smoothstep(0.02, 0.07, min(seam.x, seam.y + step(UV.y, 0.4))));
	}
	// Streaks run down from the top, and the foot is damp: dark, and green where anything grows.
	float wander = sin(UV.x * 0.71) + 0.7 * sin(UV.x * 1.93 + 1.7) + 0.5 * sin(UV.x * 5.3);
	float streak = smoothstep(0.5, 1.9, wander + 0.6 * sin(UV.x * 11.7)) * exp(-UV.y * 0.55);
	c *= 1.0 - 0.26 * streak;
	float foot = 1.0 - smoothstep(0.0, 1.5 + 0.45 * wander, UV2.x + (0.5 - r.a) * 0.5);
	c = mix(c, moss * (0.7 + 0.6 * r.b), foot * 0.62);
	if (winter > 0.0) {
		c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.92, 0.97, 1.05), winter * 0.45);
		c = mix(c, vec3(0.84, 0.88, 0.96), winter * smoothstep(0.55, 0.9, foot * 0.8 + 0.25 * r.a));
	}
	c *= 1.0 - 0.22 * w_wet;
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
