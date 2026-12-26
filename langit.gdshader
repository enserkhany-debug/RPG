shader_type sky;

uniform sampler2D awan : repeat_enable, filter_linear_mipmap;
uniform float terang = 1.0;
uniform vec3 arah_matahari = vec3(0.0, 1.0, 0.0);
uniform float geser = 0.0;

float acak(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

void sky() {
	vec3 d = EYEDIR;
	float atas = clamp(d.y, 0.0, 1.0);
	vec3 siang = mix(vec3(0.55, 0.66, 0.78), vec3(0.20, 0.38, 0.66), sqrt(atas));
	vec3 malam = mix(vec3(0.06, 0.09, 0.17), vec3(0.008, 0.015, 0.05), sqrt(atas));
	vec3 warna = mix(malam, siang, terang);

	// semburat senja di sekitar matahari
	float senja = 1.0 - clamp(abs(arah_matahari.y) * 4.0, 0.0, 1.0);
	float arah = max(dot(d, arah_matahari), 0.0);
	warna += vec3(0.55, 0.22, 0.05) * senja * pow(arah, 4.0) * (1.0 - atas);
	warna += vec3(1.0, 0.85, 0.6) * smoothstep(0.9993, 0.9996, arah) * step(0.0, arah_matahari.y);

	// bintang
	float gelap = 1.0 - terang;
	if (gelap > 0.01 && d.y > 0.0) {
		vec3 kotak = floor(d * 220.0);
		float bintang = step(0.9965, acak(kotak));
		bintang *= smoothstep(0.5, 0.15, length(fract(d * 220.0) - 0.5));
		warna += vec3(0.85, 0.9, 1.0) * bintang * gelap * (0.6 + 0.4 * sin(geser * 300.0 + acak(kotak) * 60.0));
	}

	// bulan, berlawanan dengan matahari
	float bulan = smoothstep(0.9994, 0.9996, dot(d, -arah_matahari));
	warna = mix(warna, vec3(0.8, 0.83, 0.9), bulan * gelap);

	// awan
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.25) * 0.35;
		float n = texture(awan, uv + vec2(geser, geser * 0.3)).r * 0.7
			+ texture(awan, uv * 2.7 - vec2(geser * 0.6, 0.0)).r * 0.3;
		float tebal = smoothstep(0.50, 0.75, n) * smoothstep(0.02, 0.2, d.y);
		vec3 warna_awan = mix(vec3(0.10, 0.12, 0.20), vec3(0.85, 0.87, 0.9), terang);
		warna_awan += vec3(0.35, 0.10, 0.0) * senja;
		warna = mix(warna, warna_awan, tebal * 0.85);
	}
	COLOR = warna;
}
