shader_type spatial;
varying vec2 basin;
void vertex() {
	basin=VERTEX.xz*2.179;
}
void fragment() {
	vec2 p=basin;
	float t=mod(TIME, 240.0);
	float r=max(length(p),.0001);
	float theta=atan(p.y+.00001,p.x+.00001);
	float phase=mod(theta, .523598776)-.261799388;
	vec2 splash=p-.416*vec2(cos(theta-phase),sin(theta-phase));
	float d=length(splash);
	float rim=smoothstep(1.9,2.163,r);
	float ripple=sin(69.0*d-9.3*t + .33*sin(3.0*t+74.0*p.y))*exp(-6.1*d);
	float wave=sin(27.*r-3.6*t+.51*sin(5.*theta+.9*t));
	vec2 drift=vec2(sin(p.x*27.+1.33*sin(p.y*12.-t*1.7)+t*3.1),sin(p.y*19.+.826*sin(p.x*33.+t)));
	vec2 tilt=drift*.038+p/r*.031*wave+ripple*.26*splash/max(.001,d);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(tilt.x,0.,tilt.y,0.)).xyz);
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.35);
	vec3 body=mix(vec3(.029,.136,.136),vec3(.236,.524,.512),clamp(.24+grazing+.18*wave+.1*drift.x,.0,1.));
	float foam=exp(-22.*d)*(.96+.44*sin(29.*t+37.*p.x+103.*p.y));
	ALBEDO=body+vec3(.16,.22,.218)*ripple+foam;
	EMISSION=vec3(.241,.632,.606)*(.067+.08*wave+.126*rim)+vec3(.69,.838,.806)*foam;
	ROUGHNESS=.112+foam*.2;
	SPECULAR=.79;
	METALLIC=.35;
}
