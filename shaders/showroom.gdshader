shader_type canvas_item;
// A car on the menu's stand: its paint as strong as it is in the pot. In a race the grading of the level sees to that.
uniform float light = 1.14;
uniform float strength = 1.42;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float grey = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	COLOR = vec4(clamp(mix(vec3(grey), c.rgb, strength) * light, 0.0, 1.0), c.a);
}
