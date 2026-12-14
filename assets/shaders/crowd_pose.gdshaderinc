// One row per sampled pose. Linear filtering interpolates in clip time.
// Each bone uses three adjacent RGBA texels for its affine transform.
uniform sampler2D poses : filter_linear, repeat_disable;
uniform float texel_width;
void pose_crowd(inout vec3 point, inout vec3 normal, float frame, vec4 ids, vec4 weights) {
    vec4 a = vec4(0.);
    vec4 b = vec4(0.);
    vec4 c = vec4(0.);
#ifdef FORT_CROWD
    // Fired clay models have exactly one binding per vertex.
    for (int i=0; i<1; i++) {
#else
    for (int i=0; i<4; i++) {
        if (weights[i] <= 0.) continue;
#endif
        float x = (ids[i]*3. + .5) * texel_width;
        a += textureLod(poses, vec2(x, frame), 0.) * weights[i];
        b += textureLod(poses, vec2(x + texel_width, frame), 0.) * weights[i];
        c += textureLod(poses, vec2(x + 2.*texel_width, frame), 0.) * weights[i];
    }
    vec4 local = vec4(point,1.);
    point = vec3(dot(a,local),dot(b,local),dot(c,local));
    normal = normalize(vec3(dot(a.xyz,normal),dot(b.xyz,normal),dot(c.xyz,normal)));
}
