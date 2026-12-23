// Machines and vehicles in the scenery that have done some work: paint rubbed off along the edges down to rust and bare
// card, scratches, runs of rust, plates and rivets. PaperKit's Builder says how far each point is from the edges of its facet
// (UV, UV2, in metres) and has already baked in the shade and the mud. Kept apart from card.gdshader, and as small.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D skins : hint_default_white, filter_linear_mipmap;
uniform sampler2D worn : hint_default_white, filter_linear_mipmap, repeat_enable;      // tools/reliefs.py
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float winter = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.77, 0.35);
uniform vec3 glass_horizon : source_color = vec3(0.86, 0.75, 0.6);
uniform vec3 glass_zenith : source_color = vec3(0.35, 0.55, 0.78);
const vec3 GLASS_KEY = vec3(0.102, 0.159, 0.216);

varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying flat float old;     // 0 straight from the works, 1 ready for scrap
varying flat vec2 how;      // which of the pressed skins (planks, corrugated sheet and so on) and how many to a metre

void vertex() {
	float skin = clamp(floor((1.0 - COLOR.a) * 10.0 + 0.5), 0.0, 10.0);
	how = skin < 0.5 || skin > 7.5 ? vec2(0.0) : skin < 2.5 ? vec2(skin, 0.62) : skin < 6.5 ? vec2(skin, 0.45) : vec2(skin, 0.80);
	old = COLOR.a < 0.25 ? 0.0 : 1.0 - clamp(((1.0 - COLOR.a) * 10.0 - skin) * 2.5, 0.0, 1.0);
	op = VERTEX;
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float lit = 1.0 - smoothstep(0.05, 0.2, COLOR.a);
	float pane = 1.0 - smoothstep(0.012, 0.035, distance(c, GLASS_KEY));
	c *= 1.09;
	vec3 n = normalize(on);
	bool flat_top = abs(n.y) > 0.94;
	vec3 along = flat_top ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 down = flat_top ? vec3(0.0, 0.0, 1.0) : cross(along, n);
	down = down.y > 0.0 ? -down : down;
	vec2 uv = vec2(dot(op, along), dot(op, down));
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float solid = (1.0 - lit) * (1.0 - pane);
	if (how.x > 0.5) {
		float k = (1.0 - smoothstep(0.02, 0.09, max(length(dx), length(dy)))) * solid;
		const vec2 room = vec2(0.203125, 0.40625);
		vec2 at = (vec2(mod(how.x, 4.0), floor(how.x * 0.25)) + 0.09375) * vec2(0.25, 0.5) + fract(uv * how.y) * room;
		vec4 r = textureGrad(skins, at, dx * how.y * room, dy * how.y * room);
		c *= 1.0 + ((r.b - 0.5) * 1.2 + (0.5 - r.g) * 0.7 + (0.5 - r.r) * 0.5) * k;
	}
	vec4 t = texture(worn, uv * 0.46 + vec2(n.x * 0.31, n.z * 0.17));
	float tone = dot(c, vec3(0.3, 0.55, 0.15));
	solid *= smoothstep(0.0, 0.3, old);
	float paint = smoothstep(0.035, 0.09, tone) * solid;      // rubber and iron have none to lose
	float rub = min(min(UV.x, UV.y), min(UV2.x, UV2.y));
	float loose = t.r * mix(0.75, 1.0, old) + (1.0 - smoothstep(0.0, 0.05 + 0.10 * old, rub)) * mix(0.15, 0.46, old);
	float bare = smoothstep(0.93, 0.97, loose) * paint;
	float lip = smoothstep(0.88, 0.92, loose) * paint - bare;
	c *= 1.0 + ((t.a - 0.5) * (how.x > 0.5 ? 0.0 : 0.6) + (t.g - 0.5) * (0.3 + 0.5 * old)) * solid;
	c = mix(c, c * vec3(0.62, 0.44, 0.30), t.b * (0.2 + 0.45 * old) * paint * (flat_top ? 0.25 : 1.0));
	c = mix(c, c * 0.55 + vec3(0.36, 0.33, 0.27), lip * 0.8);      // a pale torn lip
	c = mix(c, mix(vec3(0.21, 0.075, 0.026), vec3(0.36, 0.30, 0.23), smoothstep(0.42, 0.72, t.g)), bare * 0.92);
	if (winter > 0.0 && lit < 0.5) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		c = mix(c, vec3(0.84, 0.88, 0.96), winter * smoothstep(0.55, 0.9, wn.y) * 0.85);
	}
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);      // as paper.gdshader
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * glow_color * lit * 0.35;
	if (w_night > 0.001) {
		EMISSION += ALBEDO * night_light(wp) * w_night;
	}
	if (pane > 0.0 && lit < 0.5) {
		vec3 refl = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		EMISSION += pane * mix(glass_horizon, glass_zenith, clamp(refl.y * 1.6, 0.0, 1.0)) * (0.10 + 0.55 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2)) * smoothstep(-0.35, 0.1, refl.y);
	}
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(leak, vec3(1.0), ATTENUATION) : vec3(ATTENUATION)) / PI;
}
