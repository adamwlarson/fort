shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
// Alternating courses of slate and rust, hammered bronze in the joints of the quarry.
uniform bool tile = false;
uniform vec3 low : source_color = vec3(.22,.13,.17);
uniform vec3 high : source_color = vec3(.86,.47,.26);
varying vec3 at;
varying vec3 axis;
float hash(vec2 p){
    vec3 a=fract(p.xyx*vec3(.1331,.11369,.13787));
    a+=dot(a,a.yzx+19.19);
    return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
    vec2 i=floor(p);
    vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
    at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    vec2 q=axis.y>.71 ? at.xz : vec2(axis.x>axis.z ? at.z:at.x,at.y);
    float cloud=noise(q*.57);
    float grain=noise(q*11.)*.6+.4*noise(q*28.);
    float iron=0.;
    vec3 pigment;
    if(tile){
        vec2 t=q/vec2(1.,1.76);
        t.y+=.5*mod(floor(t.x),2.);
        float variation=hash(floor(t));
        vec2 joint=min(fract(t),1.-fract(t))*vec2(1.,1.76);
        float gap=min(joint.x,joint.y);
        float relief=smoothstep(.009,.043,gap+.014*(grain-.5));
        pigment=mix(low,high,.25+.39*variation+.19*cloud);
        pigment*=.37+.63*relief+.54*relief*(1.-smoothstep(.042,.076,gap));
        float lane=min(abs(at.x-120.3),abs(at.x-132.3));
        iron=1.-smoothstep(.011,.029,abs(lane-.088));
        pigment=mix(pigment,vec3(.91,.62,.29),iron);
    }else{
        float offset=at.y*1.27+.215*at.x+.129*at.z+.47*cloud;
        float stripe=fract(offset);
        float plane=hash(vec2(floor(offset),8.));
        pigment=mix(low,high,.14+.40*plane+.28*cloud+.13*smoothstep(.61,.98,stripe));
        pigment*=.78+.22*smoothstep(.046,.18,stripe);
    }
    ALBEDO=pigment*(.81+.34*grain);
    EMISSION=pigment*(.123+.13*iron);
    ROUGHNESS=.94-.46*iron;
    METALLIC=.39*iron;
}
