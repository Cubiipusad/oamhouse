shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap;
uniform sampler2D sprig : source_color,filter_linear_mipmap,repeat_disable;
varying float brightness;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	brightness = 0.9 + 0.12 * sin(p.x * 0.6 + p.y * 0.351 + p.z * 0.28);
	VERTEX.x += 0.0017 * sin(TIME * 0.772 + p.x * 0.45 + p.y * 0.246);
}
void fragment() {
	vec4 leaf = texture(sprig,UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.318;
	ALBEDO = leaf.rgb * brightness * mix(vec3(1.0), COLOR.rgb, 0.58);
	ROUGHNESS = 0.98;
	SPECULAR = 0.11;
	BACKLIGHT = ALBEDO * 0.64;
}
