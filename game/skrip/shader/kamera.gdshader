// Gambar kamera sebagai latar paling belakang. Bisa juga memakai panorama untuk uji di komputer.
// Gambar terakhir diputar menurut arah HP saat ini, jadi pandangan bergerak 60 kali per detik
// walaupun kamera hanya mengirim 30 gambar per detik.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D tex_y : filter_linear, repeat_disable;
uniform sampler2D tex_uv : filter_linear, repeat_disable;
uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform bool pakai_kamera = false;
uniform bool balik = false;          // gambar kamera terbalik 180 derajat
uniform vec3 pojok = vec3(-0.64, 0.36, -1.0);   // arah titik kiri atas layar; di ruang gambar (kamera) atau dunia (panorama)
uniform vec3 kanan = vec3(1.28, 0.0, 0.0);      // tambahan sampai tepi kanan
uniform vec3 bawah = vec3(0.0, -0.72, 0.0);     // tambahan sampai tepi bawah
uniform vec2 per_tan = vec2(0.785, 1.39);       // setengah dibagi tangen lebar pandang gambar
uniform float gelap = 0.0;
uniform float kabur = 0.0;
uniform float rasio = 2.2;

vec3 yuv(vec2 uv) {
	float y = texture(tex_y, uv).r;
	vec2 c = texture(tex_uv, uv).rg - 0.5;
	return clamp(vec3(y + 1.402 * c.y, y - 0.344 * c.x - 0.714 * c.y, y + 1.772 * c.x), 0.0, 1.0);
}

vec3 ambil(vec2 s, bool srgb) {                 // s: 0..1 di layar, dari kiri atas
	vec3 d = pojok + kanan * s.x + bawah * s.y;
	if (pakai_kamera) {
		vec2 uv = d.xy / -d.z * per_tan;
		uv.y = -uv.y;
		if (balik) { uv = -uv; }
		vec3 c = yuv(uv + 0.5);
		return srgb ? c : c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);   // mode OpenGL menulis sRGB langsung
	}
	d = normalize(d);
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI);
	return textureLod(panorama, uv, 0.0).rgb;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, CLIP_SPACE_FAR, 1.0);
}

void fragment() {
	vec3 w = ambil(SCREEN_UV, OUTPUT_IS_SRGB);
	if (kabur > 0.001) {
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 2.399963;
			float r = sqrt(float(i) + 0.5) / 7.0 * kabur;
			w += ambil(SCREEN_UV + vec2(cos(a), sin(a) * rasio) * r, OUTPUT_IS_SRGB);
		}
		w /= 13.0;
	}
	ALBEDO = w * (1.0 - gelap);
}
