shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/crowd_pose.gdshaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_enable;

void vertex() {
    pose_crowd(VERTEX, NORMAL, INSTANCE_CUSTOM.x, CUSTOM0, CUSTOM1);
}
void fragment() {
    ALBEDO = texture(pigment, UV).rgb;
    ROUGHNESS = .88;
    SPECULAR = .5;
}
