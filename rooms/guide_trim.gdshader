shader_type spatial;
render_mode cull_disabled;
#include "res://rooms/guide_lens.gdshaderinc"
uniform vec4 rail : source_color;
uniform vec4 centre_color : source_color = vec4(.934,.913,.871,1.);
uniform float finish=.235;
uniform vec4 lit_color : source_color = vec4(0.);
uniform float lit_energy=0.;
uniform float half_width=.024;
uniform float clock=0.;
uniform vec2 cue0=vec2(0.);
uniform int owned=0;
uniform vec4 span0=vec4(1.,0.,0.,0.);
// Separate intervals may travel in opposite directions. A single visitor
// typically needs just the leading interval.
uniform int extra_count=0;
uniform vec4 extra[31];
uniform vec2 cues[31];

void fragment() {
	float fringe=max(.0002,.495*fwidth(UV.x));
	float centre=1.-smoothstep(half_width-fringe,half_width+fringe,abs(UV.x));
	vec4 path=span0;
	vec2 cue=cue0;
	int section=0;
	for (int i=0;i<extra_count;i++) {
		if (UV.y>=path.x && UV.y<=path.y) break;
		path=extra[i];
		cue=cues[i];
		section=i+1;
	}
	float remaining=UV.y*path.z+path.w;
	// The light opens along the inlay. Independent starts let a new route
	// wake up without extinguishing another visitor's active section.
	float delay=clamp((cue.x-remaining)*.035,0.,.89);
	float fade=smoothstep(0.,.68,clock-cue.y-delay);
	float on=step(path.x,UV.y)*step(UV.y,path.y)*fade*(section<owned ? wake(remaining) : 1.);
	vec3 glow=lit_color.rgb*lit_energy;
	ALBEDO=mix(rail.rgb,mix(centre_color.rgb,vec3(.004,.024,.063),on),centre);
	EMISSION=centre*mix(glow,diffuser(remaining,UV.x/half_width),on);
	METALLIC=mix(.72,0.,centre);
	ROUGHNESS=mix(finish,mix(.46,.27,on),centre);
	SPECULAR=mix(.56,mix(.24,.155,on),centre);
}
