shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec2 center;
uniform vec2 axis;
uniform vec3 glow : source_color;
uniform float radius;
uniform float hole;
uniform float reach;
uniform float time;
uniform bool burst;
uniform float limit = 17.55;
varying vec2 point;
void vertex(){point=VERTEX.xz;}
void fragment(){
	if(length(point)>limit)discard;
	vec2 p=point-center;
	float d=length(p);
	float edge=min(radius-d,hole>0.?d-hole:radius);
	float wave=(d-hole)/max(.01,radius-hole);
	if(hole<0.){
		float across=abs(dot(p,vec2(-axis.y,axis.x)));
		edge=min(radius-across,reach-abs(dot(p,axis)));
		wave=across/radius;
	}
	if(edge<0.)discard;
	float stripe=smoothstep(.865,.988,fract((point.x+point.y)*.89-time*1.8));
	float rim=1.-smoothstep(.052,.18,edge);
	float pulse=exp(-23.*abs(time-wave));
	if(burst){
		ALBEDO=mix(glow,vec3(1.,.9,.61),rim+.48*(1.-time));
		ALPHA=(1.-time)*(.94+.06*stripe);
	}else{
		ALBEDO=mix(vec3(1.,.121,.088),vec3(1.,.843,.36),max(rim,pulse*.68));
		ALPHA=clamp(.28+.22*time+.11*stripe+.7*rim+.33*pulse,.0,.94);
	}
}
