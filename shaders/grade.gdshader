shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The colour mood of the finished picture, looked up in a table. Done here and not by the engine's own
// Environment adjustments: on phones those, together with smooth edges (MSAA), make the engine set up a new
// framebuffer every frame and never let go of it, until the graphics driver runs out of memory.
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler3D table : filter_linear, repeat_disable;

void fragment() {
	COLOR = vec4(textureLod(table, texture(picture, SCREEN_UV).rgb, 0.0).rgb, 1.0);
}
