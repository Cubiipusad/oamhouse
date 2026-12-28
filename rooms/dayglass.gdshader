shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;
/// The outside face of a real glazed opening. Reflection increases at grazing
/// angles. Distant windows converge to the reflected sky before room culling.
varying vec3 camera_delta;
void vertex() {
	camera_delta = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	float incidence = clamp(dot(NORMAL,VIEW),0.0,1.0);
	float sky = 1.0 - smoothstep(.06,.87,incidence);
	float far = smoothstep(23.,38.,length(camera_delta));
	ALBEDO = mix(vec3(.068,.124,.143),vec3(.256,.326,.358),sky);
	METALLIC = .74;
	ROUGHNESS = .148 + .105 * sky;
	SPECULAR = .71;
	ALPHA = mix(.256+.437*sky,.995,far);
}
