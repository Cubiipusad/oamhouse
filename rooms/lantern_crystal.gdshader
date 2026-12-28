shader_type spatial;
render_mode cull_disabled;
varying float level;
void vertex() {
	level=VERTEX.y+.5;
	VERTEX.xz*=.702+.298*level+.085*smoothstep(.54,.75,level)-.079*smoothstep(.75,.91,level);
}
void fragment() {
	// Keep glints finite at the silhouette of the thin, double-sided glass.
	float falloff=1.-min(abs(dot(NORMAL,VIEW)),1.);
	float edge=falloff*falloff*falloff;
	float rim=smoothstep(.971,.991,level)+1.-smoothstep(.012,.055,level);
	float bar=pow(min(abs(dot(NORMAL,normalize(vec3(.73,.04,.55)))),1.),38.);
	float stem=pow(min(abs(dot(NORMAL,normalize(vec3(-.52,.1,.78)))),1.),95.);
	float light=.39*bar+.53*stem+.57*edge+.61*rim;
	ALBEDO=vec3(.75,.864,.872);
	ROUGHNESS=.29;
	SPECULAR=.14;
	EMISSION=vec3(.68,.868,.944)*light*.63;
	ALPHA=clamp(.044+light*.69,.06,.88);
}
