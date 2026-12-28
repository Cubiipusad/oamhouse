shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Soft penumbra on the floor below the chassis. A tighter footprint joins
// the wheel to the floor, while a broad subtle shadow marks a hovering body.
uniform bool rolling = false;
uniform bool walking = false;
void fragment() {
	vec2 xy=(UV-.5)*2.;
	float r=dot(xy,xy);
	float outside=1.-smoothstep(.5,1.,r);
	float cloud=exp(-3.7*r)*outside;
	float tyre=exp(-15.*xy.x*xy.x-31.*xy.y*xy.y);
	ALBEDO=vec3(.051,.035,.024);
	ALPHA=rolling ? .46*cloud+.37*tyre : .35*cloud;
	if(walking){
		vec2 boot=vec2(abs(xy.x)-.163,xy.y+.06);
		ALPHA=.29*cloud+.55*exp(-138.*boot.x*boot.x-36.*boot.y*boot.y);
	}
}
