shader_type spatial;
render_mode cull_disabled;
varying vec2 pond;

void vertex() {
	pond = VERTEX.xz * 3.02;
}
void fragment() {
	float t = mod(TIME, 240.0);
	vec2 p = pond;
	float r = max(0.001,length(p));
	float a = atan(p.y+0.001, p.x+0.001);
	float ring = sin(29.0 * r - t * 5.3 + 0.52 * cos(7.0*a + t));
	float wave = sin(p.x * 15.0 + 1.1 * sin(p.y * 26.0 - t) + t * 1.5);
	float crosswave = sin(p.y * 21.0 + sin(p.x * 17.0 - t) - t * 1.26);
	float reflected = pow(1.0 - clamp(dot(VIEW,NORMAL),0.0,1.0),3.0);
	vec3 tint = mix(vec3(0.029,0.215,0.223), vec3(0.249,0.59,0.62),reflected);
	float foam = (1.0 - smoothstep(1.02,1.18,r)) * smoothstep(0.82,0.98,r);
	tint += vec3(0.12,0.17,0.14) * foam * (wave + 1.2);
	ALBEDO = tint * (0.93 + 0.061 * wave + 0.062 * ring);
	NORMAL = normalize(NORMAL + vec3(wave + ring * p.x / r,crosswave - ring * p.y / r,0.0)*0.063);
	ROUGHNESS = 0.104;
	SPECULAR = 0.87;
	METALLIC = 0.33;
}
