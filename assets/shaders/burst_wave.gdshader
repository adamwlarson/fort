shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 56. A low wall of dust or light running outward. It stands up, so grass can't hide it.
uniform float age = 0.;
uniform float radius = 4.;
uniform float height = .8;
uniform vec4 tint : source_color = vec4(1., .7, .35, 1.);
uniform float strength = 1.;
uniform float column = 0.; // 1 for a pillar: the sides melt away instead of ending in an edge
float hash(float n) { return fract(sin(n) * 43758.5453); }
float ripple(float x, float cells) {
    float i = floor(x * cells); float f = fract(x * cells); f = f * f * (3. - 2. * f);
    return mix(hash(mod(i, cells)), hash(mod(i + 1., cells)), f);
}
void vertex() {
    float grow = 1. - pow(1. - age, 2.6);
    float lift = height * (.35 + .65 * sin(min(1., age * 1.5) * 3.1416 * .62)) * mix(.55, 1.35, ripple(UV.x, 26.));
    vec2 dir = VERTEX.xz;
    NORMAL = vec3(dir.x, 0., dir.y);
    VERTEX = vec3(dir.x, 0., dir.y) * radius * max(.03, grow) * (1. + UV.y * .10);
    VERTEX.y = UV.y * lift;
}
void fragment() {
    float tear = ripple(UV.x, 26.) * .55 + ripple(UV.x + .37, 71.) * .45;
    float fade = pow(1. - age, 1.35);
    float body = pow(1. - UV.y, 1.25) * smoothstep(0., .12, UV.y + .06);
    float foot = smoothstep(.34, .0, UV.y);
    ALBEDO = mix(tint.rgb, vec3(1., .97, .86), foot * .55 * fade);
    ALPHA = clamp((body * smoothstep(.12, .62, tear + .30 * fade) + foot * .55) * fade * strength, 0., .95);
    ALPHA *= mix(1., smoothstep(.12, .95, abs(dot(normalize(NORMAL), VIEW))) * (1. - UV.y), column);
}
