shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Fort 57. Strength gathering in a weapon head: embers fall inward and a coal swells in the middle.
// It runs on its own clock while a blow is held. UV2 = (seed, place); place 0 is the coal.
uniform float amount : hint_range(0., 1.) = 0.;
uniform float age = 0.; // only so the loading curtain can drive it like the other bursts
uniform float reach = 1.25;
uniform vec4 tint : source_color = vec4(1., .55, .16, 1.);
varying float coal;
varying float life;
void vertex() {
    float held = max(amount, age);
    coal = step(UV2.y, .001);
    float s = UV2.x;
    life = fract(TIME * mix(1.1, 2.1, fract(s * 5.7)) * mix(.7, 1.25, held) + s * 13.);
    float a = s * 63. + life * 2.6;
    float tilt = (fract(s * 7.9) - .45) * 2.2;
    vec3 way = vec3(cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt));
    float full = step(.995, held);
    vec3 at = MODEL_MATRIX[3].xyz + way * reach * mix(.55, 1., held) * pow(1. - life, 1.5) * (1. - coal);
    vec2 q = UV * 2. - 1.;
    float size = mix(.055, .10, fract(s * 3.1)) * smoothstep(0., .25, life) * step(fract(s * 9.3), .25 + held);
    float beat = 1. + (.05 + .07 * full) * sin(TIME * mix(16., 34., full));
    size = mix(size, mix(.10, .44, held) * beat, coal);
    VERTEX = at + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size;
    // Drawn a stride nearer in depth, or the dwarf's own shoulders hide it.
    vec4 view = VIEW_MATRIX * vec4(VERTEX, 1.);
    POSITION = PROJECTION_MATRIX * view;
    vec4 close = PROJECTION_MATRIX * vec4(view.xyz * (1. - min(.6, .85 / max(.3, length(view.xyz)))), 1.);
    POSITION.z = close.z / close.w * POSITION.w;
}
void fragment() {
    float held = max(amount, age);
    vec2 p = UV * 2. - 1.;
    float r = length(p);
    float a = atan(p.y, p.x);
    float lick = .10 * sin(a * 5. + TIME * 9.) + .07 * sin(a * 9. - TIME * 13.);
    float ball = 1. - smoothstep(.46 + lick * coal, .60 + lick * coal, r);
    float halo = (1. - smoothstep(.2, 1., r)) * .45 * coal;
    float full = step(.995, held);
    ALBEDO = mix(tint.rgb, vec3(1., .95, .74), max(1. - smoothstep(.10, mix(.34, .52, full), r), (1. - coal) * life * .7));
    ALPHA = max(ball * mix(.95, .92, coal), halo) * mix(smoothstep(0., .2, life), smoothstep(.0, .15, held), coal);
}
