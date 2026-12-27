// Pandangan lewat teropong: tabung gelap, tepi lembut, dan garis bidik asli tiap senjata.
shader_type canvas_item;
render_mode unshaded;
uniform float rasio = 2.2;
uniform vec2 geser = vec2(0.0);     // bayangan mata saat senjata bergoyang
uniform int garis = 0;              // 0 mil-dot, 1 PSO-1, 2 garis modern
uniform float buka = 1.0;           // 0 gelap, 1 terbuka
uniform float terang = 0.4;         // terang sekitar, untuk garis menyala
uniform float jari = 0.90;

float ruas(vec2 p, vec2 a, vec2 b, float t) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(t * 0.6, t * 1.4, length(pa - ba * h));
}
float titik(vec2 p, vec2 a, float r) { return 1.0 - smoothstep(r * 0.7, r * 1.3, length(p - a)); }

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(rasio, 1.0);
	float d = length(p);
	float mata = length(p - geser * 1.6);
	float gelap = max(smoothstep(jari - 0.012, jari + 0.004, d), smoothstep(jari * mix(0.55, 0.99, buka) - 0.16, jari * mix(0.62, 1.10, buka), mata));
	float g = 0.0;
	float t = 0.0022;
	if (garis == 0) {
		g = max(g, ruas(p, vec2(-1.0, 0.0), vec2(1.0, 0.0), t));
		g = max(g, ruas(p, vec2(0.0, -1.0), vec2(0.0, 1.0), t));
		g = max(g, ruas(p, vec2(-1.0, 0.0), vec2(-0.52, 0.0), 0.009));
		g = max(g, ruas(p, vec2(0.52, 0.0), vec2(1.0, 0.0), 0.009));
		g = max(g, ruas(p, vec2(0.0, 0.52), vec2(0.0, 1.0), 0.009));
		for (int i = 1; i < 6; i++) {
			float x = float(i) * 0.085;
			g = max(g, max(titik(p, vec2(x, 0.0), 0.0075), titik(p, vec2(-x, 0.0), 0.0075)));
			g = max(g, max(titik(p, vec2(0.0, x), 0.0075), titik(p, vec2(0.0, -x), 0.0075)));
		}
	} else if (garis == 1) {
		for (int i = 0; i < 4; i++) {
			float y = float(i) * 0.115;
			float s = i == 0 ? 0.040 : 0.030;
			g = max(g, max(ruas(p, vec2(0.0, y), vec2(-s, y + s * 1.15), 0.0042), ruas(p, vec2(0.0, y), vec2(s, y + s * 1.15), 0.0042)));
		}
		for (int i = 1; i <= 10; i++) {
			float x = 0.07 + float(i) * 0.038;
			float h = i == 10 ? 0.036 : (i == 5 ? 0.030 : 0.017);
			g = max(g, max(ruas(p, vec2(x, 0.0), vec2(x, h), 0.0024), ruas(p, vec2(-x, 0.0), vec2(-x, h), 0.0024)));
		}
		// pengukur jarak: lengkung setinggi orang
		if (p.x < -0.20 && p.x > -0.62 && p.y > 0.20 && p.y < 0.62) {
			float ly = 0.56 - 0.034 / (0.16 - (p.x + 0.20) * 0.42) * 0.62;
			g = max(g, 1.0 - smoothstep(0.0015, 0.0045, abs(p.y - ly)));
			g = max(g, 1.0 - smoothstep(0.0015, 0.0040, abs(p.y - 0.56)));
		}
	} else {
		g = max(g, ruas(p, vec2(-1.0, 0.0), vec2(-0.03, 0.0), t));
		g = max(g, ruas(p, vec2(0.03, 0.0), vec2(1.0, 0.0), t));
		g = max(g, ruas(p, vec2(0.0, 0.03), vec2(0.0, 1.0), t));
		g = max(g, ruas(p, vec2(0.0, -1.0), vec2(0.0, -0.40), t));
		for (int i = 1; i < 8; i++) {
			float x = float(i) * 0.07;
			float h = i % 2 == 0 ? 0.020 : 0.011;
			g = max(g, max(ruas(p, vec2(x, -h), vec2(x, h), t), ruas(p, vec2(-x, -h), vec2(-x, h), t)));
			g = max(g, ruas(p, vec2(-h, x), vec2(h, x), t));
		}
	}
	vec3 warna = vec3(0.015);
	if (garis == 2) { g = max(g, titik(p, vec2(0.0), 0.0065)); if (titik(p, vec2(0.0), 0.0075) > 0.1) { warna = vec3(0.95, 0.10, 0.05); } }
	if (garis == 1 && terang < 0.22) { warna = vec3(0.85, 0.12, 0.05); }
	vec3 c = mix(warna, vec3(0.0), gelap);
	float cincin = smoothstep(jari - 0.004, jari + 0.004, d) * (1.0 - smoothstep(jari + 0.012, jari + 0.05, d));
	c += vec3(0.05, 0.052, 0.055) * cincin * (0.5 - 0.5 * p.y);
	// lapisan lensa sedikit mewarnai tepi
	float lap = smoothstep(jari * 0.55, jari, d) * 0.22 * (1.0 - gelap);
	COLOR = vec4(mix(c, vec3(0.03, 0.05, 0.08), lap * (1.0 - g)), max(max(gelap, g * 0.94), lap));
}