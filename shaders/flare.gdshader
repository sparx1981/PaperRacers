// Lamp flares, brake light on the road, streaks in the wet and exhaust flames: one soft additive blot.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float k = max(0.0, 1.0 - dot(d, d));
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (k * k * 0.55 + pow(k, 9.0) * 0.6);
}
