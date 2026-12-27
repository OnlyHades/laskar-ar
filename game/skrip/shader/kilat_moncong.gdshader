// Kilatan di ujung laras.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D gambar : filter_linear_mipmap, repeat_disable;
uniform ivec2 kisi = ivec2(4, 2);
uniform int bingkai = 0;
uniform float kuat = 1.0;
uniform bool hadap = true;
global uniform float skala_senjata;
void vertex() {
	if (hadap) {
		float s = length(MODEL_MATRIX[0].xyz);
		vec3 k = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[0].xyz, 0.0)).xyz);
		float a = atan(k.y, k.x);
		vec4 c = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
		vec2 v = VERTEX.xy * s;
		v = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
		POSITION = PROJECTION_MATRIX * (c + vec4(v, 0.0, 0.0));
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
	POSITION.xy *= skala_senjata;
}
void fragment() {
	vec2 k = vec2(kisi);
	vec2 uv = (clamp(UV, 0.01, 0.99) + vec2(float(bingkai % kisi.x), float(bingkai / kisi.x))) / k;
	vec4 c = texture(gambar, uv);
	ALBEDO = pow(c.rgb, vec3(2.2)) * c.a * kuat * 1.7;
	if (OUTPUT_IS_SRGB) { ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2)); }   // mode OpenGL
}