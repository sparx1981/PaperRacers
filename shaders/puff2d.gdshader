shader_type canvas_item;
// Soft dust on the title picture: one churning puff (tools/puffs.py), with each picture melting into the next.
uniform vec4 shade : source_color = vec4(0.69, 0.525, 0.36, 1.0);
uniform sampler2D sheet : filter_linear;
varying vec3 frame;
varying vec4 tint;      // COLOR has the picture mixed in by the time fragment() sees it

void vertex() {
	tint = COLOR;
	float f = fract(INSTANCE_CUSTOM.z) * 16.0;
	frame = vec3(floor(f), mod(floor(f) + 1.0, 16.0), fract(f));
}

vec4 cell(vec2 uv, float k) {
	return texture(sheet, (uv + vec2(mod(k, 4.0), floor(k * 0.25))) * 0.25);
}

void fragment() {
	vec4 p = mix(cell(UV, frame.x), cell(UV, frame.y), frame.z);
	COLOR = vec4(mix(shade.rgb, tint.rgb, p.r), p.a * tint.a);
}
