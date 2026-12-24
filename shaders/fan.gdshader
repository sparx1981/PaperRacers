// The two sheets of water a car's front wheels throw up: cut card, torn into fingers that run back along the car. UV.x goes from the
// wheel to the tail, UV.y out along the sheet, UV2.x says which side.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

uniform float strength = 0.0;
uniform float wide = 0.9;       // half the width of the car
uniform float nose = 1.4;       // how far the front wheels are ahead of its middle
uniform float seed = 0.0;
uniform vec3 ink = vec3(1.0);
varying float side;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.85);
}

void vertex() {
	float u = UV.x;
	float v = UV.y;
	side = UV2.x;
	float rise = smoothstep(0.0, 0.22, u) * pow(1.0 - u * 0.86, 0.8);
	float wob = sin(u * 11.0 - TIME * 24.0 + side + seed) * 0.6 + sin(u * 23.0 - TIME * 37.0 + side * 2.0) * 0.4;
	float reach = strength * (1.0 + 0.14 * wob * v);
	VERTEX = vec3(side * (wide * 0.92 + v * (0.35 + 2.5 * u) * reach), 1.7 * rise * sin(v * 2.05) * reach, nose + 0.35 - u * (2.2 + 3.0 * strength));
}

void fragment() {
	float a = UV.x * 9.0 - TIME * 9.0 + seed + side * 3.3;
	float cell = floor(a);
	float f = fract(a) * 2.0 - 1.0;
	float r = hash(cell);
	float finger = 0.50 + 0.18 * r + (0.18 + 0.14 * r) * sqrt(max(1.0 - f * f, 0.0)) + 0.05 * abs(sin(a * 9.4));
	float edge = finger - UV.y;
	float soft = max(fwidth(edge), 0.002);
	// Beads that have come loose just past the fingers.
	vec2 g = vec2(a * 2.0, UV.y * 9.0);
	float bead = length(fract(g) - 0.5) - 0.30 * step(0.55, hash(floor(g.x) + floor(g.y) * 7.0));
	float cut = max(smoothstep(0.0, soft, edge), (1.0 - smoothstep(0.0, 0.12, bead)) * step(UV.y, 0.95) * step(finger, UV.y));
	float ribs = 0.5 + 0.5 * sin(a * 12.0 + UV.y * 3.0);
	vec3 c = mix(vec3(0.60, 0.85, 0.90), vec3(0.86, 0.96, 0.98), max(ribs * 0.7, smoothstep(0.15, 0.6, UV.y)));
	c = mix(c, vec3(1.0), 1.0 - smoothstep(0.07, 0.07 + soft, edge));
	ALBEDO = c * ink;
	ALPHA = cut * mix(0.62, 0.92, smoothstep(0.1, 0.6, UV.y)) * smoothstep(0.0, 0.05, UV.x) * (1.0 - smoothstep(0.75, 1.0, UV.x));
}
