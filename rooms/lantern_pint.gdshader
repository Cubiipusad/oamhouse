shader_type spatial;

uniform vec3 tint : source_color = vec3(0.84,0.44,0.12);
uniform float fill = 0.0;
uniform float froth = 0.08;
uniform float flow = 0.0;
uniform bool jet = false;
varying vec3 glass;

float grain(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1249,.1343,.1377));
	q+=dot(q,q.yzx+31.37);
	return fract((q.x+q.y)*q.z);
}

void vertex() {
	float t=VERTEX.y+.5;
	if (jet) {
		// Job of the valve is independent of the volume already poured.
		VERTEX.xz*=flow*(.59+.43*t+.025*sin(t*17.0+TIME*12.0));
		VERTEX.y=.5-(1.-t)*(1.-fill*.665);
		glass=vec3(VERTEX.x,t,VERTEX.z);
	} else {
		float u=t*fill;
		VERTEX.xz*=.673+.32*u+.093*smoothstep(.54,.75,u)-.086*smoothstep(.75,.91,u);
		glass=vec3(VERTEX.x,u,VERTEX.z);
		float ripple=sin(21.*length(glass.xz)-TIME*13.)*.006*flow;
		VERTEX.y=u-.5+t*ripple;
	}
}

void fragment() {
	float facing=min(abs(dot(NORMAL,VIEW)),1.);
	float edge=(1.-facing)*(1.-facing);
	float lift=.7+.3*glass.y;
	vec3 tone=tint*lift;
	if (jet) {
		float glint=sin(glass.y*29.+TIME*25.)*.5+.5;
		ALBEDO=tone*(1.25+.29*glint+edge);
		EMISSION=ALBEDO*.24;
		ROUGHNESS=.133;
	} else {
		vec2 point=glass.xz*17.4+glass.y*vec2(15.,23.);
		float tiny=grain(floor(point*3.));
		float foam=1.-smoothstep(froth-.012,froth+.012,fill-glass.y+tiny*.01);
		vec2 cells=vec2(UV.x*51.,glass.y*36.-TIME*2.3);
		float sparkle=step(.89,grain(floor(cells)))*(1.-smoothstep(.025,.12,length(fract(cells)-.5)));
		vec3 ivory=vec3(.99,.885,.675)*(.85+.15*tiny);
		vec3 clear=tone*(.54+.63*facing+edge*.55)+.105*sparkle;
		ALBEDO=mix(clear,ivory,foam);
		EMISSION=mix(tone*(.068+.094*edge),ivory*.044,foam);
		ROUGHNESS=mix(.186,.69,foam);
	}
	SPECULAR=.47;
}
