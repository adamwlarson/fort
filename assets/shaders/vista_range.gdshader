shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Folded alpine strata lit from the left. The two ridge layers share the same weather.
uniform vec3 haze : source_color = vec3(0.62, 0.72, 0.8);
uniform float haze_amount = .45;
uniform float dim = 1.;
uniform float forest = 0.;
varying vec3 point;
varying vec3 face;
void vertex(){
    point=VERTEX;
    face=NORMAL;
}
float h(vec2 p){ vec3 q=fract(p.xyx*vec3(.1031,.103,.0973)); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
float ridge(vec2 p){
    vec2 a=floor(p),b=fract(p);
    b=smoothstep(vec2(0.),vec2(1.),b);
    return mix(mix(h(a),h(a+vec2(1,0)),b.x),mix(h(a+vec2(0,1)),h(a+1.),b.x),b.y);
}
void fragment(){
    vec3 normal=normalize(face);
    if(dot(normal.xz,point.xz)>0.) normal=-normal;
    float sun=clamp(dot(normal,vec3(-.8,.56,.21))*.83+.18,.0,1.);
    float rock=point.x*.038+point.z*.017+point.y*.029;
    float grain=ridge(point.xz*.056+vec2(point.y*.043,point.y*.007));
    float slope=normal.y*.54+grain*.28+.22*sin(rock)+.12*sin(rock*4.);
    float snow=smoothstep(.38,.51,(point.y-252.)*.0037+slope*.69);
    vec3 pigment=mix(vec3(.13,.25,.39),vec3(.36,.5,.63),sun)*(.91+.16*grain);
    pigment=mix(pigment,mix(vec3(.42,.64,.82),vec3(.99,.93,.83),sun),snow);
    if(forest>.5) pigment=COLOR.rgb*.69;
    float fog=clamp(.63*haze_amount+.47*(1.-smoothstep(65.,420.,point.y)),0.,.84);
    vec3 cold=mix(vec3(.29,.46,.61),haze,.37);
    float day=clamp((dim-.61)/.39,0.,1.);
    ALBEDO=mix(pigment,cold,fog)*mix(vec3(.12,.22,.42),vec3(1.),day);
}
