// Lava: plates of black card adrift on glowing paper, brighter in the cracks between them. COLOR.a is how much
// crust there is; UV runs with the flow where the mesh gives one, else the world does.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float w_night;
uniform float speed = 0.5;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 0.42 - vec2(0.0, TIME * speed * 0.42);
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = hash2(cell + g);
			vec2 o = g + 0.5 + 0.38 * sin(TIME * 0.4 + 6.283 * h) - f;
			float d = dot(o, o);
			if (d < near) {
				next = near;
				near = d;
				id = h;
			} else if (d < next) {
				next = d;
			}
		}
	}
	float crack = sqrt(next) - sqrt(near);
	float soft = fwidth(crack) + 0.01;
	float plate = smoothstep(0.20 - COLOR.a * 0.12, 0.20 - COLOR.a * 0.12 + soft, crack) * step(0.38 - COLOR.a * 0.38, id.x);
	float heat = 0.5 + 0.5 * sin(TIME * 1.3 + id.y * 12.0 + wp.x * 0.2);
	vec3 hot = mix(vec3(0.95, 0.24, 0.03), vec3(1.0, 0.70, 0.16), (1.0 - smoothstep(0.0, 0.26, crack)) * (0.55 + 0.45 * heat));
	hot *= 0.92 + 0.12 * step(0.5, id.y);
	vec3 crust = mix(vec3(0.15, 0.09, 0.09), vec3(0.27, 0.16, 0.14), id.x);
	crust = mix(crust, vec3(0.75, 0.20, 0.05), (1.0 - smoothstep(0.20, 0.34, crack)) * 0.75);      // the rim of a plate still glows
	ALBEDO = mix(hot, crust, plate) * (1.0 - 0.10 * w_night * plate);
}
