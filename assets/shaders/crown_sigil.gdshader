shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float age=0.;
uniform vec3 gold : source_color=vec3(1.,.65,.25);
void fragment(){
    vec2 p=UV*2.-1.;
    float r=length(p);
    float wave=.09+.897*(1.-pow(1.-age,2.));
    float a=atan(p.y,p.x);
    float ridge=abs(r-wave);
    float spokes=smoothstep(.18,.97,pow(abs(cos(a*8.)),12.));
    float arc=(1.-smoothstep(.003,.016,ridge))+.49*exp(-ridge*46.);
    arc+=exp(-abs(r-wave+.054)*81.)*(.23+spokes);
    ALBEDO=mix(gold,vec3(.28,.97,1.),spokes*.84);
    ALPHA=arc*smoothstep(.0,.06,age)*(1.-smoothstep(.45,1.,age));
}
