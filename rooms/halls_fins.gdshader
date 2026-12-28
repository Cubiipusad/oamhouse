shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// A mechanically plausible series of rotating louvres. Only the outer
// vanes turn. The diffuser and the recessed guide behind them stay fixed.
varying float approach;
varying float phase;
void vertex(){
	vec3 pivot=MODEL_MATRIX[3].xyz;
	float z=pivot.z;
	float distance_to_camera=abs(CAMERA_POSITION_WORLD.z-z);
	float visible=1.-smoothstep(2.0,6.0,abs(CAMERA_POSITION_WORLD.x-pivot.x));
	float alongside=1.-smoothstep(1.0,6.6,distance_to_camera);
	approach=alongside*visible;
	phase=cos(z*.954);
	float v=.36+.113*cos(z*2.00+TIME*.7)+approach*1.146;
	float ca=cos(v),sa=sin(v);
	mat2 turn=mat2(vec2(ca,sa),vec2(-sa,ca));
	// Compensate for the unequal unit-cube axes before rotating.
	vec2 scale=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	VERTEX.xz=(turn*(VERTEX.xz*scale))/scale;
	NORMAL.xz=(turn*NORMAL.xz)*scale;
	NORMAL=normalize(NORMAL);
}
void fragment(){
	float front=smoothstep(.26,.74,UV.x);
	vec3 base=mix(vec3(.301,.212,.133),vec3(.684,.598,.481),front);
	vec3 flash=vec3(.514,.329,.184);
	ALBEDO=base;
	METALLIC=.67;
	ROUGHNESS=.316;
	EMISSION=flash*approach*(.451+.137*phase);
}
