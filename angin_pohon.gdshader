shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D gambar : source_color, filter_linear_mipmap;
uniform vec4 warna : source_color = vec4(1.0);
uniform bool pakai_warna_titik = false;
uniform float potong = 0.5;

void vertex() {
	vec3 dunia = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tinggi = clamp(VERTEX.y / 8.0, 0.0, 1.0);
	float embus = 0.7 + 0.6 * smoothstep(-0.2, 1.0, sin(TIME * 0.6 - (dunia.x + dunia.z * 0.5) * 0.06));
	float ayun = sin(TIME * 1.1 + dunia.x * 0.12 + dunia.z * 0.09) * 0.22;
	float getar = sin(TIME * 4.0 + dunia.x * 1.7 + dunia.y * 2.3) * 0.035;
	vec3 geser = vec3(ayun + getar, getar, ayun * 0.5) * tinggi * embus;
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
