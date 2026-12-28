shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Annealed copper sheet. Narrow reflected bands stand in for the unseen
// underside of the circular luminaires when the top of a facet leaves the view.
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
void fragment(){
	vec3 n=normalize(axis);
	vec3 view=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 refl=reflect(-view,n);
	vec2 p=vec2(place.x+.32*place.z,place.y+.41*place.z);
	float patina=noise(p*26.)*.54+noise(p*66.)*.28+.18*noise(p*155.);
	float fibre=noise(p*vec2(44.,1720.))-.5;
	float polish=1.-smoothstep(.00036,.003,length(fwidth(p)));
	vec3 metal=mix(vec3(.56,.117,.050),vec3(.982,.427,.176),patina);
	ALBEDO=metal*(1.+.136*fibre*polish);
	METALLIC=.85;
	SPECULAR=.73;
	ROUGHNESS=.206+.086*patina+.041*fibre*polish;
	float bounce=pow(max(.0,refl.y),.74);
	float crown=1.-smoothstep(.0,.067,abs(refl.y-.615));
	float rim=1.-smoothstep(.003,.022,abs(refl.y-.457));
	float jamb=pow(.5+.5*cos(atan(refl.x,refl.z)*10.),13.)*(1.-smoothstep(.12,.52,abs(refl.y)));
	vec3 reflected=vec3(1.,.95,.82)*(.026+.079*bounce+.32*crown+.19*rim+.20*jamb);
	EMISSION=reflected*metal;
}
