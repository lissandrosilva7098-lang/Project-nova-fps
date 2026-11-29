shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Reflexo falso de uma fonte de luz no piso molhado: um quad deitado no chão que
// se estica na direção da câmera (como o rastro que a luz deixa na água). Barato
// e convincente; complementa a sonda de reflexo estática. A malha é um QuadMesh
// 1x1 (plano XY local); a posição do nó é o ponto do chão sob a luz (ou, nos lotes
// do HubGlintBatcher, o CUSTOM0 de cada quad).

uniform vec3 color : source_color = vec3(1.0, 0.7, 0.3);
uniform float energy = 0.9;
/// Comprimento do rastro (m) e largura (m).
uniform float length_meters = 6.0;
uniform float width_meters = 0.8;
uniform float max_distance = 45.0;

varying float fade;

void vertex() {
	// Lote (HubGlintBatcher): a origem de cada quad vem em CUSTOM0 (w = 1).
	vec3 origin = CUSTOM0.w > 0.5 ? CUSTOM0.xyz : (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec2 to_cam = cam.xz - origin.xz;
	float dist = length(to_cam);
	vec2 fwd = dist > 0.001 ? to_cam / dist : vec2(0.0, 1.0);
	vec2 side = vec2(-fwd.y, fwd.x);
	float along = (VERTEX.y + 0.5) * length_meters;
	vec2 xz = origin.xz + side * VERTEX.x * width_meters + fwd * along;
	vec3 world = vec3(xz.x, origin.y, xz.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	fade = 1.0 - smoothstep(max_distance * 0.6, max_distance, dist);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	// UV.y = 1 embaixo no QuadMesh: começa no ponto da luz.
	float along = 1.0 - UV.y;
	float shape = pow(across, 2.5) * pow(1.0 - along, 0.7) * smoothstep(0.0, 0.06, along);
	ALBEDO = color * energy * shape * fade;
}
