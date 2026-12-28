shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D gambar : source_color, filter_linear_mipmap;
uniform vec4 warna : source_color = vec4(1.0);
uniform bool pakai_warna_titik = false;
uniform float potong = 0.5;
uniform float kuat = 0.22;

void vertex() {
	vec3 dunia = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tinggi = clamp(VERTEX.y, 0.0, 1.5);  // pangkal diam, ujung bergerak
	float a = sin(TIME * 1.8 + dunia.x * 0.35 + dunia.z * 0.25) + 0.4 * sin(TIME * 3.7 + dunia.x * 1.1);
	float embus = 0.7 + 0.6 * smoothstep(-0.2, 1.0, sin(TIME * 0.6 - (dunia.x + dunia.z * 0.5) * 0.06));
	vec3 geser = vec3(a, 0.0, a * 0.5) * embus * kuat * tinggi;
	// arah angin tetap sama walau tanaman diputar
	VERTEX += transpose(mat3(MODEL_MATRIX)) * geser / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.001);
}

void fragment() {
	vec4 c = texture(gambar, UV) * warna;
	if (pakai_warna_titik) c.rgb *= COLOR.rgb;
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = potong;
	ROUGHNESS = 1.0;
}
