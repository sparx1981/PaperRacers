// A thin drifting sheet of fog lying over the ground.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 ink : source_color = vec4(0.86, 0.87, 0.86, 0.5);
uniform vec2 drift = vec2(0.012, 0.005);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise, wp.xz * 0.011 + drift * TIME).r;
	float b = texture(noise, wp.xz * 0.027 - drift.yx * TIME * 1.7 + vec2(0.4, 0.1)).r;
	ALBEDO = ink.rgb;
	ALPHA = ink.a * smoothstep(0.38, 0.72, a * 0.65 + b * 0.35);
}
