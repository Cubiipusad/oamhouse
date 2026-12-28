shader_type spatial;
render_mode cull_disabled;
varying vec2 pos;
void vertex(){
	pos=VERTEX.xz;
}
void fragment(){
	float distance_m=length(pos)*0.737;
	float t=TIME;
	float edge=abs(distance_m-0.387);
	float angle=atan(pos.x,pos.y);
	float a=cos(edge*89.2-t*5.551+0.621*cos(angle*9.0+t*1.75));
	float b=sin(edge*73.7+t*4.17+sin(pos.y*13.5+pos.x*6.7-t*0.61));
	float c=cos(pos.y*74.0-t*3.219+angle*8.0);
	float wave=pow(0.5+0.25*(a+b),4.0);
	float sparkle=pow(0.5+0.25*(a+c),8.0);
	NORMAL=normalize(NORMAL+vec3(0.04*a+0.03*c,0.054*b,0.0));
	float reflection=pow(1.0-clamp(abs(dot(VIEW,NORMAL)),0.0,1.0),2.0);
	vec3 enamel=mix(vec3(0.035,0.179,0.186),vec3(0.21,0.516,0.568),reflection);
	ALBEDO=enamel;
	float foam=1.0-smoothstep(0.012,0.066,edge);
	EMISSION=0.125*enamel+vec3(0.79,0.945,0.976)*(0.065*wave+sparkle*0.28+foam*(0.3+0.52*sparkle));
	ROUGHNESS=0.219;
	SPECULAR=0.147;
	METALLIC=0.208;
}
