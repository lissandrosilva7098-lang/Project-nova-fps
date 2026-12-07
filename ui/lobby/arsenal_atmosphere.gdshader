shader_type canvas_item;
render_mode unshaded;
uniform vec3 terminal_tint = vec3(0.0);

// Estúdio em grafite fumê e prata quente. Um passe 2D, sem imagem importada.
void fragment() {
	vec2 p = UV - vec2(0.49, 0.43);
	vec2 q = p * vec2(1.20, 1.0);
	float soft = exp(-dot(q, q) * 7.2);
	vec2 lamp = q + vec2(0.06, 0.17);
	float key = exp(-dot(lamp, lamp) * 13.0);
	float lower = exp(-p.x*p.x * 6.5 - pow((UV.y - 0.79) * 6.8, 2.0));
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 shade = vec3(0.095, 0.099, 0.108)
		+ vec3(0.240, 0.241, 0.237) * soft
		+ vec3(0.176, 0.161, 0.132) * key
		+ vec3(0.055, 0.063, 0.073) * lower;
	float vignette = smoothstep(0.25, 0.87, length(p * vec2(1.22, 1.05)));
	shade *= (1.0 - 0.36 * vignette) * mix(0.60, 1.0, smoothstep(0.0, 0.30, 1.0 - UV.y));
	shade *= mix(0.68, 1.0, smoothstep(0.015, 0.27, UV.y));
	float strata = exp(-pow((UV.y + p.x * 0.28 - 0.71) * 8.0, 2.0));
	shade += vec3(0.021, 0.018, 0.015) * strata * soft;
	shade += terminal_tint * soft;
	COLOR = vec4(shade + grain * 0.010, 1.0);
}
