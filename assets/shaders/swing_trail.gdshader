shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// UV.x: age, 0 at the blade. UV.y: 0 near the hand, 1 at the tip.
uniform vec3 tint : source_color = vec3(1.0, 0.80, 0.52);
uniform float strength = 0.6;
void fragment() {
    float fade = 1.0 - UV.x;
    float edge = smoothstep(0.0, 0.82, UV.y);
    float lip = smoothstep(0.86, 0.985, UV.y);
    ALBEDO = mix(tint, vec3(1.0), lip * 0.6);
    ALPHA = clamp(fade * (edge * edge * 0.55 + lip * 0.45) * strength, 0.0, 0.9);
}
