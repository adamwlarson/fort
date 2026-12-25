shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 57. A sweep of force: a tapered band drawn round a circle by its bright head, then torn away.
// UV.x runs along the band, UV.y from its inner to its outer edge.
uniform float age = 0.;
uniform float radius = 2.4;
uniform float width = .9;
uniform float rise = .3;      // how far the outer edge stands out of the plane, so it shows from the side
uniform float start = 0.;
uniform float sweep = 6.4;    // signed
uniform float grow = .16;
uniform float quick = .42;    // share of its life the head needs to come round
uniform float tail = 1.;
uniform float strength = 1.;
uniform float nearer = 0.;
uniform vec4 tint : source_color = vec4(1., .75, .4, 1.);
varying float behind;
float hash(float n) { return fract(sin(n * 91.7) * 43758.5453); }
float bands(float y, float cells) {
    float i = floor(y * cells); float f = fract(y * cells); f = f * f * (3. - 2. * f);
    return mix(hash(i), hash(i + 1.), f);
}
float head() { return 1. - pow(1. - min(1., age / quick), 1.7); }
void vertex() {
    behind = head() - UV.x;
    float thick = smoothstep(-.001, .035, behind) * mix(1., .22, clamp(behind / tail, 0., 1.)) * smoothstep(0., .12, UV.x + .03) * (1. - .9 * smoothstep(.84, 1., UV.x)); // both ends run out thin, so a full ring closes
    thick *= smoothstep(-.1, .45, head()); // the first instant is a sliver, not a block
    float a = start + UV.x * sweep;
    float out_ = radius * (1. + grow * age) - width * thick * (1. - UV.y);
    VERTEX = vec3(cos(a) * out_, rise * thick * (UV.y - .35), sin(a) * out_);
    // Its place on screen is its own; in depth it stands `nearer` metres closer, in front of the crowd.
    vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
    POSITION = PROJECTION_MATRIX * view;
    float far_ = max(.3, length(view.xyz));
    vec4 close = PROJECTION_MATRIX * vec4(view.xyz * max(.2, 1. - nearer / far_), 1.);
    POSITION.z = close.z / close.w * POSITION.w;
}
void fragment() {
    if (behind < 0.) discard;
    float gone = smoothstep(quick * .8, 1., age);
    float stroke = bands(UV.y + UV.x * .35, 8.) * .6 + bands(UV.y - UV.x * .2, 21.) * .4;
    float torn = smoothstep(gone * 1.2 - .15, gone * 1.2 + .12, stroke);
    float lip = smoothstep(.58, .80, UV.y);
    float body = smoothstep(0., .5, UV.y);
    float front = 1. - smoothstep(0., .14, behind);
    ALBEDO = mix(mix(pow(tint.rgb, vec3(2.4)), tint.rgb, smoothstep(.1, .7, UV.y)), vec3(1., .97, .87), clamp(lip * (1. - gone * .7) + front * .5, 0., 1.));
    ALPHA = clamp((body * .74 * torn + lip * .8 * (1. - gone * .6)) * (1. - gone * gone) * strength, 0., .94);
}
