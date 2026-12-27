// Efek gambar bergerak (api, asap, debu, percik) yang selalu menghadap kamera. Dipakai oleh partikel.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;

uniform sampler2D gambar : filter_linear_mipmap, repeat_disable;
uniform ivec2 kisi = ivec2(1, 1);
uniform float nyala = 1.0;       // kekuatan cahaya sendiri
uniform float tambah = 0.0;      // 1 = menambah cahaya, 0 = menutup
uniform int cara = 0;            // 0 diputar sekali, 1 berulang dari bingkai acak, 2 satu bingkai acak
uniform float laju = 1.0;
uniform float panjang = 0.0;     // > 0: ditarik searah gerak (percikan)
uniform bool api = false;         // warna panas api yang alami, asapnya lebih gelap
uniform bool pakai_ling = false; // asap ikut warna cahaya sekitar
uniform bool padat = false;       // satu gumpalan menutup sekuat dua sampai tiga gumpalan
uniform float dekat = 0.0;       // asap mendekati mata memudar pada jarak ini (meter)
global uniform sampler2D ling_kabur : source_color, filter_linear, repeat_enable;
global uniform float ling_kuat;
varying float umur;
varying vec4 rona;
varying flat vec3 cahaya;

void vertex() {
	vec3 pusat = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 sk = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float a = INSTANCE_CUSTOM.x;
	vec2 v = VERTEX.xy * sk;
	if (panjang > 0.0) {
		// sumbu Y partikel mengikuti arah gerak
		vec3 y = (VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xyz / max(sk.y, 0.00001);
		vec2 ar = length(y.xy) > 0.001 ? normalize(y.xy) : vec2(0.0, 1.0);
		float pj = sk.y * panjang * max(length(y.xy), 0.15);
		v = ar * VERTEX.y * pj + vec2(ar.y, -ar.x) * VERTEX.x * sk.x;
	} else {
		v = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
	}
	vec4 p = vec4(pusat + vec3(v, 0.0), 1.0);
	POSITION = PROJECTION_MATRIX * p;
	umur = cara == 0 ? clamp(INSTANCE_CUSTOM.y * laju, 0.0, 0.9999) : (cara == 1 ? fract(INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.y * laju) : INSTANCE_CUSTOM.z);
	rona = COLOR;
	if (dekat > 0.0) { rona.a *= smoothstep(dekat * 0.35, dekat, length(pusat)); }
	if (rona.a < 0.012) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }   // sudah tidak terlihat: jangan digambar
	cahaya = vec3(1.0);
	if (pakai_ling) {
		cahaya = (textureLod(ling_kabur, vec2(0.25, 0.25), 0.0).rgb + textureLod(ling_kabur, vec2(0.75, 0.25), 0.0).rgb + textureLod(ling_kabur, vec2(0.5, 0.5), 0.0).rgb) / 3.0;
		if (OUTPUT_IS_SRGB) { cahaya = pow(cahaya, vec3(2.2)); }
		cahaya *= ling_kuat * 1.7;
		cahaya = mix(cahaya, vec3(dot(cahaya, vec3(0.333))), 0.5);
	}
}

vec3 warna_panas(float t) {
	vec3 w = mix(vec3(0.10, 0.012, 0.002), vec3(0.80, 0.13, 0.015), smoothstep(0.02, 0.22, t));
	w = mix(w, vec3(1.0, 0.38, 0.055), smoothstep(0.18, 0.45, t));
	w = mix(w, vec3(1.0, 0.70, 0.27), smoothstep(0.42, 0.75, t));
	return mix(w, vec3(1.0, 0.94, 0.78), smoothstep(0.72, 0.98, t));
}

void fragment() {
	float jml = float(kisi.x * kisi.y);
	float f = clamp(umur, 0.0, 0.9999) * jml;
	float i0 = floor(f);
	float i1 = cara == 1 ? mod(i0 + 1.0, jml) : min(i0 + 1.0, jml - 1.0);
	vec2 k = vec2(kisi);
	vec2 uv = clamp(UV, 0.004, 0.996);
	vec4 c = texture(gambar, (uv + vec2(mod(i0, k.x), floor(i0 / k.x))) / k);
	if (cara != 2) {
		vec4 b = texture(gambar, (uv + vec2(mod(i1, k.x), floor(i1 / k.x))) / k);
		c = mix(c, b, f - i0);
	}
	c.rgb *= c.rgb * (c.rgb * 0.305306011 + 0.682171111) + 0.012522878;
	vec3 dasar = c.rgb * nyala;
	if (api) {
		float panas = clamp(c.r * 0.42 + c.g * 0.42 + c.b * 0.16, 0.0, 1.0);
		float bara = max(smoothstep(0.03, 0.22, c.r - c.b), smoothstep(0.55, 0.85, c.g));
		dasar = mix(c.rgb * 0.62, warna_panas(panas) * (0.75 + panas * 0.5), bara);
	}
	float al = c.a * rona.a;
	if (padat) { al = clamp(al * (2.6 - 1.7 * al), 0.0, 0.97); }
	vec3 hasil = dasar * rona.rgb * cahaya;
	if (OUTPUT_IS_SRGB) { hasil = pow(max(hasil, vec3(0.0)), vec3(1.0 / 2.2)); }   // mode OpenGL
	ALBEDO = hasil * al;
	ALPHA = al * (1.0 - tambah);
}