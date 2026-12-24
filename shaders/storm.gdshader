// The cliff of a sandstorm: crumpled balls of paper that swell up out of the ground, climb, lean over toward the road and are gone.
// INSTANCE_CUSTOM: its turn in the cycle, its size, how far back it stands, how it spins.
shader_type spatial;
render_mode specular_disabled, shadows_disabled;

uniform float high = 24.0;
uniform vec3 foot : source_color = vec3(0.62, 0.54, 0.43);
uniform vec3 head : source_color = vec3(0.86, 0.80, 0.69);
varying float up;
varying float crease;
varying vec3 where;

void vertex() {
	float t = fract(TIME * 0.055 * (0.8 + 0.4 * INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.x);
	float size = INSTANCE_CUSTOM.y * sqrt(max(sin(3.1416 * t), 0.0)) * (0.75 + 0.35 * t);
	float a = TIME * 0.35 * (INSTANCE_CUSTOM.w - 0.3) + INSTANCE_CUSTOM.x * 40.0;
	vec3 p = VERTEX * 2.6 + INSTANCE_CUSTOM.x * 17.0;
	crease = sin(p.x * 1.9 + p.y) * sin(p.y * 2.3 - p.z) + 0.6 * sin(p.z * 4.1 + p.x * 2.0) * sin(p.x * 3.7);
	mat3 spin = mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0));
	VERTEX = spin * VERTEX * size * (1.0 + 0.17 * crease) + vec3(5.5 * sin(t * 3.1416 * 0.8) + 1.4 * sin(TIME * 0.5 + INSTANCE_CUSTOM.x * 30.0), t * high * (0.85 + 0.3 * INSTANCE_CUSTOM.z), 3.0 * sin(TIME * 0.21 + INSTANCE_CUSTOM.w * 9.0));
	NORMAL = spin * NORMAL;
	up = clamp(VERTEX.y / high, 0.0, 1.0);
	where = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(where), dFdy(where)));      // flat facets, as paper folds
	NORMAL = normalize(n * sign(dot(n, VIEW)) + NORMAL * 0.6);
	ALBEDO = mix(foot, head, up) * COLOR.rgb * (0.94 + 0.10 * crease);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.16;
}
