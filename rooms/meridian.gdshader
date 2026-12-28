shader_type spatial;
render_mode shadows_disabled;
// Etched steel and enamel panels in the private lift galleries.
uniform sampler2D land : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 focus = vec2(0.5,0.5);
uniform float zoom = 1.0;
uniform float ratio = 2.0;
void fragment(){
	vec2 q = (UV-.5) * vec2(.5*ratio,1.) / zoom + focus;
	vec3 ink = texture(land, q).rgb;
	vec2 n = abs(fract(q*vec2(24.,12.)+0.5)-0.5);
	vec2 fw=max(vec2(.00001),fwidth(q)*vec2(24.,12.));
	float meridians = (1.-smoothstep(.18,.67,min(n.x/fw.x,n.y/fw.y)));
	float valid = step(.0,min(min(q.x,q.y),min(1.-q.x,1.-q.y)));
	vec3 ocean=vec3(.021,.034,.043);
	vec3 nickel=vec3(.234,.243,.231);
	float edge=clamp(.8*ink.r+.54*ink.b-.21*ink.g,.0,1.)*valid;
	vec3 base=mix(ocean,nickel,edge);
	ALBEDO=base+vec3(.027,.037,.044)*meridians*valid;
	EMISSION=base*.19;
	METALLIC=mix(.27,.74,edge);
	ROUGHNESS=mix(.384,.283,edge);
}
