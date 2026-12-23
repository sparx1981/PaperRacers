// Falling rain or snow: each instance is one drop or flake, moved entirely here so it costs the game
// nothing. They fill a box that follows the view and wrap round inside it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 center = vec3(0.0);
uniform vec3 box = vec3(60.0, 24.0, 60.0);
uniform float fall = 26.0;
uniform vec2 drift = vec2(3.0, 1.5);
uniform float sway = 0.0;
uniform vec2 size = vec2(0.05, 1.3);
uniform bool streak = true;
uniform vec4 ink : source_color = vec4(0.8, 0.86, 0.95, 0.45);
varying float far;          // a drop right in front of the lens would be a bar across the picture

void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	vec3 p = seed * box;
	p.y = mod(seed.y * box.y - TIME * fall * (0.85 + 0.3 * fract(seed.x * 7.13)), box.y);
	p.xz = mod(p.xz + drift * TIME - center.xz + box.xz * 0.5, box.xz) + center.xz - box.xz * 0.5;
	p.x += sin(TIME * 1.7 + seed.z * 40.0) * sway;
	p.z += cos(TIME * 1.3 + seed.x * 40.0) * sway;
	vec3 at = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 up = streak ? (VIEW_MATRIX * vec4(normalize(vec3(-drift.x, fall, -drift.y)), 0.0)).xyz : vec3(0.0, 1.0, 0.0);
	vec2 side = normalize(vec2(up.y, -up.x) + vec2(0.0001, 0.0));
	far = smoothstep(4.0, 9.0, -at.z);
	at += vec3(side * VERTEX.x * size.x, 0.0) + up * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
}

void fragment() {
	ALBEDO = ink.rgb;
	ALPHA = ink.a * far * (streak ? 1.0 - abs(UV.y - 0.5) * 1.6 : 1.0 - smoothstep(0.3, 0.5, length(UV - vec2(0.5))));
}
