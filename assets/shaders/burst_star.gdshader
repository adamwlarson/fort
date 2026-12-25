shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Fort 56. The flash where a blow lands.
uniform float age = 0.;
uniform float size = .8;
uniform float spin = 0.;
uniform vec4 tint : source_color = vec4(1., .75, .4, 1.);
void vertex() {
    vec2 q = UV * 2. - 1.;
    q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * q;
    vec3 at = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[2].xyz * .35;
    VERTEX = at + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size * (.55 + .45 * sqrt(age));
}
void fragment() {
    vec2 p = abs(UV * 2. - 1.);
    float ray = max(1. - p.x - p.y * 9., 1. - p.y - p.x * 9.);
    vec2 k = abs(mat2(vec2(.707, .707), vec2(-.707, .707)) * (UV * 2. - 1.)) * 1.7;
    ray = max(ray, max(1. - k.x - k.y * 9., 1. - k.y - k.x * 9.));
    float ball = 1. - length(p) * 2.6;
    float shape = max(ray, ball);
    float left = 1. - age;
    ALBEDO = mix(pow(tint.rgb, vec3(2.2)), vec3(1., .98, .9), smoothstep(.15, .6, shape * left + .15));
    ALPHA = smoothstep(0., .16, shape - age * .45) * left;
}
