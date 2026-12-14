shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 dye : source_color;
uniform vec3 lamp : source_color;
uniform float ceiling = 50.;
uniform float night = 0.;
varying vec3 col;
varying vec3 p;
void vertex(){
	col=OUTPUT_IS_SRGB?pow(COLOR.rgb,vec3(.4545)):COLOR.rgb;
	p=VERTEX;
}
float rand3(vec3 q){
	q=fract(q*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	if(p.y>ceiling)discard;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float incandescent=step(.75,UV.x);
	float metal=step(.27,UV.x)-incandescent;
	vec3 paint=col;
	float red=step(col.g*2.3,col.r)*step(col.b*1.79,col.r)*metal;
	paint=mix(paint,dye*(.31+col.r*.95),red);
	float grain=.068*rand3(floor(p*18.))+.075*rand3(floor(p*3.5));
	float rim=pow(max(0.,1.-dot(NORMAL,VIEW)),3.);
	ALBEDO=paint*(.77+grain);
	ROUGHNESS=.85-.45*metal;
	METALLIC=.32*metal;
	EMISSION=paint*(.14+.24*rim)+incandescent*mix(col,lamp,.72)*(.72+night*.39+.077*sin(p.y*4.+TIME*5.));
	EMISSION+=lamp*(.79*exp(-abs(p.y-ceiling)*8.)+night*.077*metal);
}