// One firework on one square: sparks flung out along rays, slowing, drooping and dying.
// INSTANCE_CUSTOM is age (0 to 1), a number for its pattern, and how many rays.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

varying vec3 kind;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	kind = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	float age = kind.x;
	vec2 p = UV * 2.0 - 1.0;
	p.y -= age * age * 0.22;
	float r = length(p);
	float rays = 16.0 + floor(kind.z * 14.0);
	float turn = (atan(p.y, p.x) / 6.28318 + 0.5) * rays;
	float ray = floor(turn);
	float out_to = (1.0 - pow(1.0 - age, 3.0)) * (0.62 + 0.36 * hash(ray + kind.y * 57.0));
	float across = abs(fract(turn) - 0.5) * 6.28318 / rays * r;
	float spark = smoothstep(0.075, 0.015, length(vec2(across, r - out_to)));
	float tail = smoothstep(0.034, 0.006, across) * smoothstep(out_to - 0.42, out_to, r) * step(r, out_to);
	// A second, smaller ring in white.
	float inner = (1.0 - pow(1.0 - age, 3.0)) * (0.30 + 0.16 * hash(ray + 31.0 + kind.y * 11.0));
	float ember = smoothstep(0.055, 0.01, length(vec2(across, r - inner)));
	float burst = smoothstep(0.45, 0.0, r) * smoothstep(0.18, 0.0, age);
	float haze = smoothstep(1.0, 0.0, r) * (1.0 - smoothstep(0.1, 0.7, age)) * 0.30;      // the light it throws
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	float twinkle = 0.65 + 0.35 * sin(TIME * 40.0 + ray * 2.3);
	ALBEDO = mix(COLOR.rgb * COLOR.rgb * 1.5, vec3(1.0, 0.95, 0.8), clamp(burst + ember + spark * 0.25, 0.0, 1.0));
	ALPHA = clamp((spark + tail * 0.8) * fade * mix(1.0, twinkle, age) + ember * 0.8 * fade + burst + haze, 0.0, 1.0);
}
