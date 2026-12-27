// Yang dirasakan pemain: luka di tepi layar, kilat granat, bekas cahaya di mata, dan asap.
shader_type canvas_item;
render_mode unshaded;
uniform float luka = 0.0;
uniform float sekarat = 0.0;
uniform float putih = 0.0;
uniform float asap = 0.0;
uniform float tutup = 0.0;
uniform vec3 warna_asap = vec3(0.75);
uniform sampler2D derau : filter_linear, repeat_enable;
uniform float rasio = 2.2;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float tepi = length(p * vec2(0.92, 1.0));
	float n = texture(derau, UV * vec2(rasio, 1.0) * 0.8).r;
	float n2 = texture(derau, UV * vec2(rasio, 1.0) * 1.7 + vec2(TIME * 0.02, -TIME * 0.013)).r;
	float l = clamp(luka, 0.0, 1.0);
	float bercak = smoothstep(1.32 - l * 0.55 - n * 0.42, 1.62 - l * 0.35 - n * 0.30, tepi + l * 0.12);
	float s = sekarat * (0.62 + 0.38 * sin(TIME * 7.3)) * smoothstep(0.55, 1.35, tepi);
	vec4 c = vec4(vec3(0.20, 0.008, 0.004), clamp(bercak * l * 1.4 + s * 0.55, 0.0, 0.90));
	float a = asap * clamp(0.55 + n2 * 0.75, 0.0, 1.0);
	c = mix(c, vec4(warna_asap * (0.82 + n2 * 0.3), 1.0), clamp(a, 0.0, 0.985));
	c = mix(c, vec4(1.0, 0.995, 0.97, 1.0), clamp(putih, 0.0, 1.0));
	c = mix(c, vec4(0.0, 0.0, 0.0, 1.0), clamp(tutup, 0.0, 1.0));
	COLOR = c;
}