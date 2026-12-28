shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec2 pos;
void vertex(){
	pos=VERTEX.xz;
}
void fragment(){
	float a=atan(pos.x,pos.y);
	float v=UV.y;
	float t=TIME;
	float hairs=sin(67.0*a+sin(17.0*a-t*2.35+v*8.2)+t*0.93-v*1.9);
	float rip=sin(35.0*v-8.2*t+cos(a*11.0-t*1.8+v*6.0)*2.21+sin(a*8.0+v*3.2));
	float spark=pow(0.5+0.25*(rip+hairs),6.0);
	float glare=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),2.63);
	NORMAL=normalize(NORMAL+vec3(hairs*0.064,rip*0.086,0.0));
	ALBEDO=mix(vec3(0.073,0.32,0.337),vec3(0.435,0.68,0.694),0.51+0.3*hairs);
	ALPHA=0.468+0.245*glare+0.112*spark;
	EMISSION=vec3(0.66,0.893,0.921)*(0.047+0.438*spark+0.218*glare);
	ROUGHNESS=0.293;
	SPECULAR=0.139;
	METALLIC=0.172;
}
