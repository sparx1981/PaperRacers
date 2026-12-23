// Dust, smoke and spray: soft puffs lit from one side that always face the camera. COLOR is the lit colour and the strength,
// INSTANCE_CUSTOM.z where in its churning this one is.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/puff.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap;
uniform vec3 shade = vec3(0.60, 0.55, 0.56);      // what is left of the colour on the dark side
varying float phase;

void vertex() {
	phase = INSTANCE_CUSTOM.z + TIME * 0.35;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = puff(sheet, UV, phase);
	ALBEDO = COLOR.rgb * mix(shade, vec3(1.0), p.x);
	ALPHA = COLOR.a * p.y;
}
