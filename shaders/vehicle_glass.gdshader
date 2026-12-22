shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Sky reflection follows the stage. Direct highlights come from shadowed GGX lights.
uniform vec3 horizon : source_color = vec3(0.7,0.8,0.9);
uniform vec3 zenith : source_color = vec3(0.35,0.55,0.8);
uniform float demister = 1.0;                // 0 hides the rear-window lines

uniform float crack = 0.0;                   // how far cracks reach from crack_at, in metres (0 = whole)
uniform vec3 crack_at = vec3(0.0);

varying vec3 obj_p;
varying vec3 obj_n;

void vertex() {
	obj_p = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.0);
	vec3 reflection = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.20, 0.65, reflection.y);
	ALBEDO = mix(vec3(0.09, 0.14, 0.17), vec3(0.50, 0.62, 0.67), sky);
	ROUGHNESS = 0.29;
	SPECULAR = 0.34;
	EMISSION = mix(horizon, zenith, sky) * smoothstep(-0.3,0.12,reflection.y) * (0.06 + edge*0.28);
	float alpha = 0.36 + 0.38 * edge + sky * 0.08;
	// Rear-window demister: thin dark horizontal lines across the pane, not near its frame.
	float rear = step(obj_n.z, -0.45) * step(abs(obj_n.x), 0.6);
	float lines = smoothstep(0.80, 0.86, fract(obj_p.y * 24.0)) * (1.0 - smoothstep(0.90, 0.97, fract(obj_p.y * 24.0)));
	float inside = 1.0 - smoothstep(0.55, 0.62, abs(obj_p.x) / max(0.001, 0.9));
	float d = lines * rear * inside * demister * (1.0 - smoothstep(0.12, 0.42, fwidth(obj_p.y) * 24.0));
	ALBEDO = mix(ALBEDO, vec3(0.03, 0.03, 0.035), d);
	alpha = max(alpha, d * 0.48);
	if (crack > 0.0) {
		vec3 q = obj_p - crack_at;
		vec3 t = normalize(cross(obj_n, vec3(0.05, 1.0, 0.2)));
		float r = length(q);
		float a = atan(dot(q, cross(obj_n, t)), dot(q, t)) * 1.75 + 0.12 * sin(r * 11.0);
		float spoke = (0.5 - abs(fract(a) - 0.5)) * r / 1.75;
		float web = abs(fract(r * 4.2 + fract(sin(floor(a) * 12.9898) * 43758.5)) - 0.5) / 4.2;
		float k = max(1.0 - smoothstep(0.010, 0.026, spoke), (1.0 - smoothstep(0.008, 0.02, web)) * 0.75);
		k = max(k, 1.0 - smoothstep(0.05, 0.14, r)) * (1.0 - smoothstep(crack * 0.6, crack, r));
		ALBEDO = mix(ALBEDO, vec3(0.95, 0.97, 1.0), k);
		EMISSION += vec3(0.25) * k;
		alpha = max(alpha, k * 0.95);
	}
	ALPHA = clamp(alpha, 0.0, 0.95);
}
