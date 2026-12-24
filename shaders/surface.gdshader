// Road, run-off and ground with real-looking surfaces. The recipe and textures are Paper Rally's: a fine
// printed grain at two scales, a relief map for lit bumps and, on tarmac, a sheet of cracks, patches and
// oil stains. Lit like the card models, so the colours sit together.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
#include "res://shaders/surface.gdshaderinc"
