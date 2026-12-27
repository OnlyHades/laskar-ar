// Latar menu: gudang gelap dengan cahaya dari atas dan asap tipis yang bergerak pelan.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D derau : filter_linear_mipmap, repeat_enable;
uniform float pusat = 0.5;

float acak(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, CLIP_SPACE_FAR, 1.0);
}

void fragment() {
	vec2 u = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	float r = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2((u.x - pusat) * r, u.y);
	float t = TIME * 0.012;
	float a = texture(derau, p * 0.42 + vec2(t, t * 0.35)).r;
	float b = texture(derau, p * 0.95 - vec2(t * 1.6, -t * 0.5) + a * 0.16).r;
	float kabut = a * 0.6 + b * 0.4;
	// kerucut cahaya dari atas
	float lebar = 0.10 + (1.02 - p.y) * 0.62;
	float kerucut = exp(-pow(abs(p.x) / lebar, 2.0) * 1.7) * smoothstep(1.25, 0.0, p.y * 0.55);
	vec3 w = vec3(0.021, 0.026, 0.025);
	w += vec3(0.115, 0.120, 0.105) * kerucut * (0.42 + kabut * 0.95);
	// lantai
	float lantai = smoothstep(0.235, 0.225, p.y);
	float bidang = exp(-pow(length(vec2(p.x * 0.9, (p.y - 0.10) * 4.6)), 2.0) * 1.3);
	w = mix(w, vec3(0.020, 0.024, 0.023) + vec3(0.15, 0.142, 0.118) * bidang * (0.72 + 0.5 * texture(derau, vec2(p.x * 1.4, 0.7 / max(0.30 - p.y, 0.02) * 0.3)).r), lantai);
	// sinar jingga di sisi kanan, seperti lampu darurat
	w += vec3(0.105, 0.048, 0.012) * exp(-pow(length(vec2(u.x - 1.03, (u.y - 0.66) * 0.85)) * 2.1, 2.0)) * (0.6 + kabut * 0.8);
	w *= 1.0 - 0.45 * smoothstep(0.45, 1.1, length((u - 0.5) * vec2(1.25, 1.0)));
	w += (acak(FRAGCOORD.xy) - 0.5) / 90.0;
	w = max(w, vec3(0.0));
	ALBEDO = w * w * 1.9 + w * 0.10;
	if (OUTPUT_IS_SRGB) { ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(1.0 / 2.2)); }   // mode OpenGL
}