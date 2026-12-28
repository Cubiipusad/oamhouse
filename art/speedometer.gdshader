shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// A continuous speed arc and the engraved chapter ring share one mesh in both cabs.
// All dimensions here are proportional to the face radius.
uniform float velocity : hint_range(0.,1.) = 0.;
uniform vec3 paper : source_color = vec3(.75,.83,.82);
uniform vec3 active : source_color = vec3(.44,.88,.82);
uniform vec3 brass : source_color = vec3(.94,.79,.51);

float band(float d, float aa) {
	return 1. - smoothstep(-aa, aa, d);
}

void fragment(){
	vec2 p = UV * 2. - 1.;
	float radius = length(p);
	float aa = max(fwidth(radius) * .55,.002);
	float f = atan(p.x, -p.y + .00001) / 4.62 + .5;
	float az = aa / 3.9;
	vec3 face = vec3(.004,.014,.017) + vec3(.007,.015,.016) * max(0.,1.-radius);
	vec3 col = mix(face, vec3(.056,.1,.105), band(abs(radius-.919)-.029,aa));
	float arc = band(abs(f-.5)-.5,az);
	float progress = clamp(velocity,0.,1.);
	float lit = arc * band(f-progress,az);
	vec3 ink = mix(active, brass, smoothstep(.876,.94,f));
	col = mix(col, ink * 1.32, lit * band(abs(radius-.919)-.029, aa));
	float tick = abs(fract(f*30.+.5)-.5) / 30.;
	float major = abs(fract(f*6.+.5)-.5) / 6.;
	float cut = max(band(tick-.002,az) * band(abs(radius-.812)-.028,aa),
		band(major-.0035,az) * band(abs(radius-.777)-.065,aa));
	col = mix(col,paper,cut*band(abs(f-.5)-.505,az));
	vec2 head = vec2(sin((progress-.5)*4.62), -cos((progress-.5)*4.62)) * .919;
	col = mix(col,ink*1.97,band(length(p-head)-.052,aa));
	col = mix(col,vec3(.004,.014,.017),smoothstep(.981,1.,radius));
	ALBEDO=col;
}
