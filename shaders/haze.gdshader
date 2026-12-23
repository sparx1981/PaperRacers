// Hot air over the lava: what lies behind shivers. A sheet just above the ground; COLOR.a is how strong it is.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 push = vec2(sin(wp.z * 2.3 + t * 5.2 + sin(wp.x * 1.1 + t * 1.9) * 1.6), cos(wp.x * 1.9 + wp.z * 1.2 - t * 4.1)) * vec2(0.0026, 0.0018);
	ALBEDO = texture(behind, SCREEN_UV + push * COLOR.a).rgb;
	ALPHA = smoothstep(0.0, 0.25, COLOR.a);
}
