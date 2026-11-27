shader_type spatial;
render_mode unshaded, shadows_disabled;
// Tela de terminal/balcão do hub: fundo escuro, linhas de "texto" e barras de dados
// que mudam devagar, varredura. O brilho é contido (energia baixa): a tela lê como
// interface, não como lâmpada estourada no bloom.
// UV em metros (peças de tools/blender/build_hub.py usam UV de caixa, 1 UV = 1 m).

uniform vec3 color : source_color = vec3(1.0, 0.68, 0.32);
uniform vec3 back_color : source_color = vec3(0.03, 0.05, 0.09);
uniform float energy = 1.1;
/// Altura (m) de cada linha de "texto".
uniform float line_meters = 0.055;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float row = floor(uv.y / line_meters);
	float in_row = fract(uv.y / line_meters);
	// Comprimento de cada linha (texto à esquerda) e "palavras".
	float words = step(0.35, hash2(vec2(floor(uv.x / 0.05), row)));
	float len = 0.2 + hash2(vec2(row, 3.0)) * 0.6;
	float text = step(0.3, in_row) * step(in_row, 0.7) * words * step(fract(uv.x * 0.9), len);
	// Uma barra de dados a cada cinco linhas, mudando devagar.
	float block = floor(row / 5.0);
	float bar = step(fract(uv.x * 0.9), 0.15 + 0.6 * fract(hash2(vec2(block, 7.0)) + TIME * 0.03)) * step(mod(row, 5.0), 0.5);
	float scan = smoothstep(0.0, 0.08, fract(uv.y * 1.6 - TIME * 0.25)) * 0.15;
	float flicker = 0.92 + 0.08 * sin(TIME * 7.0 + row);
	vec3 col = back_color + color * 0.08;
	col += color * (text * 0.7 + bar * 0.9) * flicker;
	col += color * scan * 0.4;
	ALBEDO = col * energy;
}
