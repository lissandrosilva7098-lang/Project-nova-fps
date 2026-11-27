shader_type spatial;
render_mode cull_disabled;
// Copas e arbustos do hub em CARTÕES com alfa recortado (L2): a textura é um tufo de
// folhas em cinza (tools/generate_hub_textures.py, foliage_cards.png); a cor vem daqui
// (vermelho-âmbar ou verde), variando por manchas no mundo. As normais da malha são
// "esféricas" (apontam para fora da copa, tools/blender/build_hub.py), então a copa é
// iluminada como um volume; a luz que atravessa as folhas vem do BACKLIGHT. Recorte por
// alpha scissor (sem mistura transparente: sem ordenação e barato no celular).

uniform sampler2D leaf_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;
uniform vec3 color_a : source_color = vec3(0.55, 0.06, 0.05);
uniform vec3 color_b : source_color = vec3(0.95, 0.3, 0.12);
uniform vec3 inner_color : source_color = vec3(0.16, 0.02, 0.03);
uniform float noise_meters = 2.4;
uniform float glow = 0.12;
uniform float sway = 0.05;
uniform float alpha_cut = 0.45;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Balanço suave pelo vento (folhas mais altas balançam mais).
	float w = sin(TIME * 1.3 + world_pos.x * 0.7 + world_pos.z * 0.5) + 0.5 * sin(TIME * 2.1 + world_pos.y * 1.3);
	VERTEX.x += w * sway * max(VERTEX.y - 1.0, 0.0) * 0.08;
	VERTEX.z += w * sway * 0.5 * max(VERTEX.y - 1.0, 0.0) * 0.08;
}

void fragment() {
	vec4 leaf = texture(leaf_texture, UV);
	if (leaf.a < alpha_cut) {
		discard;
	}
	// As normais de verso: o Godot inverte a normal das faces de trás; a copa quer a
	// mesma normal "esférica" dos dois lados.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float a = texture(noise_texture, world_pos.xz / noise_meters + world_pos.y * 0.13).r;
	float b = texture(noise_texture, world_pos.xy / (noise_meters * 0.5) + 0.3).r;
	vec3 col = mix(color_a, color_b, smoothstep(0.2, 0.85, a * 0.6 + leaf.r * 0.5));
	// Miolo e folhas de baixo mais escuros (oclusão falsa pela altura dentro da copa).
	float lum = leaf.r;
	col = mix(inner_color, col, clamp(lum * 1.35, 0.0, 1.0) * (0.55 + 0.45 * b));
	ALBEDO = col;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	BACKLIGHT = col * 0.55;
	EMISSION = color_b * glow * smoothstep(0.65, 1.0, lum) * smoothstep(0.4, 0.9, a);
}
