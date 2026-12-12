shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Low cost silhouettes on distant hills only. Near trees are harvestable actors.
uniform float daylight=1.;
varying vec3 tint;
void vertex(){
    float dist=length(CAMERA_POSITION_WORLD.xz-MODEL_MATRIX[3].xz);
    float bank=smoothstep(87.,138.,dist);
    VERTEX.xyz*=bank;
    float shade=.82+.14*UV.x+.06*sin(MODEL_MATRIX[3].x);
    tint=shade*mix(vec3(.094,.218,.22),vec3(.257,.473,.353),UV.y);
    tint=mix(tint,vec3(.19,.31,.42),smoothstep(145.,465.,dist)*.66);
}
void fragment(){
    ALBEDO=tint*mix(vec3(.16,.28,.49),vec3(1.),daylight);
}
