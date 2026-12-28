shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 fiber : source_color = vec4(0.024, 0.462, 0.914, 1.0);
uniform vec4 comet : source_color = vec4(0.792, 1.0, 1.0, 1.0);

void fragment() {
    float u = fract(UV.x + UV.y + TIME * 0.37);
    float pulse = 1.0 - smoothstep(0.04, 0.235, u);
    ALBEDO = mix(fiber.rgb, comet.rgb, pulse) * (1.22 + pulse * 0.85);
}
