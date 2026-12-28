shader_type spatial;
render_mode cull_disabled, unshaded;
uniform int leg=0;
uniform float side=1.0;
uniform float aperture=1.0;
uniform float lift=1.;
uniform vec2 bounds;
uniform vec2 seams;
uniform float wash=.88;
uniform vec3 velour=vec3(.0075,.033,.063);
varying vec4 ripples;
varying vec3 pos;

void vertex() {
	// Each wing stacks on its own track. Gather several metres of cloth
	// behind the leading edge. The upper hook and lower hem shear slightly.
	float u=UV.x;
	float h=UV.y;
	float move=sin(aperture*3.14159);
	float sway=move*h*h*(1.-u)*sin(6.28*(u+aperture)-3.5*h);
	float x=mix(mix(-.047,17.422,aperture),22.136,u)+.186*sway;
	float folds=leg==0?24.:(leg==1?13.:6.);
	if(leg!=0){sway=.0;move=.0;}
	float a=6.283185*(u*folds+.051*sin(33.*u+h*2.2)+.148*sway+.045*h*sin(u*73.));
	float depth=.199+.101*aperture+.018*h;
	float z=-37.733+1.932*pow(abs(x)/22.65,2.);
	float crest=.785*sin(a)+.163*sin(a*2.11+.13)-.16*cos(15.*u+1.312*h);
	float y=20.88-19.704*h+pow(h,18.)*(.009+.009*cos(a*2.));
	if(leg==1){
		x=mix(18.133,22.081,u);
		z=mix(-34.074,-31.663,u);
		depth=.13;
	}
	if(leg==2){
		x=mix(20.447,22.32,u);
		z=mix(-29.861,-30.01,u);
		depth=.121;
	}
	if(leg==3){
		// Unbroken heading, plumb pleats, two overlap seams low down.
		float wing=step(18.,abs(bounds.x+bounds.y));
		x=mix(bounds.x-.043,bounds.y+.043,u);
		float edge=abs(abs(x)-17.92);
		float seam=(x<.0?seams.x:seams.y)*(1.-smoothstep(.0,1.68,edge));
		float part=seam*(1.-smoothstep(.896,4.14,20.88-19.704*h));
		x+=(wing*2.-1.)*sign(x)*.831*part;
		float movement=sin(lift*3.14159);
		y+=18.35*lift+movement*h*h*(.095*cos(x*.58)+.074*sin(x*.94+lift*13.))+.334*part;
		a=x*7.82+.358*sin(x*1.822+2.1*h)+.218*h*sin(3.044*x)+movement*sin(x+6.283*h);
		crest=.785*sin(a)+.163*sin(a*2.11+.13)-.16*cos(.802*x+1.312*h);
		z=-30.127+wing*.049+movement*.063*sin(x*1.307+lift*12.);
		depth=.141+.013*h;
	}
	z+=crest*depth;
	VERTEX=vec3(x*side,y,z);
	pos=VERTEX;
	ripples=vec4(a,crest,u,h);
}
void fragment(){
	float a=ripples.x;
	float fold=ripples.y;
	float u=ripples.z;
	float h=ripples.w;
	float slope=cos(a)+.257*cos(a*2.11+.13);
	float ridge=.5+.5*fold;
	float roll=pow(1.-min(abs(slope-.093),1.),2.);
	float edge=1.-smoothstep(.0027,.003+fwidth(u),u);
	float hem=1.-smoothstep(.036,.069,abs(pos.y-1.231));
	float lamp=.682+.164*cos(1.37*pos.x)+.108*sin(pos.x*2.19);
	float foot=exp(-max(0.,pos.y-1.156)*1.784);
	float face=pow(clamp(ridge+.041,.0,1.),2.27);
	float shadow=1.-smoothstep(14.,20.70,pos.y)*.92;
	float weave=.961+.039*sin(278.*pos.y)*cos(276.*pos.x);
	float bias=pow(max(.001,velour.g),.28);
	vec3 colour=(.136+1.264*face)*velour*lamp*shadow;
	colour+=vec3(.42,.54,.62)*bias*roll*(.294*face+.021)*shadow;
	colour+=(.022*hem+.027*edge+.027*foot)*velour;
	colour*=mix(1.,weave,1.-smoothstep(.0034,.018,fwidth(pos.y)));
	if(leg==3){
		float thread=(1.-smoothstep(.0011,.002+fwidth(h),abs(h-.981)))+.49*(1.-smoothstep(.00034,.001+fwidth(h),abs(h-.974)));
		colour+=thread*vec3(.21,.142,.082)*(.15+.7*face);
		colour*=1.+.82*exp(-.047*abs(pos.y-5.));
	}
	ALBEDO=colour*(leg==0?1.:.882)*(.003+wash)*(.926-.277*foot);
}
