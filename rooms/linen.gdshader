shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Keep the warp aligned to the cushion, even on a moving vehicle.
uniform vec3 dye : source_color = vec3(.73,.69,.63);
uniform sampler2D fibre : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 weave_position;
varying vec3 blend_weight;
void vertex(){
	weave_position = VERTEX * vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 n=abs(NORMAL);
	blend_weight=n*n*n;
}
void fragment(){
	vec3 weight=blend_weight/max(dot(blend_weight,vec3(1.0)),.001);
	vec3 a=weave_position*2.31;
	vec3 thread=vec3(texture(fibre,a.zy).r,texture(fibre,a.xz).r,texture(fibre,a.xy).r);
	float nap=clamp((dot(thread,weight)-.79)*.49,-.079,.079);
	float grazing=pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),3.5);
	ALBEDO=dye*(.99+nap)+vec3(.056,.052,.044)*grazing;
	ROUGHNESS=.906+nap;
	SPECULAR=.219;
}
