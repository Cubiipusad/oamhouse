shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform bool jet=false;
uniform float flow=0.;
uniform float power=1.;
varying vec3 point;
void vertex(){
	if(jet){
		float t=UV.y;
		float r=UV.x*6.283185;
		float phi=atan(1.163*t,.643);
		float radius=(.017+.031*flow)*(1.-.48*t);
		radius*=1.+.075*sin(48.*t-6.3*TIME+5.*r);
		NORMAL=vec3(sin(r),cos(phi)*cos(r),sin(phi)*cos(r));
		VERTEX=vec3(0.,1.317-.585*t*t,.541+.643*t)+radius*NORMAL;
	}
	point=VERTEX;
}
void fragment(){
	vec2 p=point.xz*1.348;
	float r=length(p);
	float d=length(vec2(min(abs(p.x),abs(p.y)),max(abs(p.x),abs(p.y))-1.184));
	float a=cos(63.*d-7.7*TIME+1.47*sin(16.*r-3.2*TIME));
	float c=sin(61.*r+1.46*sin(19.*p.x-3.*TIME)+1.27*cos(9.*p.y+TIME*3.1));
	float b=sin(13.*p.y+33.*p.x+2.4*c+TIME*3.31);
	if(jet){
		a=sin(UV.x*49.16+2.1*sin(UV.y*32.-26.*TIME));
		b=sin(UV.y*62.-28.2*TIME+UV.x*3.);
	}
	float k=max(.0,.5+.24*(a+b));
	float edge=exp(-42.*abs(r-1.341));
	float white=jet?.55:.73*exp(-15.6*d)+.331*edge;
	vec3 deep=vec3(.022,.189,.187);
	vec3 foam=vec3(.578,.852,.911);
	vec3 clear=vec3(.087,.343,.372);
	float brightness=pow(k,6.)*(.451+1.763*flow);
	vec3 field=mix(deep,clear,.5+.25*a+.18*c);
	vec3 base=mix(field,foam,white);
	NORMAL=normalize(NORMAL+vec3(.074*a+.021*c,.073*b,.028*c));
	ALBEDO=base;
	ROUGHNESS=.163;
	SPECULAR=.543;
	METALLIC=.188;
	EMISSION=power*(base*(jet?.337:.154)+foam*(.14*edge+brightness+white*(.143+.522*flow)));
}
