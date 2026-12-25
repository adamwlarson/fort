// COLOR holds paint and baked occlusion. UV.x selects matte, burnished or incandescent.
varying vec3 paint;
varying vec3 pos;
uniform float fill = 0.10;
uniform float windup = 0.0;
uniform float building = 0.0;
// Raiders only, 0 by day to 1 at night.
uniform float menace = 0.0;
void vertex() {
#ifdef FORT_CROWD
    pose_crowd(VERTEX, NORMAL, INSTANCE_CUSTOM.x, vec4(UV2.x), vec4(1.,0.,0.,0.));
#endif
#ifdef FORT_SKY_TALE
    animate_sky(VERTEX, TIME);
#endif
#ifdef FORT_WEAR
    if (suspended > .5) {
        float a = TIME * 1.27 + MODEL_MATRIX[3].x;
        VERTEX.xz = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * VERTEX.xz;
        VERTEX.y += sin(a * 1.8) * .071;
    }
#endif
    pos = VERTEX;
    paint = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(0.4545)) : COLOR.rgb;
}
float hash(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 33.33);
    return fract((p.x + p.y) * p.z);
}
float stone(vec3 p) {
    vec3 i=floor(p);
    vec3 f=smoothstep(vec3(0.),vec3(1.),fract(p));
    vec2 a=vec2(1.,0.);
    return mix(mix(mix(hash(i),hash(i+a.xyy),f.x),mix(hash(i+a.yxy),hash(i+a.xxy),f.x),f.y),
               mix(mix(hash(i+a.yyx),hash(i+a.xyx),f.x),mix(hash(i+a.yxx),hash(i+1.),f.x),f.y),f.z);
}
#ifdef FORT_VEIL
uniform float veil = 1.0;
// Ordered dots, 4 by 4: no sorting, no blending, the same in every renderer.
float veil_dot(vec2 at) {
    ivec2 k = ivec2(int(at.x) & 3, int(at.y) & 3);
    int a = k.x ^ k.y;
    return (float(((a & 1) << 3) | ((k.y & 1) << 2) | ((a & 2)) | ((k.y & 2) >> 1)) + .5) / 16.;
}
#endif
void fragment(){
#ifdef FORT_VEIL
    if (veil_dot(FRAGCOORD.xy) > veil && !IN_SHADOW_PASS) discard;
#endif
    if (!FRONT_FACING) { NORMAL = -NORMAL; }
    float metal = step(.27,UV.x) - step(.75,UV.x);
    float heat = step(.75,UV.x);
    float mottling = stone(pos*7.)*.68 + stone(pos*37.)*.32;
    float edge = pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
    vec3 pigment = paint * (0.91 + mottling*.19);
    ALBEDO = pigment * (.84-heat*.62);
#ifdef FORT_WEAR
    float mask = step(paint.g*3.1,paint.r)*step(paint.b*2.7,paint.r)*(1.-heat);
    pigment = mix(pigment, enamel*(.22+paint.r*.94),mask);
    pigment = mix(pigment,stone_tint,heat*step(paint.r,paint.b));
    ALBEDO = pigment * (.84-heat*.62);
#endif
    float sheen = .64+.36*max(NORMAL.y,0.);
    float broad = stone(pos*1.9);
    ALBEDO *= mix(1.,.85+broad*.25,min(1.,building));
    // The slit windows share a surface with their timber wall. Bake the soft spill here.
    vec2 gap = vec2(max(0.,abs(abs(pos.x)-.882)-.1),max(0.,abs(pos.y-2.86)-.5));
    float spill = exp(-length(gap*vec2(5.,3.)));
    ROUGHNESS = .86 - .45*metal + (mottling-.5)*.19;
    METALLIC = .28*metal;
    SPECULAR = .13+.22*metal;
    EMISSION = pigment*(fill + .12*edge + heat*(.94 + .09*sin(6.*TIME+pos.z*7.))) + vec3(.068,.108,.157)*edge*(.45+metal);
    EMISSION += min(1.,building)*pigment*sheen*(.215+.075*broad)*(1.-heat);
    EMISSION += vec3(.245,.105,.024)*spill*step(1.5,building);
    EMISSION += windup*vec3(1.,.315,.06)*(.21*edge+.13*paint.r+.44*heat);
#ifdef FORT_SKY_TALE
    EMISSION += sky_light * (heat*.56 + edge*.26) * radiance;
#endif
#ifdef FORT_WEAR
    EMISSION += stone_tint * temper * (edge*.11 + heat*.33) * (.8+.2*sin(2.3*TIME+pos.y*4.));
#endif
    EMISSION += heat*vec3(.07,.032,.005)*edge;
    // After dark: an ember-lit outline, glowing porcelain and brighter coals.
    float outline = pow(1.-max(0.,dot(NORMAL,VIEW)),1.9);
    EMISSION += menace*(vec3(.62,.235,.085)*outline*.55 + pigment*(.055*(1.-heat) + smoothstep(.42,.8,paint.g)*.22*(1.-heat) + heat*.12));
}
