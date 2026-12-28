shader_type spatial;
uniform sampler2D stock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// The courses run horizontally even as the silhouette steps up between
// columns. Use real height in metres so the two sides of a joint match.
void fragment() {
	float height=UV.y*8.32;
	float course=floor(height);
	float n=fract(sin(course*237.81)*3971.597);
	float v=fract(height);
	float derivative=clamp(fwidth(height)*.46,.008,.73);
	float seam=1.-smoothstep(.012,.031+derivative,abs(v-.049));
	float edge=1.-smoothstep(.013,.052+derivative,abs(v-.143));
	float glint=(.059*edge-.191*seam)*(1.-smoothstep(.147,.52,derivative));
	vec2 uv=vec2(UV.y*.465+.029*n,UV.x*.173+n+.018*sin(.698*UV.x));
	vec3 stock_tint=textureGrad(stock,uv,dFdx(UV.yx)*vec2(.465,.173),dFdy(UV.yx)*vec2(.465,.173)).rgb;
	vec3 dye=pow(clamp(COLOR.rgb,vec3(.018),vec3(1.)),vec3(2.16));
	ALBEDO=stock_tint*dye*(.94+.108*n+glint);
	ROUGHNESS=.57;
	SPECULAR=.257;
}
