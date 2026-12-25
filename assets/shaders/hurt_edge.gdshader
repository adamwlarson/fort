shader_type canvas_item;
// Fort 57. Being hit reddens the edge of the picture and leaves the fight in the middle clear.
void fragment() {
    vec2 p = abs(UV * 2. - 1.);
    float edge = smoothstep(.62, 1.18, length(p * vec2(.92, .86)));
    COLOR = vec4(COLOR.rgb, clamp(COLOR.a * edge * 2.1, 0., .8));
}
