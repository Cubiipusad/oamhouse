shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D engraving : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell;
uniform vec3 pigment : source_color;
uniform float light_level;
uniform float clearance;
varying vec3 sight;
varying vec3 right;
varying vec3 up;

void vertex(){
	mat3 surface = mat3(MODELVIEW_MATRIX);
	sight = transpose(surface)*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	right = surface[0];
	up = surface[1];
}

// Each print controls the effective remaining thickness of a single
// coloured slab. The deepest strokes let through progressively more of
// the sky. Slight density changes stay registered in the body of the glass.
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec4 k = dot(i,vec2(125.31,213.22)) + vec4(0,125.31,213.22,338.53);
	vec4 n = fract(11213.128*sin(k));
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}

void fragment() {
	vec2 q = (cell+UV)/3.;
	float body = textureLod(engraving,q,3.29).r;
	float index = cell.y*3.+cell.x;
	bool west = index<.5;
	bool greens = index>0.5 && index<2.5;
	bool peach = index>6.5;
	float centre = 1.-abs(COLOR.b*2.-1.);
	// A refracted ray traverses the surviving depth of the 15 mm sheet.
	// The local source scale is measured in print fields per metre.
	vec2 scale = west ? vec2(.147,-.19) : vec2(.281-.027*centre,-.225);
	if (greens) scale.y -= .099*centre;
	vec3 direction = refract(-normalize(sight),vec3(0.,0.,1.),.66);
	q+= .015*(1.-.739*body)*direction.xy*scale/(-3.*direction.z);
	float tone = texture(engraving,q,-.323).r;
	float wash = textureLod(engraving,q,5.3).r;
	float variation = .095*cloud(9.14*UV+cell)+.043*cloud(UV*vec2(39.,64.)+cell);
	float crosslight = dot(normalize(VIEW),NORMAL);
	float taper = smoothstep(0.,.115,min(COLOR.r,1.-COLOR.r))
		*smoothstep(0.,.046,min(COLOR.g,1.-COLOR.g));
	float vignette = (.729+.269*taper)*(.91+.093*COLOR.g);
	// Preserve crosshatching in light as well as dark portions of the print.
	float grind = clamp(tone+.243*(tone-body)+.103*(body-wash),.0,1.);
	float variation_scale = 1.065-variation+.092*(1.-clamp(crosslight,0.,1.));
	if (west) grind=clamp(grind-.458*max(0.,wash-grind),.0,1.);
	float thickness = mix(west || peach ? 1.429 : 1.208,clearance,pow(grind,1.273))*variation_scale;
	// Compare thickness in linear light on both desktop renderers.
	vec3 density = OUTPUT_IS_SRGB ? pow(pigment,vec3(2.2)) : pigment;
	vec3 spectrum = pow(max(density,vec3(.003)),vec3(thickness));
	vec3 sky_colour = vec3(.978,.956,1.);
	if (greens) sky_colour = vec3(1.296,1.028,.593);
	if (west || peach) sky_colour = vec3(1.219,.877,.556);
	float lamp = (.68+.351*grind+.107*wash)*(.75+.273*cloud(3.2*UV+cell));
	if (west || peach) lamp *= 1.103-.184*COLOR.g;
	if (greens) lamp *= .943+.121*COLOR.g;
	// The finest deep cuts catch direct light. The broad flats let through
	// a softer diffuse light and retain the colour of the glass.
	float crest = max(0.,.46*grind+.54*body-wash)*smoothstep(.37,.923,grind);
	float cut = crest*crest*(west ? 1.96 : .573);
	float halo = .013+.053*wash*wash;
	vec3 scatter = mix(density,vec3(1.),.59);
	vec3 transmitted = (spectrum*lamp+halo*scatter+cut*mix(scatter,vec3(1.),.741))*vignette*sky_colour*light_level;
	EMISSION = OUTPUT_IS_SRGB ? pow(transmitted,vec3(1./2.2)) : transmitted;
	// The broad untouched areas reflect timber. The worked grooves are
	// rougher. Sample the same mip chain so distant cuts never glitter.
	vec2 texel = 2./vec2(textureSize(engraving,0));
	vec2 slope = vec2(texture(engraving,q+vec2(texel.x,0.),.48).r-texture(engraving,q-vec2(texel.x,0.),.48).r,
		texture(engraving,q-vec2(0.,texel.y),.48).r-texture(engraving,q+vec2(0.,texel.y),.48).r);
	NORMAL = normalize(NORMAL+.226*(right*slope.x+up*slope.y));
	ALBEDO = vec3(.009);
	SPECULAR = .253-.095*body;
	ROUGHNESS = .236+.367*body;
}
