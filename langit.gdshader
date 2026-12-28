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
	vec3 malam = mix(vec3(0.05, 0.09, 0.19), vec3(0.004, 0.008, 0.035), sqrt(atas));
	vec3 warna = mix(malam, siang, terang);
	float gelap = 1.0 - terang;

	// senja: cakrawala jingga, langit atas keunguan
	float senja = 1.0 - clamp(abs(arah_matahari.y) * 3.0, 0.0, 1.0);
	float arah = max(dot(d, arah_matahari), 0.0);
	float rendah = pow(1.0 - atas, 4.0);
	warna = mix(warna, vec3(0.28, 0.14, 0.34), senja * 0.45 * (1.0 - rendah));
	warna = mix(warna, vec3(0.95, 0.42, 0.14), senja * rendah * (0.35 + 0.65 * pow(arah, 2.0)));
	warna += vec3(0.55, 0.22, 0.05) * senja * pow(arah, 8.0);
	warna += vec3(1.0, 0.85, 0.6) * smoothstep(0.9993, 0.9996, arah) * step(0.0, arah_matahari.y);

	if (gelap > 0.01 && d.y > 0.0) {
		// bima sakti
		float jalur = 1.0 - smoothstep(0.0, 0.35, abs(dot(d, normalize(vec3(0.6, 0.35, -0.72)))));
		float kabut = texture(awan, d.xz * 1.3 + d.y).r;
		warna += vec3(0.10, 0.11, 0.20) * jalur * kabut * gelap;

		// bintang
		vec3 kotak = floor(d * 220.0);
		float bintang = step(0.9965 - jalur * 0.006, acak(kotak));
		bintang *= smoothstep(0.5, 0.15, length(fract(d * 220.0) - 0.5));
		warna += vec3(0.85, 0.9, 1.0) * bintang * gelap * (0.6 + 0.4 * sin(TIME * 2.0 + acak(kotak) * 60.0));

		// bintang jatuh, sesekali
		float nomor = floor(TIME / 9.0);
		float t = fract(TIME / 9.0) * 9.0;
		if (t < 1.0) {
			vec3 awal = normalize(vec3(acak(vec3(nomor)) - 0.5, 0.55, acak(vec3(nomor + 7.0)) - 0.5));
			vec3 laju = normalize(cross(awal, vec3(0.0, 1.0, 0.0))) * 0.35 - vec3(0.0, 0.12, 0.0);
			vec3 kepala = awal + laju * t;
			vec3 ekor = -laju * 0.3;
			float k = clamp(dot(d - kepala, ekor) / dot(ekor, ekor), 0.0, 1.0);
			float jarak = length(d - kepala - ekor * k);
			warna += vec3(0.9, 0.95, 1.0) * smoothstep(0.004, 0.0, jarak) * (1.0 - k) * sin(t * 3.14159) * gelap;
		}
	}

	// bulan, berlawanan dengan matahari
	vec3 b = -arah_matahari;
	float dekat = dot(d, b);
	if (dekat > 0.0 && gelap > 0.01) {
		vec3 kanan = normalize(cross(b, vec3(0.3, 0.1, 0.95)));
		vec2 p = vec2(dot(d, kanan), dot(d, cross(b, kanan))) / 0.045;
		float r = length(p);
		warna += vec3(0.25, 0.32, 0.55) * pow(dekat, 90.0) * gelap * 0.6;  // cahaya sekeliling
		float cakram = smoothstep(1.0, 0.94, r);
		float kawah = texture(awan, p * 0.23 + 0.4).r;
		vec3 muka = mix(vec3(0.55, 0.60, 0.72), vec3(1.0, 0.98, 0.92), smoothstep(0.3, 0.65, kawah));
		muka *= 1.0 - 0.3 * r * r;
		warna = mix(warna, muka, cakram * gelap);
	}

	// awan
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.25) * 0.35;
		float n = texture(awan, uv + vec2(geser, geser * 0.3) * 4.0).r * 0.7
			+ texture(awan, uv * 2.7 - vec2(geser * 2.4, 0.0)).r * 0.3;
		float tebal = smoothstep(0.50, 0.75, n) * smoothstep(0.02, 0.2, d.y);
		vec3 warna_awan = mix(vec3(0.07, 0.09, 0.17), vec3(0.85, 0.87, 0.9), terang);
		warna_awan = mix(warna_awan, vec3(1.0, 0.55, 0.35), senja * 0.6);
		warna_awan += vec3(0.25, 0.3, 0.45) * pow(max(dekat, 0.0), 24.0) * gelap;  // tepi kena cahaya bulan
		warna = mix(warna, warna_awan, tebal * 0.85);
	}
	COLOR = warna;
}
