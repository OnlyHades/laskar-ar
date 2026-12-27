// Bahan logam, polimer, kayu, dan kain dengan pantulan dari suasana nyata di sekitar pemain.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, ambient_light_disabled;

uniform sampler2D t_warna : source_color, filter_linear_mipmap;
uniform sampler2D t_orm : filter_linear_mipmap;
uniform sampler2D t_normal : filter_linear_mipmap;
global uniform sampler2D ling_tajam : source_color, filter_linear, repeat_enable;
global uniform sampler2D ling_sedang : source_color, filter_linear, repeat_enable;
global uniform sampler2D ling_kabur : source_color, filter_linear, repeat_enable;
global uniform float ling_kuat;
global uniform float skala_senjata;
uniform float dekat = 0.0;         // 1 = dipegang pemain: tidak ikut membesar saat lensa diperbesar
uniform vec3 rona = vec3(1.0);
uniform float hangus = 0.0;
uniform vec4 pijar = vec4(0.0);

varying vec3 sekitar;              // cahaya sekitar yang lembut, cukup dihitung di tiap titik model

// Arah menjadi letak di peta bola. atan dan acos diganti hitungan pendek (selisih < 0,1 derajat) supaya ringan di HP.
vec2 bola(vec3 d) {
	vec2 a = abs(d.xz);
	float b = min(a.x, a.y) / max(max(a.x, a.y), 0.00001);
	float s = b * b;
	float r = ((-0.0464964749 * s + 0.15931422) * s - 0.327622764) * s * b + b;
	r = a.x > a.y ? 1.57079637 - r : r;
	r = d.z > 0.0 ? 3.14159274 - r : r;
	r = d.x < 0.0 ? -r : r;
	float y = min(abs(d.y), 1.0);
	float c = sqrt(1.0 - y) * (1.5707288 + y * (-0.2121144 + y * (0.0742610 - 0.0187293 * y)));
	return vec2(r * 0.159154943 + 0.5, (d.y < 0.0 ? 3.14159274 - c : c) * 0.318309886);
}

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (!IN_SHADOW_PASS) {
		POSITION.xy *= mix(1.0, skala_senjata, dekat);
		sekitar = textureLod(ling_kabur, bola(normalize(MODEL_NORMAL_MATRIX * NORMAL)), 0.0).rgb;
	}
}

void fragment() {
	vec3 w = texture(t_warna, UV).rgb * rona;
	vec3 o = texture(t_orm, UV).rgb;
	vec3 nm = texture(t_normal, UV).rgb;
	nm.xy = nm.xy * 2.0 - 1.0;
	nm.z = sqrt(max(0.0, 1.0 - dot(nm.xy, nm.xy)));
	vec3 n = normalize(TANGENT * nm.x + BINORMAL * nm.y + NORMAL * nm.z);
	// serat yang membelakangi mata membuat bintik putih di tepi: tekuk sedikit ke arah mata
	vec3 V = normalize(VIEW);
	n = normalize(n + V * max(0.0, 0.10 - dot(n, V)));
	w = mix(w, vec3(0.012, 0.011, 0.010), hangus);
	float kasar = clamp(mix(o.g, 0.95, hangus), 0.08, 1.0);
	float logam = o.b * (1.0 - hangus * 0.8);
	NORMAL = n;
	ALBEDO = w;
	ROUGHNESS = kasar;
	METALLIC = logam;
	SPECULAR = 0.5;
	AO = 1.0;

	float nv = clamp(dot(n, V), 0.0, 1.0);
	vec2 ur = bola(mat3(INV_VIEW_MATRIX) * reflect(-V, n));
	vec3 sp = textureLod(ling_sedang, ur, 0.0).rgb;
	if (kasar < 0.4) {
		sp = mix(textureLod(ling_tajam, ur, 0.0).rgb, sp, clamp((kasar - 0.12) / 0.28, 0.0, 1.0));
	} else {
		sp = mix(sp, textureLod(ling_kabur, ur, 0.0).rgb, clamp((kasar - 0.4) / 0.45, 0.0, 1.0));
	}
	vec3 df = sekitar;
	vec3 f0 = mix(vec3(0.04), w, logam);
	vec4 c = kasar * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a4 = min(c.x * c.x, exp2(-9.28 * nv)) * c.x + c.y;
	vec2 ab = vec2(-1.04, 1.04) * a4 + c.zw;
	float gelap = o.r;
	vec3 cahaya = (df * w * (1.0 - logam) + sp * (f0 * ab.x + ab.y) * mix(gelap, 1.0, 0.25)) * gelap * ling_kuat;
	EMISSION = cahaya + pijar.rgb * pijar.a;
}