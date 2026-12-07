shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled,
	fog_disabled;

// One matte additive packet, not a steady beam. World transform remains at
// the original ray endpoints while its bright kernel travels along the ray.
uniform vec4 tint : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float head : hint_range(0.0, 1.4) = 0.3;
uniform float packet : hint_range(0.03, 0.85) = 0.5;
uniform bool energy_profile = false;
uniform float power : hint_range(0.0, 1.0) = 1.0;
varying float downstream;

void vertex() {
	downstream = 0.5 - VERTEX.z;
}

void fragment() {
	float behind = (head - downstream) / packet;
	float profile = smoothstep(0.0, 0.09, behind) *
		(1.0 - smoothstep(0.06, 1.0, behind));
	float endpoint = smoothstep(0.0, 0.06, downstream) *
		(1.0 - smoothstep(0.87, 1.0, downstream));
	vec3 white_core = energy_profile ? vec3(0.87, 0.93, 1.0) : vec3(1.0, 0.83, 0.59);
	vec3 pale = mix(tint.rgb, white_core, energy_profile ? 0.52 : 0.73);
	ALBEDO = mix(tint.rgb * 0.85, pale, profile);
	// The incandescent head cools rapidly into a narrower secondary tail.
	float tip = 1.0 - smoothstep(0.11, 0.48, behind);
	float packet_fade = mix(0.66, 1.0, tip);
	ALPHA = profile * endpoint * power * packet_fade * 0.86;
}
