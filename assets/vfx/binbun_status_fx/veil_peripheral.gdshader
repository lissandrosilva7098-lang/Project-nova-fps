shader_type canvas_item;
render_mode blend_add;

#include "res://assets/vfx/binbun_status_fx/veil_streaks.gdshaderinc"

uniform vec4 violet : source_color = vec4(0.41, 0.31, 0.93, 1.0);
uniform vec4 spectral : source_color = vec4(0.52, 0.78, 1.0, 1.0);
uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform float phase = 0.0;
uniform bool right_edge = false;

void fragment() {
	float x = right_edge ? 1.0 - UV.x : UV.x;
	float texture_y = UV.y * 6.0 + x * 0.41;
	float trails = veil_streaks(texture_y, phase, 5.0, 11.0);
	float edge = 1.0 - smoothstep(0.03, 0.89, x);
	float rounded = smoothstep(0.03, 0.26, UV.y) * (1.0 - smoothstep(0.77, 0.98, UV.y));
	vec3 tone = mix(violet.rgb, spectral.rgb, trails * (1.0 - x));
	COLOR = vec4(tone, energy * edge * rounded * (0.045 + 0.20 * trails));
}
