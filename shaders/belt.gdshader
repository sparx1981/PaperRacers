// Arrows that run along a moving belt. UV.x goes across it from 0 to 1 and UV.y is metres along it, the way it moves.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

uniform float speed = 5.0;
uniform float apart = 6.0;
uniform vec4 ink : source_color = vec4(0.94, 0.70, 0.18, 0.62);

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float d = UV.y - TIME * speed + across * 2.6;      // the point runs ahead of its wings
	float f = fract(d / apart) * apart;
	float s = fwidth(d) + 0.02;
	float mark = smoothstep(0.0, s, f) * (1.0 - smoothstep(1.1, 1.1 + s, f)) * (1.0 - smoothstep(0.80, 0.84, across));
	float worn = 0.75 + 0.25 * sin(UV.x * 61.0) * sin(UV.x * 23.0 + 1.0);
	ALBEDO = ink.rgb;
	ROUGHNESS = 1.0;
	ALPHA = mark * ink.a * worn;
}
