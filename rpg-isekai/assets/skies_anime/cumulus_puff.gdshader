// Tufo cumulus original v2 (rodada 455): a silhueta NAO e mais uma
// esfera perfeita — ruido 3D desloca os vertices (couve-flor irregular),
// a borda dissolve com erosao por ruido (sem circulo duro), o interior
// tem variacao de densidade, topo iluminado quente contido e base
// azulada/malva em sombra, como nas referencias do Lissandro (volume
// real, bordas suaves, nada fofo/disco/esfera; sem copiar arte).
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, diffuse_burley, specular_disabled;

uniform vec4 lit_color : source_color = vec4(1.0, 0.93, 0.85, 0.97);
uniform vec4 shadow_color : source_color = vec4(0.50, 0.58, 0.82, 0.97);
uniform float softness : hint_range(0.5, 4.0) = 1.0;
uniform float seed = 0.0;
uniform float billow : hint_range(0.0, 0.6) = 0.26;

varying float height_f;
varying vec3 local_dir;
varying float density_f;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float vnoise3(vec3 p) {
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
float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise3(p);
		p = p * 2.17 + vec3(11.3, 7.1, 5.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	local_dir = NORMAL;
	height_f = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
	// deslocamento irregular: quebra a esfera perfeita (silhueta de
	// couve-flor cumulus); base levemente achatada (base plana real)
	float n = fbm3(NORMAL * 2.3 + vec3(seed * 3.1, seed * 1.7, seed * 2.3));
	density_f = n;
	float r = max(length(VERTEX), 0.001);
	VERTEX += NORMAL * (n - 0.48) * billow * r;
	if (NORMAL.y < -0.55) {
		VERTEX.y = mix(VERTEX.y, -0.78 * r, smoothstep(-0.55, -1.0, NORMAL.y) * 0.35);
	}
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// erosao da borda por ruido: a margem dissolve irregular, sem recorte
	float erode = fbm3(local_dir * 3.4 + vec3(seed * 5.3, seed * 2.9, seed * 4.1));
	// interior quase solido (sem redemoinho translucido), so a margem dissolve
	float edge = smoothstep(0.0, 0.68, ndv * (0.62 + erode * 0.62));
	// interior com densidade variavel: reentrancias mais escuras/azuladas
	float shade = smoothstep(0.12, 0.95, height_f + (density_f - 0.48) * 0.55);
	vec3 col = mix(shadow_color.rgb, lit_color.rgb, shade);
	col *= 0.88 + density_f * 0.24;
	// luz quente contida so no topo (saturacao cinematografica)
	col += vec3(0.07, 0.03, 0.0) * smoothstep(0.72, 1.0, height_f);
	// franja luminosa fina na borda superior voltada ao observador
	col += vec3(0.10, 0.08, 0.05) * pow(1.0 - ndv, 3.0) * smoothstep(0.45, 0.95, height_f);
	ALBEDO = col;
	ALPHA = clamp(edge, 0.0, 1.0) * mix(shadow_color.a, lit_color.a, height_f);
	ROUGHNESS = 1.0;
	EMISSION = col * 0.24;
}
