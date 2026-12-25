shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Fort 56. Lumps of earth, brick or ice, tumbling. UV2 = (seed, unused). The mesh holds each lump at the origin.
uniform float age = 0.;
uniform float seconds = .9;
uniform float speed = 6.;
uniform float size = .2;
uniform vec4 tint : source_color = vec4(.5, .36, .25, 1.);
uniform vec4 alternate : source_color = vec4(.3, .22, .2, 1.);
uniform float glow = 0.;
varying float shade;
mat3 turn(vec3 k, float a) {
    float s = sin(a); float c = cos(a); float o = 1. - c;
    return mat3(vec3(o*k.x*k.x+c, o*k.x*k.y+k.z*s, o*k.z*k.x-k.y*s), vec3(o*k.x*k.y-k.z*s, o*k.y*k.y+c, o*k.y*k.z+k.x*s), vec3(o*k.z*k.x+k.y*s, o*k.y*k.z-k.x*s, o*k.z*k.z+c));
}
void vertex() {
    float s = UV2.x; float a = s * 83.;
    shade = fract(s * 17.);
    float t = age * seconds;
    vec3 way = vec3(cos(a), mix(.8, 1.7, fract(s * 9.1)), sin(a)) * speed * mix(.35, 1., fract(s * 4.3));
    vec3 at = way * t; at.y -= 9. * t * t;
    float landed = step(at.y, 0.);
    float stop = way.y / 9.;
    if (landed > .5 && t > .05) { at = way * stop; at.y = .04; t = stop; }
    mat3 r = turn(normalize(vec3(shade - .5, fract(s * 6.) - .5, .35)), t * 11. * (shade + .4));
    VERTEX = at + r * VERTEX * size * mix(.45, 1.25, fract(s * 2.7)) * (1. - smoothstep(.72, 1., age));
    NORMAL = r * NORMAL;
}
void fragment() {
    ALBEDO = mix(tint.rgb, alternate.rgb, step(.5, shade));
    ROUGHNESS = .9;
    EMISSION = ALBEDO * glow + vec3(1., .35, .06) * step(.8, shade) * glow * (1. - age);
}
