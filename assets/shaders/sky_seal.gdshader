shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 tone : source_color;
uniform float power = 1.;
void fragment() {
    vec2 p = UV*2.-1.;
    float r = length(p);
    float a = atan(p.y,p.x);
    float orbit = a*3.-TIME*1.6;
    float halo = 1.-smoothstep(.12,.92,r);
    float tick = pow(abs(cos(a*12.)),19.);
    float line = 1.-smoothstep(.003,.024,abs(r-.72));
    float wheel = 1.-smoothstep(.012,.061,abs(r-.82));
    float pulse = 1.-smoothstep(.0,.036,abs(r-.62-.09*cos(orbit)));
    float star = pow(abs(cos(a*2.)),8.)*max(0.,1.-r*1.18);
    float fade = .81+.16*sin(TIME*2.9);
    ALBEDO = mix(tone,vec3(1.,.84,.39),.32);
    ALPHA = (.38*halo+.75*star+wheel*tick+line+pulse*.66)*power*fade;
}
