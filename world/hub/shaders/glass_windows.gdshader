shader_type spatial;
// Vidro das fachadas do hub (L2): painéis por andar com caixilhos, salas acesas atrás
// do vidro (quentes ou frias, algumas com persianas, luz de teto mais forte em cima),
// outras escuras refletindo o céu (vidro liso: a sonda de reflexo e o céu aparecem).
// Usa o UV em metros das peças (tools/blender/build_hub.py: 1 UV = 1 m), então cada
// andar de vidro vira uma fileira de painéis alinhada com a geometria.

uniform vec3 glass_color : source_color = vec3(0.025, 0.04, 0.07);
uniform vec3 frame_color : source_color = vec3(0.1, 0.11, 0.14);
uniform vec3 warm_color : source_color = vec3(1.0, 0.7, 0.38);
uniform vec3 cold_color : source_color = vec3(0.5, 0.74, 1.0);
/// Largura do painel e altura do andar (m).
uniform vec2 cell_meters = vec2(1.5, 4.0);
uniform float lit_ratio = 0.42;
uniform float warm_ratio = 0.6;
uniform float window_energy = 1.3;
/// Espessura relativa do caixilho.
uniform float frame_width = 0.05;

varying vec3 world_pos;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 c = UV / cell_meters;
	vec2 id = floor(c);
	vec2 f = fract(c);
	// Semente por prédio (a posição no mundo, em blocos de 10 m) + por painel.
	vec2 seed = id + floor(world_pos.xz / 10.0) * 7.31;
	float pane = step(frame_width, f.x) * step(f.x, 1.0 - frame_width);
	float transom = 1.0 - step(abs(f.y - 0.78), 0.012);
	float lit = step(1.0 - lit_ratio, hash2(seed));
	vec3 tone = mix(cold_color, warm_color, step(1.0 - warm_ratio, hash2(seed * 1.7 + 3.0)));
	float ceiling = 0.45 + 0.55 * smoothstep(0.1, 0.95, f.y);
	float blinds = mix(1.0, 0.55 + 0.45 * step(0.45, fract(f.y * 16.0)), step(0.72, hash2(seed + 21.0)));
	// Vulto de móvel/pessoa no pé de algumas salas (quebra o brilho uniforme).
	float shape = 1.0 - 0.6 * step(f.y, 0.35) * step(abs(f.x - hash2(seed + 4.0)), 0.18) * step(0.5, hash2(seed + 8.0));
	float level = (0.35 + 0.65 * hash2(seed + 9.0)) * ceiling * blinds * shape;
	float inside = pane * transom;
	ALBEDO = mix(frame_color, glass_color, inside);
	METALLIC = mix(0.7, 0.4, inside);
	ROUGHNESS = mix(0.45, 0.05, inside);
	SPECULAR = 0.8;
	EMISSION = tone * lit * inside * level * window_energy;
}
