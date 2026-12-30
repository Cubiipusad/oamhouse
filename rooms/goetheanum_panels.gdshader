shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shelter : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 anchor;
varying vec3 q;

#include "goetheanum_sky.gdshaderinc"

// A single board field on each polygonal run keeps the joints continuous
// across pieces beside a reveal. The backing at the organ is outside it.
void vertex() {
	hall_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-site;
	q=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	q.xz-=anchor;
}

float scallop(float board) {
	return fract(sin(mod(board,811.)*34.168+2.047)*1339.532);
}

void fragment() {
	bool east=q.z < -54.6303;
	vec2 axis=q.xz+vec2(0.,east?61.5:40.5);
	float radius=east?11.32:16.75;
	float angle=atan(axis.x,axis.y+.000001);
	float arc=angle*radius;
	// Work on derivatives before wrapping the angles at the centre of
	// the eastern niche, where the inward-facing bottom is in deep shade.
	vec2 coord=vec2(angle/TAU+.5,(14.8-q.y)/36.+(east?.5:0.));
	bool receiver=length(axis)>radius-.97 && q.y<14.79;
	float depth=texture(shelter,coord).r;
	float sky=receiver?depth:1.;
	float board=arc/.274;
	float id=floor(board);
	float tilt=.23+.044*scallop(id+.51);
	vec2 uv=vec2(.86*arc,-tilt*q.y);
	vec2 t=vec2(scallop(id),scallop(id+6.17));
	vec2 dx=vec2(.86*dFdx(arc),-tilt*dFdx(q.y));
	vec2 dy=vec2(.86*dFdy(arc),-tilt*dFdy(q.y));
	vec3 veneer=textureGrad(timber,uv+t,dx,dy).rgb;
	float near_cut=min(fract(board),1.-fract(board));
	float wide=fwidth(arc)/.274+.00001;
	float shaving=(1.-smoothstep(.001,.002+wide,near_cut))*min(.156,.0037/wide);
	float tint=.967+.066*t.y-shaving;
	vec3 colour=vec3(.636,.444,.293)*sky*tint*mix(vec3(.992,.869,.787),vec3(1.),sky);
	ALBEDO=veneer*(OUTPUT_IS_SRGB?pow(colour,vec3(1./2.2)):colour);
	vec3 irradiance=light_of_room(normalize(mat3(INV_VIEW_MATRIX)*NORMAL),.238,.39);
	ALBEDO*=OUTPUT_IS_SRGB?pow(irradiance,vec3(.512)):irradiance;
	ROUGHNESS=.469+.124*t.x;
	SPECULAR=.282*sky;
}
