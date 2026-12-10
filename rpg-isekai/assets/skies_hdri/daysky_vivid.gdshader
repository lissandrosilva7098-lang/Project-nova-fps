shader_type sky;
// 474 CICLO COMPLETO: um unico ceu sem troca/salto. Fundo em
// gradiente dirigido por paleta horaria (tarde -> por do sol ->
// noite -> amanhecer -> dia azul vibrante aprovado #2f8dca) e as
// MESMAS nuvens DaySky extraidas por saturacao, tingindo junto
// suavemente (lit/shadow da paleta). Estrelas so na noite.
uniform sampler2D panorama : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float energy_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float cloud_strength : hint_range(0.0, 1.0) = 0.97;
uniform vec3 sky_top_color : source_color = vec3(0.200, 0.560, 0.800);
uniform vec3 sky_horizon_color : source_color = vec3(0.200, 0.560, 0.800);
uniform vec3 cloud_lit_color : source_color = vec3(1.03, 1.02, 1.00);
uniform vec3 cloud_shadow_color : source_color = vec3(0.72, 0.78, 0.86);
uniform vec3 sun_glow_color : source_color = vec3(1.0, 0.82, 0.52);
uniform float sun_glow_strength : hint_range(0.0, 2.0) = 0.25;
uniform float star_strength : hint_range(0.0, 1.0) = 0.0;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec2 uv = vec2(
		0.5 + atan(dir.x, -dir.z) / 6.28318530718,
		0.5 - asin(clamp(dir.y, -1.0, 1.0)) / 3.14159265359
	);
	vec3 pano = texture(panorama, uv).rgb;
	float max_c = max(pano.r, max(pano.g, pano.b));
	float min_c = min(pano.r, min(pano.g, pano.b));
	float saturation = (max_c - min_c) / max(max_c, 0.0001);
	float cloud_alpha = 1.0 - smoothstep(0.16, 0.40, saturation);
	cloud_alpha *= smoothstep(-0.03, 0.06, dir.y);
	// Gradiente continuo horizonte -> zenite; abaixo do horizonte
	// escurece a cor do horizonte (sem faixa dura).
	float grad = smoothstep(-0.02, 0.38, dir.y);
	vec3 background = mix(sky_horizon_color, sky_top_color, grad);
	background = mix(sky_horizon_color * 0.62, background, smoothstep(-0.28, 0.0, dir.y));
	// Halo do sol acompanhando a paleta (forte no por/amanhecer).
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = clamp(dot(dir, sun_dir), 0.0, 1.0);
	background += sun_glow_color * (pow(sun_dot, 18.0) * 0.35 + pow(sun_dot, 160.0) * 0.85) * sun_glow_strength;
	// Estrelas atras das nuvens, surgindo/sumindo com star_strength.
	if (star_strength > 0.001 && dir.y > 0.01) {
		vec2 star_uv = vec2(atan(dir.x, -dir.z) * 28.0, asin(clamp(dir.y, -1.0, 1.0)) * 42.0);
		vec2 cell = floor(star_uv);
		vec2 center = vec2(hash13(vec3(cell, 1.0)), hash13(vec3(cell, 2.0))) * 0.7 + 0.15;
		float star = step(0.82, hash13(vec3(cell, 3.0))) * smoothstep(0.10, 0.015, length(fract(star_uv) - center));
		background += vec3(0.85, 0.90, 1.0) * star * star_strength * smoothstep(0.01, 0.22, dir.y);
	}
	// Nuvem: sombreamento original, cor da paleta (branca de dia,
	// rosada/dourada no por do sol, azul-escura a noite).
	float lum = dot(pano, vec3(0.2126, 0.7152, 0.0722));
	float shade = clamp(0.60 + pow(clamp(lum, 0.0, 1.5), 0.55) * 0.42, 0.60, 1.04);
	float shade_t = clamp((shade - 0.60) / 0.44, 0.0, 1.0);
	vec3 cloud_color = mix(cloud_shadow_color, cloud_lit_color, shade_t);
	COLOR = mix(background, cloud_color, cloud_alpha * cloud_strength) * energy_multiplier;
}
