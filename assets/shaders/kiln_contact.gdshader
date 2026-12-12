shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
void fragment(){
    vec2 d=(UV-.5)*2.;
    ALBEDO=vec3(.02,.009,.036);
    ALPHA=.54*pow(max(0.,1.-dot(d,d)),2.5);
}
