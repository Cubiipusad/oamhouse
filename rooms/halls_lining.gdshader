shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// The physical coves in the mouldings have dedicated returns. This is
// reflected light mapped to the cross-section of each return. The warm
// wash follows the real dimmer even outside the live spotlight budget.
uniform sampler2D cut_stone:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D weave:repeat_enable,filter_linear_mipmap;
uniform vec4 dimmers=vec4(1.,.88,.97,1.);
uniform vec3 lamp_colour=vec3(1.,.867,.69);
uniform mat4 from_world;
uniform int finish=0;
varying vec3 p;
varying vec3 axis;
void vertex(){
	p=(from_world*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(mat3(from_world)*MODEL_NORMAL_MATRIX*NORMAL);
}
float peak(float a){return exp(-a*a);}
float rhythm(float x,float width){
	return abs(fract(x/width+.5)-.5)*width;
}
float line(float x,float w){
	float span=clamp(fwidth(x),.00023,.33);
	return 1.-smoothstep(max(0.,w-.48*span),w+.5*span,x);
}
float chamfer(float t,float s) {
	float pitch=clamp(fwidth(t),.00013,.32);
	return exp(-s*abs(t))*(1.-.36*smoothstep(.012,.07,pitch));
}
void fragment(){
	float x=abs(p.x);
	float y=p.y;
	float z=p.z;
	float spot=1.-smoothstep(-28.,-19.,z);
	float section=UV.y;
	vec2 face=vec2(x-z,p.y);
	if(abs(axis.y)>.66)face=p.xz;
	float f=texture(cut_stone,face*vec2(.19,.27)).r;
	float grain=texture(weave,face*vec2(.82,.92)).x;
	float mottle=clamp(1.+(f-.784)*.384+(grain-.776)*.106,.723,1.192);
	float ell=length(vec2(x/11.92,(z+14.7)/10.8));
	float accent=dimmers.z;
	float house=dimmers.x;
	float show=dimmers.y;
	float power=.807*house+.193*accent;
	float lum=.0;
	float metal=.0;
	float rough=.62;
	vec3 base=vec3(.622,.517,.414);
	vec3 glow=vec3(.0);
	vec3 strip=vec3(1.,.594,.271);
	vec3 warm=vec3(1.,.707,.464);
	vec3 ivory=vec3(1.,.786,.603);
	if(finish==0){
		// Cut and matched travertine panels in the front elevations.
		float joint=max(line(rhythm(face.x+.015,2.965),.004),line(rhythm(face.y+.056,1.538),.004));
		base=vec3(.65,.482,.312)*mottle*(1.-.178*joint);
		float foot=.558+.442*smoothstep(.0,.62,y);
		float scallop=.34+.66*peak(rhythm(face.x,3.155)*.837);
		float high=smoothstep(-3.49,24.115,z);
		float ceiling=22.236+high*8.117+pow(smoothstep(13.6,25.486,x),3.)*(3.42-high*1.809);
		float frieze=exp(-abs(ceiling-y)*2.544);
		float centre=abs(x-27.14);
		float downlights=peak(centre*.848)*(peak((y-4.461)*1.031)+peak((y-9.57)*1.105)+peak((y-17.423)*.811)+peak((y-24.641)*.63));
		float top=.032+.109*(.5+.5*cos(.4*x+.33*z));
		vec2 border=vec2(x-19.113,y-17.689);
		float arch=length(max(border,vec2(.0)))+min(max(border.x,border.y),.0)-2.147;
		float reveal=exp(-abs(arch-.481)*4.129)+.83*exp(-abs(arch-.873)*6.811);
		reveal+=.671*exp(-abs(arch-1.453)*5.38)+.411*exp(-abs(arch-2.154)*3.74);
		float flank=1.-smoothstep(26.5,30.38,x);
		base*=vec3(.927,.832,.787)*(.921+.089*cos(face.x*1.591))*(1.-.479*reveal*spot);
		base*=clamp(1.+(f-.799)*1.144+.027*sin(face.y*38.643+.418*sin(face.x)),.548,1.412);
		glow=base*(.315+top)*power*foot;
		glow+=warm*(1.133+scallop*1.127)*frieze*accent*spot;
		glow+=lamp_colour*show*spot*(.073+.128*peak((y-6.6)*.118))*mottle*flank;
		glow+=strip*accent*spot*.578*exp(-abs(arch-.171)*6.058);
		glow+=warm*accent*.918*downlights*spot;
		glow+=strip*accent*spot*1.641*exp(-abs(y-22.100)*4.023)*(1.-smoothstep(13.,16.8,x));
		rough=.412;
	}else if(finish==1 || finish==5){
		// Fine brushed bronze versus smoked bronze.
		float glaze=.585+.415*pow(.5+.5*sin(1.24*x+.937*z+.122*y),4.);
		float edge=.19+.811*pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
		base=vec3(.74,.498,.242)*mottle;
		float glint=pow(.5+.5*cos((x-z)*.918-.663),18.);
		glow=base*(.371*power+.417*accent*glaze+edge*.176*power+glint*.516*accent);
		metal=.63;
		rough=.311;
		if(finish==5){
			base*=vec3(.173,.176,.182);
			glow*=vec3(.209,.227,.234);
			metal=.41;
			rough=.49;
		}
	}else if(finish==2 || finish==3){
		base=ivory*mottle*.831;
		float halo=peak((x-27.172)*.674);
		glow=base*(.279*power+.269*accent*halo);
		if(finish==3){
			glow=base*(.147*power+.104*accent*halo);
			base*=.773;
		}
	}else if(finish==4){
		// The perforated lining behind the side tiers has narrow vertical
		// bronze blades and grazing sconces, with a shadow between casts.
		float pitch=face.x;
		if(x>29.)pitch=z;
		float step_x=rhythm(pitch,.113);
		float blade=line(step_x,.018);
		float foot=pow(.5+.5*sin(pitch*55.6),2.);
		float stable=1.-smoothstep(.021,.053,fwidth(pitch));
		float pattern=mix(.274,blade+.158*foot,stable);
		float sconce=exp(-rhythm(z+18.76,5.29)*2.24);
		float flare=.607;
		base=mix(vec3(.015,.008,.006),vec3(.219,.112,.054),pattern)*mottle;
		glow=base*(power*.248+accent*(.21+sconce*flare));
		glow+=warm*accent*(.017+.316*sconce)*flare*pattern;
		metal=.334;
		rough=.487;
	}else if(finish==6 || finish==15){
		base=vec3(.0089,.0065,.0063)*mottle;
		rough=.94;
		glow=warm*accent*.0011;
		if(finish==15){base*=.51;glow*=.52;}
	}else if(finish==7){
		base=vec3(.724,.528,.301)*mottle;
		glow=base*.294*power+strip*(.17+1.447*exp(-section*3.1))*accent;
	}else if(finish==8){
		base=warm*.642;
		glow=vec3(3.71,2.46,1.251)*accent;
		rough=.374;
	}else if(finish==9){
		float hi=exp(-section*5.33);
		float low=exp(-(1.-section)*5.13);
		base=ivory*mottle*.966;
		glow=base*.437*power;
		glow+=warm*accent*(.397+.836*hi+.867*low)*mottle;
		rough=.47;
	}else if(finish==10){
		// The concave lip of the oculus catches the hidden tape above it.
		base=vec3(.713,.423,.192)*mottle;
		glow=base*.272*power+strip*(.261+.956*exp(-section*2.137))*accent;
		rough=.344;
		metal=.47;
	}else if(finish==11){
		// Three elliptical levels separated by warm reflected light.
		float ring=ell>.811?.984:(ell>.632?.81:.631);
		float wash=exp(-abs(ell-ring)*26.96);
		base=vec3(.829,.561,.385);
		glow=base*(.244*power+.154*accent);
		glow+=vec3(1.,.643,.392)*accent*(2.331*wash+.151*pow(clamp(ell/ring,.0,1.),4.));
		rough=.731;
	}else if(finish==12){
		float a=line(rhythm(x,.068),.01);
		float c=line(rhythm(y,.094),.012);
		float mesh=mix(.466,max(a,c),1.-smoothstep(.019,.068,fwidth(x)));
		base=mix(vec3(.079,.042,.023),vec3(.384,.231,.12),mesh);
		glow=base*(.392*power+.128*accent);
		metal=.32;
		rough=.51;
	}else if(finish==13){
		float adjacent=exp(-abs(ell-1.)*9.3);
		float cove=peak((x-14.723)*.68)+peak((x-22.89)*.47);
		float stage=exp(-abs(z+29.42)*.93);
		base=ivory*.873;
		glow=base*power*.283;
		glow+=warm*(.359*adjacent+.473*cove+.429*stage)*accent;
		rough=.754;
	}else if(finish==14){
		base=vec3(.889,.751,.632);
		glow=base*.381*power+warm*(.362+1.282*exp(-section*3.86))*accent;
		rough=.719;
	}
	float scale=.71;
	if(finish==0)scale=.716;
	if(finish==1||finish==5)scale=.596;
	if(finish==3)scale=.691;
	if(finish==4)scale=.363;
	if(finish==8)scale=1.178;
	if(finish==9)scale=.793;
	if(finish==10)scale=.837;
	if(finish==11)scale=.891;
	if(finish==13)scale=.486;
	if(finish==14)scale=.751;
	ALBEDO=base*scale*(.012+.988*min(1.,power+.126*spot*show));
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.316*min(1.,power);
	EMISSION=glow*scale;
}
