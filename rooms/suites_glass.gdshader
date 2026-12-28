shader_type spatial;
render_mode cull_disabled;

void fragment() {
	float h = 1.0 - UV.y;
	float fade = max(fwidth(h), 0.002);
	float satin = 1.0 - smoothstep(0.421 - fade, 0.421 + fade, h);
	for (int i = 0; i < 4; i++) {
		float rise = 0.444 + float(i) * 0.026;
		float half_line = (0.008 - float(i) * 0.0016);
		satin += 1.0 - smoothstep(half_line - fade, half_line + fade, abs(h - rise));
	}
	satin = clamp(satin, 0.0, 1.0);
	ALBEDO = mix(vec3(0.48, 0.63, 0.665), vec3(0.708, 0.751, 0.736), satin);
	ROUGHNESS = mix(0.21, 0.66, satin);
	METALLIC = 0.06;
	ALPHA = mix(0.115, 0.858, satin);
}
