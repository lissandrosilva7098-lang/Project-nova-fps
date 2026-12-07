shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never;

#include "res://assets/vfx/binbun_status_fx/veil_streaks.gdshaderinc"

uniform vec4 violet : source_color = vec4(0.41, 0.31, 0.93, 1.0);
uniform vec4 spectral : source_color = vec4(0.52, 0.78, 1.0, 1.0);
uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform float phase = 0.0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float radius = length(p);
	float angle = atan(p.y, p.x + 0.000001);
	float trails = veil_streaks(angle, phase, 12.0, 17.0);
	float outer_dist = (radius - 0.82) * 43.0;
	float inner_dist = (radius - 0.73) * 53.0;
	float outer = exp(-outer_dist * outer_dist);
	float inner = exp(-inner_dist * inner_dist);
	float fringe = smoothstep(0.65, 0.79, radius) * (1.0 - smoothstep(0.84, 0.99, radius));
	ALBEDO = mix(violet.rgb, spectral.rgb, outer * 0.65 + trails * 0.25) * 1.25;
	ALPHA = energy * (outer * (0.23 + 0.51 * trails) + inner * 0.18 * trails + fringe * 0.14 * trails);
}
