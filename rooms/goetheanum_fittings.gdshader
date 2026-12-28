shader_type spatial;
render_mode cull_back;

// Local grain runs through adjacent faces as one piece. Small scallops
// from a broad chisel catch the side lights on the outside of each wing.
uniform sampler2D stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float chisel=0.54;
uniform float layers=0.0;
varying vec3 point;
varying vec3 direction;
void vertex(){
	point=VERTEX;
	direction=NORMAL;
}
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(37.51,213.11)))*7342.156);
}
float stroke(vec2 p) {
	vec2 i=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),t.x),t.y);
}
void fragment(){
	vec3 d=abs(direction);
	vec3 w=pow(d,vec3(6.));
	w/=max(.001,w.x+w.y+w.z);
	vec3 q=point*vec3(.459,.316,.584);
	vec3 timber=texture(stock,q.zy).rgb*w.x+texture(stock,q.xz).rgb*w.y+texture(stock,q.xy).rgb*w.z;
	vec3 dye=pow(clamp(COLOR.rgb,vec3(.03),vec3(1.)),vec3(2.13));
	vec2 p=vec2(point.x+.641*point.z,point.y+.292*point.z);
	float cut=sin(p.x*1.539+p.y*.211)*.787 + .15;
	vec2 v=mat2(vec2(cos(cut),sin(cut)),vec2(-sin(cut),cos(cut)))*p;
	vec2 uv=vec2(21.2*p.x+5.234*sin(2.21*p.y+cut),6.44*p.y+.61*v.x);
	float near=1.-smoothstep(.103,.51,length(fwidth(uv)));
	float height=stroke(uv)+.272*stroke(uv*2.12+vec2(1.3));
	float course=point.y*9.76;
	float edge=abs(fract(course)-.5);
	float shade=(.108*edge-.074*smoothstep(.429,.493,edge))*layers*(1.-smoothstep(.07,.391,fwidth(course)));
	ALBEDO=timber*dye*(.983+shade+.161*chisel*near*(height-.605));
	ROUGHNESS=.528+.052*height;
	SPECULAR=.261;
	vec3 face=normalize(NORMAL);
	vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
	vec3 row=cross(dy,face), col=cross(face,dx);
	float area=dot(dx,row);
	vec3 gradient=(row*dFdx(height)+col*dFdy(height))*sign(area)/max(abs(area),.0000001);
	NORMAL=normalize(face-.0121*gradient*near*chisel);
}
