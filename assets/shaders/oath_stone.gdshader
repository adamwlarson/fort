shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 light : source_color;
uniform vec3 dark : source_color;
uniform vec3 accent : source_color;
uniform int court = 0;
uniform vec2 foe = vec2(99.);
uniform vec2 hero = vec2(99.);
uniform float ward = 0.;
uniform int room = 0;
uniform int broken = 0;
varying vec2 ground;
void vertex(){ ground=VERTEX.xz; }
float line(float d,float r){return 1.-smoothstep(r,r+.033,abs(d));}
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.00583))));}
void fragment(){
	vec2 p=ground;
	float r=length(p);
	if(r>17.55)discard;
	if(broken>0 && r>9.65 && r<15.15) {
		for(int i=0;i<8;i++){
			float arc=float(i)*.785398163;
			if((broken & (1<<i))!=0 && distance(p,12.4*vec2(sin(arc),cos(arc)))<2.7) discard;
		}
	}
	float a=atan(p.y,p.x+.00001);
	float seg=6.*floor(1.+floor(r/1.65)*.78);
	vec2 tile=vec2((a/6.283185+.5)*seg+.5*mod(floor(r/1.65),2.),r/1.65);
	float seed=hash(floor(tile));
	vec2 edge=abs(fract(tile)-.5);
	float mortar=smoothstep(.46,.49,max(edge.x,edge.y));
	float vein=.5+.5*sin(p.y*1.3+sin(p.x*2.)+seed*18.);
	vec3 stone=mix(vec3(.19,.245,.32),dark,.4)+vec3(.09,.073,.065)*(seed+.32*vein);
	stone*=1.-.55*mortar;
	float band=max(line(r-16.76,.71),max(line(r-5.8,.19),line(r-1.64,.29)));
	float braid=abs(fract(a*48./6.283185+.5)-.5)*1.9;
	float runes=line(abs(r-16.79)+braid-.62,.046)+line(r-16.13,.044)+line(r-17.43,.094);
	float flare=.5+.5*cos(a*8.+TIME*1.8);
	float emblem=line(r-(3.54+1.23*cos(a*(court==1?6.:8.))),.041);
	if(room<2){
		float tooth=abs(fract(a*(room==1?5.09:3.82)+.5)-.5);
		emblem+=line(abs(r-9.5)+tooth*3.8-1.91,.052);
		emblem+=line(r-9.52,.042)*step(.35,tooth);
	}
	float fleck=hash(floor(p*6.4));
	stone*=.85+.11*fleck+.11*vein;
	float gold=max(max(line(r-5.81,.03),line(r-1.66,.05)),emblem);
	gold=max(gold,line(r-11.53,.04)*smoothstep(.3,.7,cos(12.*a)));
	gold=max(gold,line(sin(8.*a)*r,.19)*smoothstep(5.85,6.,r)*(1.-step(16.,r)));
	ALBEDO=mix(stone,vec3(.071,.082,.14),band);
	ALBEDO=mix(ALBEDO,vec3(.64,.389,.165),gold);
	float contact=exp(-dot(p-hero,p-hero)*2.31);
	float weight=exp(-dot(p-foe,p-foe)*.161);
	ALBEDO*=1.-.71*max(weight,contact);
	ROUGHNESS=.87-.32*gold;
	EMISSION=.21*stone+light*(.14*gold+min(1.,runes)*(.78+.4*flare))+.21*accent*smoothstep(14.,17.2,r);
	EMISSION+=light*.15*emblem*(.72+.29*sin(TIME+r));
	EMISSION+=accent*.39*ward*exp(-abs(length(p-foe)-3.46)*5.1);
}
