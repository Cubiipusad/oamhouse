shader_type spatial;

#include "goetheanum_sky.gdshaderinc"

// One run of timber can be inspected straight on, from a flank, or
// upwards from a column foot. UV stores true run and radial distance in
// metres. Height is independent of the cut and of the stepped silhouette.
uniform sampler2D stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D reflected : filter_linear_mipmap, hint_default_white, repeat_disable;
varying vec3 timber;
varying vec2 niche;

void vertex() {
	hall_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-site;
	timber=vec3(UV.x,VERTEX.y,UV.y);
	niche=(VERTEX.xy+vec2(4.75,.125))/vec2(9.5,14.25);
}

vec2 dice(vec2 q) {
	vec3 p=fract(q.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.xx+p.yz)*p.zy);
}

float grain_variation(vec2 q){
	vec2 c=floor(q),t=fract(q);
	t=t*t*(3.-2.*t);
	return mix(mix(dice(c).x,dice(c+vec2(1.,0.)).x,t.x),
			   mix(dice(c+vec2(0.,1.)).x,dice(c+vec2(1.)).x,t.x),t.y);
}

// Drag marks from overlapping broad gouges. Break the regular spacing
// along the lip and keep the small return where the cutter changes angle.
float adze(vec2 q) {
	float angle=grain_variation(q*vec2(.777,.942));
	float edge=grain_variation(q+angle)-.41;
	float lip=exp(-146.*edge*edge);
	return .183+edge*.719+angle*.102-.113*lip;
}

vec3 grain(vec2 p,vec2 drift) {
	return textureGrad(stock,p+drift,dFdx(p),dFdy(p)).rgb;
}

void fragment() {
	vec3 p=timber;
	vec3 w=pow(abs(normalize(cross(dFdx(p),dFdy(p))+vec3(1.e-13))),vec3(4.));
	w/=max(.0001,w.x+w.y+w.z);
	float bed=p.y*11.284+.137;
	float d=fwidth(bed);
	float show=1.-smoothstep(.094,.73,d);
	vec2 cut=dice(vec2(floor(bed),2.722));
	float rim=1.-smoothstep(.002,.018+min(.517,.86*d),.5-abs(fract(bed)-.5));
	float lamination=1.+show*(1.-w.y)*(.241*(cut.x-.5)-.212*rim);
	float weave=.018*sin(2.208*p.x+.833*p.z)+.005*cos(3.557*p.x-1.562*p.z);
	vec3 back=grain(vec2(.693*p.y+weave,.362*p.x),cut);
	vec3 side=grain(vec2(.702*p.y+.26*weave,.49*p.z),cut.yx);
	vec3 under=grain(vec2(.632*p.z+.577*weave,.377*p.x),vec2(0.));
	vec3 boards=w.z*back+w.y*under+w.x*side;
	float longitudinal=p.x+.244*p.z, transverse=p.y+.37*p.z;
	vec2 scratch=vec2(longitudinal,transverse);
	float roll=grain_variation(scratch*2.11)-.5;
	float runout=grain_variation(scratch*vec2(2.59,3.87)+13.29)-.5;
	vec2 q=vec2(22.83*longitudinal+9.46*transverse,
				7.455*transverse-1.651*longitudinal)+vec2(4.718*roll,2.77*runout);
	float visible=1.-smoothstep(.115,.752,length(fwidth(q)));
	float mark=adze(q)+.101*roll-.227*runout;
	vec3 dye=pow(clamp(COLOR.rgb,vec3(.033),vec3(1.)),vec3(2.13));
	// The concave wall receives the penumbra of the carved group.
	// The study can isolate a figure by hiding the complete group on layer 16.
	float bounce=(CAMERA_VISIBLE_LAYERS & (1u << 15u))!=0u ? texture(reflected,niche).r : 1.0;
	// In Compatibility the stock is already in display space. Convert only
	// the applied stain, preserving the recesses under the rolled lips.
	float cut_depth=1.+visible*.117*(mark-.236);
	if (OUTPUT_IS_SRGB) {
		vec3 finish=pow(dye*lamination*cut_depth*bounce,vec3(.625));
		ALBEDO=boards*vec3(1.122,1.157,1.205)*finish;
	} else {
		ALBEDO=boards*dye*lamination*cut_depth*bounce;
	}
	vec3 irradiance=light_of_room(normalize(mat3(INV_VIEW_MATRIX)*NORMAL),.22,.667);
	ALBEDO*=OUTPUT_IS_SRGB?pow(irradiance,vec3(.512)):irradiance;
	ROUGHNESS=.531+visible*.081*(mark-.231);
	SPECULAR=.275*bounce;
	vec3 n=normalize(NORMAL);
	vec3 a=dFdx(VERTEX), b=dFdy(VERTEX);
	vec3 sy=cross(b,n), sx=cross(n,a);
	float det=dot(a,sy);
	vec3 g=(sy*dFdx(mark)+sx*dFdy(mark))*sign(det)/max(abs(det),.00000001);
	NORMAL=normalize(n-.00141*visible*g);
}
