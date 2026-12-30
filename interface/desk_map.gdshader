shader_type canvas_item;
render_mode unshaded;

// Same longitude and latitude scale as the two physical map tables.
uniform sampler2D districts : repeat_disable, filter_linear_mipmap;

void fragment() {
	vec3 atlas = texture(districts, UV).rgb;
	vec2 grid = UV * vec2(12.0, 6.0);
	vec2 spacing = abs(fract(grid + 0.5) - 0.5) / max(fwidth(grid), vec2(.001));
	float rule = 1.0 - smoothstep(0.0, 1.1, min(spacing.x,spacing.y));
	vec3 sea = vec3(.107,.128,.151);
	vec3 land = vec3(.32,.36,.398);
	vec3 ink = mix(sea,land,atlas.r) - vec3(.064) * atlas.g;
	COLOR = vec4(ink + vec3(.05*atlas.b + .038*rule),1.0);
}
