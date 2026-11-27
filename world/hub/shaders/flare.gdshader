shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Clarão de uma fonte forte (ponta do Farol): cartão sempre de frente para a câmera,
// brilho radial com raios em cruz e um pulso lento. Um quad, aditivo, sem luz.

uniform vec3 color : source_color = vec3(0.6, 0.8, 1.0);
uniform float energy = 2.0;

void vertex() {
	// Billboard: mantém a escala do nó e encara a câmera.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float core = exp(-r * r * 40.0) * 2.5;
	float glow = exp(-r * 4.5) * 0.6;
	float rays = (exp(-abs(p.y) * 60.0) * exp(-abs(p.x) * 2.2) + exp(-abs(p.x) * 60.0) * exp(-abs(p.y) * 3.0) * 0.7);
	float pulse = 0.88 + 0.12 * sin(TIME * 1.3);
	float fade = smoothstep(1.0, 0.7, r);
	ALBEDO = color * energy * (core + glow + rays * 0.8) * pulse * fade;
}
