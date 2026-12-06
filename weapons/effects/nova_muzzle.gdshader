shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D flame_shape : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 0.53, 0.15, 1.0);
uniform float brightness : hint_range(0.0, 1.0) = 1.0;

// Both crossed cards are driven by the same palette/decay. The cold rim and
// pale core read on any environment without post-process bloom or a light.
void fragment() {
	vec4 illustrated = texture(flame_shape, UV);
	float root = 1.0 - smoothstep(0.07, 0.70, abs(UV.x - 0.5));
	float core = smoothstep(0.2, 0.96, illustrated.a) * pow(root, 5.0);
	float intensity = 0.63 + core * 0.61;
	vec3 outer = tint.rgb * 1.08;
	vec3 inner = mix(tint.rgb, vec3(1.0, 0.95, 0.86), 0.73);
	ALBEDO = mix(outer, inner, core) * intensity;
	ALPHA = illustrated.a * brightness * (0.62 + root * 0.30);
}
