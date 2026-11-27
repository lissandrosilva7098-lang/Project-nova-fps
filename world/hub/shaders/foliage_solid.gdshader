shader_type spatial;
render_mode cull_disabled;
// Folhagem SÓLIDA (pinheiros do terraço, em cones): cor variada por manchas (máscara de ruído
// gerada, projetada no mundo), miolo mais escuro, luz que atravessa as folhas
// (BACKLIGHT) e um leve brilho quente nas bordas — leitura de "folhagem" sem
// texturas de folha nem transparência (barato no celular).

uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;
uniform vec3 color_a : source_color = vec3(0.62, 0.08, 0.06);
uniform vec3 color_b : source_color = vec3(0.95, 0.32, 0.12);
uniform vec3 inner_color : source_color = vec3(0.18, 0.02, 0.03);
uniform float noise_meters = 1.6;
uniform float glow = 0.18;
uniform float sway = 0.04;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Balanço suave pelo vento (mais em cima).
	VERTEX.x += sin(TIME * 1.1 + world_pos.x * 0.6 + world_pos.z * 0.4) * sway * max(VERTEX.y - 2.5, 0.0) * 0.2;
}

void fragment() {
	vec3 n = abs(world_normal);
	n /= (n.x + n.y + n.z);
	float a = texture(noise_texture, world_pos.zy / noise_meters).r * n.x
		+ texture(noise_texture, world_pos.xz / noise_meters).r * n.y
		+ texture(noise_texture, world_pos.xy / noise_meters).r * n.z;
	float b = texture(noise_texture, world_pos.xz / (noise_meters * 0.37) + 0.3).r;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 col = mix(color_a, color_b, smoothstep(0.25, 0.85, a * 0.7 + b * 0.3));
	col = mix(inner_color, col, smoothstep(0.0, 0.55, facing) * 0.6 + 0.4 * smoothstep(0.2, 0.7, b));
	ALBEDO = col;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	BACKLIGHT = col * 0.6;
	EMISSION = color_b * glow * pow(1.0 - facing, 2.0) * smoothstep(0.4, 0.9, a);
}
