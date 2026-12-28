shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D screen: source_color, filter_linear, repeat_disable;
void fragment(){
	vec2 size=vec2(420.,758.);
	vec2 q=abs((UV-.5)*size)-(size*.5-34.);
	float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-34.;
	if (d>0.) discard;
	vec3 colour=texture(screen,UV).rgb;
	float reflection=1.-smoothstep(.0,.69,abs(UV.x*.59+UV.y+.4*VIEW.x-.15));
	ALBEDO=colour+vec3(.017,.018,.021)*reflection;
}
