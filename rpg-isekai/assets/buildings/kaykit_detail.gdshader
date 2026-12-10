shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;
// Casas/castelo KayKit usam atlas de cor chapada. 500: material
// elaborado por funcao, nao pintura unica — parede cinza-azulada vira
// PEDRA CLARA creme com tijolo/pedra 4K, azul saturado so e TELHADO
// quando a face e inclinada (e contido, sem azul eletrico), madeira
// ganha tabuas, janela quente ganha ouro. Texturas ambientCG CC0 ja
// integradas/creditadas, triplanares.
uniform sampler2D atlas_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bricks_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planks_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec3 tri(sampler2D t, float scale) {
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 cx = texture(t, wp.zy * scale).rgb;
	vec3 cy = texture(t, wp.xz * scale).rgb;
	vec3 cz = texture(t, wp.xy * scale).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}
void fragment() {
	vec3 base = texture(atlas_tex, UV).rgb;
	float lum = dot(base, vec3(0.333));
	float sat = max(base.r, max(base.g, base.b)) - min(base.r, min(base.g, base.b));
	bool sloped = wn.y > 0.22; // telhado inclinado/horizontal
	bool vertical = abs(wn.y) < 0.55; // parede
	vec3 detail;
	float strength;
	vec3 albedo_base = base;
	vec3 emission = vec3(0.0);

	if (base.b > base.r + 0.22 && sat > 0.32 && sloped) {
		// TELHADO azul: telha 4K em azul ardósia contido (detalhe,
		// nao bloco azul intenso)
		detail = tri(roof_tex, 0.95); strength = 0.72;
		albedo_base = mix(base, vec3(0.46, 0.62, 0.86), 0.78);
	} else if (base.b >= base.r && sat < 0.24) {
		// PAREDE/trim cinza-azulado do atlas (castelo e instalacao
		// "blue"): pedra clara creme — era isto que pintava tudo de
		// azul. Claro = tijolo/reboco; escuro = pedra cinza quente.
		if (lum > 0.42) {
			detail = tri(bricks_tex, 0.34); strength = 0.62;
			albedo_base = mix(vec3(0.86, 0.80, 0.70), vec3(0.94, 0.89, 0.80), lum);
		} else {
			detail = tri(stone_tex, 0.42); strength = 0.68;
			albedo_base = mix(vec3(0.46, 0.44, 0.41), vec3(0.66, 0.62, 0.56), lum * 1.8);
		}
	} else if (base.b > base.r + 0.22 && sat > 0.32 && vertical) {
		// azul saturado em parede = madeira pintada/estandarte:
		// tabuas em azul dessaturado, nunca parede azul chapada
		detail = tri(planks_tex, 0.80); strength = 0.72;
		albedo_base = mix(base, vec3(0.34, 0.42, 0.58), 0.55);
	} else if (vertical && base.r > 0.72 && base.g > 0.42 && base.b < 0.34 && sat > 0.38 && lum > 0.48) {
		// janela/trim quente: ouro com veio de madeira e brilho leve
		detail = tri(planks_tex, 1.10); strength = 0.38;
		albedo_base = vec3(0.98, 0.74, 0.34);
		emission = vec3(0.55, 0.34, 0.10);
	} else if (base.r > 0.75 && base.g > 0.20 && base.g < 0.85 && base.b < 0.45 && base.r - base.g > 0.15 && sat > 0.35) {
		// cone/telhado laranja do atlas -> telha terracota dessaturada
		detail = tri(roof_tex, 1.15); strength = 0.92;
		albedo_base = mix(base, vec3(0.42, 0.26, 0.18), 0.85);
	} else if (sat > 0.30 && sloped) {
		// outro telhado colorido (vermelho/verde/amarelo): telha 4K
		// com a cor contida
		detail = tri(roof_tex, 0.95); strength = 0.85;
		albedo_base = mix(base, vec3(lum), 0.28);
	} else if (base.r > base.b + 0.10 && lum < 0.52) {
		detail = tri(planks_tex, 0.70); strength = 0.78; // madeira/vigas
		albedo_base = mix(base, vec3(0.48, 0.34, 0.20), 0.35);
	} else if (lum > 0.58) {
		detail = tri(bricks_tex, 0.38); strength = 0.55; // parede clara
		albedo_base = mix(base, vec3(0.90, 0.85, 0.76), 0.45);
	} else {
		detail = tri(stone_tex, 0.42); strength = 0.62; // pedra cinza
		albedo_base = mix(base, vec3(0.62, 0.59, 0.54), 0.40);
	}
	vec3 d = mix(vec3(1.0), detail * 1.72, strength);
	ALBEDO = albedo_base * d * tint.rgb;
	EMISSION = emission;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
