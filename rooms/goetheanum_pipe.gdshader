shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One alloy, a cut mouth and a deep shadow just inside the rolled seam.
// A whole pipe may be only a few pixels wide from the speaking platform.
// Bound the colour after interpolation across each bevel.
void fragment() {
	vec3 value=clamp(COLOR.rgb,vec3(.122),vec3(1.054));
	ALBEDO=vec3(.687,.617,.527)*pow(value,vec3(2.2));
	// Without screen-space reflections the shaded halves of these
	// narrow tubes collapse to black. Retain the pewter highlight.
	if (OUTPUT_IS_SRGB) {
		ALBEDO=vec3(.952,.978,1.012)*pow(ALBEDO,vec3(.475));
		METALLIC=.333;
	} else METALLIC=.709;
	ROUGHNESS=.294;
}
