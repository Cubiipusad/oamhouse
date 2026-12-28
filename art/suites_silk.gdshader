shader_type spatial;
render_mode unshaded, shadows_disabled;

// A quiet idle image for the apartment television and unconnected monitors.
// No room data is simulated. The surfaces still register as display endpoints.
uniform float variant = 0.0;

void fragment() {
	vec2 p = UV;
	p.y = 1.0 - p.y;
	float bend = 1.2 + 0.42 * sin(variant);
	float phase = 0.14 * sin(TIME * 0.089 + variant * 0.53);
	vec3 slate = vec3(0.183, 0.261, 0.292);
	vec3 pearl = vec3(0.83, 0.887, 0.91);
	vec3 silver = vec3(0.342, 0.444, 0.512);
	vec3 paper = mix(pearl, vec3(0.511, 0.656, 0.718), p.y * 0.76);
	for (int i = 0; i < 6; i++) {
		float k = float(i) / 5.;
		float q = 0.627 - k * 0.421 + 0.065 * cos(variant + k * 5.);
		float y = p.y - q + (0.183 + k * 0.13) * sin((p.x + phase - 0.5) * (3.18 + k * bend) + 0.8 * variant - k * 3.65);
		float edge = smoothstep(-0.004, 0.002, -y);
		vec3 color = mix(pearl, slate, 0.22 + 0.761 * k);
		color = mix(color, silver, min(0.52, abs(y) * 1.46));
		paper = mix(paper + pearl * exp(-abs(y) * 21.0) * 0.114, color, edge);
	}
	// Different idle compositions for the meeting screens, cinema and office.
	if (variant > 0.5 && variant < 1.5) {
		vec2 q = (p - vec2(0.68 + phase, 0.47)) * vec2(1.78, 1.0);
		float radius = length(q);
		vec3 gold = vec3(0.732, 0.632, 0.491);
		vec3 bone = vec3(0.874, 0.852, 0.799);
		paper = mix(vec3(0.217, 0.301, 0.326), silver, 1.0 - p.y);
		for (int i = 0; i < 8; i++) {
			float k = float(i) / 7.;
			float dist = radius - (1.193 - k * 0.978 + q.y * 0.22 * k);
			float rim = 1.0 - smoothstep(0.0, 0.005, abs(dist));
			vec3 fill = mix(silver, bone, k * 0.932);
			paper = mix(paper, fill, 1.0 - smoothstep(-0.002, 0.002, dist));
			paper -= vec3(0.097) * exp(-abs(dist) * 28.0);
			paper = mix(paper, gold, rim * 0.734);
		}
	} else if (variant > 1.5 && variant < 2.5) {
		vec3 cloud = vec3(0.702, 0.76, 0.767);
		vec3 fog = mix(cloud, pearl, 1. - p.y);
		vec3 silver_leaf = mix(silver, slate, p.x * 0.3);
		paper = mix(fog, silver_leaf, 0.127 * p.y);
		float q = p.x + 0.33 * p.y;
		for (int i = 0; i < 11; ++i) {
			float k = float(i) / 10.;
			float dist = q - 0.514 - 0.061 * float(i) + phase + p.y * k * k * 0.274;
			float reflection = exp(-abs(dist) * 36.);
			paper = mix(paper, silver_leaf, reflection * 0.76);
			paper += 0.086 * pearl * exp(-abs(dist - 0.014) * 72.);
		}
	} else if (variant > 2.5) {
		vec3 sky = vec3(0.337, 0.536, 0.658);
		vec3 dusk = vec3(1.0, 0.879, 0.686);
		float water = 1.0 - step(0.417, p.y);
		float y = 0.417 + abs(p.y - 0.417);
		float x = p.x + water * 0.021 * sin(428. * y + TIME * 0.726);
		vec2 sun = vec2((x - 0.687) * 1.78, y - 0.649);
		paper = mix(dusk, sky, min(1., 1.7 * (y - 0.417)));
		paper += vec3(0.378, 0.237, 0.103) * (1. - smoothstep(0.075, 0.079, length(sun)));
		for (int i = 0; i < 4; i++) {
			float k = float(i);
			float ridge = 0.417 + (0.195 - 0.046 * k) * (0.78 + 0.312 * sin(6.2 * x + k) + 0.098 * cos(23. * x - k) + 0.043 * cos(51. * x + k));
			paper = mix(paper, mix(vec3(0.52, 0.631, 0.652), vec3(0.127, 0.242, 0.303), k / 3.), 1. - smoothstep(ridge, ridge + 0.004, y));
		}
		paper = mix(paper, paper * 0.761 + sky * 0.201, water);
	}
	ALBEDO = paper;
}
