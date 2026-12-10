// Água anime original do projeto: azul profundo -> turquesa, reflexo do
// céu por fresnel (rasante espelha o pôr do sol), ondas suaves e brilho
// cintilante do sol. flow=1 vira cachoeira.
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.015, 0.28, 0.66, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.16, 0.72, 0.88, 0.88);
uniform vec3 reflect_color : source_color = vec3(1.0, 0.72, 0.48);
uniform float flow = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (flow < 0.5) {
		VERTEX.y += sin(world_pos.x * 0.35 + TIME * 1.3) * 0.03
			+ cos(world_pos.z * 0.42 + TIME * 1.1) * 0.03;
	}
}

void fragment() {
	float wave = sin(world_pos.x * 1.6 + TIME * 1.7) * sin(world_pos.z * 1.35 - TIME * 1.4);
	float wave2 = sin((world_pos.x + world_pos.z) * 0.9 - TIME * 1.1);
	float sparkle = smoothstep(0.93, 1.0, sin((world_pos.x + world_pos.z) * 2.6 + TIME * 3.0));
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, clamp(0.42 + wave * 0.30, 0.0, 1.0));
	if (flow > 0.5) {
		float stripes = 0.5 + 0.5 * sin(world_pos.y * 2.4 + TIME * 9.0 + sin(world_pos.x * 6.0) * 1.5);
		col = mix(shallow_color.rgb, vec3(0.92, 0.99, 1.0), stripes * 0.65);
	}
	// fresnel: olhando rasante, a superficie espelha o ceu quente
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	col = mix(col, reflect_color, fres * 0.55);
	ALBEDO = col + sparkle * 0.22;
	ALPHA = mix(deep_color.a, shallow_color.a, 0.5);
	ROUGHNESS = 0.12;
	SPECULAR = 0.65;
	NORMAL = normalize(NORMAL + vec3(wave * 0.07 + wave2 * 0.04, 0.0, wave * 0.05));
}
