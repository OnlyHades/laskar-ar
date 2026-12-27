// Melukis suasana sekitar dari gambar kamera sedikit demi sedikit, dipakai untuk pantulan di senjata.
shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform sampler2D tex_y : filter_linear, repeat_disable;
uniform sampler2D tex_uv : filter_linear, repeat_disable;
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform bool pakai_kamera = false;
uniform bool balik = false;
uniform mat3 arah = mat3(1.0);
uniform vec2 tan_gambar = vec2(0.64, 0.36);
uniform bool awal = true;
uniform float laju = 0.25;

vec3 yuv(vec2 uv) {
	float y = textureLod(tex_y, uv, 0.0).r;
	vec2 c = textureLod(tex_uv, uv, 0.0).rg - 0.5;
	return clamp(vec3(y + 1.402 * c.y, y - 0.344 * c.x - 0.714 * c.y, y + 1.772 * c.x), 0.0, 1.0);
}

void fragment() {
	if (!pakai_kamera) {
		COLOR = vec4(textureLod(panorama, UV, 2.0).rgb, 1.0);
	} else {
		float fi = (UV.x - 0.5) * TAU;
		float th = UV.y * PI;
		vec3 d = vec3(sin(fi) * sin(th), cos(th), -cos(fi) * sin(th));
		vec3 l = d * arah;            // sama dengan transpose(arah) * d
		vec4 k = vec4(0.0);
		if (l.z < -0.05) {
			vec2 p = l.xy / -l.z / tan_gambar;
			if (max(abs(p.x), abs(p.y)) < 1.0) {
				vec2 uv = vec2(p.x, -p.y) * 0.5;
				if (balik) { uv = -uv; }
				float tepi = 1.0 - smoothstep(0.75, 1.0, max(abs(p.x), abs(p.y)));
				k = vec4(yuv(uv + 0.5), laju * tepi);
			}
		}
		if (awal) {
			// Sebelum sekeliling terlihat: warna rata-rata gambar, langit lebih terang daripada tanah.
			vec3 r = vec3(0.0);
			for (int i = 0; i < 9; i++) { r += yuv(vec2(float(i % 3) + 0.5, float(i / 3) + 0.5) / 3.0); }
			r /= 9.0;
			r *= mix(0.55, 1.35, smoothstep(-0.6, 0.8, d.y));
			k = vec4(mix(r, k.rgb, k.a / max(laju, 0.01)), 1.0);
		}
		COLOR = k;
	}
}