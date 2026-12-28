shader_type spatial;
render_mode unshaded, shadows_disabled;

// An optical relief made from the house atlas. The instrument on the
// briefing wall slews to the same longitude and latitude as the map pin.
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int panel = 0;
uniform vec2 centre = vec2(0.);
uniform float elevation = 0.;
uniform float inclination = .316;
uniform float rate = 1.;

float mark(float distance_to_line, float thickness){
	float width=max(.001,fwidth(distance_to_line))*.85;
	return 1.-smoothstep(thickness-width,thickness+width,abs(distance_to_line));
}
float grid(vec2 p) {
	vec2 edge=abs(fract(p-.5)-.5)/max(fwidth(p),vec2(.0001));
	return 1.-smoothstep(.06,.91,min(edge.x,edge.y));
}
vec2 orthographic(vec2 p,vec2 angle){
	float z=sqrt(max(.00001,1.-dot(p,p)));
	float longitude=atan(p.x,z*cos(angle.y)-p.y*sin(angle.y))+angle.x;
	float latitude=asin(clamp(p.y*cos(angle.y)+z*sin(angle.y),-1.,1.));
	return vec2(.5+longitude/TAU,.5-latitude/PI);
}
vec3 map_colour(vec2 lookup, float intensity){
	vec3 masks=texture(atlas,lookup).rgb;
	float graticule=grid(lookup*vec2(24.,12.));
	vec3 ink=vec3(.009,.010,.013);
	vec3 plate=mix(vec3(.152,.161,.183),vec3(.418,.356,.274),intensity);
	vec3 islands=mix(ink,plate,masks.r);
	return islands+vec3(.192,.197,.21)*masks.b+vec3(.087,.096,.082)*graticule;
}
void fragment(){
	vec3 amber=vec3(.92,.713,.347);
	vec3 frost=vec3(.523,.612,.691);
	vec2 p=vec2(UV.x-.5,.5-UV.y)*2.;
	if(panel==0) {
		float r=length(p);
		if(r>.993)discard;
		vec2 uv=orthographic(p,centre);
		vec3 relief=map_colour(uv,.63);
		float glint=pow(max(.0,1.-length(p+vec2(.29,-.48))),4.);
		float vignette=pow(clamp(r,0.,1.),4.);
		float bead=mark(r-.035,.0036)+mark(r-.056,.0018);
		float cross_hair=mark(min(abs(p.x),abs(p.y)),.0016)*(1.-smoothstep(.072,.21,r));
		ALBEDO=relief*(1.-.57*vignette)+amber*(bead+cross_hair*.57)+frost*(.141*glint+.045*vignette);
	} else {
		p.x*=1.79;
		vec3 surface=vec3(.008,.009,.013);
		if(panel==1 || panel==2) {
			vec2 scale=vec2(.226,.446);
			vec2 uv=vec2(panel==1?.309:.793,.452)+p*vec2(1.,-.5)*scale;
			surface+=map_colour(uv,.16)*.857;
			for(int j=0;j<4;j++) {
				float t=float(j);
				float arc=p.y-(t*.282-.312+.317*sin(2.*p.x+t+.17*TIME));
				float sun=cos(p.x*2.56+.36*TIME+t)*.5+.5;
				surface+=amber*mark(arc,.0029)*(.14+sun*.58);
			}
			for(int i=0;i<6;i++) {
				float a=float(i)*2.47;
				float q=length(p-vec2(cos(a)*1.223,sin(a)*.329));
				surface+=amber*(mark(q-.026,.003)+.87*(1.-smoothstep(.0,.019,q)));
			}
		} else if(panel==4) {
			vec2 globe=p/.81;
			float r=length(globe);
			vec2 uv=orthographic(globe,vec2(.102*TIME,.393));
			float disc=1.-smoothstep(.988,1.,r);
			surface+=disc*map_colour(uv,.24);
			surface+=amber*(mark(r-1.045,.003)+mark(r-1.022,.008)*.39);
			for(int i=0;i<3;i++) {
				float a=float(i)*1.12+TIME*.039*rate+inclination;
				vec2 e=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*globe;
				float path=length(e*vec2(.782,1.93));
				surface+=frost*mark(path-1.,.005)*(.255+elevation*.556);
			}
		} else {
			float h=panel==3?1.:-1.;
			p.x*=h;
			surface+=vec3(.051,.056,.063)*grid(p*vec2(4.,6.));
			for(int i=0;i<8;i++) {
				float a=float(i)*.298;
				float azimuth=p.y-(.33+.23*sin(inclination))*sin(p.x*2.8+a+TIME*.273*h*rate);
				surface+=mix(amber,frost,a*.45)*mark(azimuth-.174*(a-1.),.004)*(.459+.361*elevation);
			}
			float tick=fract(TIME*.113*rate)*3.36-1.68;
			surface+=amber*mark(p.x-tick,.004)*.42;
		}
		float rim=max(abs(p.x/1.79),abs(p.y));
		surface+=.32*frost*mark(rim-.924,.003);
		ALBEDO=surface;
	}
}
