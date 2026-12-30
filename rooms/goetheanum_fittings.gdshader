shader_type spatial;
render_mode cull_back;

#include "goetheanum_sky.gdshaderinc"

// The elm rostrum is built up in horizontal courses. The twelve carved
// seats retain the upright grain of their respective column timbers.
uniform sampler2D stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float chisel=0.54;
uniform float layers=0.0;
varying vec3 point;
varying vec3 direction;
varying vec3 across;
varying vec3 along;

void vertex(){
	hall_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-site;
	point=VERTEX;
	direction=NORMAL;
	across=mat3(MODELVIEW_MATRIX)*vec3(1.,0.,.584);
	along=mat3(MODELVIEW_MATRIX)*vec3(0.,1.,.265);
}

vec2 seed(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11137,.0973));
	v+=dot(v,v.yzx+19.19);
	return fract((v.xx+v.yz)*v.zy);
}

vec3 board(vec2 p,vec2 shift){
	return textureGrad(stock,p+shift,dFdx(p),dFdy(p)).rgb;
}

// Return height and both components of the local slope. Evaluate the
// slope in timber coordinates to keep fine cuts still as the camera moves.
vec3 marks(vec2 uv){
	vec2 cell=floor(uv), q=fract(uv);
	vec2 u=q*q*(3.-2.*q);
	vec2 du=6.*q*(1.-q);
	float a=seed(cell).x, b=seed(cell+vec2(1.,0.)).x;
	float c=seed(cell+vec2(0.,1.)).x, d=seed(cell+1.).x;
	float h=mix(mix(a,b,u.x),mix(c,d,u.x),u.y)-.5;
	vec2 gradient=du*vec2(mix(b-a,d-c,u.y),mix(c-a,d-b,u.x));
	float edge=h-.08;
	float lip=exp(-145.*edge*edge);
	return vec3(.77*h-.082*lip, (.77+23.78*edge*lip)*gradient);
}

void fragment(){
	vec3 w=pow(abs(direction),vec3(5.));
	w/=max(.001,w.x+w.y+w.z);
	float layer=point.y*10.496+.039;
	vec2 shift=seed(vec2(floor(layer),9.9))*layers;
	vec3 q=point*vec3(.782,.598,.741);
	vec3 timber=board(mix(q.zy,q.yz,layers),shift)*w.x + board(q.xz,vec2(0.))*w.y + board(mix(q.xy,q.yx,layers),shift)*w.z;
	vec3 dye=pow(clamp(COLOR.rgb,vec3(.03),vec3(1.)),vec3(2.10));
	float fade=1.-smoothstep(.138,.811,fwidth(layer));
	float band=abs(fract(layer)-.5);
	float shadow=1.-smoothstep(.0,max(.017,fwidth(layer)),.5-band);
	float tone=1.+(.258*(shift.x-.52)-.162*shadow)*layers*fade*(1.-w.y);
	vec2 chart=vec2(point.x+.584*point.z,point.y+.265*point.z);
	float yaw=3.7*chart.y+.87*chart.x;
	float sway=13.47*chart.y+4.18*chart.x;
	float lift=.327*chart.y+.152*sin(yaw)+.023*sin(sway);
	vec2 uv=vec2((chart.x+lift)*23.71,chart.y*7.64-chart.x*1.674);
	float near=(1.-smoothstep(.085,.724,length(fwidth(uv))))*(1.-.81*w.y);
	vec3 a=marks(uv);
	vec2 u=vec2(.824*uv.x+.183*uv.y,-.263*uv.x+1.133*uv.y);
	vec3 b=marks(u);
	float h=.772*a.x+.599*b.x;
	vec2 d=.772*a.yz+.599*vec2(.824*b.y-.263*b.z,.183*b.y+1.133*b.z);
	float toolmark=1.+.137*chisel*near*h;
	if (OUTPUT_IS_SRGB) {
		// Restore the baked tint on each timber under the OpenGL wash.
		// Only the elm rostrum has layers and its own three spotlights.
		vec3 curve=mix(vec3(.67,.64,.625),vec3(.62,.597,.556),layers);
		ALBEDO=timber*vec3(1.042,1.065,1.082)*pow(dye*tone*toolmark,curve);
	} else {
		ALBEDO=timber*dye*tone*toolmark;
	}
	vec3 irradiance=light_of_room(normalize(mat3(INV_VIEW_MATRIX)*NORMAL),.164,.76);
	ALBEDO*=OUTPUT_IS_SRGB?pow(irradiance,vec3(.512)):irradiance;
	ROUGHNESS=.58+.085*h*near;
	SPECULAR=.268;
	vec3 face=normalize(NORMAL);
	vec3 axis_u=23.71*(across+.327*along+.152*cos(yaw)*(3.7*along+.87*across)
			+.023*cos(sway)*(13.47*along+4.18*across));
	vec3 axis_v=7.64*along-1.674*across;
	vec3 gradient=d.x*axis_u+d.y*axis_v;
	NORMAL=normalize(face-.0026*(gradient-face*dot(face,gradient))*near*chisel);
}
