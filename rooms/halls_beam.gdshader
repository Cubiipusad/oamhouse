shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
uniform float wattage=.0;
uniform vec3 colour=vec3(1.,.742,.416);
varying float strength;
void vertex(){
	strength=INSTANCE_CUSTOM.r;
}
void fragment(){
	// Attenuate the silhouette and both ends of the cone. The haze
	// remains faint in normal house light and lifts with stage cues.
	float axial=abs(dot(VIEW,NORMAL));
	float axis=clamp(UV.y,.0,1.);
	float d=smoothstep(.006,.113,axis)*(1.-smoothstep(.08,.876,axis));
	float falloff=pow(axial,1.741);
	float intensity=(.0014+.028*pow(1.-axis,1.47))*d*falloff;
	ALBEDO=colour;
	ALPHA=clamp(wattage*strength*intensity,0.,.09);
}
