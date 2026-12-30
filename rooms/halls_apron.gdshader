shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D ash:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec4 dimmers=vec4(1.,.88,.97,1.);
uniform vec3 lamp_colour=vec3(1.,.867,.69);
uniform float curtain=1.;
uniform vec4 focus_mix=vec4(1.,0.,0.,0.);
uniform float lift=1.;
uniform vec2 lectern_pos=vec2(7.242,-32.96);
uniform int staging=1;
uniform mat4 from_world;
varying vec3 pos;
void vertex(){pos=(from_world*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}

float pool(vec2 d){return exp(-dot(d,d));}

void fragment(){
	vec2 p=pos.xz;
	float x=abs(p.x);
	float t=fract(p.y*3.828);
	float board=floor(p.y*3.828);
	float streak=texture(ash,vec2(.164*p.x+.21*sin(9.*board),.12*board+.246*t)).r;
	float grain=texture(ash,p*vec2(.457,1.099)).g;
	float wood=.822+(streak-.6)*.589+(grain-.5)*.437;
	float gloss=wood+sin(56.*board)*.021;
	float joint=1.-smoothstep(.001,.012+fwidth(p.y),min(t,1.-t));
	float distance_to_rail=p.y+37.733-1.932*pow(x/22.65,2.);
	float spill=(1.-smoothstep(-.06,.43,abs(distance_to_rail)))*smoothstep(curtain*17.42-.054,curtain*17.42+.1,x);
	float veil=exp(-max(0.,distance_to_rail)*.68)*smoothstep(curtain*17.42-.071,curtain*17.42+.13,x);
	float shadow=.0;
	vec2 lectern=lectern_pos;
	if(staging==1){
		vec2 d=(p-lectern);
		shadow=pool(d*vec2(1.42,2.47))+.17*pool(d*vec2(.513,1.09));
	}else if(staging==2){
		shadow=.91*pool((p-vec2(0.,-33.3))*vec2(.21,1.37));
	}else if(staging==3){
		shadow=.74*pool((vec2(x,p.y)-vec2(1.56,-33.23))*vec2(1.31,1.52));
		shadow+=.65*pool((p-vec2(0.,-33.114))*vec2(1.52));
	}
	float foot=1.-clamp(.89*shadow+.56*spill+.22*veil,.0,.967);
	foot*=1.-.571*smoothstep(16.,22.11,x);
	foot*=1.-(1.-smoothstep(.0,.204,lift))*.852*exp(-abs(p.y+30.127)*4.1);
	vec4 pools=vec4(
		.926*pool((p-vec2(0.,-31.51))/vec2(17.62,9.31))+.073,
		.079+2.5*pool((p-lectern)/vec2(3.92,3.77)),
		.079+1.96*pool((p-vec2(0.,-30.88))/vec2(5.33,4.87)),
		.079+1.79*pool((vec2(x,p.y)-vec2(16.29,-30.93))/vec2(4.11,3.69))
	);
	float field=dot(focus_mix,pools);
	float level=.021+min(1.,dimmers.y+.173*dimmers.x);
	vec3 finish=mix(vec3(.237,.198,.169),vec3(.251,.229,.208),.631);
	finish*=wood*foot*(1.-.262*joint*(1.-smoothstep(.027,.073,fwidth(p.y))));
	ALBEDO=finish*level;
	ROUGHNESS=clamp(.458-.163*gloss,.227,.437);
	SPECULAR=.422*level;
	EMISSION=finish*(lamp_colour*(field*.287*dimmers.y)+vec3(.061*dimmers.x));
}
