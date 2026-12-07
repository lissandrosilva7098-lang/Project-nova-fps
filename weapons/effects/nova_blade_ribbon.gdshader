shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec4 trail_color;

void vertex() {
	trail_color = COLOR;
}

void fragment() {
	// Translucent blade wake, with a clean hot edge instead of a solid sheet.
	float feather = smoothstep(0.25, 0.86, UV.x) *
		(1.0 - smoothstep(0.91, 1.0, UV.x));
	float edge_core = smoothstep(0.64, 0.90, UV.x);
	ALBEDO = mix(trail_color.rgb, vec3(1.0, 0.96, 0.89), edge_core * 0.47);
	ALPHA = trail_color.a * feather;
}
