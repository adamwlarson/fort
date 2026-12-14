shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 p=2.*UV-1.;
	float d=length(p);
	if(d>1.)discard;
	float a=atan(p.x+.001,p.y);
	float pulse=.5+.5*cos(4.*TIME-16.*d);
	float spokes=abs(sin(9.*a+TIME*1.16));
	float star=exp(-52.*abs(d-.64-.18*cos(6.*a-TIME)));
	float jewels=exp(-49.*abs(abs(d-.89)+.1*spokes-.07));
	float line=exp(-66.*abs(d-.984))+.81*star+.83*jewels;
	ALBEDO=mix(vec3(.028,.82,.52),vec3(1.,1.,.79),line);
	ALPHA=clamp(.38+.24*pulse+line,0.,1.);
}
