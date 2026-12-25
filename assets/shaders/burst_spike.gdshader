shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Fort 56. Stone or ice driven up through the ground in a ring, then gone. UV2 = (seed, reach 0-1).
uniform float age = 0.;
uniform float radius = 3.;
uniform float height = 1.;
uniform vec4 tint : source_color = vec4(.45, .38, .36, 1.);
uniform vec4 tip : source_color = vec4(.8, .7, .6, 1.);
uniform float glow = 0.;
varying float up;
void vertex() {
    up = UV.y;
    float wait = UV2.y * .22;
    float grown = smoothstep(wait, wait + .09, age);
    grown *= 1. + .16 * sin(clamp((age - wait) * 9., 0., 3.1416));
    float gone = smoothstep(.62 + UV2.x * .14, .98, age);
    float a = UV2.x * 57.;
    vec3 out_ = vec3(cos(a), 0., sin(a));
    float tall = height * mix(.55, 1.15, fract(UV2.x * 7.7));
    vec3 p = VERTEX;
    p.xz *= tall * .30; p.y *= tall;
    p += out_ * p.y * .55;
    p.y -= tall * 1.1 * (1. - grown * (1. - gone));
    VERTEX = p + out_ * radius * mix(.30, .95, UV2.y);
}
void fragment() {
    ALBEDO = mix(tint.rgb, tip.rgb, smoothstep(.25, .95, up));
    ROUGHNESS = .55;
    EMISSION = ALBEDO * glow * (.35 + .65 * up);
}
