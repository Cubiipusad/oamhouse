// A hemisphere of reflected light under the two painted roofs.
// Each slice stores the zeroth and three first moments of the direction
// dependent shelter. The two closest heights give a continuous 3D lookup.
// The chart fits older desktops without relying on a 3D texture format.
uniform sampler2D sky_room : filter_linear, repeat_disable;
uniform vec3 site;
varying vec3 hall_point;

vec4 volume_slice(float i, vec2 plane) {
	vec2 tile=vec2(mod(i,10.),floor(i*.1+.002));
	return texture(sky_room,(tile+plane)*.1);
}

// n is the original normal in the station frame. The offset selects the
// hemisphere that receives the light even on a thin or double-sided lip.
vec3 light_of_room(vec3 n,float lift,float amount) {
	vec3 room_xyz=(hall_point+n*lift+vec3(18.,3.,75.))*5.;
	vec2 span=vec2(180.,315.);
	vec2 plane=clamp(room_xyz.xz,vec2(.5),span-.5)/span;
	float y=clamp(room_xyz.y-.5,0.,98.999);
	float i=floor(y);
	vec4 j=mix(volume_slice(i,plane),volume_slice(i+1.,plane),y-i);
	vec3 direction=(j.rgb-vec3(128./255.))/1.88;
	float cover=clamp(j.a+2.04*dot(n,direction),.0,.86);
	float local_shade=clamp(cover-.074,.0,.78);
	float underside=clamp(.464-n.y*1.18,0.,1.);
	float reach=smoothstep(10.,11.3,abs(hall_point.x))*(1.-smoothstep(49.,55.,-hall_point.z));
	float recess=clamp(.39+.61*underside+.27*reach,0.,1.);
	float strength=local_shade*(.821+.187*recess);
	// The last light to reach an undercut has bounced off the adjacent
	// timber. Leave a trace of reflected amber there, and a cooler highlight
	// on the narrow edge of the timber turned to the painted crown.
	float crown=.066*smoothstep(-.01,.85,n.y);
	float halo=.051*(1.-smoothstep(.042,.223,cover));
	vec3 mixed_shelter=vec3(.992,.991,.979)+halo+crown*vec3(.22,.71,1.4)
			-vec3(.855,.998,1.036)*strength;
	return mix(vec3(1.),max(vec3(.217),mixed_shelter),amount);
}
