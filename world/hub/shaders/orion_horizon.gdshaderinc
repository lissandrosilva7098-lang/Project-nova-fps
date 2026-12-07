#ifndef NOVA_ORION_HORIZON
#define NOVA_ORION_HORIZON

// O observatório continua na direção -Z. A redistribuição é contínua em
// 360°, concentra texels na vista da estação e não recorta o céu na emenda.
vec2 orion_landscape_uv(vec3 direction) {
	float longitude = atan(direction.x, -direction.z);
	float latitude = acos(clamp(direction.y, -1.0, 1.0)) - 1.57079633;
	float u = 0.5 + (longitude + 0.58 * sin(longitude)) / 6.28318531;
	float v = 0.485 + (latitude + 0.20 * sin(latitude * 2.0)) / 3.14159265;
	return vec2(u, clamp(v, 0.001, 0.999));
}

vec3 orion_resolve_landscape(sampler2D panorama, vec2 uv, float strength) {
	// Os taps alcançam um texel da fonte, não uma distância fixa em tela.
	// Limitar aos vizinhos conserva telhados/árvores sem criar halos claros.
	vec2 px = 1.0 / vec2(textureSize(panorama, 0));
	vec3 center = texture(panorama, uv).rgb;
	vec3 left = texture(panorama, uv - vec2(px.x, 0.0)).rgb;
	vec3 right = texture(panorama, uv + vec2(px.x, 0.0)).rgb;
	vec3 up = texture(panorama, uv - vec2(0.0, px.y)).rgb;
	vec3 down = texture(panorama, uv + vec2(0.0, px.y)).rgb;
	vec3 neighbors = (left + right + up + down) * 0.25;
	vec3 lo = min(center, min(min(left, right), min(up, down)));
	vec3 hi = max(center, max(max(left, right), max(up, down)));
	vec3 detail = clamp(center - neighbors, vec3(-0.065), vec3(0.065));
	float local_contrast = dot(hi - lo, vec3(0.21, 0.72, 0.07));
	float gate = smoothstep(0.005, 0.042, local_contrast);
	return clamp(center + detail * (strength * gate), max(lo - vec3(0.008), vec3(0.0)), min(hi + vec3(0.008), vec3(1.0)));
}

#endif
