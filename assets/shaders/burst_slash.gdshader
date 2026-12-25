shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, world_vertex_coords;
// Fort 57. The mark a blade leaves on a body: one fat brush stroke that thins and slides on.
uniform float age = 0.;
uniform float size = 1.;
uniform float angle = 0.;
uniform float bend = .28;
uniform vec4 tint : source_color = vec4(1., .55, .2, 1.);
void vertex() {
    vec2 q = UV * 2. - 1.;
    q = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * q;
    vec3 at = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[2].xyz * .45;
    VERTEX = at + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size * (1. + age * .22);
}
void fragment() {
    vec2 p = UV * 2. - 1.;
    float drawn = min(1., age / .22);
    float y = p.y + bend * (p.x * p.x - .35);
    float along = (p.x + 1.) * .5;
    float belly = pow(max(0., 4. * along * (1. - along)), .8) * mix(.7, 1.25, along);
    float thick = .20 * belly * (1. - smoothstep(.18, 1., age) * .92);
    float rough = (sin(p.x * 31. + p.y * 9.) + sin(p.x * 13. - 2.)) * .008;
    float d = abs(y) + rough;
    float seen = step(along, drawn) * smoothstep(age * 1.1 - .45, age * 1.1 - .25, along);
    float core = 1. - smoothstep(thick * .45, thick * .62, d);
    float edge = 1. - smoothstep(thick * .85, thick + .012, d);
    ALBEDO = mix(tint.rgb, vec3(1., .98, .90), core);
    ALPHA = edge * seen * (1. - smoothstep(.72, 1., age));
}
