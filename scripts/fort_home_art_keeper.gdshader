shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// UV.y identifies a joint in the brewer's little serving animation. Animate
// locally so even a room of taprooms needs no per-frame network updates.
uniform float salute : hint_range(0.,1.) = 0.;
varying vec3 paint;

mat2 swivel(float t) {
	float c=cos(t), s=sin(t);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex() {
	paint=OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(.4545)) : COLOR.rgb;
	float t=TIME+dot(MODEL_MATRIX[3].xz,vec2(.17,.63));
	float idle=smoothstep(.88,.985,sin(.625*t));
	float toast=max(salute,idle);
	float joint=UV.y;
	if (joint>2.5) {
		// Swing the upper arm at the shoulder. The hand and mug stay level.
		mat2 swing=swivel(-.76*toast);
		vec2 shoulder=vec2(1.216,.103);
		vec2 hand=vec2(1.203,.419)-shoulder;
		if (joint>3.5) {
			VERTEX.yz+=swing*hand-hand;
		} else {
			VERTEX.yz=swing*(VERTEX.yz-shoulder)+shoulder;
			NORMAL.yz=swing*NORMAL.yz;
		}
	} else if (joint>.5) {
		float nod=.033*sin(2.*t)+.10*toast;
		if (joint>1.5) {
			float blink=smoothstep(.991,1.,sin(1.48*t));
			VERTEX.y=1.464+(VERTEX.y-1.464)*(1.-.92*blink);
		}
		mat2 turn=swivel(.155*sin(t*.888)-.146*toast);
		VERTEX.xz=turn*VERTEX.xz;
		NORMAL.xz=turn*NORMAL.xz;
		VERTEX.yz=swivel(nod)*(VERTEX.yz-vec2(1.3,0.))+vec2(1.3,0.);
		NORMAL.yz=swivel(nod)*NORMAL.yz;
		VERTEX.y+=.013*sin(t*2.18);
	}
}
void fragment() {
	if (!FRONT_FACING) { NORMAL=-NORMAL; }
	float glint=step(.27,UV.x)-step(.75,UV.x);
	ALBEDO=paint*.85;
	ROUGHNESS=.84-.38*glint;
	METALLIC=.23*glint;
	EMISSION=paint*(.25+step(.75,UV.x)*.76);
}
