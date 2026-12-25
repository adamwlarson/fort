shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 57. The Warden's bell: it drops over the dwarf, tolls at `toll` and swings itself quiet.
uniform float age = 0.;
uniform float size = 2.8;
uniform float toll = .36;
uniform vec4 tint : source_color = vec4(.45, .72, 1., 1.);
uniform vec4 brass : source_color = vec4(1., .66, .26, 1.);
varying float up;
void vertex() {
    up = UV.y;
    float drop = 1. - pow(1. - min(1., age / toll), 2.);
    float after = max(0., age - toll);
    float hum = sin(after * 95. + UV.x * 25.13) * .035 * exp(-after * 6.) * (1. - up);
    float s = size * mix(.72, 1., drop);
    vec3 p = VERTEX * s;
    p.xz *= 1. + hum + .12 * exp(-after * 9.) * step(toll, age) * (1. - up);
    float swing_ = sin(after * 17.) * .20 * exp(-after * 3.4);
    p.y -= s;
    p.xy = mat2(vec2(cos(swing_), sin(swing_)), vec2(-sin(swing_), cos(swing_))) * p.xy;
    p.y += s + mix(2.2, .25, drop);
    VERTEX = p;
}
void fragment() {
    float after = max(0., age - toll);
    float side = 1. - abs(dot(normalize(NORMAL), normalize(VIEW)));
    float outline = pow(side, 1.8);
    float band = smoothstep(.055, .065, up) * (1. - smoothstep(.105, .115, up)) + smoothstep(.69, .70, up) * (1. - smoothstep(.75, .76, up)) + (1. - smoothstep(.015, .03, up));
    float marks = smoothstep(.20, .22, up) * (1. - smoothstep(.30, .32, up)) * smoothstep(.55, .62, abs(fract(UV.x * 14. + floor(up * 20.) * .0) - .5) * 2.);
    float ring = exp(-pow((up - .02 - after * 3.2) * 7., 2.)) * step(.001, after);
    vec3 tone = mix(pow(tint.rgb, vec3(1.4)), tint.rgb, outline);
    tone = mix(tone, brass.rgb, clamp(band + marks, 0., 1.));
    ALBEDO = mix(tone, vec3(1., .98, .92), clamp(outline * .45 + ring * .8 + exp(-after * 18.) * step(toll, age) * .22, 0., 1.));
    float here = smoothstep(0., toll * .55, age) * (1. - smoothstep(.55, .92, age));
    ALPHA = clamp(.11 + .58 * outline + .36 * band + .34 * marks + .40 * ring, 0., .9) * here;
}
