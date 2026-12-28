shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float phase=0.;
uniform float pitch=5.64;
uniform float energy=1.;
void fragment(){
	float d=abs(fract((UV.y+phase)/pitch+.5)-.5)*pitch;
	float f=exp(-d*d*1.68);
	ALBEDO=(vec3(.012,.284,.726)*(1.12+1.83*f)+vec3(.045,.096,.146)*f*f)*energy;
}
