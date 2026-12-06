shader_type sky;
#include "res://world/environment/shaders/static_photo_sky.gdshaderinc"
#include "res://world/environment/shaders/orion_clouds.gdshaderinc"
// Céu noturno do Bastião Órion (sem TIME: o mapa de radiância é calculado uma vez).
// Camadas, de trás para a frente:
//  - gradiente + nebulosa (textura equirretangular gerada por tools/generate_hub_textures.py);
//  - estrelas nítidas por hash em duas grades (brilhantes e finas), mais densas na faixa
//    da galáxia;
//  - planeta Velaris: a face visível vem de planet_disc.png (1024 px no disco inteiro),
//    iluminado de lado com terminador quente, brilho do oceano, luzes de cidades no lado
//    noturno e atmosfera em halo (rim) dentro e fora do disco;
//  - uma lua pequena;
//  - duas camadas de cidade distante no horizonte (perfil em city_profile.png, janelas
//    procedurais) envoltas na névoa: profundidade sem nenhuma geometria.

uniform sampler2D natural_horizon : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D nebula : source_color, filter_linear, repeat_enable;
uniform sampler2D planet_disc : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D city_profile : filter_linear, repeat_enable;
uniform vec3 zenith_color : source_color = vec3(0.008, 0.012, 0.04);
uniform vec3 horizon_color : source_color = vec3(0.26, 0.23, 0.29);
uniform float nebula_energy = 1.5;
/// Fração das células da grade de direções que têm estrela.
uniform float star_density = 0.035;
uniform float star_energy = 2.4;
/// Direção (do observador) do centro do planeta.
uniform vec3 planet_direction = vec3(-0.22, 0.42, -0.88);
/// Meio-ângulo do disco do planeta, em graus.
uniform float planet_radius_degrees = 25.0;
/// De onde vem a luz do "sol" que ilumina o planeta.
uniform vec3 planet_light_direction = vec3(0.8, 0.35, 0.5);
uniform vec3 atmosphere_color : source_color = vec3(0.36, 0.62, 1.0);
uniform float planet_energy = 0.8;
/// Lua pequena (direção e meio-ângulo em graus).
uniform vec3 moon_direction = vec3(0.62, 0.5, -0.6);
uniform float moon_radius_degrees = 2.6;
/// Cidade distante no horizonte: alturas máximas (graus) das camadas longe e média.
uniform vec2 city_heights_degrees = vec2(7.0, 10.0);
uniform vec3 city_haze_color : source_color = vec3(0.27, 0.25, 0.30);
uniform vec3 window_warm : source_color = vec3(1.0, 0.68, 0.34);
uniform vec3 window_cold : source_color = vec3(0.5, 0.75, 1.0);

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 equirect(vec3 d) {
	return vec2(atan(d.x, -d.z) / 6.2831853 + 0.5, acos(clamp(d.y, -1.0, 1.0)) / 3.1415927);
}

vec3 stars(vec3 d, float grid, float density, float energy) {
	vec3 cell = floor(d * grid);
	float h = hash3(cell);
	if (h >= density) {
		return vec3(0.0);
	}
	vec3 jitter = vec3(hash3(cell + 1.7), hash3(cell + 3.1), hash3(cell + 5.3)) - 0.5;
	vec3 center = (cell + 0.5 + jitter * 0.6) / grid;
	float dist = length(d - normalize(center)) * grid;
	float t = hash3(cell + 9.0);
	vec3 tone = mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.86, 0.7), step(0.8, t));
	return tone * energy * smoothstep(0.55, 0.0, dist) * (0.2 + t * t * 1.2);
}

// Camada de cidade: devolve (cor, cobertura). `layer` 0 = longe (R), 1 = média (G).
vec4 city_layer(vec3 d, float u, float elevation_deg, float layer, float max_deg, float haze) {
	vec4 profile = texture(city_profile, vec2(u * (layer > 0.5 ? 3.0 : 2.0) + layer * 0.37, 0.5));
	float top = (layer > 0.5 ? profile.g : profile.r) * max_deg - 1.5;
	float inside = smoothstep(top + 0.04, top - 0.04, elevation_deg);
	if (inside <= 0.0) {
		return vec4(0.0);
	}
	// Janelas: grade em (azimute, elevação), umas acesas, quentes ou frias.
	vec2 cells = vec2(u * (layer > 0.5 ? 2600.0 : 4200.0), elevation_deg * (layer > 0.5 ? 5.0 : 7.0));
	vec2 id = floor(cells);
	vec2 f = fract(cells);
	float lit = step(layer > 0.5 ? 0.8 : 0.84, hash2(id + layer * 13.0)) * step(0.25, f.x) * step(f.x, 0.75) * step(0.3, f.y) * step(f.y, 0.7);
	vec3 tone = mix(window_cold, window_warm, step(0.45, hash2(id * 1.37 + 5.0)));
	// Base da cidade mais clara (luz refletida da névoa sobre as ruas).
	float street = smoothstep(2.0, -1.5, elevation_deg);
	vec3 body = mix(vec3(0.015, 0.02, 0.045), city_haze_color, haze + street * 0.35);
	vec3 col = body + tone * lit * (1.0 - haze) * 1.6;
	// Faixa luminosa no topo de alguns prédios.
	col += tone * smoothstep(0.12, 0.0, abs(elevation_deg - top + 0.15)) * step(0.7, hash2(vec2(floor(u * 300.0), layer))) * 0.8;
	return vec4(col, inside);
}

vec3 orion_standard_sky(vec3 d, vec3 col) {
	vec3 light = normalize(planet_light_direction);
	// Planeta.
	vec3 pc = normalize(planet_direction);
	float r = radians(planet_radius_degrees);
	float ang = acos(clamp(dot(d, pc), -1.0, 1.0));
	if (ang < r * 1.25) {
		vec3 tx = normalize(cross(vec3(0.0, 1.0, 0.0), pc));
		vec3 ty = cross(pc, tx);
		vec2 q = vec2(dot(d, tx), dot(d, ty)) / sin(r);
		float q2 = dot(q, q);
		float halo_side = 0.25 + 0.75 * smoothstep(-0.5, 0.7, dot(normalize(d - pc), light));
		if (q2 < 1.0) {
			float mu = sqrt(1.0 - q2);
			vec3 n = normalize(tx * q.x + ty * q.y - pc * mu);
			vec4 tex = texture(planet_disc, vec2(q.x, -q.y) * 0.5 + 0.5);
			float lambert = dot(n, light);
			float day = smoothstep(-0.1, 0.45, lambert);
			// Um pouco dessaturado (a atmosfera espalha a cor).
			vec3 albedo = mix(vec3(dot(tex.rgb, vec3(0.3, 0.5, 0.2))), tex.rgb, 0.7);
			vec3 lit = albedo * (0.012 + day * 1.05) * planet_energy;
			// Brilho do sol no oceano.
			vec3 refl = reflect(-light, n);
			lit += vec3(1.0, 0.92, 0.8) * pow(max(dot(refl, -d), 0.0), 28.0) * (1.0 - tex.a) * day * 0.55;
			// Terminador quente e luzes das cidades no lado noturno.
			lit += vec3(1.0, 0.42, 0.22) * exp(-pow(lambert * 7.0, 2.0)) * 0.04;
			float night = 1.0 - smoothstep(-0.25, 0.02, lambert);
			// Luzes de cidades raras e fracas (densas demais viram uma névoa marrom).
			float city = step(0.996, hash2(floor(q * 700.0))) * tex.a;
			lit += vec3(1.0, 0.7, 0.4) * city * night * 0.35;
			// Atmosfera: espalhamento na borda (rim), forte no lado iluminado.
			float limb = pow(1.0 - mu, 2.2);
			lit = mix(lit, atmosphere_color * (0.25 + day * 1.4), limb * (0.35 + 0.5 * day));
			lit += atmosphere_color * pow(1.0 - mu, 6.0) * 1.2 * halo_side;
			float edge = smoothstep(1.0, 0.992, q2);
			col = mix(col, lit, edge);
		}
		// Halo da atmosfera fora (e um pouco dentro) do disco.
		float outside = max(ang - r, 0.0) / r;
		float halo = exp(-outside * 38.0) * 0.9 + exp(-outside * 9.0) * 0.18;
		col += atmosphere_color * halo * halo_side * step(1.0, q2 + 0.0);
	}
	// Lua pequena.
	vec3 mc = normalize(moon_direction);
	float mr = radians(moon_radius_degrees);
	float mang = acos(clamp(dot(d, mc), -1.0, 1.0));
	if (mang < mr * 2.5) {
		vec3 tx = normalize(cross(vec3(0.0, 1.0, 0.0), mc));
		vec3 ty = cross(mc, tx);
		vec2 q = vec2(dot(d, tx), dot(d, ty)) / sin(mr);
		float q2 = dot(q, q);
		if (q2 < 1.0) {
			vec3 n = normalize(tx * q.x + ty * q.y - mc * sqrt(1.0 - q2));
			float spots = texture(planet_disc, q * 0.22 + vec2(0.3, 0.62)).r;
			vec3 albedo = vec3(0.55, 0.53, 0.56) * (0.7 + spots * 0.5);
			col = mix(col, albedo * (0.015 + smoothstep(-0.05, 0.4, dot(n, light)) * 0.9), smoothstep(1.0, 0.97, q2));
		} else {
			col += vec3(0.4, 0.5, 0.8) * exp(-(mang - mr) / mr * 3.0) * 0.08;
		}
	}
	col = orion_cloudscape(col, d, 0.65);
	return col;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	// Preserve the existing diffuse/reflection lighting bake; photo is background only.
	bool photo_background = static_photo_sky && !AT_CUBEMAP_PASS;
	float up = clamp(d.y, -1.0, 1.0);
	float elevation_deg = degrees(asin(up));
	vec3 col = mix(vec3(0.91, 0.77, 0.62), vec3(0.20, 0.43, 0.71), smoothstep(0.0, 0.62, up));
	if (!photo_background) {
		col = orion_standard_sky(d, col);
	}
	// Panorâmica terrestre original, sob a camada do céu do Bastião.
	// O horizonte fica abaixo do planeta, com as ruínas voltadas para o Farol.
	vec2 landscape_uv = equirect(d);
	landscape_uv.y = clamp(landscape_uv.y - 0.015, 0.001, 0.999);
	float terrain_visibility = 1.0 - smoothstep(0.16, 0.34, d.y);
	if (terrain_visibility > 0.001) {
		// Realça bordas da foto existente sem mudar enquadramento, cores ou névoa.
		// As amostras continuam com mipmaps: nitidez sem cintilar em movimento.
		vec2 px = 1.35 / vec2(textureSize(natural_horizon, 0));
		vec3 landscape = texture(natural_horizon, landscape_uv).rgb;
		vec3 surrounding = (
			texture(natural_horizon, landscape_uv + vec2(px.x, 0.0)).rgb +
			texture(natural_horizon, landscape_uv - vec2(px.x, 0.0)).rgb +
			texture(natural_horizon, landscape_uv + vec2(0.0, px.y)).rgb +
			texture(natural_horizon, landscape_uv - vec2(0.0, px.y)).rgb
		) * 0.25;
		vec3 edge = clamp(landscape - surrounding, vec3(-0.07), vec3(0.07));
		float elevation_mask = 1.0 - smoothstep(0.02, 0.16, d.y);
		landscape = clamp(landscape + edge * (0.72 * elevation_mask), vec3(0.0), vec3(1.0));
		float distance_haze = 0.10 * (1.0 - smoothstep(0.0, 0.28, abs(d.y)));
		landscape = mix(landscape, col, distance_haze);
		col = mix(col, landscape, terrain_visibility);
	}
	if (photo_background && terrain_visibility < 0.999) {
		col = mix(col, nova_photo_sky(d, -0.18), 1.0 - terrain_visibility);
	}
	COLOR = col;
}

