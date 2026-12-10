shader_type sky;
// Céu anime original (sem copiar arte): azul vivo saturado no topo,
// gradiente ciano até o horizonte, nuvens cumulus grandes e fofas com
// sombra azulada embaixo e borda quente do sol, pôr do sol laranja e
// noite azul-marinho com estrelas. Dirigido por day/sunset/night_factor.
uniform float day_factor : hint_range(0.0, 1.0) = 1.0;
uniform float sunset_factor : hint_range(0.0, 1.0) = 0.0;
uniform float night_factor : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.52;
uniform float cloud_time = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.68;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.13 + vec2(17.3, 9.1);
		a *= 0.52;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, -1.0, 1.0);
	// gradiente diurno: azul profundo saturado -> azul vivo -> ciano claro
	vec3 zenith = vec3(0.12, 0.34, 0.82);
	vec3 mid = vec3(0.22, 0.52, 0.92);
	vec3 horizon = vec3(0.62, 0.82, 0.96);
	vec3 day_col = mix(horizon, mid, smoothstep(0.0, 0.28, h));
	day_col = mix(day_col, zenith, smoothstep(0.22, 0.75, h));
	// abaixo do horizonte: azul-esverdeado profundo (não lava a cena)
	day_col = mix(vec3(0.16, 0.42, 0.62), day_col, smoothstep(-0.12, 0.015, h));
	// pôr do sol quente perto do horizonte e do azimute do sol
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_amt = pow(clamp(dot(dir, sun_dir), 0.0, 1.0), 3.0);
	vec3 sunset_col = mix(vec3(0.98, 0.45, 0.22), vec3(1.0, 0.72, 0.38), clamp(h * 2.2, 0.0, 1.0));
	sunset_col = mix(sunset_col, vec3(0.25, 0.35, 0.85), smoothstep(0.15, 0.8, h));
	vec3 col = mix(day_col, sunset_col, sunset_factor * (0.35 + 0.65 * sun_amt));
	// noite azul-marinho + estrelas
	vec3 night_col = mix(vec3(0.05, 0.10, 0.28), vec3(0.01, 0.03, 0.14), smoothstep(0.0, 0.7, h));
	col = mix(col, night_col, night_factor);
	if (night_factor > 0.02 && h > 0.02) {
		vec2 sp = dir.xz / (h + 0.35) * 28.0;
		vec2 cell = floor(sp);
		float star = step(0.992, hash12(cell)) * smoothstep(0.35, 0.0, length(fract(sp) - 0.5));
		col += vec3(0.9, 0.95, 1.0) * star * night_factor * smoothstep(0.02, 0.25, h);
	}
	// disco do sol quente + halo
	float sun_disk = smoothstep(0.9993, 0.9997, dot(dir, sun_dir));
	float sun_halo = pow(clamp(dot(dir, sun_dir), 0.0, 1.0), 90.0);
	col += (vec3(1.0, 0.92, 0.72) * sun_disk * 2.2 + vec3(1.0, 0.78, 0.45) * sun_halo * 0.55) * (1.0 - night_factor);
	// nuvens cumulus grandes/fofas: projeção planar + fbm, sombra azulada
	if (h > -0.02) {
		vec2 cuv = dir.xz / (h + 0.18);
		vec2 p = cuv * 0.34 + vec2(cloud_time * 0.008, cloud_time * 0.003);
		// domain warp: torres cumulus irregulares, nao bolhas redondas
		vec2 warp = vec2(fbm(p * 1.4 + 3.7), fbm(p * 1.4 + 9.2)) - 0.5;
		float base = fbm(p + warp * 0.85);
		float puff = fbm(p * 2.9 + base * 1.9 + warp);
		float erode = fbm(p * 5.5 - warp * 1.4);
		float dens = base * 0.74 + puff * 0.42 + (erode - 0.5) * 0.16;
		// cumulus grandes perto do horizonte, esparsas/pequenas no alto
		float thr = 0.92 - cloud_cover * 0.52 + smoothstep(0.18, 0.80, h) * 0.30;
		float cloud = smoothstep(thr, thr + 0.17, dens * 1.18); // borda suave/erodida
		cloud *= smoothstep(-0.01, 0.06, h);
		// sombra: amostra deslocada para o sol + gradiente vertical ->
		// base azulada/malva, topo iluminado (volume, nao chapado)
		float dens_sun = fbm(p + warp * 0.85 + normalize(sun_dir.xz + vec2(0.001)) * 0.30) * 0.74 + puff * 0.42;
		float shade = clamp((dens - dens_sun) * 3.0 + 0.38 + (puff - 0.5) * 0.35, 0.0, 1.0);
		vec3 cloud_shadow = vec3(0.50, 0.60, 0.84);
		vec3 cloud_lit = vec3(1.04, 1.00, 0.95);
		// fim de tarde: base malva/azulada, topo creme-rosado (cumulus
		// volumosas da referencia, nao nuvem laranja chapada)
		cloud_shadow = mix(cloud_shadow, vec3(0.50, 0.42, 0.72), sunset_factor);
		cloud_lit = mix(cloud_lit, vec3(1.06, 0.80, 0.64), sunset_factor);
		vec3 cloud_col = mix(cloud_shadow, cloud_lit, shade);
		cloud_col += vec3(0.10, 0.03, 0.0) * sunset_factor * pow(shade, 3.0);
		cloud_col = mix(cloud_col, vec3(0.10, 0.14, 0.30), night_factor * 0.9);
		// borda fina brilhante onde a nuvem termina
		float rim = smoothstep(thr - 0.05, thr + 0.02, dens) * (1.0 - cloud);
		col += vec3(1.0, 0.95, 0.85) * rim * 0.35 * day_factor;
		col = mix(col, cloud_col, cloud * 0.96);
		// cirrus finos e esticados no alto (veu, sem competir com cumulus)
		float cir = fbm(vec2(cuv.x * 0.55 + cloud_time * 0.012, cuv.y * 2.6));
		float cirrus = smoothstep(0.62, 0.92, cir) * smoothstep(0.12, 0.45, h) * 0.20 * day_factor;
		col = mix(col, vec3(0.96, 0.97, 1.0), cirrus * (1.0 - cloud));
	}
	COLOR = col;
}
