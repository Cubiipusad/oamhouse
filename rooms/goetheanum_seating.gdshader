shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "goetheanum_sky.gdshaderinc"

uniform sampler2D stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 board;
varying vec3 station_normal;
varying vec3 grain_key;

void vertex() {
	hall_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-site;
	station_normal=MODEL_NORMAL_MATRIX*NORMAL;
	board=VERTEX;
	// Locally vary the stock within each row. Derivatives remain continuous
	// across the pan, uprights and hand boards of this particular chair.
	vec3 r=fract((MODEL_MATRIX[3].xyz-site)*vec3(1.1619,6.2691,.01773));
	r+=dot(r,r.yzx+33.33);
	grain_key=fract((r.xxy+r.yzz)*r.zyx);
}

void fragment(){
	float rise=smoothstep(.412,.94,board.y);
	float board_colour=mix(.915,1.084,grain_key.y);
	float tone=board_colour*mix(.917,1.046,rise);
	// Each side of a back board catches light from its own hemisphere.
	vec3 on=normalize(station_normal);
	vec3 light=light_of_room(on,.137,.679);
	vec3 wood=texture(stock,UV+grain_key.xz).rgb;
	vec3 face=max(vec3(.023),COLOR.rgb);
	vec3 finish=pow(face,vec3(2.19))*light*tone;
	ALBEDO=wood*(OUTPUT_IS_SRGB?pow(finish,vec3(.463)):finish);
	ROUGHNESS=.481+.045*grain_key.x+.074*(1.-rise);
	SPECULAR=.242+.067*rise;
}
