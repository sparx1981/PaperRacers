// Neon tubes: white hot in the middle, coloured at the edge, dull glass when off.
// UV.x: metres along the tube. UV.y: what it does: 0 stays lit, 1 writes itself letter by letter, 2 runs along,
// 3 takes turns with its other half. UV2.x: its turn, 0 to 1. UV2.y: how dark it is when it switches on.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float w_night;
varying flat float seed;

void vertex() {
	seed = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(1.2989, 7.8233))) * 437.58);
}

void fragment() {
	float on = smoothstep(UV2.y * 0.6, UV2.y * 0.6 + 0.05, w_night);
	float t = TIME + seed * 20.0;
	float lit = 1.0;
	if (UV.y > 2.5) {
		lit = abs(step(0.5, fract(t * 0.9)) - step(0.5, UV2.x));
	} else if (UV.y > 1.5) {
		lit = smoothstep(0.30, 0.42, abs(fract(UV.x * 0.42 - t * 1.1) - 0.5));
	} else if (UV.y > 0.5) {
		float turn = fract(t * 0.17) * 2.0;
		lit = step(UV2.x, turn) * (1.0 - step(1.62, turn) * step(turn, 1.70)) * (1.0 - step(1.78, turn) * step(turn, 1.86));
	} else {     // a tired one stutters now and then
		lit = 1.0 - 0.75 * step(0.80, seed) * step(0.80, fract(sin(floor(t * 13.0) * 12.9898) * 43758.5453)) * step(0.6, sin(t * 0.8));
	}
	float core = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 glass = COLOR.rgb * 0.30 + vec3(0.10);
	vec3 hot = mix(COLOR.rgb, vec3(1.0), 0.14 + 0.62 * core * core);
	ALBEDO = mix(glass * (0.45 + 0.55 * core), hot, on * lit);
}
