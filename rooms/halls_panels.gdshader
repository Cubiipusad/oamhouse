shader_type spatial;
render_mode unshaded, cull_back;
// Nine portrait displays form one slow, continuous panorama. Local feeds
// supplied by the controller are mounted exactly over each active pixel area.
uniform float panel = 0.0;
uniform float daylight = 1.0;
uniform float room_power = 1.0;
float waves(float x, float off) {
	return sin(x*1.81+off)*.51 + cos(x*3.91+off*.56)*.31 + sin(x*13.41)*.116
	+ sin(x*23.13+off*2.0)*.061 + sin(x*35.37+1.7)*.027;
}
void fragment() {
	float x=(panel+UV.x)*1.483;
	float y=UV.y;
	float night=1.-daylight;
	vec3 ice=mix(vec3(.158,.298,.326),vec3(.674,.748,.695),smoothstep(.0,.454,y));
	vec3 horizon=mix(ice,vec3(.66,.496,.297),smoothstep(.304,.596,y)*.84);
	vec3 colour=horizon;
	for(int i=0;i<5;i++){
		float t=float(i)*.25;
		float height=.371+t*.286+.069*waves(x+5.57*t,2.4+float(i));
		vec3 layer=mix(vec3(.425,.479,.445),vec3(.021,.083,.105),t);
		layer+=vec3(.029,.027,.021)*sin(x*3.218+y*17.17+t);
		layer+=vec3(.048,.045,.032)*smoothstep(0.0,.091,y-height);
		colour=mix(colour,layer,smoothstep(height-.002,height+.001,y));
	}
	if(y>.72) {
		float ripple=.038*waves(x+TIME*.031,y*410.1)+.014*waves(x,y*1237.7);
		vec3 water=mix(vec3(.21,.35,.367),vec3(.028,.083,.119),smoothstep(.716,.993,y));
		colour=water+vec3(.361,.42,.437)*ripple;
	}
	colour*=mix(vec3(1.0),vec3(.323,.541,.658),night);
	colour*=mix(.67,1.0,clamp(room_power,.0,1.5));
	ALBEDO=colour;
}
