shader_type spatial;
uniform sampler2D study : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// Soft variation in the absorbency of the dome ground, independent of
// distance or time. The projected paintings are original colour studies.
float stain(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec4 k=dot(i,vec2(73.2,451.53))+vec4(0,73.2,451.53,524.73);
	vec4 n=fract(12442.13*sin(k));
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y)-.5;
}

void fragment() {
	vec2 p=UV;
	float smear=stain(p*18.0)+stain(p*58.0)*.42+stain(p*157.0)*.21;
	float marks=stain(vec2(p.x-1.5*p.y,p.x+p.y)*vec2(96.,515.));
	p+=vec2(smear,-.63*smear+stain(p*37.0))*.007;
	vec3 colour=texture(study,p).rgb;
	float value=(colour.r+colour.g+colour.b)/3.0;
	vec3 paint=max(mix(vec3(value),colour,1.14),vec3(.013));
	float margin=length(p-.5);
	paint*=.94+smear*.18+.043*marks+.04*stain(p*481.);
	paint*=1.02-.33*smoothstep(.443,.5,margin);
	ALBEDO=paint*.61;
	EMISSION=paint*.69;
	ROUGHNESS=.94;
	SPECULAR=.08;
}
