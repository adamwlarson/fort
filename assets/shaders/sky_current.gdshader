shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 tone : source_color;
varying float visibility_factor;
void vertex(){
    // A single transparent cylinder carries the three rising strands.
    float angle=UV.x*6.283185;
    float r=7.8+sin(UV.y*8.+TIME*.62)*.62;
    VERTEX=vec3(r*cos(angle),UV.y*22.,r*sin(angle));
    float dist=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
    visibility_factor=1.-smoothstep(56.,90.,dist);
}
void fragment(){
    float wave=fract(UV.y*2.2-UV.x*3.-TIME*.45);
    float ribbon=1.-smoothstep(.005,.084,abs(wave-.5));
    float glint=pow(.5+.5*sin(UV.x*18.84956+TIME*1.9),5.);
    float fade=smoothstep(0.,.21,UV.y)*(1.-smoothstep(.64,1.,UV.y));
    ALBEDO=mix(tone,vec3(1.,.87,.48),.68);
    ALPHA=visibility_factor*fade*ribbon*(.12+glint*.58);
}
