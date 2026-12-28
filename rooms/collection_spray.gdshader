shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
varying vec3 position;
void vertex() {
	position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float f = abs(dot(VIEW,NORMAL));
	float t = mod(TIME,240.0);
	float ripple = sin(position.y * 85.0 + t * 19.0 + sin(position.z * 37.0 + t * 0.8) * 4.1);
	float shine = pow(max(0.0,ripple),5.0);
	ALBEDO = vec3(0.52,0.776,0.811) + 0.142 * shine;
	ROUGHNESS = 0.097;
	SPECULAR = 0.73;
	ALPHA = clamp(0.22 + (1.0-f) * 0.41 + 0.21 * shine, 0.17, 0.89);
}
