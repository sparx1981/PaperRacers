// A giant screen: a small picture drawn as rows of lights.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D picture : source_color, filter_nearest;
uniform vec2 lights = vec2(128.0, 64.0);

void fragment() {
	vec2 cell = UV * lights;
	vec3 c = texture(picture, (floor(cell) + 0.5) / lights).rgb;
	vec2 d = fract(cell) - 0.5;
	float near = 1.0 - smoothstep(0.35, 0.9, fwidth(cell.x));      // too far off to see the separate lights
	float dot_k = mix(0.86, 1.18 - smoothstep(0.30, 0.5, length(d)) * 0.75, near);
	float sweep = 1.0 + 0.10 * smoothstep(0.9, 1.0, sin(UV.y * 5.0 + TIME * 2.6));
	ALBEDO = c * dot_k * sweep;
}
