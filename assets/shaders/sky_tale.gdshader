shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define FORT_SKY_TALE
uniform int flight = 0;
uniform vec3 sky_light : source_color = vec3(1.);
uniform float radiance = 0.;
void animate_sky(inout vec3 p, float t) {
    float span = abs(p.x);
    if (flight == 3 || flight == 8) {
        float wing = max(0., span-1.8);
        float beat = t*(flight == 3 ? 1.3 : 2.7)-wing*.175+p.z*.123;
        p.y += sin(beat)*wing*.31;
        p.x *= 1.-.084*smoothstep(1.,8.,wing)*pow(abs(sin(beat)),2.);
        p.y += sin(beat-p.z*.38)*max(0.,-p.z-3.)*.14;
    } else if (flight == 5) {
        float w = smoothstep(.85,2.6,p.y)*smoothstep(1.95,3.1,abs(p.z));
        float angle = sin(t*14.-p.x*.12)*w*.38;
        vec2 wing=vec2(abs(p.z)-1.35,p.y-.95);
        p.z = sign(p.z)*(1.35+dot(wing,vec2(cos(angle),-sin(angle))));
        p.y = .95+dot(wing,vec2(sin(angle),cos(angle)));
    } else if (flight == 4) {
        p.y += smoothstep(.2,2.7,p.y)*.14*sin(t*1.1+p.x*.25);
    } else if (flight == 11) {
        p.y += span*.53*sin(t*8.-span*1.5+p.z);
    } else if (flight == 12) {
        p.y += max(0.,span-.15)*.41*sin(t*30.);
    }
}
#include "res://assets/shaders/kiln_surface.gdshaderinc"
