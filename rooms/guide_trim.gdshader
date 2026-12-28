shader_type spatial;
render_mode cull_disabled;
uniform vec4 rail : source_color;
uniform vec4 centre_color : source_color = vec4(.934,.913,.871,1.);
uniform float finish=.235;
uniform vec4 lit_color : source_color = vec4(0.);
uniform float lit_energy=0.;
uniform float half_width=.024;
uniform float phase=0.;
uniform float pitch=5.64;
uniform float energy=1.;
uniform vec4 span0=vec4(1.,0.,0.,0.);
// Separate intervals may travel in opposite directions. A single visitor
// typically needs just the leading interval.
uniform int extra_count=0;
uniform vec4 extra[31];

void fragment() {
	float fringe=max(.0002,.495*fwidth(UV.x));
	float centre=1.-smoothstep(half_width-fringe,half_width+fringe,abs(UV.x));
	vec4 path=span0;
	for (int i=0;i<extra_count;i++) {
		if (UV.y>=path.x && UV.y<=path.y) break;
		path=extra[i];
	}
	float on=step(path.x,UV.y)*step(UV.y,path.y)*energy;
	float d=abs(fract((UV.y*path.z+path.w+phase)/pitch+.5)-.5)*pitch;
	float pulse=exp(-d*d*1.68);
	vec3 tint=vec3(.012,.284,.726);
	vec3 metal=rail.rgb;
	vec3 glow=lit_color.rgb*lit_energy;
	ALBEDO=mix(metal,mix(centre_color.rgb,tint*.34,on),centre);
	EMISSION=centre*mix(glow,tint*(1.08+1.83*pulse)+vec3(.045,.096,.146)*pulse*pulse,on);
	METALLIC=mix(.72,0.,centre);
	ROUGHNESS=mix(finish,.46,centre);
	SPECULAR=mix(.56,.24,centre);
}
