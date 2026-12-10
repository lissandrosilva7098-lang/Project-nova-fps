shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled, depth_prepass_alpha;
// 500: copa de cerejeira nao e disco rosa liso ("algodao doce").
// Clusters de petalas/folhas em duas escalas, recorte alpha entre os
// clusters, contraste rosa profundo -> branco e folhas verdes entre as
// flores. Texturas reais ja creditadas: petalas derivadas da Leafy
// Grass 4K Poly Haven CC0 + a propria Leafy Grass p/ as folhas.
uniform sampler2D petal_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
varying vec3 wp;
varying vec3 wn;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
			mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
			mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}
vec3 tri(sampler2D t, float scale) {
	vec3 w = pow(abs(wn), vec3(3.0));
	w /= (w.x + w.y + w.z);
	return texture(t, wp.zy * scale).rgb * w.x
		+ texture(t, wp.xz * scale).rgb * w.y
		+ texture(t, wp.xy * scale).rgb * w.z;
}
void vertex() {
	// relevo irregular da copa: quebra a silhueta de disco/esfera
	float n = vnoise(VERTEX * 2.6) * 0.65 + vnoise(VERTEX * 6.5) * 0.35;
	VERTEX += NORMAL * ((n - 0.5) * 0.11);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// balanco leve no vento, maior nas bordas altas da copa
	VERTEX.x += sin(TIME * 1.25 + wp.x * 0.35 + wp.z * 0.22) * 0.008;
}
void fragment() {
	// clusters: aglomerados de flor/folha com vazios entre eles
	float cluster = vnoise(wp * 1.35 + 7.3) * 0.62 + vnoise(wp * 3.4) * 0.38;
	float leaflets = vnoise(wp * 7.5 + 2.1);
	float cover = cluster * 0.78 + leaflets * 0.22;
	ALPHA = smoothstep(0.30, 0.46, cover);
	ALPHA_SCISSOR_THRESHOLD = 0.42;

	// petalas em escala legivel (nao poeira rosa): textura real com
	// contraste forte entre sombra magenta, rosa medio e branco
	vec3 petal = tri(petal_tex, 0.34);
	vec3 petal_fine = tri(petal_tex, 1.15);
	float pl = dot(petal, vec3(0.333));
	vec3 blossom = mix(vec3(0.62, 0.20, 0.38), vec3(0.96, 0.52, 0.68), smoothstep(0.45, 0.78, pl));
	blossom = mix(blossom, vec3(1.05, 0.88, 0.92), smoothstep(0.78, 0.98, pl));
	blossom *= 0.72 + petal_fine * 0.62;

	// folhas verdes de verdade entre as flores (textura real), mais
	// presentes onde o cluster e ralo / na parte baixa da copa
	vec3 leaf = tri(leaf_tex, 0.55);
	float leaf_mix = smoothstep(0.58, 0.82, vnoise(wp * 2.2 + 13.7)) * 0.55
		+ smoothstep(0.25, 0.75, 1.0 - wn.y) * 0.18;
	vec3 leaf_col = leaf * vec3(0.55, 0.85, 0.48) * 1.35;
	vec3 col = mix(blossom, leaf_col, clamp(leaf_mix, 0.0, 0.62));

	// profundidade: interior do cluster escuro, borda clara
	col *= 0.62 + smoothstep(0.30, 0.85, cover) * 0.55;
	ALBEDO = col * tint.rgb;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
