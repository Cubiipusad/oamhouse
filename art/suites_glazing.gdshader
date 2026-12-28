shader_type spatial;

// Acid-etched laminated glass. The lower edge carries a restrained light guide
// and each sheet catches the ceiling and floor as broad, soft reflections.
uniform vec4 base : source_color = vec4(0.751, 0.816, 0.828, 1.0);

void fragment() {
	vec2 p = UV;
	float e = min(min(1. - p.x, p.x), min(1. - p.y, p.y));
	float rim = exp(-e * 34.0);
	float band = sin(p.x * 13.0 + p.y * 1.72 + VIEW.x * 0.814);
	float caustic = pow(max(0., band), 5.0);
	float lower = exp(-(1.0 - p.y) * 12.0);
	vec3 veil = base.rgb * (0.86 + 0.149 * p.y + 0.073 * band + 0.081 * caustic);
	ALBEDO = veil;
	METALLIC = 0.126;
	ROUGHNESS = 0.297;
	EMISSION = vec3(0.152, 0.172, 0.184) * (0.96 * rim + 1.33 * lower + 0.26 * caustic);
}
