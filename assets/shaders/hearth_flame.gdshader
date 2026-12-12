shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float opacity=1.0;
void vertex(){
    mat4 facing=mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
    facing[0].xyz*=length(MODEL_MATRIX[0].xyz);
    facing[1].xyz*=length(MODEL_MATRIX[1].xyz);
    MODELVIEW_MATRIX=VIEW_MATRIX*facing;
}
float tongue(vec2 p, float lean, float t){
    float h=clamp(p.y,0.,1.);
    float x=p.x-lean*h*h-.14*sin(h*6.3-t)*h-.065*sin(h*11.-1.8*t)*h;
    float shape=(.94-.93*h)*(.46+.13*sin(10.*h-t))*(.83+.17*sin(t*.87+1.));
    return (1.-smoothstep(.62,1.12,abs(x)/max(.001,shape)))*smoothstep(0.,.08,h)*(1.-smoothstep(.94,1.,h));
}
void fragment(){
    vec2 p=vec2((UV.x-.5)*2.65,1.-UV.y);
    float t=TIME*3.6;
    vec2 q=vec2(p.x,(p.y-.05)*(1.22+.075*sin(t)));
    float outside=max(tongue(q,.2,t),max(tongue((q-vec2(-.24,.0))*vec2(1.9,1.56),-.32,t+2.),tongue((q-vec2(.24,.0))*vec2(1.66,1.38),.52,t+1.2)));
    float middle=tongue(q*vec2(1.27,1.34),-.13,t-.32);
    float heart=tongue(q*vec2(1.84,2.1),.24,t+.3);
    float halo=exp(-dot(vec2(q.x,2.*(q.y-.27)),vec2(q.x,2.*(q.y-.27)))*2.35);
    float rim=clamp(.45*(1.-q.y)+.29*(1.-abs(q.x))+.14*sin(9.*q.y-t),.0,.85);
    vec3 c=mix(vec3(.94,.202,.032),vec3(1.,.617,.09),rim);
    c=mix(c,vec3(1.,.798,.198),middle);
    c=mix(c,vec3(1.,.969,.613),heart);
    c+=vec3(.12,.22,.155)*halo;
    ALBEDO=c;
    ALPHA=max(outside*(.87+.105*heart),.61*halo)*opacity;
}
