// The soft dark patch under a car: a rounded box, solid under the floor and fading at the edge.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	vec2 d = max(abs(UV * 2.0 - 1.0) - vec2(0.42, 0.62), 0.0) / vec2(0.58, 0.38);
	float k = clamp(1.0 - length(d), 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * k * k * (3.0 - 2.0 * k);
}
