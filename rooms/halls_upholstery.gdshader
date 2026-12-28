shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One material for every formed panel and its brass inlays. The row and
// seat are instances, so numerals never need a second coplanar surface.
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D numbers : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 dimmers=vec4(1.,.88,.97,1.);
uniform vec2 selection=vec2(0.);
uniform vec3 lamp_colour=vec3(1.,.867,.69);
varying vec3 local;
varying vec3 direction;
varying flat vec4 address;
varying flat vec2 panel;
void vertex(){
	local=VERTEX;
	direction=NORMAL;
	panel=UV;
	address=INSTANCE_CUSTOM;
}

// Distances in metres. The same profiles are used on all levels of detail.
float cover_distance(vec2 at,vec2 half_size,float rounding) {
	vec2 d=abs(at)-half_size+rounding;
	return min(max(d.x,d.y),0.)+length(max(d,vec2(0.)))-rounding;
}
float rule(float position, float half_width, float aa) {
	return 1.0-smoothstep(half_width,half_width+aa,abs(position));
}
float figure(vec2 at, float value) {
	vec2 coords=at+vec2(.5);
	vec2 margin=step(abs(at),vec2(.5));
	vec2 mapped=vec2(fract(coords.x*2.),coords.y);
	float ones=mod(value,10.);
	float digit=at.x>=.0 ? ones : floor(value*.1);
	vec2 uv=vec2((digit+mapped.x)*.1,mapped.y);
	vec2 grad=vec2(.2,1.);
	return textureGrad(numbers,uv,dFdx(at)*grad,dFdy(at)*grad).r*margin.x*margin.y;
}

void fragment(){
	int kind=int(panel.x+.5);
	float side=panel.y;
	vec3 n=normalize(direction);
	float reach=length(VERTEX);
	float detail=1.-smoothstep(4.75,12.,reach);
	float fine=1.-smoothstep(1.45,5.1,reach);
	float aa=clamp(length(fwidth(local))*.59,.00017,.022);
	// Mocha velvet over the seat. More wear resistant smooth leather
	// on top of the sculpted aisle standard and around its base.
	vec3 suede=pow(vec3(.598,.543,.518),vec3(2.2));
	vec3 leather=vec3(.184,.148,.117);
	vec3 nickel=vec3(.65,.474,.274);
	vec3 flint=vec3(.056,.041,.032);
	vec3 tone=suede;
	float metal=0.;
	float rough=.796;
	float cloth=1.;
	float edge=0.;
	bool chosen_row=abs(selection.x-round(100.*address.y))<.5;
	bool selected=chosen_row && abs(selection.y-round(100.*address.x))<.5;
	float signal=0.;
	float digit=0.;
	vec2 p=local.xy;
	float seam=1.;
	float second=1.;
	float button=0.;
	float along=0.;
	if(kind==0){
		float crown=local.x/.262;
		// Unwrap the bowed shell to follow its real shoulder and rolled seam.
		vec2 plane=vec2(local.x/(.91+.09*smoothstep(.292,.774,local.y)),local.y+.009*crown*crown*smoothstep(.78,.943,local.y));
		float rear=1.-smoothstep(-.187,.215,n.z);
		float left=cover_distance(plane-vec2(0.,.6125),vec2(.242,.3235),.05);
		float right=cover_distance(plane-vec2(0.,.6145),vec2(.23,.3005),.049);
		seam=mix(right,left,rear);
		along=dot(plane,vec2(1.005,.995));
		tone*=mix(1.077,.956,rear);
		// Soft self-occlusion where the seat pad meets the lumbar roll.
		tone*=mix(.535+.465*smoothstep(.42,.702,local.y),1.,rear);
		p=vec2(local.x,plane.y+.39*local.z);
	} else if(kind==1){
		p=local.xz;
		along=p.x+p.y;
		seam=cover_distance(p-vec2(0.,.065),vec2(.218,.186),.05);
		tone*=.731+.302*smoothstep(-.12,.114,local.z);
	} else if(kind==2){
		p=vec2(local.z+.031*(1.-smoothstep(.102,.57,local.y)),local.y);
		along=p.x+p.y;
		seam=cover_distance(p-vec2(0.,.34),vec2(.204,.244),.03);
		tone=suede*vec3(1.05,1.001,.981);
		tone*=.764+.324*smoothstep(-.018,-.007,seam);
		if(abs(side-(address.z*2.-1.))<.111 && n.x*side>.35){
			// Row number, on the aisle-facing edge only.
			vec2 xy=vec2(-p.x*side,.487-p.y);
			float d=cover_distance(xy,vec2(.062,.042),.016);
			button=detail*(1.-smoothstep(.0,aa,d));
			edge=rule(d+.004,.00085,aa)*detail;
			digit=figure(xy/vec2(.083,.055),round(100.*address.y));
		}
	} else if(kind==3){
		p=vec2(local.x-side*.274,local.z);
		tone=leather;
		rough=.531;
		cloth=.25;
		seam=cover_distance(p-vec2(0.,.012),vec2(.029,.231),.022);
		along=p.x+p.y;
		if(side>0. && n.y>.5){
			// Small engraved plaque pressed into the arm cap, oriented
			// toward the person approaching from the row access aisle.
			vec2 xy=p-vec2(0.,.17);
			float d=cover_distance(xy,vec2(.027,.023),.009);
			button=detail*(1.-smoothstep(.0,aa,d));
			edge=rule(d+.002,.00057,aa)*detail;
			digit=figure(xy/vec2(.042,.029),round(address.x*100.));
		}
	} else{
		cloth=0.;
		tone=kind==4 ? nickel : flint;
		rough=kind==4 ? .304 : .48;
		metal=.64;
	}
	if(cloth>0.){
		if(detail>.001) {
			// Medium-scale nap and tightly spun fine grain. Fade the seam
			// before the cut becomes narrower than a pixel.
			p+=vec2(address.w,-address.w*.7);
			vec2 strand=vec2(p.x*1.4-.154*p.y,.682*p.y+.089*p.x);
			float grain=texture(weave,strand).r;
			float fiber=texture(weave,strand.yx*.563).r;
			float nap=texture(weave,strand*vec2(2.18,1.41)).r;
			tone*=1.+detail*cloth*clamp((grain-.773)*2.73+(fiber-.773)*.912+(nap-.773)*fine*2.3,-.36,.373);
			float roll=rule(seam-.0037,.00145,aa);
			float valley=rule(seam,.00106,aa);
			float stitch=rule(seam+.0044,.00063,aa)*(.45+.55*cos(along*1048.));
			float crisp=1.-smoothstep(.0023,.009,aa);
			tone*=1.+detail*crisp*(.285*roll-.638*valley+.535*fine*stitch);
			tone*=1.-.138*detail*rule(seam,.0034,.011);
			rough+=.236*fine*(grain-.761);
		}
		tone*=.97+.06*address.w;
	}
	if(button>.0001){
		tone=mix(tone,nickel*(1.-.52*edge)*(1.-.965*digit),button);
		rough=mix(rough,.391,button);
		metal=mix(metal,.36,button);
		cloth*=1.-button;
	}
	// The cove catches the head of each row. Use a grazing sheen on
	// textile only, with no residual highlights on the blackout cue.
	float house=clamp(dimmers.x,.0,1.25);
	float top=smoothstep(.257,.973,local.y);
	float edge_light=smoothstep(.824,.952,local.y)*(.53+.47*max(.0,n.y));
	float intensity=clamp(.798*house+.069*dimmers.z+.133*dimmers.y,0.,1.32);
	float illumination=.337+.523*top+.216*max(.0,n.y);
	ALBEDO=tone*illumination*mix(.009,1.,sqrt(intensity));
	EMISSION=tone*((.011+.027*top)*house+.012*dimmers.z);
	EMISSION+=tone*lamp_colour*(.196*house+.071*dimmers.y)*edge_light;
	EMISSION+=tone*lamp_colour*(.091*house+.032*dimmers.y)*smoothstep(.909,.952,local.y);
	EMISSION+=button*tone*.08*dimmers.z;
	// A narrow luminous inlay at the correct row and arm catches the
	// same blue as the route underfoot. Keep the numerals unobstructed.
	if(chosen_row){
		if(kind==2 || (kind==3 && selected)){
			signal=edge+.17*button*(1.-digit);
		}
		if(selected && kind==4){
			signal=.55*smoothstep(.083,.216,local.z);
		}
		if(selected && kind==0){
			signal=.66*smoothstep(.87,.93,local.y)*rule(seam,.0023,min(.005,aa))*detail;
		}
		float pulse=.85+.15*sin(TIME*2.48);
		EMISSION+=vec3(.012,.284,.726)*signal*(.38+1.68*house)*pulse;
	}
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.243*intensity;
	RIM=.102*cloth*intensity;
	RIM_TINT=.81;
}
