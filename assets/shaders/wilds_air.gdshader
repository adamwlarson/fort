shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

// Four little weather systems. Each site submits one static set of billboard quads.
// COLOR is four independent random seeds shared by all four corners.
uniform int district = 0;
varying vec4 paint;
varying float kind;
varying float roll;

void vertex(){
    float speed = .071 + COLOR.g * .061;
    float phase = fract(COLOR.r + TIME * speed);
    float fade = smoothstep(.0,.14,phase) * (1.-smoothstep(.74,1.,phase));
    float a = COLOR.b * 6.283185;
    float t = TIME + COLOR.a*31.;
    float size = .086 + .09*COLOR.g;
    kind = 0.;
    roll = t*.73;
    vec3 p = VERTEX;
    paint = vec4(1.,.75,.32,fade);
    if(UV.y>1.5){
        float interval=TIME*.54 + COLOR.r*2.;
        float flash=fract(interval);
        float f=UV.y-2.;
        float strike=floor(interval*5.);
        vec2 seed=vec2(f+COLOR.r,strike);
        vec2 shift=fract(sin(vec2(dot(seed,vec2(173.61,448.12)),dot(seed,vec2(311.82,43.18))))*7313.)-.5;
        p.xz+=shift*sin(f*3.14159)*1.75;
        size=.095+flash*.08;
        kind=3.;
        paint=vec4(.52,.96,1.,1.-smoothstep(.03,.32,flash));
        roll=0.;
    }else if(district==0){
        float flow = fract(COLOR.r + TIME * (.11+COLOR.g*.13));
        p.xz += vec2(1.64*sin(a)+2.92,cos(a)*1.8)*flow;
        p.x += .4*sin(4.*flow+a);
        p.y += flow * 10.;
        if(COLOR.a < .64){
            size = 1.15 + flow*4.4;
            paint = vec4(mix(vec3(.43,.24,.24),vec3(.38,.34,.47),flow),.61*sin(flow*3.14159));
            kind = 1.;
        }else{
            paint = vec4(1.,.54+.37*COLOR.b,.18,.96*sin(flow*3.14159));
            p.xz += vec2(cos(a),sin(a))*.73;
        }
    }else if(district==1){
        p.y += (1.-phase)*11.;
        p.xz += vec2(1.45*sin(t*.54),1.23*cos(t*.82));
        if(COLOR.a < .57){
            kind = 2.;
            paint = vec4(1.,.54+.29*COLOR.g,.64+.23*COLOR.r,fade);
            size *= 1.49;
            roll += 2.13*sin(t);
        }else{
            paint = vec4(1.,.89,.41,fade*(.77+.22*cos(t*4.)));
            size *= 1.82;
        }
    }else if(district==2){
        float spin = a + TIME*.31;
        p.xz += vec2(cos(spin),sin(spin))*(6. + 4.*COLOR.a - 4.*phase);
        p.y += 19.*phase;
        paint = vec4(.52+COLOR.g*.31,.91,1.,fade);
        size *= 1.34+.55*sin(t*2.);
    }else{
        p.y += (1.-phase)*16.;
        p.xz += vec2(6.*phase+1.66*sin(t*.43),2.02*cos(t*.61));
        paint = vec4(.77+.23*COLOR.a,.94,1.,fade*(.84+.16*sin(t*2.42)));
        size *= 1.06;
    }
    vec2 corner = UV*2.-1.;
    if(kind==3.)corner.y=0.;
    corner = mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*corner;
    VERTEX=(MODELVIEW_MATRIX*vec4(p,1.)).xyz+vec3(corner*size,0.);
}
void fragment(){
    vec2 q = UV*2.-1.;
    float d = length(q);
    float coverage;
    if(kind == 3.){
        coverage=1.-smoothstep(.12,1.,abs(q.x));
    }else if(kind == 1.){
        coverage = (1.-smoothstep(.21,.95,d+.06*sin(atan(q.y,q.x)*7.+roll)))*.54;
    }else if(kind == 2.){
        coverage = 1.-smoothstep(.61,.79,length(q*vec2(1.4,1.)));
    }else{
        coverage = .42*(1.-smoothstep(.08,.91,d)) + 1.-smoothstep(.21,.41,abs(q.x)+abs(q.y));
    }
    ALBEDO = OUTPUT_IS_SRGB ? paint.rgb : pow(paint.rgb,vec3(2.2));
    ALPHA = min(coverage,1.)*paint.a;
}
