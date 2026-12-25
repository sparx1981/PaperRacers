// The fittings bolted to the detailed car (scripts/car/fittings.gd): their own small picture, with a pressed relief.
// UV2.y is the material, in tenths: 1 painted in the car's colour, 2 black trim, 3 metal, 4 lamp, 5 rubber.
shader_type spatial;
render_mode diffuse_lambert, cull_back;
#include "res://shaders/weather.gdshaderinc"
#include "res://shaders/car_look.gdshaderinc"

uniform sampler2D ink : source_color, filter_linear_mipmap, repeat_disable;      // alpha: how rough
uniform sampler2D press : filter_linear_mipmap, repeat_disable;                  // rg slope, b mud, a hollows
uniform float wear = 1.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float kind = floor(UV2.y * 10.0 + 0.5);
	vec4 seen = texture(ink, UV);
	vec4 p = texture(press, UV);
	vec3 drawn = pow((seen.rgb + 0.055) / 1.055, vec3(2.4));      // this renderer hands colours over as they were saved
	vec3 c = kind == 1.0 ? COLOR.rgb * clamp(seen.r / 0.847, 0.55, 1.18) : mix(COLOR.rgb, drawn, 0.72);
	NORMAL_MAP = vec3(p.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
	c *= mix(0.80, 1.0, p.a) * 1.09;
	c = mix(c, sqrt(max(c, vec3(0.0))), 0.83);
	float mud = clamp(p.b * wear * (kind == 5.0 ? 0.35 : 0.25), 0.0, 0.6);
	c = mix(c, vec3(0.50, 0.41, 0.30), mud);
	float metal = kind == 3.0 ? 1.0 - mud : 0.0;
	c *= 1.0 - 0.45 * metal;
	ALBEDO = printed(c);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float smooth_k = 1.0 - seen.a;
	coat = 0.05 + 0.75 * metal * (0.4 + smooth_k) + (kind == 1.0 ? 0.12 : 0.0);
	tight = mix(12.0, 50.0, smooth_k);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	EMISSION = mirrored(way) * mix(1.0, 0.30, w_night) * (metal * (0.34 + 0.50 * edge) + 0.05 * edge) * mix(vec3(1.0), clamp(c * 2.0, 0.0, 1.0), 0.6);
	if (w_night > 0.001) {
		EMISSION += ALBEDO * night_light(wp) * w_night;
	}
}
