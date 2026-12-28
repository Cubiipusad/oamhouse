shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "res://rooms/guide_lens.gdshaderinc"

void fragment(){
	float rim = smoothstep(.86,1.,abs(UV.x));
	ALBEDO = mix(vec3(.004,.024,.063),vec3(.23,.199,.131),rim);
	EMISSION = diffuser(UV.y,UV.x)*(1.-rim);
	ROUGHNESS = .27;
	METALLIC = rim*.68;
	SPECULAR = .155;
	ALPHA = energy*wake(UV.y);
}
