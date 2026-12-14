shader_type canvas_item;
uniform vec3 glow : source_color=vec3(.45,1.,.9);
uniform float forge_light = 0.;
float noise(vec2 v){
    vec3 a=fract(vec3(v.xyx)*.1031);
    a+=dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float ridge(float x){
    float i=floor(x);
    float t=fract(x);
    return mix(noise(vec2(i,1.)),noise(vec2(i+1.,1.)),t);
}
void fragment(){
    vec2 uv=UV;
    float wind=TIME*.006;
    float y=uv.y+.038*sin(uv.x*5.+TIME*.37);
    vec3 sky=mix(vec3(.022,.072,.132),vec3(.12,.26,.36)+glow*.24,smoothstep(.0,.78,y));
    float stream=ridge(uv.x*12.+wind*5.)+.2*ridge(uv.x*47.+wind);
    sky+=glow*.12*stream*exp(-abs(y-.38+.11*sin(5.*uv.x+wind*27.)-.11*stream)*9.);
    for(int layer=0;layer<3;layer++){
        float k=float(layer);
        float x=uv.x*(9.+k*3.)+k*1.76;
        float h=.52+.099*k+.16*ridge(x)+.055*ridge(x*3.)+.12*(1.-abs(uv.x-.5)*2.);
        sky=mix(sky,mix(vec3(.075,.18,.255)+glow*.075,vec3(.04,.08,.15),k*.5),smoothstep(h,h+.006,y));
    }
    float radius=length((uv-vec2(.5,.86))*vec2(1.,3.9));
    sky+=glow*.13*exp(-46.*radius*radius);
    sky+=glow*.19*(1.-smoothstep(.001,.006,abs(radius-.315)));
    vec2 cloud=uv*vec2(21.,11.)-vec2(wind,TIME*.055);
    float seed=noise(floor(cloud));
    float point=length(fract(cloud)-vec2(.27+.46*seed+.11*sin(TIME*.53+seed*24.),.5));
    sky+=glow*step(.66,seed)*(.43+.33*cos(TIME*1.45+seed*45.))*(1.-smoothstep(.0,.047,point));
    if (forge_light > .001) {
        vec2 p = uv - vec2(.5,.52);
        float d = length(p);
        float ring = abs(d - (.12 + .54 * (1. - forge_light)));
        float rays = pow(.5+.5*cos(atan(p.y,p.x)*22.+TIME*2.4),6.);
        sky += forge_light*(.28*glow+.24*vec3(1.,.57,.18))*(exp(-ring*61.)+(.85+.61*rays)*exp(-d*d*6.));
    }
    COLOR=vec4(sky,1.);
}
