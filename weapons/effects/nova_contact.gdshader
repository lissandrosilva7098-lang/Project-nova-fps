shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// One pooled contact card: a compact contact core and a fading surface pulse.
// The pulse shares the existing draw and does not illuminate the whole room.
uniform sampler2D contact_shape : source_color, filter_linear;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.21, 1.0);
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform bool energy_profile = false;
uniform bool living_target = false;

void fragment() {
	vec2 local = UV * 2.0 - 1.0;
	float radius = length(local);
	vec4 shape = texture(contact_shape, UV);
	float texture_peak = max(shape.r, max(shape.g, shape.b)) * shape.a;
	float edge = 1.0 - smoothstep(0.57, 0.98, radius);
	float fade = 1.0 - smoothstep(0.03, 0.78, phase);
	float core = (1.0 - smoothstep(0.01, 0.21 + phase * 0.14, radius)) * fade;
	float flare = texture_peak * edge * fade * (energy_profile ? 0.64 : 0.79);
	float pulse_radius = mix(0.21, 0.77, phase);
	float suspended = 1.0 - smoothstep(0.022, 0.102, abs(radius - pulse_radius));
	float ring = energy_profile && !living_target ? suspended *
		smoothstep(0.05, 0.26, phase) * (1.0 - smoothstep(0.41, 1.0, phase)) : 0.0;
	vec3 white_point = energy_profile ? vec3(0.85, 0.94, 1.0) : vec3(1.0, 0.86, 0.62);
	ALBEDO = mix(tint.rgb, white_point, clamp(core * 0.92, 0.0, 1.0));
	ALPHA = min(1.0, flare * 0.65 + core * 0.86 + ring * 0.46);
}
