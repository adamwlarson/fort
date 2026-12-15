shader_type spatial;
render_mode cull_disabled;
uniform bool claimed = false;

void vertex() {
	float sway = TIME * 3.6 - UV.x * 5.5 + MODEL_MATRIX[3].x;
	VERTEX.z += UV.x * (0.39 * sin(sway) + 0.115 * cos(1.81 * sway));
	VERTEX.y += UV.x * (0.16 * sin(sway + 0.8) - 0.19);
}
void fragment() {
	vec2 p = abs(UV - vec2(0.38,0.5));
	if(UV.x > 0.77 + abs(UV.y - 0.5)*0.46) discard;
	float rose = p.x * 2.25 + p.y;
	vec3 silk = claimed ? vec3(0.035,0.57,0.56) : vec3(0.73,0.045,0.14);
	if (p.y > 0.434 || abs(rose - 0.32) < 0.043 || rose < 0.125) silk = vec3(1.0,0.78,0.29);
	ALBEDO = silk; EMISSION = silk * 0.21; ROUGHNESS = 0.81;
}
