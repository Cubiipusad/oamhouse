shader_type spatial;
render_mode unshaded, cull_back;
// A small tabletop status display. The room's terminal registry supplies its anchor.
float line(float x,float r) {
	float a=max(fwidth(x),0.002);
	return 1.0-smoothstep(r-a*0.35,r+a*0.65,abs(x));
}
float box_mask(vec2 p,vec2 size) {
	vec2 d=abs(p)-size;
	float a=max(max(fwidth(p.x),fwidth(p.y)),0.001);
	return 1.0-smoothstep(-a*0.35,a*0.6,max(d.x,d.y));
}
void fragment(){
	vec2 p=UV;
	vec2 c=(p-vec2(0.253,0.497))*vec2(1.68,1.0);
	vec3 slate=mix(vec3(0.014,0.048,0.079),vec3(0.044,0.112,0.149),1.0-p.y);
	vec3 milk=vec3(0.55,0.78,0.9);
	vec3 aqua=vec3(0.11,0.61,0.73);
	float a=fract(atan(c.x,-c.y)/6.283185+1.0);
	float sweep=line(length(c)-0.241,0.018);
	slate+=mix(vec3(0.075),aqua,step(a,0.66))*sweep;
	slate+=milk*line(length(c)-0.281,0.004);
	slate+=milk*box_mask(c,vec2(0.013,0.087));
	slate+=milk*box_mask(c-vec2(0.041,0.0),vec2(0.013,0.087));
	float div=box_mask(p-vec2(0.464,0.504),vec2(0.0015,0.336));
	slate+=milk*div*0.5;
	for(int i=0;i<4;i++){
		float j=float(i);
		float y=0.313+j*0.125;
		float level=0.6+0.24*cos(j*2.33)+0.047*sin(TIME*0.5+j);
		slate+=vec3(0.086,0.096,0.104)*box_mask(p-vec2(0.71,y),vec2(0.179,0.014));
		slate+=milk*box_mask(p-vec2(0.531+level*0.179,y),vec2(0.179*level,0.012));
		slate+=aqua*box_mask(p-vec2(0.935,y),vec2(0.008,0.015));
	}
	ALBEDO=slate;
}
