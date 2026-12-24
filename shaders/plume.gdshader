// Steam and smoke as soft lit puffs, embers and lava spouts as torn paper: all in one mesh and moved here, not one by one.
// VERTEX is where a puff starts, UV its corner, UV2 its size and its turn in the cycle, COLOR its tint and strength.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/puff.gdshaderinc"

uniform float life = 3.0;
uniform vec3 way = vec3(0.6, 6.0, 0.2);      // how far a puff goes in its life
uniform float scatter = 0.8;
uniform float grow = 2.4;                    // times its first size at the end
uniform float weight = 0.0;                  // metres a second squared: thrown things come down again
uniform float burst = 0.0;                   // above 0: comes in bursts this many seconds apart
uniform float hot = 0.0;                     // 1 glows and cools to red as it goes
uniform float squash = 1.0;                 // how much of a puff hangs below its middle: little for what blows along the ground
uniform float w_night;
uniform sampler2D sheet : filter_linear_mipmap;
uniform vec3 shade = vec3(0.60, 0.57, 0.62);
varying float age;
varying float own;

float h1(float n) {
	return fract(sin(n * 91.345) * 47453.545);
}

void vertex() {
	own = UV2.y;
	float t = TIME / life + own;
	age = fract(t);
	float turn = floor(t);
	float a = h1(own * 57.0 + turn) * 6.283;
	float far = sqrt(h1(own * 131.0 + turn * 1.7));
	float strong = COLOR.a;
	if (burst > 0.0) {      // all the puffs that set off in the quiet part of the cycle stay hidden
		float born = (TIME - age * life) / burst + COLOR.a * 13.0;
		strong *= step(0.55, fract(born));
	}
	vec3 at = VERTEX + way * (weight > 0.0 ? age : 1.0 - pow(1.0 - age, 1.6)) * (0.7 + 0.6 * h1(own * 77.0 + turn));
	at.xz += vec2(cos(a), sin(a)) * far * scatter * (weight > 0.0 ? age * 3.0 : 0.35 + age);
	at.y -= 0.5 * weight * age * age * life * life;
	float size = UV2.x * mix(1.0, grow, sqrt(age)) * (strong > 0.0 ? 1.0 : 0.0);
	vec2 c = UV * 2.0 - 1.0;
	float spin = a + age * (h1(own * 13.0) - 0.5) * 2.0;
	if (hot < 0.5) {      // lit from one side, so it must stay upright
		spin = 0.0;
		size *= 1.45;
		c.y *= c.y < 0.0 ? squash : 1.0;
	}
	c = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * c;
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * c.x + INV_VIEW_MATRIX[1].xyz * c.y) * size;
}

void fragment() {
	if (hot > 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float a = atan(p.y, p.x);
		float rim = 0.80 + 0.10 * sin(a * 3.0 + own * 40.0) + 0.07 * sin(a * 5.0 - own * 70.0);      // a torn scrap, not a ball
		float r = length(p) / rim;
		float s = fwidth(r) + 0.01;
		ALBEDO = mix(vec3(1.0, 0.80, 0.30), vec3(0.85, 0.12, 0.02), smoothstep(0.1, 0.9, age + r * 0.35));
		ALPHA = (1.0 - smoothstep(1.0 - s, 1.0, r)) * (1.0 - smoothstep(0.85, 1.0, age));
	} else {
		vec2 p = puff(sheet, UV, own + age * 0.7);
		ALBEDO = COLOR.rgb * (1.0 - 0.42 * w_night) * mix(shade, vec3(1.0), p.x);
		ALPHA = p.y * 0.85 * smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.45, 1.0, age));
	}
}
