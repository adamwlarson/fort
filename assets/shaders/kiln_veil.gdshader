shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Fort 57. The raiders' own paint with holes in it, for whoever stands between the lens and the dwarf.
#define FORT_VEIL
#include "res://assets/shaders/kiln_surface.gdshaderinc"
