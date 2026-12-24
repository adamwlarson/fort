shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Fort 54: a Brute's chimney smoke. Six puffs share one static mesh and rise by the clock, so
// there is no particle buffer to start, stop or leave half filled. The old emitters could flash
// a sky-wide green blob when they were switched on part way through a frame.
// UV2.x is the puff's place in the cycle, UV2.y its drift.
const float LIFE = 1.12;
const float SIZE = .27;
varying float age;
void vertex() {
    float step_time = TIME / LIFE + UV2.x + fract(MODEL_MATRIX[3].x * .37 + MODEL_MATRIX[3].z * .61);
    age = fract(step_time);
    float t = age * LIFE;
    float turn = floor(step_time) * 2.4 + UV2.y * 6.283;
    vec3 origin = MODEL_MATRIX[3].xyz;
    origin += vec3(cos(turn), 0., sin(turn)) * .22 * t;
    origin += vec3(.18, 0., .04) * .5 * t * t;
    origin.y += .87 * t + .19 * t * t;
    float size = SIZE * mix(mix(.38, 1.05, min(1., age * 2.)), 1.41, max(0., age * 2. - 1.));
    vec3 point = origin + (INV_VIEW_MATRIX[0].xyz * (UV.x * 2. - 1.) + INV_VIEW_MATRIX[1].xyz * (1. - UV.y * 2.)) * size;
    POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point, 1.);
}
void fragment() {
    vec2 p = UV * 2. - 1.;
    float mask = pow(max(0., 1. - dot(p, p)), 2.);
    vec3 ember = vec3(1., .39, .13);
    vec3 soot = vec3(.22, .18, .29);
    ALBEDO = mix(ember, soot, min(1., age * 2.));
    ALPHA = mask * mix(.62, 0., smoothstep(.45, 1., age));
}
