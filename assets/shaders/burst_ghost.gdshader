shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// Fort 57. Where a dwarf was a moment ago: only the outline, thinning from the feet up.
uniform float age = 0.;
uniform float strength = .6;
uniform vec4 tint : source_color = vec4(.5, .95, .8, 1.);
varying float tall;
void vertex() { tall = VERTEX.y; }
void fragment() {
    float rim = pow(1. - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0., 1.), 1.3);
    ALBEDO = mix(tint.rgb, vec3(1.), rim * .4);
    ALPHA = (.42 + .58 * rim) * strength * (1. - age) * smoothstep(age * 1.5 - .3, age * 1.5 + .2, tall + .2);
}
