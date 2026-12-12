shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 glaze : source_color;
varying vec3 at;
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float sweep=smoothstep(.90,1.,fract(at.y*.26-TIME*.40));
	vec3 stripe=abs(fract(at*.25+.5)-.5)/max(fwidth(at*.25),vec3(.0001));
	float glint=1.-smoothstep(0.,1.5,min(stripe.x,min(stripe.y,stripe.z)));
	float shade=clamp(.17+.46*edge+.12*glint+.19*sweep,0.,.87);
	float grain=dot(COLOR.rgb,vec3(.299,.587,.114));
	float light=dot(NORMAL,normalize(vec3(-.42,.74,.52)));
	ALBEDO=glaze.rgb*(.32+.39*grain+.24*light+.37*edge+.17*sweep)+vec3(.15*glint+.09*sweep);
	ALPHA=shade;
}
