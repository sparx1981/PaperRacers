// A surface spilling over its neighbour: surface.gdshader fading out unevenly. UV.x is 1 at the join and 0 where it gives out.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back, blend_mix, depth_draw_never;
#define SPILL
#include "res://shaders/surface.gdshaderinc"
