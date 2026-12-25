shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 56. Where a heavy blow will land. The floor fills toward the rim and is full when it hits.
// UV2.x: 0 floor, 1 the low wall around it. UV: circles use (angle, distance), lanes (across, along).
uniform float age = 0.;
uniform float height = .92;
uniform float lane = 0.;
uniform vec2 extent = vec2(4.);
uniform vec4 tint : source_color = vec4(1., .10, .03, 1.);
uniform vec4 lip : source_color = vec4(1., .72, .16, 1.);
uniform float floor_cover = 1.;       // less where several lie over one another
uniform vec3 feet = vec3(0., -900., 0.); // the local dwarf, who must not drown in red
varying vec2 place;
varying vec3 ground;
void vertex() {
    place = vec2(VERTEX.x * extent.x, VERTEX.z * extent.y);
    VERTEX = vec3(place.x, VERTEX.y * height + .34 * (1. - UV2.x), place.y); // the floor floats in the grass tips
    ground = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
    float quick = smoothstep(.70, 1., age);
    float beat = .5 + .5 * sin(age * age * 46.);
    float shown = smoothstep(0., .07, age);
    if (UV2.x > .5) {
        float stripe = smoothstep(.40, .60, abs(fract((place.x + place.y) * .55 - age * 2.2) - .5) * 2.);
        ALBEDO = mix(tint.rgb, lip.rgb, max(1. - UV2.y * 1.6, quick * beat));
        ALPHA = pow(1. - UV2.y, 1.1) * (.70 + .22 * stripe) * shown * mix(floor_cover, 1., .45);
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
        ALPHA = clamp(.10 + .21 * filled + .55 * front + .26 * mark + .16 * quick * beat, 0., .84) * shown;
        ALPHA *= mix(floor_cover, 1., front) * mix(.38, 1., smoothstep(.5, 2.0, distance(ground, feet)));
    }
}
