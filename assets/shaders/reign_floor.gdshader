shader_type spatial;
uniform vec3 accent : source_color;
varying vec2 q;
void vertex(){q=VERTEX.xz;}
void fragment(){
	vec2 tile=q*vec2(.835,1.44);
	tile.x+=.5*mod(floor(tile.y),2.);
	vec2 square=abs(fract(tile)-.5);
	float seams=smoothstep(.43,.5,max(square.x,square.y));
	float grain=fract(52.982*fract(dot(floor(tile),vec2(.06711,.00583))));
	float margin=max(abs(q.x),abs(q.y));
	float gold=1.-smoothstep(.034,.083,abs(margin-7.77));
	vec3 base=mix(vec3(.326,.301,.37),accent,.093)*(.8+grain*.38)*(1.-seams*.39);
	ALBEDO=mix(base,vec3(.78,.459,.149),gold);
	EMISSION=.17*base+vec3(.13,.071,.02)*gold;
}