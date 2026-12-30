shader_type spatial;
render_mode cull_back;

// One physical model, one draw. Alpha stores a material number. The indexed
// vertices carry the paint and soft ambient occlusion of the actual carving.
varying vec3 cell;
varying vec3 plane;

void vertex() {
	cell = VERTEX / .00534;
	plane = NORMAL;
}

float seed(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(.1031,.11137,.0973));
	v += dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	int stock = int(floor(.5 + 255.*COLOR.a));
	vec3 paint = pow(clamp(COLOR.rgb,vec3(.002),vec3(1.)),vec3(2.14));
	vec2 roof = vec2(UV.x+UV.y,UV.y-UV.x);
	vec2 courses = vec2((cell.x+.811*cell.z)*.242,cell.y*.982);
	vec2 edge = fwidth(roof);
	vec2 span = fwidth(courses);
	float rough = .71;
	float metal = .0;
	float spec = .27;
	float relief = .0;
	if(stock==0) {
		paint *= 1.04;
		EMISSION = paint*(.142+.035*(1.-abs(plane.y)));
	} else if(stock==2) {
		// Voss slate. Dark key at two edges and a little catching light on
		// the opposite lip. The entire pattern filters out in the distance.
		vec2 uv = fract(roof);
		float near_weight = 1.-smoothstep(.27,.875,max(edge.x,edge.y));
		vec2 aa = max(.029*vec2(1.),.59*edge);
		vec2 border = smoothstep(vec2(.032)-aa,vec2(.032)+aa,min(uv,1.-uv));
		vec2 glaze = smoothstep(vec2(.921)-aa,vec2(.921)+aa,uv);
		float key = min(border.x,border.y);
		float fleck = seed(floor(roof))-.5;
		paint *= 1.+near_weight*(.262*fleck+.153*max(glaze.x,glaze.y)-.592*(1.-key));
		rough = .533+near_weight*(.167*fleck+.064*(1.-key));
		metal = .153;
		spec = .37;
		relief = near_weight*(.45*(uv.x+uv.y)+.42*key);
	} else if(stock==1) {
		// Stagger the small, flat wall shingles. The carved returns are
		// reserved in solid timber, with no shingle pattern.
		vec2 id = vec2(courses.x+.5*mod(floor(courses.y),2.),courses.y);
		vec2 uv = fract(id);
		vec2 aa = max(.047*vec2(1.),.53*span);
		vec2 join = smoothstep(vec2(.044)-aa,vec2(.044)+aa,min(uv,1.-uv));
		float near_weight = (1.-smoothstep(.31,.93,span.y))*(1.-abs(plane.y));
		float key = .53*join.x+.47*join.y;
		paint *= 1.+near_weight*(.127*(seed(floor(id))-.5)-.28*(1.-key)+.061*uv.y);
		rough = .66;
		relief = .57*near_weight*(key-.41*uv.y);
	} else if(stock==3) {
		metal = .52;
		rough = .473;
		spec = .238;
	} else if(stock==4) {
		float glancing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.);
		float sky = smoothstep(-.27,.26,UV.y+.241*UV.x-.48);
		float fill = .57+.43*clamp(UV.y,.0,1.)+.11*sky;
		EMISSION = paint*(.191+.158*sky)+vec3(.127,.158,.214)*glancing;
		paint *= fill;
		rough = .242;
		spec = .31;
		metal = .13;
		if (abs(plane.y)>.88) {
			rough = .643;
			spec = .108;
			metal = .03;
			EMISSION = paint*.023;
			paint *= .58;
		}
	} else if(stock==5) {
		rough = .568;
	}
	if(stock==1 || stock==5) {
		paint = mix(paint,vec3(dot(paint,vec3(.3,.55,.15))),.261);
		EMISSION = paint*.074;
	}
	ALBEDO = paint;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL = normalize(NORMAL+vec3(-dFdx(relief),dFdy(relief),0.)*.31);
}
