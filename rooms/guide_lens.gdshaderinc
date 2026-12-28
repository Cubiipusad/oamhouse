// Both physical extrusions and spur lenses use metres to destination. The
// clock advances through a turn at the same speed as on a straight run.
uniform float phase = 0.;
uniform float pitch = 6.56;
uniform float energy = 1.;
uniform float traveller = -1.;

float wake(float remaining) {
	if (traveller < 0.) return 1.;
	return 1. - smoothstep(1.86, 5.84, remaining - traveller);
}

vec3 diffuser(float remaining, float radius) {
	float delta = (fract((remaining + phase) / pitch + .5) - .5) * pitch;
	// A long, gentle trailing shoulder gives the light a discernible
	// direction of travel. The shorter leading edge has no visible cut.
	float shoulder = exp(-delta * delta * mix(3.74, .54, smoothstep(-.3, .3, delta)));
	float crest = exp(-delta * delta * 6.87);
	float lens = 1. - smoothstep(.12, 1., abs(radius));
	vec3 cobalt = mix(vec3(.005,.122,.532), vec3(.011,.202,.846), lens);
	vec3 ice = vec3(.016,.482,1.946) * shoulder;
	return cobalt + ice + vec3(.132,.682,1.67) * crest * (.37 + .63 * lens);
}
