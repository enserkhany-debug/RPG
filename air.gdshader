shader_type spatial;
render_mode blend_mix, specular_schlick_ggx;
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float gel(vec2 p) {
	return sin(p.x * 0.55 + TIME * 1.1) * cos(p.y * 0.4 - TIME * 0.8) + 0.5 * sin((p.x + p.y) * 1.3 + TIME * 1.7);
}
void fragment() {
	float h = gel(pos.xz);
	vec3 n = normalize(vec3(h - gel(pos.xz + vec2(0.3, 0.0)), 1.6, h - gel(pos.xz + vec2(0.0, 0.3))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float tepi = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.04, 0.22, 0.30), vec3(0.20, 0.45, 0.55), tepi);
	ROUGHNESS = 0.18;
	ALPHA = mix(0.78, 0.97, tepi);
}
