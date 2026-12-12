shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Rigid hand-authored harvest motion. Only leaf sprays flutter.
varying vec3 paint;
varying float leaf;
varying vec3 branch;
void vertex(){
    leaf = step(.25, UV.x);
    vec3 centre=MODEL_MATRIX[3].xyz;
    float spot=fract(sin(dot(floor(centre.xz),vec2(17.93,3.62)))*9634.);
    vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    branch=VERTEX;
    float gust=sin(world.z*.78+world.x*.67+TIME*1.72)+.4*sin(world.z*2.6+TIME*2.9);
    VERTEX.xz+=vec2(1.,.53)*gust*leaf*.052*smoothstep(1.,6.,VERTEX.y);
    paint=OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(.45455)) : COLOR.rgb;
    paint*=mix(vec3(1.),mix(vec3(.76,.89,1.09),vec3(1.19,1.04,.79),spot),leaf);
    // Soft crown normals, including for the undersides of two-sided fronds.
    NORMAL=normalize(mix(NORMAL,normalize(vec3(VERTEX.x,2.8,VERTEX.z)),.76*leaf));
}
void fragment(){
    float streak=sin(branch.y*1.2+branch.x*27.+branch.z*21.+sin(branch.y*3.+branch.x*5.));
    vec3 dye=paint*(1.+.056*streak*(1.-leaf));
    ALBEDO=dye*.82;
    ROUGHNESS=1.;
    EMISSION=dye*mix(.064,.132,leaf);
    BACKLIGHT=dye*leaf*.26;
}
