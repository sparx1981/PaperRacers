// Graffiti on walls, containers and trains: the sheet's colours over the same relief as card.gdshader gives the wall, so planks, bricks
// and corrugated sheet show through and paint is missing from the joints. COLOR.a says which skin, as there.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skins : hint_default_white, filter_linear_mipmap;
uniform sampler2D grain_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying flat vec3 how;

void vertex() {
	float skin = clamp(floor((1.0 - COLOR.a) * 10.0 + 0.5), 0.0, 10.0);
	how = skin < 0.5 ? vec3(0.0, 0.42, 0.55) : skin < 1.5 ? vec3(1.0, 0.62, 0.9) : skin < 2.5 ? vec3(2.0, 0.62, 1.0) : skin < 3.5 ? vec3(3.0, 0.50, 1.0)
		: skin < 4.5 ? vec3(4.0, 0.42, 1.0) : skin < 5.5 ? vec3(5.0, 0.80, 1.0) : skin < 6.5 ? vec3(6.0, 0.34, 1.0) : vec3(7.0, 0.80, 1.0);
	op = VERTEX;
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 art = texture(sheet, UV);
	vec3 c = pow(art.rgb, vec3(1.35));
	vec3 n = normalize(on);
	bool flat_top = abs(n.y) > 0.94;
	vec3 along = flat_top ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x));
	vec3 down = flat_top ? vec3(0.0, 0.0, 1.0) : cross(along, n);
	down = down.y > 0.0 ? -down : down;
	vec2 on_wall = vec2(dot(op, along), dot(op, down));
	vec2 uv = on_wall * how.y;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float k = (1.0 - smoothstep(0.012, 0.055, max(length(dx), length(dy)))) * how.z;
	const vec2 room = vec2(0.203125, 0.40625);
	vec2 at = (vec2(mod(how.x, 4.0), floor(how.x * 0.25)) + 0.09375) * vec2(0.25, 0.5) + fract(uv) * room;
	vec4 r = textureGrad(skins, at, dx * room, dy * room);
	vec3 lean = along * (r.r - 0.5) + down * (r.g - 0.5);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wn = normalize(wn + mat3(MODEL_MATRIX) * lean / max(length(MODEL_MATRIX[1].xyz), 0.01) * 1.9 * k);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	c *= 1.0 + (r.b - 0.5) * 1.25 * k;
	vec4 blot = texture(grain_tex, on_wall * 0.17 + vec2(0.23, 0.71));
	float fine = texture(grain_tex, on_wall * 0.9).g;
	c *= 0.90 + 0.2 * blot.a;
	float left = 0.62 + (r.b - 0.5) * 1.5 * k - blot.a * 0.62 - fine * 0.22;      // flaked where the wall is rough
	if (w_snow > 0.5) {
		float dust = smoothstep(0.50, 0.72, blot.a * 0.7 + fine * 0.35 + (0.5 - r.b) * 0.5 * k);
		c = mix(c, vec3(0.80, 0.85, 0.94), 0.12 + dust * 0.6);
	}
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = w_night > 0.001 ? ALBEDO * night_light(wp) * w_night : vec3(0.0);
	ALPHA = smoothstep(0.22, 0.62, art.a) * 0.95 * mix(0.15, 1.0, smoothstep(-0.02, 0.12, left));
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(leak, vec3(1.0), ATTENUATION) : vec3(ATTENUATION)) / PI;
}
