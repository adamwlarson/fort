shader_type spatial;
render_mode diffuse_burley;
varying vec3 world_position;
varying vec3 world_normal;
float hash21(vec2 p) {
    vec3 value=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    value+=dot(value,value.yzx+33.33);
    return fract((value.x+value.y)*value.z);
}
float noise(vec2 p) {
    vec2 a=floor(p);
    vec2 k=smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(hash21(a),hash21(a+vec2(1.,0.)),k.x),
               mix(hash21(a+vec2(0.,1.)),hash21(a+vec2(1.)),k.x),k.y);
}
void vertex() {
    world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    world_normal=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
    vec2 pos=world_position.xz;
    float patina=noise(pos*1.84);
    float chips=noise(pos*14.5);
    float fine=noise(pos*47.);
    vec2 p=pos/vec2(1.57,1.19);
    p+=vec2(.017,.011)*(patina-.5)+vec2(.009)*chips;
    p.x+=hash21(vec2(floor(p.y),8.));
    float variant=hash21(floor(p));
    vec2 q=abs(fract(p)-.5);
    float m=.5-max(max(q.x,q.y),(q.x+q.y)*.54);
    m-=.021*max(0.,chips-.52)+.007*fine;
    float bevel=smoothstep(.004,.024,m);
    vec3 dye=mix(vec3(.292,.313,.378),vec3(.389,.412,.474),variant);
    dye*=.825+.113*patina+.066*chips+.043*fine+.065*noise(pos*.48);
    dye*=1.-.24*(1.-smoothstep(.0,.13,m))+.12*(1.-smoothstep(.013,.025,m));
    float a=length(pos);
    dye*=.79+.21*smoothstep(1.21,2.24,a);
    vec3 bump=NORMAL;
    if(abs(world_normal.y)>.5){
        vec3 surf=VERTEX+NORMAL*(bevel*.013+.003*chips);
        bump=normalize(cross(dFdx(surf),dFdy(surf)));
        if(dot(bump,NORMAL)<0.) { bump=-bump; }
        ALBEDO=mix(vec3(.187,.187,.225),dye,smoothstep(.003,.014,m));
        NORMAL=normalize(mix(NORMAL,bump,.47));
        float bounce=exp(-max(0.,a-1.2)*.81)*smoothstep(.5,1.55,a);
        float level=1.-smoothstep(.04,.22,abs(world_position.y-.58));
        EMISSION=dye*vec3(1.01,.35,.063)*bounce*level*(1.+.09*sin(TIME*4.1));
    } else {
        ALBEDO=dye*.85;
    }
    ROUGHNESS=.74+.18*patina;
    SPECULAR=.27;
}
