shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Backlit alabaster. Use the local arc coordinates, including for instanced
// pieces. A different cut through the same stone is visible in each bay.
uniform float room_power = 1.0;
uniform float daylight = 1.0;
uniform float radius = 11.15;
uniform float span = 0.31;
uniform float height = 5.2;
uniform float level = 0.28;
uniform vec3 pigment : source_color = vec3(0.972,0.895,0.817);
varying vec2 position_in_slab;
varying vec2 offset;

float marble_hash(vec2 a) {
	vec3 q=fract(a.xyx*vec3(0.1031,0.103,0.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float fogged(vec2 p) {
	vec2 base=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.0-2.0*t);
	return mix(mix(marble_hash(base),marble_hash(base+vec2(1,0)),t.x),
		mix(marble_hash(base+vec2(0,1)),marble_hash(base+1.0),t.x),t.y);
}
void vertex() {
	position_in_slab=vec2(atan(VERTEX.x,VERTEX.z)/span,VERTEX.y/height);
	offset=MODEL_MATRIX[0].xz*17.3;
}
void fragment() {
	vec2 p=position_in_slab;
	vec2 q=p*vec2(radius*span,height)+offset;
	mat2 m=mat2(vec2(1.65,-1.24),vec2(1.24,1.65));
	float mist=0.57*fogged(q*0.57)+0.26*fogged(m*q*0.57)+0.119*fogged(m*m*q*0.57)+0.051*fogged(m*m*m*q*0.57);
	float stratum=0.11*q.x+0.212*q.y+mist*1.583+0.033*fogged(q*6.3);
	float vein=1.0-smoothstep(0.008,0.063,abs(fract(stratum)-0.5));
	float through=0.522+0.493*mist-0.106*vein+0.066*cos(stratum*11.4);
	float roll=pow(2.0*abs(p.x),4.0);
	float wash=0.51*pow(2.0*abs(p.y),4.0)+0.28*roll;
	float highlight=exp(-pow(abs(p.x+0.123*p.y+0.073)*6.6,2.0));
	vec3 c=mix(vec3(0.33,0.319,0.304),pigment,through);
	ALBEDO=c*0.58+vec3(0.095*highlight)-roll*0.072;
	EMISSION=c*room_power*level*(0.37+0.726*through+wash);
	ROUGHNESS=0.297;
	METALLIC=0.09;
}
