shader_type spatial;
render_mode cull_disabled;

// Three physical spillways and the water underneath share a rippled
// silver-green finish. V on a sheet is flight time, squared by the mesh
// for a smooth ballistic curve from the lip to the receiving pool.
uniform bool pool = false;

void vertex() {
	if (!pool) {
		float riffle = sin(UV.x * 45.0 + TIME * 2.0 - UV.y * 12.0);
		VERTEX.z += UV.y * (0.003 * riffle + 0.006 * sin(UV.x * 19.0 - TIME * 4.0));
	}
}

void fragment() {
	float t = TIME;
	float edge = abs(dot(NORMAL, VIEW));
	vec3 ice = vec3(0.84, 0.945, 0.933);
	vec3 deep = vec3(0.091, 0.205, 0.201);
	if (pool) {
		vec2 p = (UV - vec2(0.50, 0.738)) * vec2(6.43, 1.45);
		float x = p.x - clamp(round(p.x / 2.03), -1., 1.) * 2.03;
		float r = length(vec2(x * 0.76, p.y));
		float wave = sin(r * 36.0 - t * 4.2 + sin(p.x * 15.0 - t * 2.6) * 0.33);
		float run = sin(p.y * 63.0 - 3.0 * t + 2.0 * sin(t * 2.7 + p.x * 5.0));
		float foam = (1.0 - smoothstep(0., 0.154, abs(p.y)))
				* (1.0 - smoothstep(0.29, 0.546, abs(x)));
		float crest = smoothstep(0.9, 1.0, 0.831 * wave + 0.22 * run);
		float glint = crest * 0.574 + foam * (0.733 + 0.212 * run);
		ALBEDO = mix(deep, ice, clamp(0.18 + 0.12 * wave + glint, 0., 1.));
		EMISSION = vec3(0.18, 0.28, 0.257) * (0.24 + glint);
		NORMAL = normalize(NORMAL + vec3(0.146 * run, 0.17 * wave, 0.08 * run));
		ROUGHNESS = 0.133;
		METALLIC = 0.42;
		ALPHA = 0.95;
	} else {
		vec2 p = UV * vec2(81., 25.);
		float ridge = sin(p.x + 0.584 * sin(p.y - 5.1 * t + p.x * 0.25));
		float thread = sin(2.445 * p.x + 0.35 * ridge + TIME * 1.45);
		float run = sin(p.y * 2.06 + p.x * 0.635 - TIME * 11.77);
		float foam = smoothstep(0.858, 1., UV.y);
		float border = smoothstep(0.903, 1., abs(UV.x * 2. - 1.));
		float glint = smoothstep(0.5, 1., (0.653 * ridge + 0.434 * thread + 0.127 * run));
		float bright = 0.308 + 0.34 * glint + 0.22 * border + 0.19 * foam + 0.09 * run;
		ALBEDO = mix(deep, ice, clamp(bright, 0., 1.));
		EMISSION = ice * (0.051 + 0.44 * glint + 0.328 * foam + 0.244 * border);
		NORMAL = normalize(NORMAL + vec3(0.27 * ridge, 0.091 * run, 0.108 * thread));
		ROUGHNESS = 0.126;
		METALLIC = 0.364;
		ALPHA = clamp(0.33 + 0.405 * glint + 0.225 * edge + 0.36 * foam + 0.34 * border, 0., 1.);
	}
}
