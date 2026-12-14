shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 light : source_color;
uniform vec3 dark : source_color;
uniform vec3 accent : source_color;
uniform int kind;
float rnd(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.00583))));}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float a=atan(p.y,p.x+.00001);
	float t=TIME;
	if(kind==0){
		if(r>1.)discard;
		float spin=a*4.-t*2.2+r*9.;
		float flux=sin(spin+.4*sin(a*3.+t)+r*4.);
		float vortex=abs(sin((r+.048*flux)*16.+t*1.63));
		float ray=pow(max(0.,sin(a*21.+t*.7+3.*r)),10.)*.12;
		vec3 col=mix(dark,accent,.18+.1*flux);
		col+=light*(.17+.31*flux*.47+ray+.34*pow(vortex,6.)*r+.58*pow(r,5.)+exp(-r*6.));
		col+=light*(.73*exp(-abs(r-.88)*105.)+1.6*exp(-abs(r-.985)*65.));
		ALBEDO=col;
	}else if(kind==1){
		p*=82.;
		float rip=sin(p.y*1.63+t*.24+sin(p.x*.76+t))+sin(p.x*.93+.66*sin(p.y+t*.52));
		ALBEDO=mix(dark,accent,.36+.13*rip)+light*pow(max(0.,1.-abs(rip)*.97),4.)*.73;
	}else{
		float horizon=exp(-abs(p.y)*6.5);
		float curtain=.5+.5*sin(a*27.+2.*sin(17.*p.x+t*.39)+t*.55);
		float fog=.5+.5*sin(p.y*7.+3.*sin(12.*p.x+t*.35)+t*.25);
		vec2 space=p*vec2(195.,99.);
		float star=step(.92,rnd(floor(space)))*(1.-smoothstep(.0,.18,length(fract(space)-.5)));
		ALBEDO=dark*(.4+horizon)+accent*horizon*(.26+.24*fog)+light*(star+.19*horizon*curtain);
	}
}
