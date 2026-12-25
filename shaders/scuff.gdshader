// Paint rubbed off on a car by another, and what comes to light under its own: see scripts/car/car_damage.gd. The map holds the
// foreign paint, multiplied by how deep the scrape is, and that depth.
shader_type spatial;
render_mode diffuse_lambert, cull_back, depth_draw_never, blend_mix;
#include "res://shaders/weather.gdshaderinc"
#include "res://shaders/car_look.gdshaderinc"

uniform sampler2D rub_map : filter_linear, repeat_disable;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 mark = textureLod(rub_map, UV, 0.0);
	vec3 c = mark.rgb / max(mark.a, 0.01);
	c = mix(c, vec3(0.66, 0.62, 0.52), smoothstep(0.52, 0.74, mark.a) * 0.75);      // primer
	c = mix(c, vec3(0.86, 0.73, 0.51), smoothstep(0.80, 0.98, mark.a));      // bare card
	c = mix(c, sqrt(c), 0.83);
	ALBEDO = printed(c);
	ALPHA = smoothstep(0.05, 0.30, mark.a) * 0.94;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	coat = 0.0;
	tight = 14.0;
	if (w_night > 0.001) {
		EMISSION = ALBEDO * night_light(wp) * w_night;
	}
}
