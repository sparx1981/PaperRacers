// Foam behind a car in shallow water. UV.x runs from side to side (-1 to 1) and UV.y from the nose back; the marbling stays where it
// is in the world while the car goes over it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform float strength = 0.0;
uniform vec3 ink = vec3(1.0);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float torn = texture(relief, at * 0.19).a * 0.6 + texture(relief, at.yx * 0.071).a * 0.4;
	float side = abs(UV.x);
	// Two arms spreading from the nose, and the churned strip the wheels leave between them.
	side += (torn - 0.6) * 0.35;
	float arms = smoothstep(0.35, 0.72, side) * smoothstep(1.0, 0.74, side);
	float churn = smoothstep(0.62, 0.30, side) * smoothstep(0.04, 0.16, UV.y) * 0.85;
	float k = max(arms, churn) * (1.0 - smoothstep(0.15, 1.0, UV.y)) * smoothstep(0.0, 0.08, UV.y) * strength;
	float cut = 1.0 - k * 0.66;
	float a = smoothstep(cut, cut + 0.10, torn);
	ALBEDO = mix(vec3(0.70, 0.90, 0.92), vec3(1.0), smoothstep(cut + 0.04, cut + 0.22, torn)) * ink;
	ALPHA = a * 0.80;
}
