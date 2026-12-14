shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define FORT_CROWD
#include "res://assets/shaders/crowd_pose.gdshaderinc"
#include "res://assets/shaders/kiln_surface.gdshaderinc"
