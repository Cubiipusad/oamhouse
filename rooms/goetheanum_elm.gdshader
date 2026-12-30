shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Metric texture frame, including the inside of the wing, the undersides of
// the hands and the far side of the rock. Both light channels follow the cuts.
uniform sampler2D elm : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 position_elm;
varying vec3 axis;
varying vec4 timber;

void vertex(){
	position_elm = VERTEX;
	axis = NORMAL;
	timber = COLOR;
}

void fragment(){
	vec3 w = pow(clamp(abs(axis), vec3(.001), vec3(1.0)), vec3(4.0));
	w /= max(dot(w, vec3(1.0)), 0.0001);
	vec3 p = position_elm / 1.53;
	vec4 relief = texture(elm,p.xy) * w.z + texture(elm,p.zy) * w.x + texture(elm,p.xz) * w.y;
	float press = clamp(timber.a, 0., 1.);
	// Multisample shading can evaluate a subpixel edge outside its face.
	// Clamp interpolated attributes before fractional powers at knife cuts.
	float value = 0.5 + clamp(timber.g, .1, .92);
	float warm = clamp(2.0 * timber.b - 1.0, -.58, .59);
	vec3 wood = vec3(.481,.234,.089) + vec3(.018,-.083,-.064) * warm;
	vec3 n = normalize(NORMAL+vec3(1.e-10));
	// Recover the texture gradient in the tangent plane, independent of UV
	// seams. Use a short roll-off on grazing edges and sub-pixel gouges.
	vec3 ax = dFdx(VERTEX);
	vec3 ay = dFdy(VERTEX);
	vec3 e = cross(ay,n);
	vec3 f = cross(n,ax);
	float determinant = dot(ax,e);
	float relief_height = dot(relief.gba - vec3(.45,.445,.53),vec3(.0106, .0078, .00173)) * (.456+.615*press);
	vec3 slope = (dFdx(relief_height)*e + dFdy(relief_height)*f) *
		(sign(determinant)/max(abs(determinant),1.e-9));
	slope = clamp(slope,vec3(-3.),vec3(3.))*smoothstep(.055,.38,dot(n,VIEW));
	NORMAL = normalize(n - slope * inversesqrt(1.0 + dot(slope,slope)*4.0));
	float pore = (relief.r-.516)*.55 + (relief.a-.53)*.23;
	float cavity = clamp(timber.r,0.,1.);
	// UV holds diffuse visibility from each of the two broad washes.
	// Preserve the actual view-dependent shine of the wood underneath.
	vec2 cast = clamp(UV,vec2(0.),vec2(1.));
	float wash = .567 + .562*cast.x + .25*cast.y;
	vec3 tone = mix(vec3(.926,.971,1.052),vec3(1.02,1.01,1.),cast.x);
	ALBEDO = wood*tone*pow(value,1.41)*(1.0+pore)*(.576+.424*cavity)*wash;
	if(OUTPUT_IS_SRGB){
		// The data textures above stay linear. Only the final albedo is
		// a colour, which the Compatibility path expects in display space.
		// This path lacks screen-space occlusion. Reinstate the cuts using
		// the visibility stored in the sculpture, especially under the wing.
		ALBEDO=pow(max(ALBEDO,vec3(0.)),vec3(.543,.54,.521))*(.78+.19*cavity);
	}
	ROUGHNESS = clamp(.483+.122*press-.51*pore,.39,.72);
	SPECULAR = .247;
	AO = .10 + .90*cavity;
	AO_LIGHT_AFFECT = .63;
}
