shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
// Fort 56. Bright streaks on their own arcs. UV.y runs from head to tail, UV2.x is the seed.
uniform float age = 0.;
uniform float seconds = .5;
uniform float speed = 6.;
uniform float pull = 14.;
uniform float width = .05;
uniform float spread = 1.;
uniform float reach = 0.;
uniform vec3 heading = vec3(0.);
uniform vec4 tint : source_color = vec4(1., .7, .3, 1.);
varying float life;
vec3 path(float t, float s) {
    float a = s * 71.;
    vec3 way = vec3(cos(a) * spread, mix(.25, 1.35, fract(s * 13.7)), sin(a) * spread);
    way = way * mix(.45, 1.1, fract(s * 5.9)) + heading;
    float drag = (1. - exp(-t * 2.2)) / 2.2;
    return vec3(cos(a), 0., sin(a)) * reach + way * speed * drag - vec3(0., .5 * pull * t * t, 0.);
}
void vertex() {
    float s = UV2.x;
    float t = age * seconds * mix(.7, 1., fract(s * 3.3)) + .004;
    life = age;
    vec3 head = path(t, s);
    vec3 tail = path(max(0., t - .045), s);
    vec3 at = MODEL_MATRIX[3].xyz + mix(head, tail, UV.y);
    vec3 along = normalize(head - tail + vec3(.0001));
    vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - at));
    VERTEX = at + side * (UV.x - .5) * 2. * width * mix(.6, 1.3, fract(s * 11.)) * (1. - .55 * age);
}
void fragment() {
    float across = 1. - abs(UV.x - .5) * 2.;
    float glow = across * (1. - UV.y * .85);
    ALBEDO = mix(tint.rgb, vec3(1., .98, .88), smoothstep(.45, .95, glow) * (1. - life * .7));
    ALPHA = smoothstep(0., .4, glow) * (1. - smoothstep(.55, 1., life));
}
