// A jet of fire from the side of a ramp, on crossed cards. UV.y runs up it; power is how hard it burns.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float power = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float up = UV.y;
	float lick = soft(vec2(UV.x * 4.0, up * 5.0 - TIME * 7.0)) * 0.6 + soft(vec2(UV.x * 9.0, up * 10.0 - TIME * 11.0)) * 0.4;
	float wide = (1.0 - up) * (0.45 + 0.55 * smoothstep(0.0, 0.25, up));
	float body = 1.0 - smoothstep(wide * 0.5, wide, abs(UV.x - 0.5) * 2.0 + (lick - 0.5) * 0.9 * up);
	float k = body * smoothstep(up * 0.95, up * 0.95 + 0.25, power * (0.55 + lick * 0.75)) * step(0.01, power);
	ALBEDO = mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.86, 0.38), clamp(k * 1.4 - up * 0.9, 0.0, 1.0));
	ALPHA = k * 0.95;
}
