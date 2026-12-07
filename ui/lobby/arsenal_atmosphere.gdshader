shader_type canvas_item;
render_mode unshaded;

// Luz de estúdio original do Arsenal NOVA; sem imagens de terceiros.
void fragment() {
	vec2 p = UV - vec2(0.49, 0.43);
	vec2 q = p * vec2(1.22, 1.0);
	float soft = exp(-dot(q, q) * 7.0);
	float key = exp(-dot(q + vec2(0.01, 0.13), q + vec2(0.01, 0.13)) * 14.0);
	float floor_light = exp(-p.x * p.x * 7.0 - pow((UV.y - 0.8) * 6.4, 2.0));
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 shade = vec3(0.058, 0.086, 0.133)
		+ vec3(0.126, 0.191, 0.239) * soft
		+ vec3(0.191, 0.165, 0.133) * key
		+ vec3(0.057, 0.087, 0.108) * floor_light;
	shade *= mix(0.65, 1.0, smoothstep(0.0, 0.29, UV.y));
	shade *= mix(0.54, 1.0, smoothstep(0.0, 0.39, 1.0 - UV.y));
	float panel = exp(-p.x * p.x * 25.0) * smoothstep(0.07, 0.18, UV.y) * (1.0 - smoothstep(0.78, 0.95, UV.y));
	float scan = cos(UV.y * 182.0) * 0.5 + 0.5;
	float caution = exp(-pow((UV.x - 0.83) * 5.0, 2.0) - pow((UV.y - 0.25) * 5.0, 2.0));
	shade += vec3(0.010, 0.026, 0.041) * panel * (0.80 + scan * 0.20);
	shade += vec3(0.072, 0.036, 0.016) * caution;
	COLOR = vec4(shade + grain * 0.012, 1.0);
}
