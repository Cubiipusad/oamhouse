shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float wattage=1.;
uniform vec3 colour=vec3(1.,.863,.623);
varying vec3 local;
varying float type_code;

void vertex(){
	local=VERTEX;
	type_code=COLOR.r;
}
void fragment(){
	float r=length(local.xy);
	float trim=step(.13,type_code)*(1.-step(.31,type_code));
	float glass=step(.73,type_code);
	float bronze=step(.38,type_code)*(1.-glass);
	float axis=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	float fresnel=pow(1.-axis,3.);
	float groove=.64+.36*cos(r*611.);
	vec3 base=mix(vec3(.037,.035,.032),vec3(.252,.228,.204),trim);
	base=mix(base,vec3(.451,.322,.179),bronze);
	base=mix(base,vec3(.097,.118,.136)*(.74+fresnel+.39*groove),glass);
	ALBEDO=base;
	METALLIC=.584-.24*glass;
	SPECULAR=.468;
	ROUGHNESS=.264-.145*glass;
	float near=1.-smoothstep(.14,.197,r);
	float lamp=glass*(.097+near*(.64+pow(axis,5.0)*6.161))*(.784+.326*groove);
	EMISSION=wattage*colour*(lamp*3.21+bronze*.076+fresnel*.019);
}
