shader_type spatial;
render_mode cull_back, unshaded;

uniform sampler2D engraving : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cell;
uniform vec3 pigment : source_color;

// The tonal drawing comes from the depth of grinding in a single slab of
// coloured glass. Keep the warm transmitted light full strength at night.
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec4 k = dot(i,vec2(125.31,213.22)) + vec4(0,125.31,213.22,338.53);
	vec4 n = fract(11213.128*sin(k));
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}

void fragment() {
	// Keep the fine engraved hatching registered to the source. The low
	// frequency bloom is added to the transmitted light alone.
	vec2 q = (cell+UV)/3.0;
	float print_tone=texture(engraving,q,-.38).r;
	float glow=textureLod(engraving,q,4.0).r;
	float depth=clamp(.96*print_tone+.04*glow,0.,1.);
	float light=.89+.11*cloud(UV*vec2(9.,15.))+.047*cloud(UV*vec2(43.,78.));
	float edge=1.04-.53*dot(UV-.5,UV-.5);
	vec3 cut=mix(vec3(1.51,1.38,1.27),pigment,0.42);
	vec3 thick=pigment*(.29+.28*glow);
	vec3 thin=pigment*1.75+cut*.635;
	ALBEDO=(mix(thick,thin,pow(depth,1.74)) + pigment*depth*.59)*light*edge;
}
