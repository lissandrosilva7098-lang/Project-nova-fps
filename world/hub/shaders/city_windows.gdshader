shader_type spatial;
// Fachadas da cidade ao fundo: janelas acesas em grade pelas coordenadas de mundo
// (sem UV, sem textura), em tons quente e frio, algumas apagadas. Corpo escuro metálico.

uniform vec3 body_color : source_color = vec3(0.05, 0.055, 0.07);
uniform vec3 warm_color : source_color = vec3(1.0, 0.72, 0.38);
uniform vec3 cold_color : source_color = vec3(0.45, 0.7, 1.0);
uniform float window_energy = 2.2;
uniform vec2 cell_meters = vec2(2.2, 3.4);
uniform float lit_ratio = 0.45;
uniform float metallic_amount = 0.6;
/// Faixa da célula ocupada pela janela (x e y, de 0 a 1).
uniform vec2 frame_x = vec2(0.18, 0.82);
uniform vec2 frame_y = vec2(0.25, 0.75);

varying vec3 world_pos;
varying vec3 world_normal;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = body_color;
	METALLIC = metallic_amount;
	ROUGHNESS = 0.45;
	if (abs(world_normal.y) < 0.5) {
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), world_normal));
		vec2 c = vec2(dot(world_pos, t), world_pos.y) / cell_meters;
		vec2 id = floor(c);
		vec2 f = fract(c);
		float frame = step(frame_x.x, f.x) * step(f.x, frame_x.y) * step(frame_y.x, f.y) * step(f.y, frame_y.y);
		// Andares inteiros apagados de vez em quando (quebra a grade).
		frame *= step(0.12, hash2(vec2(id.y, floor(world_pos.x / 30.0) + floor(world_pos.z / 30.0))));
		float h = hash2(id + floor(world_pos.xz / 40.0));
		float lit = step(1.0 - lit_ratio, h);
		vec3 tone = mix(cold_color, warm_color, step(0.5, hash2(id * 1.7 + 3.0)));
		EMISSION = tone * frame * lit * window_energy * (0.4 + 0.6 * hash2(id + 9.0));
	}
}
