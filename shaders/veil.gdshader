// Sand blowing across the view: thick far off and at the edges, thinner about the car, with long streaks and flecks in it.
shader_type canvas_item;

uniform sampler2D sheet : filter_linear_mipmap, repeat_enable;
uniform float amount = 0.0;
uniform vec4 ink = vec4(0.8, 0.7, 0.5, 1.0);

void fragment() {
	vec2 p = vec2(UV.x, UV.y + 0.10 * UV.x);
	float a = texture(sheet, vec2(p.x * 0.42 - TIME * 0.36, p.y * 1.5 + TIME * 0.05)).r;
	float b = texture(sheet, vec2(p.x * 0.30 - TIME * 0.80, p.y * 5.0 - TIME * 0.04)).r;
	float c = texture(sheet, vec2(p.x * 0.9 - TIME * 1.9, p.y * 9.0)).r;
	float far = smoothstep(0.55, 0.0, UV.y);
	float round_ = smoothstep(0.16, 0.72, length((UV - vec2(0.5, 0.64)) * vec2(1.0, 0.95)));
	float gust = 0.35 + 1.3 * smoothstep(0.30, 0.72, a * 0.6 + b * 0.4);
	float streak = smoothstep(0.60, 0.74, c) * (0.25 + 0.75 * round_);
	COLOR = vec4(ink.rgb * (0.84 + 0.22 * b + 0.16 * streak), clamp(amount * ((0.12 + 0.58 * far + 0.40 * round_) * gust + 0.30 * streak), 0.0, 0.84));
}
