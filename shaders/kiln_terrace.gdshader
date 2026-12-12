shader_type canvas_item;
render_mode unshaded;
float spark(vec2 uv,float size){
    vec2 k=floor(uv);
    vec2 h=fract(sin(vec2(dot(k,vec2(71.3,13.65)),dot(k,vec2(5.38,22.3))))*7303.64);
    vec2 d=fract(uv)-(.14+.72*h);
    float shimmer=.5+.5*sin(TIME*(1.+1.1*h.y)+31.*h.x);
    return (1.-smoothstep(size*.22,size,length(d)))*shimmer;
}
void fragment() {
    vec3 c=texture(TEXTURE,UV).rgb;
    vec2 d=UV-vec2(.708,.72);
    float contact=exp(-dot(d*vec2(9.,37.),d*vec2(9.,37.)));
    float base=exp(-dot(d*vec2(6.3,21.),d*vec2(6.3,21.)));
    vec2 ember=(UV-vec2(.429,.518))*vec2(1.78,1.);
    c+=vec3(1.,.39,.08)*(.154+.029*sin(TIME*6.)+.022*sin(TIME*9.3))*exp(-dot(ember,ember)*38.);
    // Follow the painted sky with a curtain of light. No offset to the painting
    // or moving textures underneath the avatar.
    float t=TIME*.29;
    float ray=UV.x+.11*UV.y+.005*sin(UV.y*9.+t);
    float ribbon=.5+.5*sin(23.*ray-1.5*t+.6*sin(38.*ray+.45*t));
    float filament=.5+.5*sin(283.*ray+3.*sin(26.*ray-t)+t);
    float sky=(1.-smoothstep(.03,.32,UV.y))*smoothstep(.14,.62,c.g-c.r);
    c+=vec3(.06,.31,.27)*sky*(.35+.65*filament)*ribbon;
    vec2 dust=UV*vec2(23.,13.)+vec2(.24*sin(UV.y*10.+t),TIME*.119);
    c+=vec3(.53,.85,1.)*spark(dust,.027)*(1.-smoothstep(.2,.58,UV.y))*.77;
    vec2 flecks=ember*21.+vec2(.62*sin(ember.y*13.+1.6*t),TIME*1.2);
    float warmth=smoothstep(.03,.20,-ember.y+.10)*(1.-smoothstep(.04,.142,abs(ember.x+ember.y*.19)));
    c+=vec3(1.,.55,.14)*spark(flecks,.062)*warmth*smoothstep(-.39,-.16,ember.y)*1.4;
    COLOR=vec4(c*(1.-contact*.59-base*.19),1.);
}
