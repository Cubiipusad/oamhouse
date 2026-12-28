shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float room_power=1.;
uniform float daylight=1.;

// Grazing light inside the two hidden diffuser rails. Ambient and fixture
// controls move together. The flutes and their normals are physical geometry.
void fragment(){
	float approach=pow(abs(UV.y*2.-1.),4.);
	float rib=smoothstep(.24,.86,abs(NORMAL.x));
	vec3 ivory=mix(vec3(.594,.514,.403),vec3(.881,.828,.761),.23+.637*(1.-UV.y));
	ALBEDO=ivory*mix(1.,.84,rib);
	EMISSION=(vec3(.084,.068,.047)+vec3(1.,.841,.558)*(.578*approach+.376*approach*approach))*(1.-.251*rib)*room_power*(.842+.158*daylight);
	METALLIC=.101;
	ROUGHNESS=.419;
	SPECULAR=.26;
}
