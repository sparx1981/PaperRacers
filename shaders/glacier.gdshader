// Old ice: snow-white where it is white, and the bluer the paint the more light comes out of it. Fine cracks run through it, and
// edges seen from the side are brighter, as light gathers there.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform vec3 leak : source_color = vec3(0.45, 0.53, 0.77);
uniform float shine = 0.26;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(wn);
	vec2 uv = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	vec4 t = texture(relief, uv * 0.085);
	float blue = clamp((COLOR.b - COLOR.r) * 3.4, 0.0, 1.0);
	float crack = 1.0 - smoothstep(0.015, 0.05, abs(t.a - 0.52));
	vec3 c = COLOR.rgb * (0.90 + 0.22 * t.a);
	c = mix(c, vec3(0.80, 0.92, 1.0), crack * 0.35 * blue);
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(0.9));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * vec3(0.70, 1.0, 1.06) * blue * (shine + 0.35 * rim * rim * rim);
	if (w_night > 0.001) {
		EMISSION += ALBEDO * night_light(wp) * w_night;
	}
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(leak, vec3(1.0), ATTENUATION) : vec3(ATTENUATION)) / PI;
}
