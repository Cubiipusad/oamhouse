shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "goetheanum_sky.gdshaderinc"

uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(.92,.80,.62,1.);
uniform float variance = 1.;
uniform float seed = .43;
uniform bool dressed = false;
varying vec3 local;
varying vec3 face;

void vertex() {
	hall_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-site;
	local = VERTEX;
	face = NORMAL;
}

float h2(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float knot(vec2 p) {
	vec2 a = floor(p);
	vec2 f = fract(p);
	f *= f*(3.-2.*f);
	return mix(mix(h2(a),h2(a+vec2(1.,0.)),f.x),
		mix(h2(a+vec2(0.,1.)),h2(a+vec2(1.)),f.x), f.y);
}

void fragment() {
	// The upright staves stay parallel through the head and the plinth.
	// The grain bends with the growth rings, never with the carving.
	vec3 q = local+vec3(seed,seed*.379,seed*.81);
	float y = dressed ? q.y : q.y*2.35;
	vec2 r = vec2(q.x,q.z)*1.38;
	float drift = .024*knot(vec2(dot(r,vec2(2.22,1.4)),y*.92))+.007*sin(y*2.4+4.8*r.y);
	float phase = length(vec2(r.x+.886+drift,r.y-.163+.37*drift))*391.;
	vec3 w = pow(abs(face),vec3(5.));
	w /= max(.0001, w.x+w.y+w.z);
	vec3 base = w.z*texture(timber, vec2(r.x+drift,.24*y)).rgb
		+w.x*texture(timber,vec2(r.y+drift,.248*y)).rgb
		+w.y*texture(timber,r*.52).rgb;
	float ray = cos(phase+.72*cos(phase*.27));
	float falloff = 1.-smoothstep(.88,3.,fwidth(phase));
	vec2 boards = local.xz + vec2(.014,.13);
	float run = (dressed ? 7.66 : 6.15) * (boards.x+boards.y*.291);
	float fw = clamp(fwidth(run),.002,.45);
	float seam = 1.-smoothstep(.004,.013+fw,min(fract(run),1.-fract(run)));
	float board = h2(vec2(floor(run),seed))-.5;
	float edge = (.149*seam-.155*board)*(1.-smoothstep(.064,.481,fw));
	float cut = dressed ? .045 : COLOR.a;
	vec2 p = vec2(21.*r.x+12.96*r.y,38.*y+9.3*r.y);
	float note = .72*knot(.158*p)+.28*knot(.082*p+vec2(2.,1.));
	float plane = atan(normalize(face+.00001).y,face.z+.00001);
	vec2 d = vec2(cos(plane*.28),sin(plane*.28));
	vec2 f = vec2(dot(p,d), dot(p,vec2(-d.y,d.x))) + vec2(2.74*note,1.38*note);
	float skip = 1.-smoothstep(.32,1.17,length(fwidth(f)));
	float facets = knot(f * vec2(.333,1.34))+.233*knot(f*vec2(.99,1.811))-.6165;
	float relief = cut*skip;
	float grain = (1.-edge+.047*ray*falloff+.164*(note-.5))*variance;
	vec3 dye = pow(clamp(COLOR.rgb,vec3(.04),vec3(1.)),vec3(2.14));
	vec3 stain=dye*max(.41,grain+relief*.138*facets);
	ALBEDO=base*tint.rgb*(OUTPUT_IS_SRGB?pow(stain,vec3(1./2.2))*mix(vec3(.936,.921,.913),vec3(1.),cut):stain);
	vec3 slope = vec3(dFdx(facets), dFdy(facets),0.);
	NORMAL=normalize(NORMAL+.242*relief*slope);
	vec3 irradiance=light_of_room(normalize(mat3(INV_VIEW_MATRIX)*NORMAL),.238,.843);
	ALBEDO*=OUTPUT_IS_SRGB?pow(irradiance,vec3(.512)):irradiance;
	ROUGHNESS=clamp(.461+.124*cut+.125*facets,.31,.726);
	SPECULAR=.303;
}
