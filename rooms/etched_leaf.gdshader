shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Etching is fixed to the moving glass. The upper corners and the sill stay clear.
uniform float privacy : hint_range(0.0, 1.0) = 0.0;
varying vec2 pane;
void vertex() {
	pane = VERTEX.xy;
}
float band(float center, float half_width, float aa) {
	return 1.0 - smoothstep(half_width-aa, half_width+aa, abs(pane.y-center));
}
void fragment(){
	float aa = max(0.0005,fwidth(pane.y)*0.68);
	float line = max(band(1.275,0.004,aa),band(1.094,0.004,aa));
	float etch = max(line,band(1.185,0.065,aa)*0.67);
	float opaque = smoothstep(0.30,0.65,pane.y)*(1.0-smoothstep(1.92,2.32,pane.y));
	float cloud = max(etch,opaque*privacy);
	float fresnel=pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
	ALBEDO=mix(vec3(0.34,0.48,0.49),vec3(0.90,0.86,0.74),cloud);
	ROUGHNESS=0.133+0.53*cloud;
	SPECULAR=0.41;
	ALPHA=clamp(0.152+0.31*fresnel+cloud*0.85,0.0,1.0);
}
