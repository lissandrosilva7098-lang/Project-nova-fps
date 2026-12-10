shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;
// Detalhe 4K triplanar p/ construcoes/props que nasciam lisos (regra do
// Lissandro: ja entra texturizada em alta qualidade). Mantem a cor base
// (uniform ou atlas do modelo) e multiplica textura real ambientCG CC0
// ja integrada/creditada, classificada pela cor: parede clara=tijolo,
// madeira/tecido quente=tabuas, pedra/cinza/azul=pedra, verde=grama/folha.
uniform vec4 base_color : source_color = vec4(1.0);
uniform sampler2D atlas_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float use_atlas = 0.0;
uniform sampler2D bricks_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planks_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec4 base = base_color;
	if (use_atlas > 0.5) {
		base *= texture(atlas_tex, UV);
	}
	base.rgb *= COLOR.rgb;
	float lum = dot(base.rgb, vec3(0.333));
	float sat = max(base.r, max(base.g, base.b)) - min(base.r, min(base.g, base.b));
	vec3 detail;
	float strength;
	if (base.g > base.r + 0.06 && base.g > base.b + 0.03) {
		detail = tri(grass_tex, 0.55); strength = 0.62; // verde: folha/grama
	} else if (base.r > base.b + 0.08 && lum < 0.58) {
		detail = tri(planks_tex, 0.70); strength = 0.72; // madeira/tecido quente
	} else if (lum > 0.58 && sat < 0.34) {
		detail = tri(bricks_tex, 0.38); strength = 0.55; // parede clara: tijolo/reboco
	} else if (sat > 0.34) {
		detail = tri(planks_tex, 0.85); strength = 0.42; // cor viva: veio sutil
	} else {
		detail = tri(stone_tex, 0.45); strength = 0.62; // pedra/cinza/azul
	}
	vec3 d = mix(vec3(1.0), detail * 1.75, strength);
	ALBEDO = base.rgb * d;
	ALPHA = base.a * COLOR.a;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
