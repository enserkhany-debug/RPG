shader_type spatial;
render_mode cull_disabled;
uniform sampler2D peta1 : filter_linear, repeat_disable;
uniform sampler2D peta2 : filter_linear, repeat_disable;
uniform sampler2D rumput : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tanah : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D batu : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D salju : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pasir : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D hutan : source_color, filter_linear_mipmap_anisotropic;
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = pos.xz / 4096.0 + 0.5;
	vec2 t = pos.xz / 5.0;
	vec4 a = texture(peta1, uv);
	vec4 b = texture(peta2, uv);
	vec3 c = texture(rumput, t).rgb * a.r + texture(tanah, t).rgb * a.g + texture(salju, t).rgb * a.a
		+ texture(pasir, t).rgb * b.r + texture(hutan, t).rgb * b.g;
	vec3 tebing = mix(texture(batu, pos.xy / 9.0).rgb, texture(batu, pos.zy / 9.0).rgb, 0.5);
	c += mix(texture(batu, pos.xz / 9.0).rgb, tebing, 0.5) * a.b;
	c /= max(a.r + a.g + a.b + a.a + b.r + b.g, 0.001);
	// variasi warna besar supaya tidak monoton
	float v = sin(pos.x * 0.021 + sin(pos.z * 0.013) * 2.0) * sin(pos.z * 0.017 + sin(pos.x * 0.009) * 2.0);
	c *= 1.0 + v * 0.13;
	c = mix(c, c * vec3(1.15, 1.02, 0.75), a.r * clamp(sin(pos.x * 0.006) * cos(pos.z * 0.008) * 2.0, 0.0, 0.6));
	ALBEDO = c * vec3(0.68, 0.72, 0.7);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
