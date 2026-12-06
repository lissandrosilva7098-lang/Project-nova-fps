shader_type spatial;
// Liga preta polida: os reflexos reais das luzes delimitam as curvas do casco.
// Sem decalques, padrões repetidos, linhas pintadas ou textura de pedra.
uniform vec4 black_alloy : source_color = vec4(0.115, 0.124, 0.137, 1.0);
uniform float alloy_metallic : hint_range(0.0, 1.0) = 0.89;
uniform float alloy_roughness : hint_range(0.0, 1.0) = 0.28;

void fragment() {
	ALBEDO = black_alloy.rgb;
	METALLIC = alloy_metallic;
	ROUGHNESS = alloy_roughness;
	SPECULAR = 0.56;
}
