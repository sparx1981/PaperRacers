// Coloured smoke left hanging in the air behind an aeroplane. Every puff is set down once and never touched again: it
// swells, drifts, thins and is gone after `life` seconds. INSTANCE_CUSTOM.x is when it was made, on a clock that starts
// again every ROUND seconds, .y its own seed; COLOR its colour.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/puff.gdshaderinc"

const float ROUND = 64.0;
uniform sampler2D sheet : filter_linear_mipmap;
uniform float clock = 0.0;
uniform float life = 10.0;
uniform float small = 3.4;
uniform float grows = 7.4;
uniform float thick = 0.92;
uniform vec3 wind = vec3(1.1, 0.25, 0.6);
varying float phase;
varying float age;

void vertex() {
	float old = mod(clock - INSTANCE_CUSTOM.x * ROUND + ROUND, ROUND);
	age = clamp(old / life, 0.0, 1.0);
	float own = INSTANCE_CUSTOM.y;
	phase = own + old * 0.09;
	float size = (small + grows * pow(age, 0.6)) * (0.8 + 0.45 * own) * step(age, 0.999);
	vec3 at = MODEL_MATRIX[3].xyz + wind * old + vec3(sin(own * 40.0), 0.7 * sin(own * 71.0), cos(own * 53.0)) * 0.2 * grows * age;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(at, 1.0));
}

void fragment() {
	vec2 p = puff(sheet, UV, phase);
	ALBEDO = mix(COLOR.rgb, vec3(0.93, 0.93, 0.95), age * 0.3) * mix(vec3(0.62, 0.60, 0.66), vec3(1.0), p.x);
	ALPHA = p.y * smoothstep(0.0, 0.012, age) * pow(1.0 - age, 1.35) * thick;
}
