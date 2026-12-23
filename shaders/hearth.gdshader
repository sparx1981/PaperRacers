// Smoke from chimneys: every fire of a level in one draw. Each instance is one chimney; the puffs find their own way up from it.
// INSTANCE_CUSTOM: x its own number, y when its house stood up, z how much of the time the fire is lit, w how big.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/puff.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap;
uniform float now = 0.0;
uniform float life = 6.5;
uniform vec3 wind = vec3(2.6, 0.0, -0.9);
uniform vec3 smoke : source_color = vec3(0.93, 0.92, 0.91);
uniform float w_night;
varying float age;
varying float seen;
varying float own;

void vertex() {
	own = UV2.y;
	float t = now / life + own;
	age = fract(t);
	float born = now - age * life;
	float puff_no = floor(t) * 7.31 + own * 43.0 + INSTANCE_CUSTOM.x * 91.0;
	vec2 loose = fract(sin(vec2(puff_no, puff_no * 1.7)) * 4375.8) - 0.5;
	// Lit for part of each cycle; the smoke gathers as the house stands up.
	float cycle = 34.0 + 21.0 * fract(INSTANCE_CUSTOM.x * 5.3);
	float lit = step(fract(born / cycle + INSTANCE_CUSTOM.x), INSTANCE_CUSTOM.z) * smoothstep(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.y + 1.0, now);
	float size = INSTANCE_CUSTOM.w * mix(0.6, 3.0, pow(age, 0.75)) * step(0.001, lit);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(0.0, INSTANCE_CUSTOM.w * 5.6 * (1.0 - pow(1.0 - age, 1.7)), 0.0);
	at += wind * age * age * 2.2 + vec3(loose.x, loose.y * 0.4, loose.y) * (0.2 + 1.9 * age);      // straight up, then the wind has it
	vec2 c = (UV * 2.0 - 1.0) * size;
	at += INV_VIEW_MATRIX[0].xyz * c.x + INV_VIEW_MATRIX[1].xyz * c.y;
	seen = lit * smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.35, 1.0, age));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 p = puff(sheet, UV, own + age * 0.6);
	ALBEDO = smoke * (1.0 - 0.28 * w_night) * mix(vec3(0.62, 0.62, 0.68), vec3(1.0), p.x);
	ALPHA = p.y * 0.9 * seen;
}
