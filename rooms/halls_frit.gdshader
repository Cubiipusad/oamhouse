shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Silvered glazing, with the light source set into the channels at each edge.
uniform float aspect = 2.2;
uniform int design = 0;
uniform float cool = 1.0;
uniform float level = 0.78;
uniform float daylight = 1.0;
uniform float room_power = 1.0;
void fragment() {
	vec2 p=UV-0.5;
	p.x*=aspect;
	float y=UV.y;
	float e=abs(y-0.5)*2.0;
	float edge=pow(e,9.0);
	vec3 base=mix(vec3(0.43,0.44,0.43),vec3(0.103,0.201,0.263),cool);
	vec3 light=mix(vec3(1.0,0.96,0.88),vec3(0.55,0.827,1.0),cool);
	float reflection=0.11*exp(-pow(abs(p.x+0.7*p.y+0.125)*3.7,2.0));
	float bevel=(pow(e,116.0) + 0.35*pow(abs(UV.x-0.5)*2.0,41.0));
	if(design==3){
		float v=clamp(y*1.11,0.0,1.0);
		vec3 day=mix(vec3(0.21,0.434,0.624),vec3(0.938,0.962,0.959),v);
		vec3 evening=mix(vec3(0.025,0.048,0.092),vec3(0.223,0.286,0.346),v);
		base=mix(evening,day,daylight);
		base+=mix(0.01,0.107,daylight)*exp(-pow(abs(p.x+p.y*0.35),2.0)*2.5);
	}
	ALBEDO=base*(0.82+0.16*y)+vec3(reflection);
	float output_level = mix(room_power,0.24+0.76*daylight,design==3 ? 1.0 : 0.0);
	EMISSION=level*output_level*(0.3*base+light*(0.29*edge+0.77*bevel+0.047*reflection));
	ROUGHNESS=0.234;
	METALLIC=0.158;
	SPECULAR=0.36;
}
