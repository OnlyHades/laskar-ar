// Titik merah pada alat bidik.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float skala_senjata;
uniform float nyala = 0.0;
void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.xy *= skala_senjata;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float inti = 1.0 - smoothstep(0.24, 0.36, d);
	float cahaya = pow(max(0.0, 1.0 - d), 3.0) * 0.35;
	ALBEDO = (vec3(1.0, 0.10, 0.05) * (inti * 1.6 + cahaya) + vec3(0.5) * inti * inti) * nyala;
	if (OUTPUT_IS_SRGB) { ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2)); }   // mode OpenGL
}