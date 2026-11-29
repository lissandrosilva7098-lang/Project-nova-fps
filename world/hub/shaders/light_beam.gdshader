shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Feixe de luz vertical do Farol: cilindro aberto aditivo, mais forte no centro visto de
// frente, que some com a altura, pulsa devagar e tem "pacotes" de luz subindo (L2).
// Três cilindros (halo largo, feixe, núcleo) dão o brilho intenso dos conceitos sem
// luz volumétrica.

uniform vec3 color : source_color = vec3(0.55, 0.75, 1.0);
uniform float energy = 2.4;
/// Curva do sumiço com a altura (UV.y de 0 embaixo a 1 em cima).
uniform float fade_power = 1.6;

void fragment() {
	float facing = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	// UV.y do CylinderMesh: 0 em cima, 1 embaixo; o feixe nasce embaixo (na agulha).
	float along = pow(clamp(UV.y, 0.0, 1.0), fade_power);
	float flicker = 0.9 + 0.1 * sin(TIME * 2.3 + UV.y * 20.0);
	float packets = 1.0 + 0.35 * smoothstep(0.7, 1.0, sin(UV.y * 90.0 + TIME * 3.0));
	ALBEDO = color * energy * facing * along * flicker * packets;
}
