shader_type spatial;
render_mode cull_disabled;

#include "goetheanum_sky.gdshaderinc"

uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 face;

void vertex(){
	hall_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-site;
	face=normalize(MODELVIEW_MATRIX[2].xyz);
}

void fragment(){
	// Keep the two faces of the cloth coherent through narrow folds.
	// A pleat can be narrower than one pixel when seen from the organ.
	vec3 nap=normalize(NORMAL);
	if (dot(nap,face)<0.) nap=-nap;
	float side=dot(face,VIEW)<0.?-1.:1.;
	NORMAL=normalize(nap+.24*face)*side;
	// UV stores the true fold phase and height. Evaluate its shadow here
	// instead of extrapolating dark vertex colours across grazing facets.
	float phase=UV.x;
	float t=phase/(18.*TAU);
	vec3 linen=texture(weave,vec2(t*14.1474,UV.y*1.45)).rgb;
	float y=UV.y;
	float tail=clamp((2.812-y)/4.132,0.,1.);
	float crest=sin(phase);
	float fold=.074*cos(phase)+.107*crest-.223*pow(max(0.,-crest),3.);
	float edge=(1.-smoothstep(.72,1.89,fwidth(phase)));
	float shade=clamp(1.-.646*smoothstep(9.04,12.28,y)-.12*tail-.084*smoothstep(.682,.957,t),.31,1.);
	float tint=(.872+(.019+fold)*edge)*shade;
	// The fold value is relative to the cloth in display space.
	if (OUTPUT_IS_SRGB) ALBEDO=linen*tint*vec3(1.05,1.033,1.042);
	else ALBEDO=linen*pow(tint,2.2)*vec3(1.509,1.504,1.578);
	vec3 irradiance=light_of_room(normalize(mat3(INV_VIEW_MATRIX)*NORMAL),.26,.61);
	ALBEDO*=OUTPUT_IS_SRGB?pow(irradiance,vec3(.512)):irradiance;
	ROUGHNESS=.871;
	SPECULAR=.19;
	BACKLIGHT=ALBEDO*.077;
}
