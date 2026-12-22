// Lake and river: layered blue card with slow drifting paper glints.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 c = COLOR.rgb;
	// Two bands of swell.
	c *= 1.0 + 0.05 * sin(wp.x * 0.45 + wp.z * 0.2 + TIME * 0.9) + 0.04 * sin(wp.z * 0.7 - wp.x * 0.15 - TIME * 0.6);
	// Short pale dashes that slide along and fade in and out.
	vec2 q = vec2(wp.x * 0.42 + TIME * 0.22, wp.z * 1.15);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float h = hash(cell);
	float dash = step(0.80, h) * step(0.12, f.x) * step(f.x, 0.12 + 0.55 * hash(cell + 3.1)) * step(0.42, f.y) * step(f.y, 0.58);
	float fade = 0.5 + 0.5 * sin(TIME * 1.4 + h * 40.0);
	c = mix(c, vec3(0.86, 0.95, 0.96), dash * fade);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
