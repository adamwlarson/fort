shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 56. Lightning, healing light and shot trails. NORMAL carries the direction of travel.
uniform float age = 0.;
uniform float width = .16;
uniform float flow = 0.;
uniform vec4 tint : source_color = vec4(.6, .8, 1., 1.);
void vertex() {
    vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    vec3 along = normalize(mat3(MODEL_MATRIX) * NORMAL);
    vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - at));
    at += side * (UV.y - .5) * 2. * width * UV2.x;
    VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.)).xyz;
}
void fragment() {
    float across = 1. - abs(UV.y - .5) * 2.;
    float core = smoothstep(.55, .85, across);
    float glow = across * across;
    float seen = 1. - age;
    if (flow > 0.) {
        float head = age * (1. + flow);
        seen = smoothstep(head - flow, head, UV.x) * step(UV.x, head);
    } else {
        seen *= .72 + .28 * sin(age * 70. + UV.x * 9.);
    }
    ALBEDO = mix(pow(tint.rgb, vec3(2.6)), vec3(1.), smoothstep(.62, .9, across));
    ALPHA = clamp((smoothstep(0., .5, across) * .85 + core) * seen, 0., 1.);
}
