shader_type sky;

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec2 p = SKY_COORDS * vec2(680.0, 340.0);
	vec2 cell = floor(p);
	vec2 offset = vec2(hash_cell(cell + 0.31), hash_cell(cell + 13.2)) * 0.6 + 0.2;
	float dot_star = 1.0 - smoothstep(0.018, 0.115, length(fract(p) - offset));
	float bright = step(0.987, hash_cell(cell)) * dot_star;
	COLOR = vec3(0.004, 0.009, 0.018) + vec3(0.77, 0.86, 1.0) * bright;
}
