shader_type canvas_item;
render_mode unshaded;
void fragment(){
    float left=1.0-smoothstep(.273,.42,UV.x);
    float lower=smoothstep(.73,.895,UV.y);
    float strength=max(left*.955,lower*.945);
    float stripe=.5+.5*sin(9.*UV.x-4.*UV.y+TIME*.34);
    float beam=(.54+.46*sin(29.*UV.x+7.*UV.y+TIME*.17))*stripe;
    float gleam=pow(1.-UV.y,2.)*left*beam;
    COLOR=vec4(vec3(.018,.046,.084)+vec3(.043,.14,.18)*gleam,strength);
}
