// Mengaburkan suasana sekitar untuk pantulan permukaan kasar.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D sumber : filter_linear, repeat_enable;
uniform float lebar = 0.09;
void fragment() {
	vec3 w = vec3(0.0);
	float j = 0.0;
	float s = max(sin(UV.y * PI), 0.12);
	for (int i = 0; i < 24; i++) {
		float a = float(i) * 2.399963;
		float r = sqrt((float(i) + 0.5) / 24.0) * lebar;
		vec2 p = UV + vec2(cos(a) * r / s, sin(a) * r * 2.0);
		p.y = clamp(p.y, 0.01, 0.99);
		vec3 c = textureLod(sumber, p, 0.0).rgb;
		w += c * c;
		j += 1.0;
	}
	COLOR = vec4(sqrt(w / j), 1.0);
}