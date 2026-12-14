shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float flow = .55;
varying float foam;
void vertex(){
    float f = UV.y;
    float lane = UV.x*14.;
    float eddy = TIME*3.5 - f*21. + sin(lane*1.4);
    float lip = 1.-exp(-10.*f);
    VERTEX = vec3((UV.x-.5)*(2.3-.58*lip+.66*f),
      .18 - f*f*(8.+6.*flow), 4.1 + 2.8*lip+.96*f);
    VERTEX.x += (.04+f*.24)*sin(eddy+lane*.12)+f*f*.62;
    VERTEX.z += sin(lane*2.97+f*3.)*.065 + .074*cos(eddy);
    foam = sin(eddy)+cos(1.71*eddy+lane);
}
void fragment(){
    float gloss = .5+.5*sin(UV.x*68.+foam*.94+UV.y*4.);
    vec3 tint = mix(vec3(.09,.52,.72),vec3(.43,.98,.96), gloss);
    ALBEDO = mix(tint,vec3(.89,1.,1.),smoothstep(.94,1.4,foam)+.15);
    ALPHA = (.64+.25*gloss)*(1.-smoothstep(.61,1.,UV.y+.04*foam))*smoothstep(0.,.09,min(UV.x,1.-UV.x));
}
