shader_type spatial;
render_mode cull_back;

// Kiln glass with fine horizontal tool marks. Three translucent ridges are
// separated by chased gold. Use surface lighting so it dims with the chapel.
float stria(vec2 p){
	return fract(sin(dot(floor(p),vec2(12.727,45.326)))*3423.2333);
}

void fragment() {
	vec2 p = vec2(UV.x,1.0-UV.y)*2.0-1.0;
	float radius=length(p);
	if (radius>1.0) discard;
	float aa = max(.0015, fwidth(p.x)+fwidth(p.y));
	float x = p.x;
	float y = p.y;
	float sun = length(p-vec2(0.0,.235));
	float grain=stria(vec2(37.,329.)*p+2.4*sin(13.*p.y+p.x*.4))-.5;
	vec3 sky=mix(vec3(.87,.648,.387),vec3(.139,.325,.347),smoothstep(.03,1.,y));
	sky = mix(sky,vec3(.99,.836,.55),.56*exp(-1.3*sun));
	float medallion=1.-smoothstep(.268-aa,.268+aa,sun);
	vec3 colour=mix(sky,vec3(1.,.872,.564),medallion);
	float gilt=1.-smoothstep(.005,.005+aa,abs(sun-.286));
	float back=.005+.128*abs(x)+.053*sin(6.2*x-1.)+.012*sin(19.2*x+2.1);
	float mid=-.063+.211*abs(x)-.069*cos(4.4*x-2.6)-.017*sin(11.*x);
	float near=-.138+.194*x*x+.051*sin(6.1*x+1.66)+.013*sin(17.2*x);
	colour=mix(colour,vec3(.39,.449,.364),1.-smoothstep(back-aa,back+aa,y));
	gilt=max(gilt,1.-smoothstep(.003,.003+aa,abs(y-back)));
	colour=mix(colour,vec3(.172,.304,.281),1.-smoothstep(mid-aa,mid+aa,y));
	gilt=max(gilt*smoothstep(mid-aa,mid+aa,y),1.-smoothstep(.005,.005+aa,abs(y-mid)));
	colour=mix(colour,vec3(.061,.157,.152),1.-smoothstep(near-aa,near+aa,y));
	gilt=max(gilt*smoothstep(near-aa,near+aa,y),1.-smoothstep(.006,.006+aa,abs(y-near)));
	float water=1.-smoothstep(-.155-aa,-.155+aa,y);
	vec3 lake=mix(vec3(.033,.114,.138),vec3(.271,.474,.453),smoothstep(-1.,-.16,y));
	float gleam=exp(-4.8*abs(x+.032*sin(y*87.)+.073*cos(y*49.)))*(.5+.5*sin(y*177.));
	colour=mix(colour,mix(lake,vec3(.88,.616,.311),gleam*.95),water);
	gilt=max(gilt*(1.-water),1.-smoothstep(.004,.004+aa,abs(y+.155)));
	gilt=max(gilt,1.-smoothstep(.004,.004+aa,abs(radius-.928)));
	ALBEDO=mix(colour*(1.+grain*.121),vec3(.902,.613,.269),gilt);
	METALLIC=.16+.55*gilt;
	ROUGHNESS=.31+grain*.16;
	SPECULAR=.32;
}
