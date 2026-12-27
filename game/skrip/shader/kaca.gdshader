// Lensa: bening saat dipakai membidik, berlapis kebiruan dengan pantulan suasana saat dilihat dari luar.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
global uniform sampler2D ling_tajam : source_color, filter_linear, repeat_enable;
global uniform float skala_senjata;
uniform float dekat = 0.0;
uniform float bening = 0.0;
uniform vec3 lapisan = vec3(0.35, 0.55, 0.80);
varying vec3 poros;
void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.xy *= mix(1.0, skala_senjata, dekat);
	poros = MODELVIEW_NORMAL_MATRIX * vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec3 V = normalize(VIEW);
	vec3 n = normalize(poros);
	if (dot(n, V) < 0.0) { n = -n; }
	// lensa cembung: pantulan melebar ke pinggir
	vec3 L = normalize(V + (V - n * dot(V, n)) * 1.6);
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(n, V), 0.0, 1.0), 4.0);
	vec3 R = normalize((INV_VIEW_MATRIX * vec4(reflect(-L, n), 0.0)).xyz);
	vec2 u = vec2(atan(R.x, -R.z) / TAU + 0.5, acos(clamp(R.y, -1.0, 1.0)) / PI);
	vec3 p = textureLod(ling_tajam, u, 0.0).rgb;
	vec3 luar = p * mix(lapisan, vec3(1.0), f) * 0.55 + vec3(0.004, 0.006, 0.010);
	float al = clamp(0.62 + f * 0.4, 0.0, 0.94);
	ALBEDO = mix(luar, lapisan * 0.10 + p * 0.05, bening);
	ALPHA = mix(al, 0.10 + f * 0.25, bening);
}