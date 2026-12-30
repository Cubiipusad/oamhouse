shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shelter : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 anchor;
varying vec2 p;
varying vec2 chart;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz-anchor;
	chart=vec2((p.x+18.)/36.,(-p.y-11.5)/64.);
}

float random_board(vec2 index){
	vec3 a=fract(index.xyx*vec3(.11369,.10993,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}

void fragment(){
	vec2 plank=vec2(.144,3.7);
	vec2 uv=p/plank;
	uv.y+=random_board(vec2(floor(uv.x),3.));
	vec2 d=abs(fract(uv)-.5);
	vec2 w=fwidth(p);
	vec2 hair=vec2(.5)-d;
	vec2 edge=1.-smoothstep(vec2(.0002),max(w,vec2(.0014)),hair*plank);
	float mark=max(edge.x*min(1.,.002/max(.002,w.x)),edge.y*min(1.,.002/max(.002,w.y)));
	float shade=random_board(floor(uv));
	vec3 wood=textureGrad(grain,p*vec2(.95,.31)+vec2(shade,.75*shade),dFdx(p)*vec2(.95,.31),dFdy(p)*vec2(.95,.31)).rgb;
	// Soft indirect light around every foot follows the sawn rake. A hint
	// of reflected amber survives where the downlights cannot reach.
	float sky=texture(shelter,chart).r;
	vec3 reflectance=vec3(.97,.86,.772)+sky*vec3(.03,.14,.228);
	vec3 colour=vec3(.59,.444,.334)*(.935+.137*shade)*(1.-.36*mark)*sky*reflectance;
	ALBEDO=wood*(OUTPUT_IS_SRGB?pow(colour,vec3(.452,.49,.523)):colour);
	ROUGHNESS=.412+.095*shade+.06*wood.r+.203*mark;
	SPECULAR=.317*sky;
}
