shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// UV.y runs from the shell back along its path.
void fragment() {
    float along = UV.y;
    float across = abs(UV.x - .5) * 2.;
    float lick = .5 + .5 * sin(along * 17. - TIME * 31. + UV.x * 5.);
    float width = (1. - along) * (.62 + .30 * lick * along);
    float body = smoothstep(width, width * .25, across);
    vec3 fire = mix(vec3(1., .74, .27), vec3(.95, .20, .03), smoothstep(0., .62, along + across * .3));
    ALBEDO = fire;
    ALPHA = body * smoothstep(0., .14, along) * (1. - along) * .95;
}
