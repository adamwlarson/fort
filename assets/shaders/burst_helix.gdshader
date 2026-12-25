shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 57. The Scout's leap: bands of wind that wind upward and outward. UV2 = (which band, seed).
uniform float age = 0.;
uniform float radius = 2.2;
uniform float height = 2.8;
uniform float turns = 1.35;
uniform float width = .42;
uniform float spin = 5.;
uniform vec4 tint : source_color = vec4(.45, .95, .50, 1.);
varying float shown;
float hash(float n) { return fract(sin(n * 91.7) * 43758.5453); }
void vertex() {
    float t = UV.x;
    float grown = 1. - pow(1. - age, 2.2);
    float a = UV2.x * 6.28318 + t * turns * 6.28318 + age * spin;
    float head = age * 1.55;
    shown = smoothstep(head - .85, head - .35, t) * (1. - smoothstep(head - .06, head, t));
    float r = radius * mix(.42, 1., t) * mix(.55, 1.08, grown);
    float w = width * sin(clamp(t, 0., 1.) * 3.1416) * mix(.7, 1.2, UV2.y) * shown;
    VERTEX = vec3(cos(a) * r, .12 + height * t * mix(.6, 1., grown) + (UV.y - .5) * w * 2., sin(a) * r);
}
void fragment() {
    float across = abs(UV.y - .5) * 2.;
    float cells = UV.x * 26. + UV2.y * 40.;
    float grain = mix(hash(floor(cells)), hash(floor(cells) + 1.), smoothstep(0., 1., fract(cells)));
    float body = 1. - smoothstep(.55 + .35 * grain, .72 + .30 * grain, across);
    float core = smoothstep(.70, .92, UV.y) * body;
    ALBEDO = mix(tint.rgb, vec3(.95, 1., .84), core * .85 + (1. - across) * .15);
    ALPHA = body * (.52 + .4 * core) * shown * (1. - smoothstep(.70, 1., age));
}
