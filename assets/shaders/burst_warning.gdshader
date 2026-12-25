shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 56. Where a heavy blow will land. The floor fills toward the rim and is full when it hits.
// UV2.x: 0 floor, 1 the low wall around it. UV: circles use (angle, distance), lanes (across, along).
uniform float age = 0.;
uniform float height = 1.05;
uniform float lane = 0.;
uniform vec2 extent = vec2(4.);
uniform vec4 tint : source_color = vec4(1., .10, .03, 1.);
uniform vec4 lip : source_color = vec4(1., .72, .16, 1.);
varying vec2 place;
void vertex() {
    place = vec2(VERTEX.x * extent.x, VERTEX.z * extent.y);
    VERTEX = vec3(place.x, VERTEX.y * height + .34 * (1. - UV2.x), place.y); // the floor floats in the grass tips
}
void fragment() {
    float quick = smoothstep(.70, 1., age);
    float beat = .5 + .5 * sin(age * age * 46.);
    float shown = smoothstep(0., .07, age);
    if (UV2.x > .5) {
        float stripe = smoothstep(.40, .60, abs(fract((place.x + place.y) * .55 - age * 2.2) - .5) * 2.);
        ALBEDO = mix(tint.rgb, lip.rgb, max(1. - UV2.y * 1.6, quick * beat));
        ALPHA = pow(1. - UV2.y, 1.1) * (.78 + .22 * stripe) * shown;
    } else {
        float reach = mix(UV.y, 1. - UV.y, 0.);
        float filled = smoothstep(age + .015, age - .015, reach);
        float front = exp(-34. * abs(reach - age));
        float mark = 0.;
        if (lane > .5) {
            float arrow = fract(place.y * .42 + abs(place.x) * .38 - age * 2.4);
            mark = smoothstep(.62, .70, arrow) * (1. - smoothstep(.90, .98, arrow));
        } else {
            mark = smoothstep(.80, .93, abs(fract(reach * extent.x * .42 - age * 1.4) - .5) * 2.) * .5;
        }
        ALBEDO = mix(tint.rgb, lip.rgb, clamp(front + mark * .8 + quick * beat * .5, 0., 1.));
        ALPHA = clamp(.14 + .30 * filled + .55 * front + .34 * mark + .18 * quick * beat, 0., .88) * shown;
    }
}
