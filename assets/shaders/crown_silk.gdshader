shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
varying vec3 pigment;
void vertex(){
    vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float fold=smoothstep(-.04,2.64,-VERTEX.y);
    VERTEX.z+=fold*(.106+.13*sin(TIME*2.3+VERTEX.y*2.15+world.x*.71+world.z*.48)+.049*sin(TIME*3.2+VERTEX.x*5.3));
    VERTEX.x+=fold*.09*sin(TIME*1.73+world.z);
    pigment=OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(.45455)) : COLOR.rgb;
}
void fragment(){
    ALBEDO=pigment*.85;
    ROUGHNESS=.72;
    METALLIC=step(.25,UV.x)*.31;
    EMISSION=pigment*(.122+step(.75,UV.x)*.93);
}
