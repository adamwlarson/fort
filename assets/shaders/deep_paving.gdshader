shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
uniform vec3 shade : source_color;
uniform vec2 size;
uniform vec2 hero;
uniform bool bridge;
uniform int realm;
varying vec2 local;
varying vec2 point;
void vertex(){
	local=VERTEX.xz;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.00583))));}
float line(float x,float w){return 1.-smoothstep(w,w+.032,abs(x));}
void fragment(){
	vec2 q=local;
	vec2 border=size*.5-abs(q);
	float rim=min(border.x,border.y);
	vec2 grid=(point+vec2(12.,2.))*vec2(.549,.853);
	if(realm==0)grid+=.092*sin(point.yx*2.+.36*sin(point*3.));
	if(realm==2)grid=vec2(q.x+q.y,q.y-q.x)*.55;
	if(realm==3)grid=point*.84;
	if(bridge)grid=(size.x>size.y?q.yx:q)*vec2(.19,2.14);
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 uv=abs(fract(grid)-.5);
	float tile=hash(floor(grid)+floor(point*.02));
	float grout=smoothstep(.458,.497,max(uv.x,uv.y));
	float rock=hash(floor(point*13.))*.077+.14*tile;
	vec3 stone=mix(vec3(.185,.241,.329),shade,.36)*(rock+.79);
	float veins=sin(point.x*1.6+point.y*.57+sin(point.y*2.2+.95*sin(point.x)));
	float wash=sin(point.x*.64+sin(point.y*.95))*.5+sin(point.y*.35-point.x*.91)*.3+veins*.17;
	stone*=.94+.18*wash;
	if(realm==0)stone=mix(stone,vec3(.067,.238,.192),smoothstep(.17,.91,wash));
	if(realm==2)stone+=vec3(.07,.07,.13)*smoothstep(.71,.99,veins);
	if(realm==3)stone*=vec3(1.19,.91,.84);
	stone*=1.-grout*.52;
	float a=atan(q.y,q.x+.00001);
	float r=length(q);
	float knot=line(abs(r-4.85)+.94*abs(cos(a*8.))-.48,.04);
	if(realm==0)knot=line(r-(4.37+.97*cos(a*5.)),.052)*smoothstep(0.,.75,wash+.57);
	if(realm==2)knot=line(abs(q.x)+abs(q.y)-5.55,.051);
	if(realm==3)knot=line(max(abs(q.x),abs(q.y))-4.4,.063)+line(r-4.91,.16)*step(.44,cos(a*16.));
	float gold=line(rim-.5,.03)+line(rim-.27,.036);
	float rune=line(rim-.34,.026);
	if(bridge){
		stone=vec3(.34,.198,.134)*(.81+rock)*(1.-grout*.5);
		gold=line(rim-.42,.19);
		rune=line(rim-.42,.055);
	}else{
		gold+=line(r-5.53,.031)+line(r-2.84,.044)*step(.51,cos(4.*a))+knot;
		rune+=line(r-5.24,.039)*step(.21,sin(a*24.))+.49*knot;
	}
	ALBEDO=mix(stone,vec3(.52,.296,.094),clamp(gold,0.,1.));
	ALBEDO*=1.-.74*exp(-dot(point-hero,point-hero)*2.5);
	ROUGHNESS=.85-min(.39,gold*.31);
	EMISSION=stone*.23+tint*(rune*(.72+.18*sin(TIME*1.7+r))+(.127+.15*wash)*exp(-rim*1.6));
}