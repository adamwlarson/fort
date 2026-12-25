shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Fort 57. The arc a weapon cuts: a hot lip at the tip, a body of brush strokes, a tail that tears.
// UV.x: age, 0 at the blade. UV.y: 0 near the hand, 1 at the tip.
uniform vec3 tint : source_color = vec3(1.0, 0.80, 0.52);
uniform float strength = 1.0;
float hash(float n) { return fract(sin(n * 91.7) * 43758.5453); }
float bands(float y, float cells) {
    float i = floor(y * cells); float f = fract(y * cells); f = f * f * (3. - 2. * f);
    return mix(hash(i), hash(i + 1.), f);
}
void fragment() {
    float left = 1. - UV.x;
    float stroke = bands(UV.y + .13, 9.) * .65 + bands(UV.y, 23.) * .35;
    float torn = smoothstep(UV.x * 1.15 - .22, UV.x * 1.15 + .12, stroke);
    float lip = smoothstep(.66, .86, UV.y) * (1. - smoothstep(.985, 1., UV.y) * .5);
    float body = smoothstep(.0, .70, UV.y);
    float hot = lip * smoothstep(.0, .55, left) + smoothstep(.80, 1., left) * .45 * body;
    vec3 deep = pow(tint, vec3(2.4));
    ALBEDO = mix(mix(deep, tint, body), vec3(1., .97, .87), clamp(hot, 0., 1.));
    ALPHA = clamp((body * .74 * torn + lip * .75) * smoothstep(0., .45, left) * strength, 0., .94);
}
