shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec3 dunia = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sin(TIME * 1.9 + dunia.x * 0.35 + dunia.z * 0.25) + 0.4 * sin(TIME * 3.9 + dunia.x * 1.3);
	float embus = 0.7 + 0.6 * smoothstep(-0.2, 1.0, sin(TIME * 0.6 - (dunia.x + dunia.z * 0.5) * 0.06));
	vec3 geser = vec3(a, 0.0, a * 0.5) * embus * 0.3 * clamp(VERTEX.y, 0.0, 0.6);
	VERTEX += transpose(mat3(MODEL_MATRIX)) * geser;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
