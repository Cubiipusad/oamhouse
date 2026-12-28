shader_type spatial;
render_mode unshaded, cull_disabled;
// Globe, airborne paths, side waveforms and the staff training board share
// one local signal selector. No transport, capture or external source.
uniform sampler2D earth : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D feed : source_color, filter_linear, repeat_disable;
uniform bool show_feed=false;
uniform int surface=0;
uniform int page=0;
uniform float energy=1.;
varying vec3 p;

void vertex(){p=VERTEX;}
float peak(float x){return exp(-x*x);}
float within(float a,float b,float t){return step(a,t)-step(b,t);}
float line(float x,float thickness){
	float width=clamp(fwidth(x),.0001,.043);
	return 1.-smoothstep(thickness,thickness+width,abs(x));
}
float grid(vec2 t){
	vec2 d=abs(fract(t+.5)-.5)/max(fwidth(t),vec2(.0001));
	return 1.-smoothstep(.0,1.,min(d.x,d.y));
}
void fragment(){
	vec3 sky=vec3(.0037,.021,.031);
	vec3 mint=page==1?vec3(.347,.648,.931):(page==2?vec3(.842,.564,.249):vec3(.166,.697,.654));
	vec3 warm=vec3(.934,.674,.325);
	vec3 ice=vec3(.681,.837,.862);
	float t=TIME*.374;
	vec3 colour=sky;
	if(surface==0){
		vec3 n=normalize(p);
		float u=.5+atan(n.x,n.z)/6.2831853;
		float v=.5-asin(clamp(n.y,-1.,1.))/3.141593;
		vec2 map=vec2(u,v);
		vec3 sample_map=texture(earth,map).rgb;
		float rim=pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.);
		float sweep=peak((fract(u-.127*t)-.5)*17.);
		colour+=mint*(.348*sample_map.r+.481*sample_map.b+.198*sample_map.g);
		colour+=mint*(.067*grid(map*vec2(24.,12.))+.012*grid(map*vec2(120.,60.)));
		colour+=ice*.11*sweep+vec3(.061,.188,.215)*rim;
		colour*=.496+.504*max(0.,dot(NORMAL,VIEW));
	}else if(surface==1){
		if(abs(COLOR.r*2.-float(page))>.21)discard;
		float s=fract(UV.x-t*.583+COLOR.g);
		float lit=peak((s-.5)*27.);
		colour=mix(mint,warm,.612+lit*.359)*(.624+lit*1.817);
	}else if(surface==2){
		// Three instrument traces: relay bands, a carrier and an analyser.
		vec2 uv=UV;
		float gridline=grid(uv*vec2(24.,12.));
		colour+=vec3(.006,.023,.033)*gridline;
		if(page==0){
			float step_x=floor(uv.x*39.);
			float y=.15+.58*abs(cos(step_x*.713+t)*sin(.33*step_x-t));
			float bar=within(.14,.87,fract(uv.x*39.))*within(.89-y,.89,uv.y);
			colour+=mint*(bar*.614+line(uv.y-.896+y,.004)*.433);
		}else if(page==1){
			float wave=.5+.229*cos(uv.x*51.+t*7.)*sin(uv.x*8.2-t*3.)+.067*sin(uv.x*128.+t*11.);
			colour+=ice*.523*line(uv.y-wave,.003)+mint*.443*peak((uv.y-wave)*23.);
		}else{
			float r=length((uv-.5)*vec2(1.773,1.));
			float sweep=fract(r-.37*t);
			colour+=mint*(.482*peak((sweep-.34)*46.)+.35*line(fract(r*11.)-.5,.034));
		}
		colour+=warm*line(UV.y-.049,.005);
	}else if(surface==3){
		vec2 q=(UV-.5)*vec2(1.778,1.);
		vec2 map=q*vec2(.531,1.517)+vec2(.5,.321);
		vec3 atlas=texture(earth,clamp(map,vec2(.0),vec2(1.))).rgb;
		colour+=mint*(.186*atlas.r+.217*atlas.b+.096*atlas.g)*smoothstep(.287,.418,UV.y);
		colour+=mint*.024*grid(UV*vec2(32.,18.));
		colour+=warm*line(UV.y-.221,.0014)*within(.063,.937,UV.x);
		for(int i=0;i<4;i++){
			float x=.146+.236*float(i);
			float v=length(q-vec2((x-.5)*1.778,.053));
			colour+=mint*(line(v-.044,.002)+.14*peak(v*16.));
			colour+=warm*.741*line(v,.012);
		}
		colour+=ice*(line(q.y-.053,.0017)*within(.146,.854,UV.x)*(.368+.871*peak((fract(UV.x-t*.55)-.5)*37.)));
	}else if(surface==5 || surface==9){
		// Route wall and horizontal linking desk. Geodetic registration of the
		// coastlines remains constant while the selected circuits change.
		vec2 q=(UV-.5)*vec2(2.04,1.);
		vec3 atlas=texture(earth,UV).rgb;
		float fade=smoothstep(0.,.165,min(UV.x,1.-UV.x));
		vec3 ink=mix(vec3(.269,.461,.58),mint,.49);
		colour+=ink*(.172*atlas.r+.422*atlas.b+.117*atlas.g);
		colour+=vec3(.013,.038,.041)*grid(UV*vec2(24.,12.));
		colour+=vec3(.061,.172,.147)*peak((UV.x-fract(t*.107))*24.)*.47;
		for(int i=0;i<5;i++){
			vec2 u=vec2(.499,.214),v=vec2(.294,.274);
			if(i==1){u=v;v=vec2(.378,.631);}
			if(i==2){v=vec2(.72,.394);}
			if(i==3){u=vec2(.72,.394);v=vec2(.887,.301);}
			if(i==4){u=vec2(.887,.301);v=vec2(.921,.686);}
			if(page==1) v.x=1.-v.x;
			if(page==2) u=vec2(.521,.502);
			vec2 d=(v-u)*vec2(2.04,1.);
			vec2 a=(UV-u)*vec2(2.04,1.);
			vec2 b=(UV-v)*vec2(2.04,1.);
			float progress=clamp(dot(a,d)/dot(d,d),0.,1.);
			float bow=sin(progress*3.14159)*.074;
			vec2 delta=a-d*progress-vec2(-d.y,d.x)*bow;
			float ping=peak((fract(progress-.367*t+.277*float(i))-.5)*29.);
			colour+=mix(warm,ice,ping)*line(length(delta),.0018)*(.574+ping);
			float r=min(length(a),length(b));
			colour+=ice*line(r,.009)+warm*line(r-.019,.0018)+mint*peak(r*27.)*.549;
			colour+=mint*.261*line(r-.033-.017*cos(t*4.+float(i)),.0016);
		}
		colour+=ice*line(q.y-.44,.0016)*within(.064,.936,UV.x)*.23;
		colour*=.56+.44*fade;
		if(surface==9){
			colour+=mint*.42*line(q.y+.398,.002)*within(.063,.937,UV.x);
			colour+=warm*line(q.x,.0018)*within(.083,.905,UV.y)*.328;
		}
	}else if(surface==6){
		// Transparent-envelope voice display with two offset channels.
		vec2 q=UV-.5;
		float k=UV.x;
		float weight=.06+.141*peak((k-.28)*5.)+.18*peak((k-.663)*5.);
		float slow=weight*(.46+.58*abs(sin(11.87*k+.39*t)*cos(28.937*k-1.073*t)));
		float wave=slow*(.284+.771*abs(sin(120.*k+2.*t)*cos(48.*k-t)));
		float gridline=grid(UV*vec2(24.,8.));
		colour+=vec3(.008,.015,.025)*gridline;
		colour+=mint*.19*peak(q.y/(.015+slow));
		colour+=ice*(1.-smoothstep(wave,wave+.005,abs(q.y)))*(.277+.387*sin(540.*k)*sin(540.*k));
		colour+=warm*line(q.y-.381*slow*sin(44.*k+1.632*t),.0027);
		colour+=mint*line(abs(q.y)-slow,.0027);
		colour+=ice*.54*line(q.y,.0019);
		colour+=warm*(.14*peak((k-fract(t*.151))*99.)+.197*within(.09,.91,UV.y)*line(k-fract(t*.151),.0016));
		colour+=ice*.342*within(.03,.97,k)*line(abs(q.y)-.389,.004)*within(.24,.91,fract(k*61.));
	}else if(surface==7){
		vec2 q=(UV-.5)*vec2(1.5,1.);
		float r=length(q);
		float a=atan(q.y,q.x);
		colour+=mint*peak(r*3.4)*.336;
		colour+=warm*line(r-.295,.008);
		colour+=ice*(.316*line(r-.417,.003)+.636*line(r-.091,.006));
		colour+=mint*(.672*line(r-.366,.017)*within(.18,.81,fract(15.29*a)));
		colour+=mint*peak((r-.21-.035*sin(4.*a+t))*77.);
		colour+=ice*line(length(q-.296*vec2(cos(t),sin(t))),.02);
		colour+=warm*.379*within(.413,.69,abs(q.x))*line(q.y,.004);
	}else if(surface==8){
		float k=floor(UV.y*7.);
		float line_y=fract(UV.y*7.)-.5;
		float u=.53+.136*sin(t+1.716*k);
		colour+=ice*.163*line(line_y-.49,.006);
		colour+=ice*.655*line(length(vec2((UV.x-.076)*5.4,line_y))-.141,.018);
		colour+=mint*within(.151,u,UV.x)*line(line_y,.031);
		colour+=ice*.282*within(.151,.777,UV.x)*line(line_y,.024);
		colour+=warm*.739*within(.809,.955,UV.x)*line(line_y,.138)*within(.22,.858,fract(UV.x*37.));
	}else if(surface==10){
		vec2 q=UV-.5;
		float band=floor(UV.x*93.);
		float power=.19*peak((band-58.+8.*sin(t))*.126)+.147*peak((band-28.+2.*cos(t))*.24);
		power+=.07*abs(cos(band*1.73+.86*t));
		colour+=mint*line(q.y+power,.004)+ice*.079*grid(UV*vec2(32.,8.));
		colour+=ice*(.08+.095*cos(23.*q.y-1.5*t))*within(.036,.339,q.y);
		colour+=warm*peak((q.y+.071)*22.)*.27;
		colour+=mint*within(-power,.0,q.y)*within(.093,.826,fract(UV.x*93.))*.36;
		colour+=warm*line(q.x-.141,.0022);
	}else{
		vec2 at=UV*vec2(13.,4.);
		float y=floor(at.y);
		float i=floor(at.x)+20.*y;
		float lit=smoothstep(.135,.771,.5+.5*sin(i*38.311+1.428*t));
		colour+=mix(ice,warm,step(8.,floor(at.x)))*within(.081,.928,fract(at.x))*within(.17,.798,fract(at.y))*(.026+.972*lit);
	}
	if(show_feed)colour=texture(feed,UV).rgb;
	ALBEDO=colour*clamp(energy,.17,1.39);
}
