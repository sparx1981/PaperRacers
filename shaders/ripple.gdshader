// A ring widening on the water. The instance colour's red is its age from 0 to 1, alpha its strength.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float age = COLOR.r;
	float w = 0.05 + 0.05 * age;
	float ring = smoothstep(w, 0.0, abs(r - age * 0.92)) + 0.6 * smoothstep(w, 0.0, abs(r - age * 0.58));
	ALBEDO = vec3(0.80, 0.95, 0.96) * COLOR.g;
	ALPHA = clamp(ring, 0.0, 1.0) * COLOR.a * (1.0 - age);
}
