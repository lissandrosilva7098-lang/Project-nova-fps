shader_type spatial;
render_mode cull_disabled;
// Estandarte com o emblema do NOVA (textura gerada): ondula ao vento pelo vértice
// (mais solto embaixo, preso na travessa em cima) e recorta a ponta em V.

uniform sampler2D banner_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float wave_amplitude = 0.12;
uniform float wave_speed = 1.4;
uniform float phase = 0.0;
uniform float emblem_glow = 0.35;

void vertex() {
	// PlaneMesh/QuadMesh: UV.y = 0 em cima (preso).
	float free_part = UV.y;
	float w = sin(TIME * wave_speed + VERTEX.y * 1.8 + phase) * 0.6 + sin(TIME * wave_speed * 1.7 + VERTEX.x * 3.0 + phase * 2.0) * 0.4;
	VERTEX.z += w * wave_amplitude * free_part;
	VERTEX.x += sin(TIME * wave_speed * 0.8 + phase) * 0.03 * free_part;
}

void fragment() {
	vec4 tex = texture(banner_texture, UV);
	if (tex.a < 0.5) {
		discard;
	}
	ALBEDO = tex.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.3;
	// O emblema claro brilha um pouco (bordado com fio luminoso).
	float lum = dot(tex.rgb, vec3(0.333));
	EMISSION = tex.rgb * smoothstep(0.75, 0.95, lum) * emblem_glow + tex.rgb * 0.05;
	BACKLIGHT = vec3(0.25, 0.05, 0.04);
}
