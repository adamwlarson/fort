shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 57. Broken ground: jagged splits that glow, then cool. Drawn a little nearer to the lens so
// the grass standing in front does not swallow it.
uniform float age = 0.;
uniform float radius = 2.4;
uniform float heat = 1.;
uniform vec4 tint : source_color = vec4(1., .50, .14, 1.);
varying vec2 flat_;
float hash(float n) { return fract(sin(n * 12.989 + 3.7) * 43758.5453); }
void vertex() {
    flat_ = UV * 2. - 1.;
    VERTEX = vec3(flat_.x, 0., flat_.y) * radius;
    vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
    POSITION = PROJECTION_MATRIX * view;
    vec4 close = PROJECTION_MATRIX * vec4(view.xyz * (1. - .7 / max(1.4, length(view.xyz))), 1.);
    POSITION.z = close.z / close.w * POSITION.w;
}
float split(float r, float a, float n, float seed, float wide) {
    float turn = a * n + seed;
    float cell = mod(floor(turn), n);
    float h = hash(cell + seed * 7.);
    float line = .5 + (h - .5) * .5 + .16 * sin(r * 11. + h * 20.) + .09 * sin(r * 27. + h * 51.);
    float gap = abs(fract(turn) - line) * r * 6.28318 / n;
    float reach = mix(.45, 1., h) * min(1., age / .09);
    return 1. - smoothstep(0., 1., gap / (wide * max(0., 1. - r / max(.01, reach)) + .0001));
}
void fragment() {
    float r = length(flat_);
    float a = atan(flat_.y, flat_.x) / 6.28318 + .5;
    float big = split(r, a, 9., 0., .11) * step(.02, r);
    float fine = split(r, a, 17., 3.3, .05);
    float crater = 1. - smoothstep(.10, .24, r + .05 * sin(a * 44.));
    float mark = max(max(big, fine * .8), crater);
    float glow = heat * (1. - smoothstep(.10, .62, age)) * (1. - r * .55);
    float scorch = (1. - smoothstep(.15, .72, r)) * .42;
    vec3 dark = vec3(.075, .05, .045);
    ALBEDO = mix(dark, mix(tint.rgb, vec3(1., .93, .68), smoothstep(.55, 1., mark) * glow), step(.12, mark) * glow);
    ALPHA = clamp(max(smoothstep(.05, .35, mark) * .92, scorch), 0., 1.) * (1. - smoothstep(.60, 1., age)) * step(r, 1.);
}
