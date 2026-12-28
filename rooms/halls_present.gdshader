shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D feed: source_color, filter_linear, repeat_disable;
uniform bool show_feed=false;
uniform int house_cue=0;
uniform float output_level=1.0;
uniform float display_aspect=2.991;

// House hold slide. Three fine lines cross on one vanishing point. Ease the
// field of light slowly along the silk while a presentation is preparing.
vec3 hold(vec2 uv) {
	float x=uv.x;
	float t=TIME*.089;
	float wave=.62+.16*cos(3.92*x+.035*sin(t))-.033*(x-.5);
	wave+=.019*cos(8.1*x)+.009*sin(t*.66);
	float upper=.518+.132*sin(3.58*x+.041*sin(t))-.106*x;
	float lower=wave+.171*pow(x,3.)-.068*cos(3.12*x);
	float edge=min(.008,max(.00062,fwidth(uv.y)));
	float d=uv.y-wave;
	float v=uv.y-upper;
	float k=uv.y-lower;
	float bow=exp(-18.*d*d);
	float spot=.34+.66*exp(-7.*pow(abs(x-.51-.086*cos(t)),2.));
	float light=exp(-5.*abs(d));
	vec3 velvet=mix(vec3(.0047,.021,.027),vec3(.018,.051,.061),spot*bow);
	velvet+=vec3(.00082,.0092,.011)*smoothstep(.03,.8,1.-uv.y);
	vec3 amber=vec3(1.12,.779,.494);
	vec3 pearl=vec3(.807,.835,.796);
	float a=1.-smoothstep(-edge,edge,d);
	float b=smoothstep(-edge,edge,v);
	float c=1.-smoothstep(-edge,edge,k);
	vec3 silk=velvet+vec3(.061,.053,.034)*spot*light;
	silk+=b*a*amber*(.024+.387*exp(-22.*abs(d)));
	silk+=(1.-b)*(1.-a)*amber*(.144+.349*exp(-21.*abs(d)));
	silk+=(1.-a)*c*pearl*(.141*exp(-11.*abs(d)));
	silk+=amber*(1.-smoothstep(.0,.0008+edge,abs(v)))*.298;
	silk+=pearl*(1.-smoothstep(.0,.00068+edge,abs(k)))*.092;
	silk+=amber*exp(-48.*abs(d))*.214;
	silk+=vec3(1.,.757,.494)*(1.-smoothstep(.00021,.0013+edge,abs(d)))*1.817;
	return silk;
}

void fragment(){
	vec3 image=hold(UV);
	if(show_feed) {
		// Fit the slide without distorting its native ratio. The same
		// programme signal goes to the backstage and gallery confidence feeds.
		vec2 dims=vec2(textureSize(feed,0));
		float ratio=display_aspect/(dims.x/max(1.,dims.y));
		vec2 slide=(UV-.5)*vec2(max(1.,ratio),max(1.,1./ratio))+.5;
		vec3 texel=texture(feed,clamp(slide,vec2(.0),vec2(1.))).rgb;
		vec2 inside=step(vec2(.0),slide)*step(slide,vec2(1.));
		image=mix(vec3(.00082,.00095,.00115),texel,inside.x*inside.y);
	}
	if(house_cue==4)image=vec3(0.);
	ALBEDO=image*output_level;
}
