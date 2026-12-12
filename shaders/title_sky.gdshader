shader_type canvas_item;
render_mode unshaded;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(123.43,78.37)))*4233.98);
}

vec3 range_color(vec3 base, vec2 uv, float depth, float height, vec3 tint) {
	float u = uv.x*(9.+depth*3.)+depth*2.8;
	float a = hash(vec2(floor(u),depth));
	float b = hash(vec2(floor(u)+1.,depth));
	float ridge = height - mix(a,b,fract(u))*.185;
	float slope = b-a;
	float shadow = step(.0,slope)*.055;
	float snow = (1.0-smoothstep(.0,.052,uv.y-ridge)) * smoothstep(.56,.97,mix(a,b,fract(u)));
	vec3 rock = tint+vec3(.4,.56,.65)*(shadow+snow*.19)+vec3(.052,.044,.036)*smoothstep(.0,.12,uv.y-ridge);
	return mix(base,rock,smoothstep(ridge-.001,ridge+.001,uv.y));
}

void fragment() {
	vec2 uv = UV;
	vec3 color = mix(vec3(.028,.071,.122),vec3(.133,.311,.379),smoothstep(.0,.41,uv.y));
	color = mix(color,vec3(.87,.517,.292),smoothstep(.24,.60,uv.y));
	vec2 p = (uv-vec2(.807,.19))*vec2(1.778,1.);
	float d = length(p);
	color += vec3(.68,.64,.438)*(1.-smoothstep(.077,.079,d))+vec3(.256,.183,.113)*exp(-d*7.);
	vec2 cell = uv*vec2(173.,97.);
	float star = hash(floor(cell)+.45);
	vec2 pixel = fract(cell)-.5;
	color+=smoothstep(.078,.08,d)*step(.951,star)*(1.-smoothstep(.018,.147,length(pixel)))*vec3(.87,.96,1.)*(1.-smoothstep(.23,.46,uv.y));
	color=range_color(color,uv,1.,.475,vec3(.163,.267,.323));
	color=range_color(color,uv,2.,.547,vec3(.077,.166,.216));
	color=range_color(color,uv,4.,.63,vec3(.042,.092,.127));
	color*=1.-smoothstep(.59,1.,uv.y)*.71;
	COLOR=vec4(color,1.);
}
