shader_type spatial;
render_mode cull_back;
uniform sampler2D outlook : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sun=1.0;
uniform bool high=false;
varying vec3 ray;
varying vec3 offset;
void vertex(){
	mat3 axes=mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz));
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	ray=transpose(axes)*(p-CAMERA_POSITION_WORLD);
	offset=transpose(axes)*(p-MODEL_MATRIX[3].xyz);
}
void fragment(){
	vec3 d=normalize(ray);
	vec3 r=normalize(d+offset*(high?0.036:0.064));
	vec2 uv=vec2(.5+atan(r.x,-r.z)/TAU,.5-asin(clamp(r.y,-.999,.999))/PI);
	vec3 outside=texture(outlook,uv).rgb;
	vec3 night=vec3(.006,.012,.029)+outside*vec3(.012,.023,.058);
	float grazing=pow(1.0-max(-d.z,.0),3.0);
	ALBEDO=vec3(.085,.111,.117)*(.42+grazing);
	ROUGHNESS=.156;
	METALLIC=.191;
	SPECULAR=.33;
	EMISSION=mix(night,outside*1.017+vec3(.022,.026,.027),sun)*(1.0-.52*grazing);
}
