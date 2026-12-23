// Graffiti on the road: the surface it lies on (surface.gdshader, with the same settings) in the colours of the sheet, as far as the
// ground takes it. UV is the picture's place on the sheet.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back, blend_mix, depth_draw_never;
#define PAINT
#include "res://shaders/surface.gdshaderinc"
