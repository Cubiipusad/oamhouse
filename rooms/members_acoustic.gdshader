shader_type spatial;
render_mode diffuse_burley;
uniform mat4 local;
uniform float level=1.;
uniform float lamp_pitch=3.82;
uniform vec3 cloth_color=vec3(.116,.093,.089);
uniform sampler2D weave:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 pos;
void vertex(){
	pos=(local*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float h=pos.y;
	float z=pos.z;
	float f=texture(weave,pos.zy*.896).r;
	float v=.806+.244*f;
	vec2 from_lamp=vec2(abs(fract(z/lamp_pitch)-.5)*lamp_pitch,h-2.975);
	float pool=exp(-dot(from_lamp,from_lamp)*6.612);
	float top=exp(-abs(4.127-h)*5.43);
	float crown=exp(-abs(4.078-h)*21.094);
	vec3 cloth=cloth_color*v;
	ALBEDO=cloth;
	SPECULAR=.123;
	ROUGHNESS=.914;
	EMISSION=(cloth*.181+vec3(1.,.449,.166)*(.145*top+.729*crown)+vec3(.127,.092,.069)*pool)*v*level;
}
