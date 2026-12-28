shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// UV contains the finish code and roughness or radiant strength. UV2 stays
// with the rigid segments when the iris, leaves or brushed metal rotate.
uniform float active : hint_range(0.,1.) = 0.;
float fleck(vec2 q) {
	vec3 p=fract(vec3(q.xyx)*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	vec3 dye=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float f=UV.x;
	float facing=clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	ALBEDO=dye;
	SPECULAR=.416;
	if(f<1.5){
		METALLIC=f;
		ROUGHNESS=UV.y;
		RIM=.163*(1.-f);
		RIM_TINT=.83;
		EMISSION=dye*(.026+.022*f);
	}else if(f<2.5){
		ROUGHNESS=.28;
		METALLIC=.045;
		EMISSION=dye*UV.y*(1.+active*.48);
	}else if(f<3.5){
		// Smoked optical glass. A soft upper bounce and edge glint read
		// through the deep recess even in rooms with no reflection probe.
		float fresnel=pow(1.-facing,3.);
		float upper=smoothstep(.12,.91,NORMAL.y);
		float strip=smoothstep(.656,.695,NORMAL.y)*(.98-smoothstep(.712,.776,NORMAL.y));
		float softbox=exp(-pow(abs(NORMAL.x-.34)*5.,2.)-pow(abs(NORMAL.y-.61)*9.,2.));
		ROUGHNESS=UV.y;
		METALLIC=.23;
		SPECULAR=.33;
		EMISSION=vec3(.598,.826,.914)*(.11*fresnel+.043*upper+.089*strip+.116*softbox)+dye*.045;
	}else if(f<4.5){
		float grain=fleck(floor(UV2*7.2));
		float pile=fleck(floor(UV2*vec2(3.1,5.6)));
		ALBEDO=dye*(.85+.16*grain+.148*pile);
		ROUGHNESS=UV.y;
		RIM=.692;
		RIM_TINT=.835;
		SPECULAR=.17;
		EMISSION=dye*.068;
	}else{
		float brushing=fleck(floor(UV2*vec2(.136,14.)));
		ALBEDO=dye*(.937+.107*brushing);
		METALLIC=.685;
		ROUGHNESS=UV.y+.084*(brushing-.5);
		EMISSION=dye*.077;
	}
}
