shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 57. The Vanguard's bash: a great shield of light that slams forward. UV2.x: distance from the rim.
uniform float age = 0.;
uniform float size = 1.;
uniform float reach = 3.;
uniform float nearer = 1.5;
uniform vec4 tint : source_color = vec4(1., .74, .26, 1.);
varying float rim;
varying vec2 face;
void vertex() {
    rim = UV2.x;
    face = UV;
    float grown = 1. - pow(1. - min(1., age / .34), 3.);
    float punch = 1. + .16 * sin(min(1., age / .34) * 3.1416);
    VERTEX *= size * mix(.30, 1., grown) * punch * (1. + age * .16);
    VERTEX.z += reach * (1. - pow(1. - age, 2.6));
    // Its place on screen is its own; in depth it stands `nearer` metres closer, in front of the crowd.
    vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
    POSITION = PROJECTION_MATRIX * view;
    float far_ = max(.3, length(view.xyz));
    vec4 close = PROJECTION_MATRIX * vec4(view.xyz * max(.2, 1. - (nearer + VERTEX.z * .8) / far_), 1.);
    POSITION.z = close.z / close.w * POSITION.w;
}
void fragment() {
    float gone = smoothstep(.38, 1., age);
    float band = 1. - smoothstep(.10, .14, rim);
    float groove = smoothstep(.15, .17, rim) * (1. - smoothstep(.20, .22, rim));
    // A hammer-struck cross and boss, as on the real one.
    vec2 q = vec2(face.x, face.y - .10);
    float cross_ = max(1. - smoothstep(.075, .10, abs(q.x)), 1. - smoothstep(.075, .10, abs(q.y))) * smoothstep(.12, .16, rim);
    float boss = 1. - smoothstep(.22, .25, length(q * vec2(1., 1.1)));
    float dents = .5 + .5 * sin(face.x * 23. + sin(face.y * 17.) * 2.) * sin(face.y * 19. + face.x * 5.);
    float sweep_ = exp(-pow((face.y + face.x * .35 - 1.6 + age * 5.) * 2.6, 2.));
    float solid = max(max(band, cross_ * .72), boss * .9);
    vec3 deep = tint.rgb * vec3(.92, .60, .36);
    ALBEDO = mix(mix(deep, tint.rgb, solid + dents * .25), vec3(1., .97, .82), clamp(band * .55 * (1. - age) + sweep_ * .8 + boss * .3, 0., 1.));
    float torn = smoothstep(gone * 1.1 - .1, gone * 1.1 + .1, dents * .55 + .45 * (1. - rim * 2.) + solid * .25);
    ALPHA = clamp(.30 + .55 * solid - groove * .12 + sweep_ * .3, 0., .92) * torn * (1. - gone * .55) * (1. - smoothstep(.93, 1., age));
}
