shader_type spatial;
uniform sampler2D study : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	// A matt plant-colour ground lit by the hall and diffuse light
	// reflected from the timber below. The physical pigment is baked
	// into the mip chain, so distance never moves a painted contour.
	vec3 pigment = texture(study, UV).rgb;
	float radius = 2.0 * length(UV - vec2(0.5));
	float reflected = mix(0.46, 0.36, smoothstep(0.82, 1.0, radius));
	ALBEDO = pigment * 0.68;
	EMISSION = pigment * (OUTPUT_IS_SRGB ? sqrt(reflected) : reflected);
	ROUGHNESS = 0.97;
	SPECULAR = 0.045;
}
