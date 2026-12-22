// The soft glow round a lit sign. UV is metres from its middle, UV2 half its size, and COLOR.a how dark it is
// when the sign switches on.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float w_night;
uniform float spread = 1.7;

void fragment() {
	float d = length(max(abs(UV) - UV2, vec2(0.0))) / spread;
	float k = max(0.0, 1.0 - d);
	ALBEDO = COLOR.rgb;
	ALPHA = k * k * 0.42 * smoothstep(COLOR.a * 0.6, COLOR.a * 0.6 + 0.05, w_night);
}
