shader_type canvas_item;
render_mode unshaded;
// A slow wash of copper light on the edge of a cold steel page. There is no
// screen copy. The effect sits under the controls and is culled with the menu.
uniform float brightness = 1.;
float fleck(vec2 p){
    vec2 k=floor(p);
    vec2 phase=fract(sin(vec2(dot(k,vec2(3.21,56.4)),dot(k,vec2(35.3,1.07))))*1661.2);
    vec2 d=fract(p)-(.18+.64*phase);
    return (1.-smoothstep(.008,.029,length(d))) * (.5+.5*sin(TIME*(.51+phase.x)+phase.y*6.28));
}
void fragment(){
    vec2 p=UV;
    float phase=TIME*.19;
    float a=sin(4.*p.x-2.3*p.y+phase);
    float b=sin(8.*p.x+2.*p.y-.7*phase);
    vec2 tilt=vec2(p.x+p.y*.36,p.y);
    float shafts=smoothstep(.66,1.,.56+.27*sin(23.*tilt.x+a)+.17*sin(69.*tilt.x+b));
    float sky=(1.-smoothstep(.0,.68,p.y))*(.68+.22*a+.10*b);
    float dusk=smoothstep(.44,1.,p.y)*smoothstep(.3,1.,p.x);
    vec3 cold=vec3(.125,.63,.73);
    vec3 copper=vec3(1.,.54,.2);
    float dust=fleck(vec2(p.x*13.+a*.08,p.y*9.+TIME*.141))*.36;
    float fade=smoothstep(.0,.04,min(min(p.x,1.-p.x),min(p.y,1.-p.y)));
    COLOR=vec4(mix(mix(cold,copper,dusk),vec3(1.,.85,.52),smoothstep(.01,.21,dust)),
                (sky*(.136+.088*shafts)+dusk*.105+dust)*fade*brightness);
}
