// Photo mode's finish: colours, and a blur above and below the car as if it were a model close to the lens. Never used in a race.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 tint = vec3(1.0);
uniform float rich = 1.0;
uniform float hard = 1.0;
uniform float blur = 0.0;
uniform float focus_y = 0.5;

void fragment() {
	vec3 c = texture(picture, SCREEN_UV).rgb;
	float off = abs(SCREEN_UV.y - focus_y);
	float wide = blur * smoothstep(0.10, 0.55, off) * 0.016;
	if (wide > 0.0004) {
		vec2 step_by = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) * wide;
		float turn = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) * 6.2832;
		for (int i = 0; i < 24; i++) {
			float r = sqrt((float(i) + 0.5) / 24.0);
			float a = turn + float(i) * 2.39996;
			c += texture(picture, SCREEN_UV + vec2(cos(a), sin(a)) * r * step_by).rgb;
		}
		c /= 25.0;
	}
	c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, rich) * tint;
	c = (c - 0.5) * hard + 0.5;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
