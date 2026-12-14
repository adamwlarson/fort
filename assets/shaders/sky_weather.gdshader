shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 observer;
uniform float rain = 0.;
uniform float flurry = 0.;
varying vec3 drop;
varying float alpha;
void vertex(){
    // Recycle a fixed world-space lattice at the edge of the visible volume.
    // The camera can move through the storm without dragging it along.
    vec3 seed = INSTANCE_CUSTOM.xyz;
    bool ice = flurry > rain;
    float speed = ice ? 2.3 : 15.;
    vec3 p = seed*vec3(33.,14.,33.);
    p += vec3(ice ? 2.4 : 3.,-speed,.46)*TIME;
    if (ice) p.xz += sin(vec2(.83,1.69)*TIME + seed.yx*13.)*.72;
    vec3 offset = mod(p-observer+vec3(16.5,4.,16.5),vec3(33.,14.,33.))-vec3(16.5,4.,16.5);
    float near = length(offset);
    vec2 size = (ice ? vec2(.076) : vec2(.016,.48))*(.55+seed.z);
    vec3 side = INV_VIEW_MATRIX[0].xyz;
    vec3 up = ice ? INV_VIEW_MATRIX[1].xyz : vec3(-.2,1.,-.03);
    VERTEX = offset+VERTEX.x*size.x*side+VERTEX.y*size.y*up;
    drop = ice ? vec3(.88,.97,1.) : vec3(.65,.82,.95);
    alpha = smoothstep(1.6,4.,near)*(1.-smoothstep(11.,16.,near))*(ice ? flurry*.8 : rain*.43);
}
void fragment(){
    ALBEDO=drop;
    ALPHA=alpha*(1.-smoothstep(.14,.5,length(UV-vec2(.5))));
}
