shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Fort 56. Round puffs thrown out from a point: fire that cools to smoke, dust or frost.
// One mesh and one draw, moved by `age`. UV2 = (seed, place in the queue).
uniform float age = 0.;
uniform float radius = 3.;
uniform float puff = 1.;
uniform float rise = 1.;
uniform float squash = 1.;
uniform float cover = 1.;
uniform vec4 core : source_color = vec4(1., .95, .7, 1.);
uniform vec4 body : source_color = vec4(1., .48, .1, 1.);
uniform vec4 dregs : source_color = vec4(.2, .16, .2, .8);
varying float life;
varying float seed;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1.)), f.x), f.y);
}
void vertex() {
    seed = UV2.x;
    float birth = UV2.y * .16;
    life = clamp((age - birth) / (1. - birth), 0., 1.);
    float around = seed * 97.;
    float up = fract(seed * 7.31);
    vec3 way = vec3(cos(around), mix(.08, 1.15, up) * squash, sin(around));
    float out_ = 1. - pow(1. - life, 3.2);
    vec3 at = MODEL_MATRIX[3].xyz + way * radius * out_ * mix(.32, .78, fract(seed * 3.7));
    at.y += rise * life * life + puff * .25;
    float size = puff * mix(.75, 1.25, fract(seed * 5.1)) * mix(.42, 1., sqrt(life)) * step(.0001, life);
    float turn = seed * 40. + life * (fract(seed * 9.) - .5) * 2.4;
    vec2 q = UV * 2. - 1.;
    q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
    VERTEX = at + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size;
}
void fragment() {
    vec2 p = UV * 2. - 1.;
    float d = length(p);
    float grain = noise(p * 2.3 + seed * 31.) * .65 + noise(p * 5.2 - seed * 17.) * .35;
    float eaten = smoothstep(.30, 1., life);
    float shape = 1. - d - grain * .30 - eaten * (.12 + .85 * grain);
    if (shape < .0) discard;
    float heat = (1. - life * 1.55) + (1. - d) * .42 - grain * .32;
    vec3 tone = mix(dregs.rgb, body.rgb, smoothstep(.05, .30, heat));
    tone = mix(tone, core.rgb, smoothstep(.52, .86, heat));
    // A lit crown and a darker belly give each puff some volume.
    tone *= mix(1., .78 + .44 * smoothstep(-.7, .6, -p.y + grain * .4), step(heat, .5));
    ALBEDO = tone;
    ALPHA = cover * smoothstep(0., mix(.45, .09, cover * cover), shape) * mix(dregs.a, 1., smoothstep(.0, .3, heat)) * (1. - smoothstep(.82, 1., life));
}
