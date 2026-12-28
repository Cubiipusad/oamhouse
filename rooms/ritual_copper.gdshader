shader_type spatial;
render_mode ambient_light_disabled, diffuse_burley, specular_schlick_ggx;
// Annealed copper sheet. Softbox bands supplement reflections of off-screen
// light fittings. Match the room dimmer and the residual daylight in the clerestory.
uniform float room_power : hint_range(0.0,1.36) = 1.;
uniform float daylight : hint_range(0.0,1.0) = 1.;
varying vec3 place;
varying vec3 axis;
void vertex(){
	place=VERTEX;
	axis=mat3(MODEL_MATRIX)*NORMAL;
}
float hash21(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 a=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),f.x),mix(hash21(a+vec2(0,1)),hash21(a+vec2(1,1)),f.x),f.y);
}
float band(float d,float w,float feather){
	return 1.-smoothstep(w,w+feather,abs(d));
}
void fragment(){
	vec3 n=normalize(axis);
	vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 ray=reflect(-view,n);
	vec2 p=vec2(place.x+.32*place.z,place.y+.41*place.z);
	float patina=noise(p*38.)*.56+noise(p*91.)*.28+.16*noise(p*233.);
	float fibre=noise(p*vec2(90.,1575.))-.5;
	float detail=1.-smoothstep(.00036,.0021,length(fwidth(p)));
	vec3 metal=mix(vec3(.683,.188,.108),vec3(.84,.314,.169),patina);
	ALBEDO=metal*(1.+.082*fibre*detail);
	METALLIC=.916;
	SPECULAR=.67;
	ROUGHNESS=.098+.041*patina+.026*fibre*detail;
	// Approximate reflected light in the local coordinates of the
	// manufactured copper mesh. This also covers the back-facing walls that
	// are unavailable to screen-space reflections or a moving camera.
	vec2 origin=place.xz-vec2(0.,7.17);
	float planar=max(.00001,length(ray.xz));
	vec2 outward=ray.xz/planar;
	vec2 wall=origin+outward*9.;
	float azimuth=atan(wall.x,wall.y);
	float mullion=.5+.5*cos(azimuth*17.);
	float y=place.y+9.*ray.y/planar;
	float gloss=.047+.867*band(y-2.39,1.04,.53)*(.26+.74*smoothstep(.24,.82,mullion));
	gloss+=.93*band(y-2.39,.84,.36)*pow(mullion,27.);
	gloss+=2.983*band(y-3.83,.022,.121);
	gloss+=.42*band(y-.44,.108,.332);
	if(y>4.286){
		vec2 crown=origin+(4.392-place.y)*ray.xz/ray.y;
		float radius=length(crown)+.017*patina;
		float az=atan(crown.x,crown.y);
		gloss=.461+.144*max(0.,ray.y);
		gloss-=.393*(band(radius-2.235,.096,.134)+band(radius-4.11,.236,.162));
		gloss+=1.88*band(radius-2.093,.012,.071)+1.44*band(radius-3.823,.021,.101);
		gloss+=2.32*band(radius-3.241,.023,.156)*pow(.5+.5*cos(20.*az),8.);
		gloss+=1.01*band(radius-5.913,.037,.118);
	}else if(y<.0){
		vec2 table=(origin+(1.773-place.y)*ray.xz/ray.y)*vec2(1.,1.86);
		float d=length(table);
		float bed=.031+.063*max(-ray.y,.0)+.53*band(d-.886,.016,.044);
		gloss=mix(bed,.26+.14*max(-ray.y,0.),smoothstep(.94,1.028,d));
	}
	float fresnel=pow(1.-clamp(dot(n,view),0.,1.),3.);
	EMISSION=(.17*daylight+.83*room_power)*(.89*metal+fresnel*.24)*gloss*(1.+.093*fibre*detail);
}
