shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_prepass_alpha;

// Red contains land coverage. Green marks borders, blue a signed coastal fringe.
uniform sampler2D districts : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float elevation = 0.0;
uniform bool mural = false;
uniform bool enlarged = false;

float graticule(vec2 p, float thickness) {
	vec2 fw = max(fwidth(p), vec2(0.0001));
	vec2 r = abs(fract(p + 0.5) - 0.5) / fw;
	return 1.0 - smoothstep(0.00, thickness, min(r.x, r.y));
}

void fragment() {
	vec2 uv = UV;
	if (mural) {
		uv = (UV - vec2(0.5)) * vec2(1.15, 1.133) + vec2(0.5);
		uv.x = (uv.x - 0.5) / (1.0 - 0.428 * pow(abs(uv.y * 2.0 - 1.0), 1.79)) + 0.5;
		if (enlarged) {
			uv = (UV - vec2(0.5)) / 2.15 + vec2(0.56, 0.339);
		}
	}
	vec3 chart = texture(districts, uv).rgb;
	vec2 p = uv * vec2(24.0, 12.0);
	float lat = graticule(p, 0.89);
	float fine = graticule(p * 3.0, 0.66);
	float scan = pow(max(0.0, cos(UV.x * 7.4 - TIME * 0.84)), 15.);
	if (mural) {
		float valid = step(0.001, min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)));
		vec3 paper = vec3(0.287, 0.295, 0.312);
		float wall = valid * (0.261 * chart.r + 0.129 * chart.b - 0.105 * chart.g + 0.067 * lat + 0.022 * fine);
		vec3 ink = paper + vec3(wall) + vec3(0.077 * (1.0 - UV.y));
		ALBEDO = ink;
		ALPHA = 1.0;
	} else if (elevation > 0.0) {
		float pixel = min(fwidth(UV.x) * 610.0, 1.0);
		float dots = 1.0 - smoothstep(0.11, 0.44, length(fract(p * 25.0) - 0.5));
		float lit = mix(dots, 0.21, pixel);
		float contour = chart.b + lit * chart.r;
		ALBEDO = mix(vec3(0.004, 0.196, 0.762), vec3(0.073, 0.819, 1.25), elevation * 0.53 + 0.45 * scan);
		ALPHA = clamp(contour * (0.59 + 0.38 * scan) + 0.13 * chart.r, 0.0, 0.97);
	} else {
		vec3 ice = vec3(0.005, 0.042, 0.094);
		vec3 land = vec3(0.007, 0.281, 0.574) + 0.25 * scan * vec3(0.13, 0.56, 1.);
		vec3 ink = mix(ice, land, chart.r);
		ink += vec3(0.14, 0.65, 0.81) * chart.b;
		ink += vec3(0.097, 0.32, 0.44) * chart.g;
		ink += vec3(0.007, 0.047, 0.065) * (lat + 0.32 * fine);
		ALBEDO = ink;
		ALPHA = 1.0;
	}
}
