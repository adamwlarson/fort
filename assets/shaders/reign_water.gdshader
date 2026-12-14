shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	float x=UV.x;
	float run=TIME*1.84;
	float flow=sin(UV.y*18.-run*5.+sin(x*21.))*.39+sin(UV.y*6.-run*2.+x*8.)*.55;
	float r=sin(87.*x+flow*1.41)*.23+.37*sin(16.*x-flow);
	float wash=smoothstep(.64,1.,UV.y)+.18*sin(123.*x+run*3.);
	ALBEDO=mix(vec3(.047,.544,.811),vec3(.76,1.,.95),clamp(wash+.42+r,0.,1.));
	ALPHA=.815-.19*flow;
}