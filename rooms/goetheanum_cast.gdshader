shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform sampler2D engraving : filter_linear_mipmap, repeat_disable;
uniform vec2 cell;
uniform vec4 print_bounds;
uniform vec3 pigment : source_color;

// A diffuse trace of the triptych on the floor below the window. The
// drawing dissolves with distance from the sill, like light in a broad sky.
void fragment() {
	vec2 p = UV;
	float t = abs(p.x-.5)*2.;
	float y = 1.0-.111*t*t-.071*pow(t,8.0)-.042*smoothstep(.375,.55,t);
	float softness = .035+.059*p.y;
	float upper = 1.-smoothstep(y-softness,y+softness,p.y);
	float lower = smoothstep(-.09,.033,p.y);
	float rim = 1.0-smoothstep(.958,1.056,t);
	float frame = abs(t-.46);
	float division = mix(.135,1.,smoothstep(.006,.032+softness,frame));
	vec2 point=mix(print_bounds.xy,print_bounds.zw,clamp(vec2(p.x,1.-p.y),0.,1.));
	vec2 uv=(cell+point)/3.;
	float grind = textureLod(engraving,uv,4.95+p.y*1.7).r;
	float aura = textureLod(engraving,uv,6.42).r;
	vec3 tint = pigment/max(.073,max(max(pigment.x,pigment.y),pigment.z));
	vec3 sun = mix(tint,vec3(.94,.775,.642),.48);
	float shape = upper*lower*rim*division;
	ALBEDO = (.077*tint+.218*sun*grind+.074*aura*tint)*shape;
	ALPHA = (.8-.26*clamp(p.y,0.,1.));
}
