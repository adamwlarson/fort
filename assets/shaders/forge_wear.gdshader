shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 enamel : source_color = vec3(.9,.22,.12);
uniform vec3 stone_tint : source_color = vec3(.1,.94,.93);
uniform float temper = 0.;
uniform float suspended = 0.;
#define FORT_WEAR
#include "res://assets/shaders/kiln_surface.gdshaderinc"