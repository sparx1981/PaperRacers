// Printed adverts and road signs, lit like the card round them. COLOR.r says how brightly one is lit after dark.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(sheet, UV).rgb;
	ALBEDO = pow(c, vec3(0.72));
	ROUGHNESS = 1.0;
	EMISSION = w_night > 0.001 ? (ALBEDO * night_light(wpos) * 0.5 + c * COLOR.r) * w_night : vec3(0.0);
}
