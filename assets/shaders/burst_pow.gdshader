shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, world_vertex_coords;
// Fort 57. A blunt blow: a fat, uneven star cut out of light that opens from the middle.
uniform float age = 0.;
uniform float size = 1.;
uniform float spin = 0.;
uniform vec4 tint : source_color = vec4(1., .55, .2, 1.);
float hash(float n) { return fract(sin(n * 17.3 + 4.1) * 43758.5453); }
void vertex() {
    vec2 q = UV * 2. - 1.;
    q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * q;
    vec3 at = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[2].xyz * .45;
    float grown = 1. - pow(1. - age, 4.);
    VERTEX = at + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size * mix(.35, 1., grown);
}
void fragment() {
    vec2 p = UV * 2. - 1.;
    float r = length(p);
    float a = (atan(p.y, p.x) / 6.28318 + .5) * 9.;
    float cell = floor(a); float f = abs(fract(a) - .5) * 2.;
    float reach = mix(.62, 1., hash(cell)) ;
    float rim = mix(reach, .40, pow(f, .75));
    float hole = smoothstep(.12, .85, age) * 1.02;
    float inside = rim - r;
    float open = r - hole * mix(.75, 1., hash(cell + 5.));
    if (inside < 0. || open < 0.) discard;
    float core = smoothstep(.11, .14, inside) * smoothstep(.0, .05, open + .02);
    ALBEDO = mix(tint.rgb, vec3(1., .97, .86), core * (1. - smoothstep(.45, .9, age) * .6));
    ALPHA = smoothstep(0., .02, inside) * (1. - smoothstep(.75, 1., age)) * .95;
}
