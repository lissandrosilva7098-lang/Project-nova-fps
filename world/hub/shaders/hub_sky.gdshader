shader_type sky;
// Céu noturno do Bastião Órion: nebulosa (textura equirretangular gerada por
// tools/generate_hub_textures.py), estrelas nítidas por hash e o planeta grande
// iluminado de lado, com atmosfera. Sem TIME: o mapa de radiância é calculado uma
// vez só (barato no celular).

uniform sampler2D nebula : source_color, filter_linear, repeat_enable;
uniform sampler2D planet_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 zenith_color : source_color = vec3(0.01, 0.014, 0.045);
uniform vec3 horizon_color : source_color = vec3(0.09, 0.12, 0.3);
uniform float nebula_energy = 1.4;
/// Fração das células da grade de direções que têm estrela.
uniform float star_density = 0.035;
uniform float star_energy = 2.2;
/// Direção (do observador) do centro do planeta.
uniform vec3 planet_direction = vec3(-0.42, 0.42, -0.8);
/// Meio-ângulo do disco do planeta, em graus.
uniform float planet_radius_degrees = 21.0;
/// De onde vem a luz do "sol" que ilumina o planeta.
uniform vec3 planet_light_direction = vec3(0.85, 0.35, 0.25);
uniform vec3 atmosphere_color : source_color = vec3(0.35, 0.6, 1.0);
uniform float planet_energy = 1.25;
/// Giro da textura do planeta (graus de longitude).
uniform float planet_spin_degrees = 40.0;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec2 equirect(vec3 d) {
	return vec2(atan(d.x, -d.z) / 6.2831853 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.1415927);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, -1.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, smoothstep(-0.05, 0.6, up));
	col += texture(nebula, equirect(d)).rgb * nebula_energy;
	// Estrelas: uma por célula de uma grade densa de direções, brilho variado.
	vec3 cell = floor(d * 380.0);
	float h = hash3(cell);
	if (h < star_density && up > -0.05) {
		vec3 jitter = vec3(hash3(cell + 1.7), hash3(cell + 3.1), hash3(cell + 5.3)) - 0.5;
		vec3 center = (cell + 0.5 + jitter * 0.6) / 380.0;
		float dist = length(d - normalize(center)) * 380.0;
		float twinkle = hash3(cell + 9.0);
		col += vec3(0.8 + twinkle * 0.2, 0.85, 1.0) * star_energy * smoothstep(0.55, 0.0, dist) * (0.25 + twinkle * twinkle);
	}
	// Planeta.
	vec3 pc = normalize(planet_direction);
	float r = radians(planet_radius_degrees);
	float ang = acos(clamp(dot(d, pc), -1.0, 1.0));
	vec3 light = normalize(planet_light_direction);
	if (ang < r * 1.12) {
		vec3 tx = normalize(cross(vec3(0.0, 1.0, 0.0), pc));
		vec3 ty = cross(pc, tx);
		vec2 q = vec2(dot(d, tx), dot(d, ty)) / sin(r);
		float q2 = dot(q, q);
		if (q2 < 1.0) {
			// Normal da esfera vista de longe (aproximação ortográfica do disco).
			vec3 n = normalize(tx * q.x + ty * q.y - pc * sqrt(1.0 - q2));
			vec3 local_n = vec3(dot(n, tx), dot(n, ty), dot(n, -pc));
			float lon = atan(local_n.x, local_n.z) + radians(planet_spin_degrees);
			float lat = asin(clamp(local_n.y, -1.0, 1.0));
			vec3 albedo = texture(planet_albedo, vec2(lon / 6.2831853 + 0.5, 0.5 - lat / 3.1415927)).rgb;
			float lambert = dot(n, light);
			float day = smoothstep(-0.12, 0.35, lambert);
			float rim = pow(1.0 - sqrt(1.0 - q2), 3.0);
			vec3 lit = albedo * (0.025 + day * 1.1) * planet_energy;
			lit += atmosphere_color * rim * (0.25 + day * 0.9);
			// Borda suave do disco (sem serrilhado).
			float edge = smoothstep(1.0, 0.985, q2);
			col = mix(col, lit, edge);
		} else {
			// Halo da atmosfera fora do disco.
			float halo = smoothstep(r * 1.12, r, ang);
			float side = 0.3 + 0.7 * smoothstep(-0.4, 0.6, dot(normalize(d - pc), light));
			col += atmosphere_color * halo * halo * 0.55 * side;
		}
	}
	COLOR = col;
}
