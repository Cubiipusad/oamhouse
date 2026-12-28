shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 foliage_position;

// Alpha is the flexibility of the stem. A tree's root never moves.
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	foliage_position = p;
	float s = min(1.0, length(MODEL_MATRIX[0].xyz) * 0.38);
	float wind = sin(TIME * 1.17 + p.x * 0.68 + p.z * 0.34);
	wind += sin(TIME * 2.26 - p.x * 0.31 + p.y * 1.34) * 0.43;
	VERTEX.x += 0.0061 * COLOR.a * s * wind;
	VERTEX.z += 0.0033 * COLOR.a * s * cos(0.81 * TIME + p.z);
}

float grain(vec2 v) {
	vec3 h = fract(v.xyx * vec3(0.103,0.099,0.174));
	h += dot(h,h.yzx+17.37);
	return fract((h.x+h.z)*h.y);
}

float field(vec2 v) {
	vec2 a=floor(v), f=smoothstep(vec2(0.),vec2(1.),fract(v));
	return mix(mix(grain(a),grain(a+vec2(1.,0.)),f.x),mix(grain(a+vec2(0.,1.)),grain(a+1.),f.x),f.y);
}

void fragment() {
	// At multisampled edges the pixel centre may lie outside a slender leaf.
	// Clamp before decoding the painted colour so pow never receives negatives.
	vec3 pigment = pow(clamp(COLOR.rgb, vec3(0.035), vec3(1.0)), vec3(2.12));
	// A second, small-scale pattern breaks up the mass of far tree crowns.
	if (COLOR.a > 0.16 && COLOR.a < 0.67) {
		vec2 p = foliage_position.xz + foliage_position.y * vec2(-0.63,1.14);
		vec2 q = foliage_position.xy + foliage_position.z * vec2(0.91,0.64);
		float broad = field(p*2.85);
		float narrow = field(q*11.5);
		pigment *= (0.25 + narrow * 0.82 + broad * 0.78);
		pigment += vec3(0.015,0.021,0.009) * narrow;
		NORMAL = normalize(NORMAL + vec3(narrow-0.5,broad-0.5,0.0)*0.47);
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.89;
	SPECULAR = 0.16;
	BACKLIGHT = pigment * 0.43;
}
