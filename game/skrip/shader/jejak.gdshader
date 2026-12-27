// Garis cahaya peluru.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 warna = vec3(1.0, 0.72, 0.36);
uniform float kuat = 3.0;
void fragment() {
	float x = 1.0 - abs(UV.x * 2.0 - 1.0);
	float y = smoothstep(0.0, 0.85, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	ALBEDO = warna * pow(x, 2.4) * y * kuat * COLOR.a + vec3(1.0) * pow(x, 9.0) * y * kuat * COLOR.a;
	if (OUTPUT_IS_SRGB) { ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2)); }   // mode OpenGL
}