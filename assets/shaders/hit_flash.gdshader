shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never;
// Lights the edges of whatever was just struck and leaves its paint readable.
void fragment() {
    float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.4);
    ALBEDO = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.93, 0.76), rim);
    ALPHA = 0.16 + 0.70 * rim;
}
