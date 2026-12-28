shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float flow = 6.283185 * (UV.y - TIME);
	float ripple = sin(flow*13.0 + 0.946*sin(3.0*flow)) * .5 + .5;
	float gleam = pow(ripple, 5.0);
	float edge = 1.0 - abs(dot(NORMAL,VIEW));
	float line = pow(0.5+0.5*cos(12.56637*UV.x+0.4*ripple),6.0);
	ALBEDO=mix(vec3(.117,.243,.259),vec3(.51,.71,.72),.52*line+.42*gleam+.06*edge);
	EMISSION=vec3(.72,.868,.924)*(.09+.48*edge+.64*line+.3*gleam);
	ROUGHNESS=.094;
	SPECULAR=.8;
	METALLIC=.44;
	ALPHA=clamp(.54+.23*line+.1*gleam+.21*edge,.0,.98);
}
