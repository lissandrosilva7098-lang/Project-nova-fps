shader_type spatial;
// Layered aircraft enamel over rolled alloy; all coordinates are mesh-local.
varying vec3 hull;
varying vec3 hull_normal;
void vertex() {
	hull = VERTEX;
	hull_normal = NORMAL;
}
void fragment() {
	vec3 n = normalize(hull_normal);
	bool wing = abs(hull.x) > 2.1;
	vec2 uv = wing ? vec2(hull.z * 0.72, abs(hull.x) * 0.52) :
		vec2(hull.z * 0.75, (abs(hull.x) + hull.y * 0.78) * 0.83);
	uv.y += mod(floor(uv.x), 2.0) * 0.16;
	vec2 cell = fract(uv);
	vec2 e = min(cell, 1.0 - cell);
	float edge = min(e.x, e.y);
	float seam = smoothstep(0.008, 0.032 + fwidth(edge), edge);
	float ground = smoothstep(-0.14, 0.63, n.y);
	float stripe = smoothstep(0.30, 0.34, fract((hull.y + 1.2) * 0.26))
		* (1.0 - smoothstep(0.39, 0.43, fract((hull.y + 1.2) * 0.26)));
	vec3 steel = mix(vec3(0.16, 0.21, 0.26), vec3(0.49, 0.61, 0.69), ground);
	vec3 paint = vec3(0.61, 0.17, 0.071);
	float polish = 0.95 + 0.05 * sin(190.0 * hull.z + 4.0 * sin(hull.x * 2.0));
	float fastener = 1.0 - smoothstep(0.012, 0.036 + fwidth(edge), length(e - vec2(0.075, 0.1)));
	vec3 surface = mix(steel, paint, stripe) * polish;
	ALBEDO = mix(vec3(0.029, 0.046, 0.055), surface, seam);
	ALBEDO = mix(ALBEDO, vec3(0.35, 0.44, 0.51), fastener * 0.76);
	METALLIC = mix(0.20, mix(0.91, 0.41, stripe), seam);
	ROUGHNESS = mix(0.54, mix(0.27, 0.34, stripe), seam);
	SPECULAR = 0.54;
}