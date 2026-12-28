shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
// A single sheet per side. Keep the crystal nearly invisible while looking
// into the display. The platinum top edge and a grazing reflection define it.
void fragment(){
	float brightness=pow(clamp(1.-abs(dot(VIEW,NORMAL)),0.,1.),2.);
	vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float strip=1.-smoothstep(.007,.041,abs(r.y-.631));
	ALBEDO=vec3(.671,.654,.626);
	ROUGHNESS=.089;
	SPECULAR=.21;
	METALLIC=.19;
	ALPHA=.039+.22*brightness+.093*strip;
	EMISSION=vec3(1.,.966,.896)*(brightness*.166+strip*.27);
}
