shader_type spatial;
render_mode unshaded;
// Registered land, boundary and coastal masks from the existing House atlas.
// A rotating graticule, cut coastline and shallow edge glow read at room scale.
uniform sampler2D districts : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 sphere;
void vertex(){
	sphere=normalize(VERTEX);
}
float paper_grid(vec2 uv){
	vec2 f=fract(uv+.5)-.5;
	vec2 d=abs(f)/max(vec2(.0001),fwidth(uv));
	return 1.-smoothstep(.18,.94,min(d.x,d.y));
}
void fragment(){
	vec3 n=normalize(sphere);
	float centre=atan(n.x,n.z)/6.2831853;
	float latitude=asin(clamp(n.y,-1.,1.))/3.14159265;
	vec2 uv=vec2(.511+centre+.0076*TIME,.5-latitude);
	vec3 survey=texture(districts,uv).rgb;
	float grid=paper_grid(uv*vec2(24.,12.));
	float fine=paper_grid(uv*vec2(72.,36.));
	// Near the lens axis interpolated normals can exceed unit length
	// by a few ulps. A negative base in pow() blooms across the sphere.
	float edge=pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.8);
	float incidence=clamp(.72+.314*dot(n,normalize(vec3(.43,.56,.73))),.0,1.);
	vec3 deep=vec3(.009,.046,.078);
	vec3 sea=vec3(.03,.137,.204);
	vec3 land=vec3(.221,.591,.52);
	vec3 body=mix(mix(deep,sea,.5+n.y*.5),land,survey.r);
	body+=vec3(.077,.19,.216)*(grid*.64+fine*.201);
	body+=vec3(.53,.46,.17)*survey.b;
	body-=vec3(.069,.139,.157)*survey.g;
	ALBEDO=body*incidence+vec3(.143,.447,.568)*edge;
}
