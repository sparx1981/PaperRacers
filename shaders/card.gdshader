// The scenery's card: what paper.gdshader does for plants and props, and pressed into it a relief that says what it is made to be.
// Kept apart from paper.gdshader (cars and barriers), which must stay small; keep this one small too.
// COLOR.a: 0 a lit pane, 1 plain board, or one of PaperKit's skins: 0.9 planks, 0.8 brick, 0.7 tiles, 0.6 stone blocks, 0.5 bark,
// 0.4 rock, 0.3 corrugated sheet, and those in between: 0.95 dressed blocks, 0.85 sandstone, 0.75 granite, 0.65 ice, 0.55 plaster,
// 0.45 canvas, 0.35 thatch, 0.25 gold relief, 0.15 bone. Timber colours take planks by themselves.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://shaders/weather.gdshaderinc"
#include "res://shaders/skins.gdshaderinc"

uniform sampler2D skins : hint_default_white, filter_linear_mipmap;      // tools/reliefs.py: rg slope, b shade, a height
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float winter = 0.0;
uniform float sway = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.77, 0.35);
uniform vec3 glass_horizon : source_color = vec3(0.86, 0.75, 0.6);
uniform vec3 glass_zenith : source_color = vec3(0.35, 0.55, 0.78);
const vec3 GLASS_KEY = vec3(0.102, 0.159, 0.216);
const vec3 WOOD_A = vec3(0.4342, 0.1329, 0.0497);
const vec3 WOOD_B = vec3(0.2423, 0.0802, 0.0395);
const vec3 WOOD_C = vec3(0.2623, 0.1384, 0.0666);
global uniform vec4 car_push;

varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying flat vec3 how;      // which skin, how many of its tiles to a metre, how deep

void vertex() {
	float skin = skin_cell(skin_step(COLOR.a));
	if (skin < 0.5 && min(min(distance(COLOR.rgb, WOOD_A), distance(COLOR.rgb, WOOD_B)), distance(COLOR.rgb, WOOD_C)) < 0.06) {
		skin = 1.0;
	}
	how = skin < 0.5 ? vec3(0.0, 0.42, 0.55) : skin < 1.5 ? vec3(1.0, 0.62, 0.9) : skin < 2.5 ? vec3(2.0, 0.62, 1.0) : skin < 3.5 ? vec3(3.0, 0.50, 1.0)
		: skin < 4.5 ? vec3(4.0, 0.42, 1.0) : skin < 5.5 ? vec3(5.0, 0.60, 1.0) : skin < 6.5 ? vec3(6.0, 0.34, 1.0) : skin < 7.5 ? vec3(7.0, 0.80, 1.0) : vec3(skin, 0.42, 1.0);
	op = VERTEX;
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		float h = max(VERTEX.y, 0.0);
		float bend = h * min(h, 1.6);
		float ph = origin.x * 0.7 + origin.z * 0.9;
		float gust = sin(TIME * 1.5 + ph) + 0.5 * sin(TIME * 3.1 + ph * 1.7);
		gust += smoothstep(0.2, 1.0, sin(dot(origin.xz, vec2(0.8, 0.6)) * 0.07 - TIME * 1.3)) * 1.6;
		vec2 pd = origin.xz - car_push.xy;
		float pl = length(pd);
		float pk = car_push.z * (1.0 - smoothstep(0.6, max(car_push.w, 1.0), pl)) * smoothstep(0.0, 0.5, pl);
		if (pk > 0.0) {      // the car shoulders plants aside
			VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(pd.x, 0.0, pd.y) / max(pl, 0.01) * pk * smoothstep(0.05, 1.0, h) * min(h, 1.0) * 0.6);
		}
		VERTEX.x += gust * 0.011 * bend * sway;
		VERTEX.z += sin(TIME * 1.2 + ph * 1.3) * 0.006 * bend * sway;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	float lit = 1.0 - smoothstep(0.03, 0.1, COLOR.a);
	float pane = 1.0 - smoothstep(0.012, 0.035, distance(c, GLASS_KEY));
	c *= 1.09;
	vec3 n = normalize(on);
	// Laid upright on walls and up the slope of roofs; flat on whatever lies flat.
	bool flat_top = abs(n.y) > 0.94;
	vec3 along = flat_top ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 down = flat_top ? vec3(0.0, 0.0, 1.0) : cross(along, n);
	down = down.y > 0.0 ? -down : down;
	vec2 uv = vec2(dot(op, along), dot(op, down)) * how.y;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float far = max(length(dx), length(dy));
	float k = (1.0 - smoothstep(0.012, 0.055, far)) * (1.0 - lit) * (1.0 - pane) * how.z;
	if (k > 0.01) {
		vec4 r = textureGrad(skins, skin_at(how.x) + fract(uv) * ROOM, dx * ROOM, dy * ROOM);
		vec3 lean = along * (r.r - 0.5) + down * (r.g - 0.5);
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		wn = normalize(wn + mat3(MODEL_MATRIX) * lean / max(length(MODEL_MATRIX[1].xyz), 0.01) * 1.9 * k);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		c *= 1.0 + (r.b - 0.5) * 1.25 * k;
		if (how.x > 0.5 && how.x < 7.5) {      // no two planks or bricks quite the same colour
			vec2 row = floor(uv * (how.x < 1.5 ? vec2(5.0, 1.0) : vec2(2.0, 7.0)));
			c *= 1.0 + (fract(sin(dot(row, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.16 * k;
		}
	}
	if (winter > 0.0 && lit < 0.5) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.92, 0.97, 1.05), winter * 0.30);
		c = mix(c, vec3(0.84, 0.88, 0.96), winter * smoothstep(0.35, 0.85, wn.y) * 0.92);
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
		vec3 sky = mix(vec3(0.05, 0.05, 0.06), mix(glass_horizon, glass_zenith, clamp(refl.y * 1.6, 0.0, 1.0)), smoothstep(-0.35, 0.1, refl.y));
		float glint = smoothstep(0.80, 0.97, sin((op.x + op.y * 1.4 + op.z * 0.6) * 7.0)) * 0.08;
		EMISSION += pane * (sky * (0.10 + 0.55 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2)) + vec3(1.0, 0.82, 0.55) * glint);
	}
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(leak, vec3(1.0), ATTENUATION) : vec3(ATTENUATION)) / PI;
}
