shader_type spatial;
render_mode diffuse_burley;
varying vec2 plot;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.11369,0.14273,0.12754));
	q += dot(q, q.yzx + 18.19);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 t = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(t), hash(t+vec2(1.,0.)), f.x),
		mix(hash(t+vec2(0.,1.)), hash(t+1.), f.x), f.y);
}
void vertex() {
	plot = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment() {
	float carpet = noise(plot * 0.57) * 0.65 + noise(plot * 2.43) * 0.35;
	float blade = noise(plot * vec2(83.4,21.7)) * 0.46 + noise(plot * 30.0) * 0.54;
	blade = mix(blade, 0.5, smoothstep(0.035,0.117,fwidth(plot).x));
	float stripe = sin(plot.y * 2.5) * 0.038;
	ALBEDO = mix(vec3(0.047,0.119,0.032), vec3(0.153,0.255,0.064), carpet)
		* (0.60 + blade * 0.81 + stripe);
	ROUGHNESS = 0.966;
	SPECULAR = 0.06;
}
