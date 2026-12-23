// Rays of sunlight fanning down over the picture from a point just above it. See lens_flare.gd.
shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec2 origin = vec2(0.5, -0.1);
uniform float aspect = 2.0;
uniform vec4 ink : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float power = 0.0;

void fragment() {
	vec2 d = (UV - origin) * vec2(aspect, 1.0);
	float r = length(d);
	float a = atan(d.x, d.y);
	float broad = 0.5 + 0.5 * sin(a * 11.0 + TIME * 0.09 + 1.2 * sin(a * 4.3 - TIME * 0.05));
	float fine = 0.5 + 0.5 * sin(a * 27.0 - TIME * 0.13 + 1.9 * sin(a * 7.7 + TIME * 0.07));
	float ray = smoothstep(0.30, 1.0, broad * 0.62 + fine * 0.38);
	float fall = 1.0 - smoothstep(0.06, 1.02, r);
	COLOR = vec4(ink.rgb * ray * fall * fall * power, 1.0);
}
