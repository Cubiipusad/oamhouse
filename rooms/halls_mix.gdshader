shader_type spatial;
render_mode unshaded;

// Technical suite meters read the four actual circuit levels. The right
// display is a reflected plan with the stage at the top and three bridges.
uniform vec4 power=vec4(1.0, .88, .97, 1.0);
uniform bool plan=false;
uniform int cue=0;
uniform int focus=0;
uniform vec2 lectern_pos=vec2(7.242,-32.96);

float rect(vec2 p, vec2 size) {
	vec2 d=abs(p)-size;
	float edge=max(d.x,d.y);
	return 1.0-smoothstep(-.004,.004,edge);
}
float stripe(float x, float w) {
	return 1.0-smoothstep(w-.004,w+.004,abs(x));
}
void fragment() {
	vec2 p=UV;
	vec3 steel=vec3(.079,.174,.211);
	vec3 ice=vec3(.273,.692,.738);
	vec3 gold=vec3(1.,.676,.294);
	vec3 paper=vec3(.716,.795,.789);
	vec3 paint=vec3(.007,.018,.026);
	vec2 field=vec2(2.398,1.0);
	paint+=steel*.51*stripe(p.y-.149,.002);
	for(int i=0; i<5; i++){
		float x=.101+.199*float(i);
		vec3 lead=i==cue?gold:steel;
		paint+=lead*rect((p-vec2(x,.079))*field,vec2(.21,.016));
	}
	if(!plan) {
		for (int i=0;i<12;i++) {
			int group=i%4;
			float x=.063+.0794*float(i);
			float level=clamp(power[group]/1.32,0.,1.);
			float y=(.817-p.y)/.598;
			float lit=1.-step(level,y);
			float led=rect(vec2((p.x-x)*field.x,fract(y*18.)-.5),vec2(.041,.41));
			led*=rect(vec2(.0,y-.5),vec2(.2,.50));
			vec3 lamp=(y>.837)?gold:ice;
			paint+=mix(steel*.375,lamp,lit)*led;
			paint+=paper*.62*stripe(abs(p.x-x)-.025,.0013)*rect(vec2(.0,fract(y*5.)-.5),vec2(.02,.079))*rect(vec2(.0,y-.5),vec2(.2,.51));
			paint+=lamp*rect((p-vec2(x,.899))*field,vec2(.051,.015));
		}
	} else {
		vec2 q=p-.5;
		float bend=q.x*q.x;
		float orientation=q.y+.401*bend;
		paint+=vec3(.028,.05,.061)*rect(vec2(q.x,orientation+.207),vec2(.352,.084));
		paint+=gold*power.y*stripe(orientation+.142,.004)*step(abs(q.x),.352);
		float target=abs(q.x);
		float spot=orientation+.192;
		if(focus==1) {
			target=abs(q.x+.119*lectern_pos.x/7.242);
			spot-=.055*clamp((lectern_pos.y+32.96)/5.74,-.3,1.);
		}
		if(focus==3)target=abs(target-.292);
		float width=focus==0?.289:.048;
		paint+=gold*power.y*(1.-smoothstep(.84,1.32,length(vec2(target/width,spot/.021))));
		for(int bridge=0;bridge<3;bridge++) {
			float y=-.069+float(bridge)*.058;
			paint+=steel*.537*stripe(q.y-y,.0019)*step(abs(q.x),.367);
			for(int x=0;x<13;x++){
				float t=float(x-6)/17.6;
				paint+=mix(gold,paper,.54)*power.y*rect(vec2((q.x-t)*field.x,q.y-y),vec2(.012,.011));
			}
		}
		for (int j=0;j<8;j++){
			float y=orientation-.18-.037*float(j);
			float x=abs(q.x);
			paint+=ice*power.x*stripe(y,.006)*step(.019,x)*step(x,.362)*step(.019,abs(x-.198));
			paint+=gold*power.z*rect(vec2(x-.198,y),vec2(.004,.011));
			paint+=gold*power.w*rect(vec2(x-.427,y),vec2(.006,.011));
		}
	}
	ALBEDO=paint;
}
