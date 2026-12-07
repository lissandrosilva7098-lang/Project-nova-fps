shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_front, depth_draw_never, blend_mix;

#include "res://world/hub/shaders/orion_horizon.gdshaderinc"

uniform sampler2D natural_horizon : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 anchored_ray;

void vertex() {
	anchored_ray = VERTEX;
}

void fragment() {
	// Cúpula real ancorada no mundo. A distância aparente do primeiro plano
	// muda um pouco ao andar; o céu e a cordilheira continuam distantes.
	vec3 screen_ray = normalize(mat3(INV_VIEW_MATRIX) * VERTEX);
	float coverage = 1.0 - smoothstep(-0.32, -0.092, screen_ray.y);
	if (coverage <= 0.004) {
		discard;
	}
	vec3 anchor = normalize(anchored_ray);
	float depth_weight = coverage * 0.49;
	vec3 ray = normalize(mix(screen_ray, anchor, depth_weight));
	ALBEDO = orion_resolve_landscape(natural_horizon, orion_landscape_uv(ray), 1.08);
	ALPHA = coverage;
}
