shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 silk : source_color = vec3(.96,.92,.86);
uniform vec3 insert : source_color = vec3(.12,.38,.36);
uniform vec3 trousers : source_color = vec3(.23,.21,.195);
uniform vec3 sole : source_color = vec3(.105,.092,.081);
uniform vec3 metal : source_color = vec3(.95,.68,.31);
uniform vec3 light_tint : source_color = vec3(1.,.825,.52);
uniform float active = 0.;
uniform float eyes = 3.45;
uniform float sitting = 0.;
uniform bool local_suit = false;

// Capture cameras see a single correctly rigged figure. Only a wearer looking
// down sees the chest set a little further back, the offset of their eye from
// their spine. This keeps both hands on screen and leaves the eye ray untouched.
void vertex(){
	if(local_suit && (CAMERA_VISIBLE_LAYERS & 131072u) == 0u) {
		float h = VERTEX.y + .36*sitting;
		float walk = .053 + .203*smoothstep(.17,1.31,h);
		float seat = .008 + .243*smoothstep(.901,1.405,h);
		VERTEX.z += mix(walk,seat,sitting);
	}
}
float hash(vec2 uv){
	vec3 p=fract(vec3(uv.xyx)*.1097);
	p+=dot(p,p.zxy+33.129);
	return fract((p.x+p.y)*p.z);
}
float bell(float t,float w){
	return exp(-t*t/(w*w));
}

void fragment(){
	vec3 color=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float m=UV.x;
	float view=clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	float edge=1.-view;
	vec3 r=reflect(-VIEW,NORMAL);
	float soft=bell(r.y-.364,.226)+.4*bell(r.y+.27,.17);
	float narrow=bell(r.y-.653,.042)+.47*bell(r.x-.44,.075);
	float box=soft*.33+narrow*.58;
	ALBEDO=color;
	ROUGHNESS=.493;
	SPECULAR=.36;
	if(m<3.5 || (m>7.5 && m<8.5)){
		// Pearl cotton over a satiny lining, with the weave tapering off
		// below pixel scale to avoid sparkling at a distance.
		vec3 dye= m<.5 ? silk : (m<1.5?insert:(m<2.5?trousers:(m<3.5?mix(metal,silk,.15):sole)));
		float close=1.-smoothstep(.017,.235,max(fwidth(UV2.x),fwidth(UV2.y)));
		float brush=hash(floor(UV2*vec2(4.7,12.3)))-.5;
		float nap=hash(floor(UV2*vec2(11.3,6.7)))-.5;
		ALBEDO=dye*color*(1.+.088*close*(brush+nap));
		ROUGHNESS=m>2.5?.352:.605;
		SPECULAR=m>2.5?.33:.254;
		RIM=.279;
		RIM_TINT=.843;
		EMISSION=ALBEDO*(.052+.025*edge+.023*soft);
	}else if(m<4.5){
		ALBEDO=metal*color;
		METALLIC=.61;
		ROUGHNESS=.236;
		EMISSION=metal*(.198+.466*box+.114*edge)*color;
	}else if(m<5.5){
		// Distinct flat faces with a refractive-looking amber core. The
		// specular bands move relative to the eye, even in unprobed rooms.
		// Each triangular cut carries its own barycentric coordinates.
		// A second, displaced set of edges is seen through the outer bevel.
		float apex=COLOR.r;
		float cap=step(0.,UV.y);
		float rim=min(COLOR.g,COLOR.b);
		float f=abs(UV.y);
		float shift=.098*r.x+.04*r.y;
		float edge1=COLOR.b+.47*apex-.488-shift;
		float edge2=COLOR.g+.173*apex-.243+shift;
		float edge3=COLOR.b+.09*apex-.173+.38*shift;
		float glass=.2+.306*f+.236*cap+apex*.38;
		glass+=.284*step(0.,edge1)-.087*step(0.,edge2)+.118*step(0.,edge3);
		glass+=.26*bell(edge3,.071)+.55*bell(apex-.833,.131);
		float facet=bell(edge1,.012)+.45*bell(edge2,.022)+.26*bell(edge3,.018);
		float border=bell(rim,.037)+bell(apex,.026);
		vec3 tint=mix(metal,light_tint,smoothstep(.58,1.52,glass));
		tint *= (.793 + .281*smoothstep(.49,1.4,glass));
		vec3 bounce=mix(light_tint,vec3(1.,.965,.898),.36);
		ALBEDO=tint*(.214+.123*view);
		ROUGHNESS=.215;
		METALLIC=.236;
		EMISSION=(tint*glass+(.287*box+.297*facet+.473*border+.31*edge*edge)*bounce)*(1.+.126*active);
	}else if(m>10.5){
		ALBEDO=vec3(.034,.022,.015);
		METALLIC=.5;
		ROUGHNESS=.34;
	}else if(m>6.5 && m<7.5){
		ALBEDO=vec3(.93,.96,1.);
		EMISSION=vec3(1.,.984,.912)*eyes;
		ROUGHNESS=.264;
	}else if(m<9.5){
		float f=m<6.5?1.53:1.71;
		vec3 shine=mix(light_tint,vec3(.995,.968,.922),m<6.5?.22:.62);
		ALBEDO=color*shine;
		ROUGHNESS=.248;
		EMISSION=shine*f*color*(1.+active*.246);
	}else{
		ALBEDO=metal*color;
		METALLIC=.219;
		ROUGHNESS=.264;
		EMISSION=metal*color*(.311+.342*box+.271*edge);
	}
}
