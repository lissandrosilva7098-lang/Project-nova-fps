shader_type spatial;
varying vec3 hull;
varying float upper;
void vertex() {
	hull = VERTEX;
 upper = NORMAL.y;
}
void fragment() {
	vec2 uv = vec2(hull.z * 0.68, (abs(hull.x) + hull.y * 0.35) * 0.81);
	vec2 edge = min(fract(uv), 1.0 - fract(uv));
	float seam = smoothstep(0.006, 0.018 + fwidth(uv.x), min(edge.x, edge.y));
	float stripe = smoothstep(0.34, 0.36, fract(uv.y * 0.46)) * (1.0 - smoothstep(0.40, 0.42, fract(uv.y * 0.46)));
	vec3 enamel = mix(vec3(0.08,0.11,0.15), vec3(0.34,0.38,0.41), smoothstep(0.12,0.54,upper));
	ALBEDO = mix(vec3(0.045), mix(enamel, vec3(0.68,0.14,0.07), stripe), seam);
	METALLIC = 0.76;
	ROUGHNESS = mix(0.30, 0.43, stripe);
}
