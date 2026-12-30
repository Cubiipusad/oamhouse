shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform sampler2D engraving : filter_linear_mipmap, repeat_disable;
uniform vec2 cell;
uniform vec3 pigment : source_color;

// A diffused trace of each light through the actual mullions of its bay.
// Penumbra grows along the floor and softens the smaller engraved marks.
void fragment() {
	vec2 p = (COLOR.rg-.25)*2.;
	float centre = 1.-abs(COLOR.b*2.-1.);
	float plume = abs(p.x-.5)*2.;
	float shoulder = 1.-sqrt(max(0.,1.-min(1.,plume*plume)));
	float head = 1.-shoulder*mix(.089,.131,centre);
	float blur = .068+.084*p.y;
	float sides = (2.84-1.32*centre)*blur;
	float shape = (1.-smoothstep(1.-sides,1.+sides,plume))
		*smoothstep(-.084,.092,p.y)*(1.-smoothstep(head-blur,head+blur,p.y));
	vec2 q=(cell+UV)/3.;
	float light=textureLod(engraving,q,4.72+p.y*1.8).r;
	float wash=textureLod(engraving,q,6.61).r;
	vec3 tint = pigment/max(.083,max(max(pigment.x,pigment.y),pigment.z));
	vec3 sun = mix(tint,vec3(1.,.844,.674),.285);
	ALBEDO=(.102*tint+.113*sun*light+.064*tint*wash)*shape;
	ALPHA=.67-.22*clamp(p.y,0.,1.);
}
