// The northern lights: curtains of coloured light hung over the land, folding slowly. UV.x runs along the curtain in
// metres and UV.y up it, 0 to 1. Adds light only, and fades with height.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float w_night;
uniform float power = 1.0;

void vertex() {
	float t = TIME * 0.35;
	VERTEX.x += (sin(UV.x * 0.09 + t) * 4.0 + sin(UV.x * 0.21 - t * 1.7) * 1.6) * (0.4 + 0.6 * UV.y);
	VERTEX.z += (cos(UV.x * 0.075 - t * 0.8) * 4.0 + sin(UV.x * 0.17 + t * 1.3) * 1.5) * (0.4 + 0.6 * UV.y);
}

void fragment() {
	float rays = 0.55 + 0.25 * sin(UV.x * 1.9 + TIME * 0.9) + 0.20 * sin(UV.x * 0.63 - TIME * 0.6);
	rays *= 0.6 + 0.4 * sin(UV.x * 0.05 + TIME * 0.25);
	float up = UV.y;
	float body = smoothstep(0.0, 0.10, up) * pow(1.0 - up, 1.6);
	vec3 low = mix(vec3(0.10, 0.95, 0.50), vec3(0.10, 0.75, 0.95), 0.5 + 0.5 * sin(UV.x * 0.03 + TIME * 0.12));
	vec3 c = mix(low, vec3(0.62, 0.20, 0.90), smoothstep(0.35, 0.95, up));
	ALBEDO = c;
	ALPHA = clamp(rays * body * 0.42 * power * w_night, 0.0, 1.0);
}
