shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D flame_shape : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 0.53, 0.15, 1.0);
uniform bool jet = false;
uniform bool energy_profile = false;
uniform float brightness : hint_range(0.0, 1.0) = 1.0;

// Both crossed cards are driven by the same palette/decay. The cold rim and
// pale core read on any environment without post-process bloom or a light.
void fragment() {
	vec4 illustrated = texture(flame_shape, UV);
	float root = 1.0 - smoothstep(0.07, 0.70, abs(UV.x - 0.5));
	// Kenney light cookies are RGB masks with opaque alpha. The mask,
	// not the file's alpha, is the actual silhouette.
	float mask = max(illustrated.r, max(illustrated.g, illustrated.b));
	float core = smoothstep(0.2, 0.93, mask) * pow(root, 4.0);
	float intensity = 0.60 + core * 0.44;
	vec3 outer = tint.rgb * (energy_profile ? 0.96 : 0.91);
	vec3 white_core = energy_profile ? vec3(0.85, 0.92, 1.0) : vec3(1.0, 0.95, 0.83);
	vec3 inner = mix(tint.rgb, white_core, energy_profile ? 0.62 : 0.81);
	// Feather both ends and the lateral edges so the two crossed cards
	// read as a single volume, never as bright rectangles near the camera.
	float lateral = 1.0 - smoothstep(0.27, 0.49, abs(UV.x - 0.5));
	float axial = smoothstep(0.0, 0.24, UV.y) * (1.0 - smoothstep(0.66, 1.0, UV.y));
	float jet_soft = lateral * axial;
	float corona_soft = 1.0 - smoothstep(0.39, 0.64, length(UV - 0.5));
	float feather = jet ? jet_soft : corona_soft;
	ALBEDO = mix(outer, inner, core) * intensity;
	ALPHA = mask * brightness * feather * (0.55 + root * 0.35);
}
