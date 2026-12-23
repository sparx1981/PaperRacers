// The people in the stands. They fidget, jump up as the cars come past, wave, clap and pass a wave round the ground.
// UV.x: a number for each person. UV.y: how far that corner rises with them. UV2.x: how far down an arm it is, 0 to 1.
// UV2.y: which arm, -1 or 1, and 2 for something held up in both hands.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform float cheer = 0.0;      // 0 watching, 1 on their feet
uniform vec2 star;              // where the player is
varying vec3 wp;
varying float flash;

void vertex() {
	vec3 home = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float who = UV.x;
	float t = TIME + who * 40.0;
	float near = 1.0 - smoothstep(14.0, 46.0, distance(MODEL_MATRIX[3].xz, star));
	float wave = pow(max(0.0, sin(TIME * 1.7 - (home.x + home.z) * 0.07)), 7.0);
	float up = clamp(max(max(cheer, near * 0.8) * 1.5 - who * 0.7, wave * 1.2), 0.0, 1.0);      // the keenest first
	float beat = abs(sin(t * (3.0 + who * 2.4)));
	VERTEX.y += UV.y * (beat * mix(0.04, 0.34, up) + wave * 0.35);
	VERTEX.x += UV.y * 0.05 * sin(t * 1.3);
	float arm = UV2.x;
	if (arm > 0.0) {
		float side = sign(UV2.y);
		vec3 low = vec3(-0.10 * side, -0.62, 0.30);       // hands on knees
		float claps = step(0.55, fract(who * 7.0));
		vec3 high = claps > 0.5 ? vec3(-side * 0.20 * abs(sin(t * 7.0)), -0.20, 0.20) : vec3(0.22 * sin(t * 5.0), 0.05 * cos(t * 5.0), 0.0);
		if (UV2.y > 1.5) {                               // a scarf or a card
			low = vec3(0.0, -0.75, 0.25);
			high = vec3(0.12 * sin(t * 3.0), 0.0, 0.0);
		}
		VERTEX += arm * mix(low, high, up);
	}
	wp = home;
	float tick = floor(TIME * 9.0 + who * 7.0);
	flash = step(0.9965 - cheer * 0.004, fract(sin(tick * 12.9898 + who * 311.7) * 43758.5453));
}

void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c, c * vec3(0.92, 0.97, 1.06) + vec3(0.04), w_snow * 0.5);
	if (w_night > 0.001) {
		vec3 lamp = texture(w_lamps, w_uv(wp)).rgb;
		c = mix(c, c * (vec3(0.20, 0.24, 0.42) + lamp * 1.25), w_night);
	}
	ALBEDO = mix(c, vec3(1.0), flash * (0.25 + 0.75 * w_night));
}
