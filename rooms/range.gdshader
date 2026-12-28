shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled;
uniform float sun=1.;
varying vec3 wood;
void vertex() {
	wood = VERTEX;
}
float field(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(field(i),field(i+vec2(1,0)),f.x),mix(field(i+vec2(0,1)),field(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 p=wood.xz+vec2(wood.y*.11,wood.y*.58);
	float sunlit=.41+.59*max(dot(normalize(cross(dFdy(wood),dFdx(wood))),normalize(vec3(.73,.57,-.48))),0.);
	float moss=.36*noise(p*.39)+.22*noise(p*1.72)+.14*noise(p*4.71)+.28*COLOR.g;
	vec3 brush=mix(vec3(.042,.119,.106),vec3(.236,.306,.113),smoothstep(.262,.783,moss))*sunlit;
	float depth=clamp(COLOR.r*.926+.1+(1.-smoothstep(.0,36.,wood.y))*.192,0.,1.);
	vec3 air=mix(vec3(.142,.248,.272),vec3(.496,.608,.679),depth);
	vec3 day=mix(brush,air,.07+.68*depth);
	vec3 dusk=mix(vec3(.002,.006,.009),vec3(.022,.048,.073),depth);
	ALBEDO=mix(dusk,day,sun);
}
