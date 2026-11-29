shader_type canvas_item;
// Letras do logotipo: revelação do centro para as bordas com aresta brilhante
// e um reflexo que atravessa o metal. Só afeta o retângulo do logotipo.

uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float shine = -1.0;
uniform float intensity = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float from_center = abs(UV.x - 0.5) * 2.0;
	float edge = reveal * 1.3 - from_center;
	float shown = smoothstep(0.0, 0.16, edge);
	float letter = smoothstep(0.5, 0.95, tex.a);
	float rim = smoothstep(0.0, 0.05, edge) * (1.0 - smoothstep(0.05, 0.22, edge)) * letter;
	float sweep = exp(-pow((UV.x + (1.0 - UV.y) * 0.18 - shine) * 10.0, 2.0)) * letter;
	vec3 rgb = tex.rgb * intensity + vec3(0.9, 0.95, 1.0) * (sweep * 0.55 + rim * 0.9);
	COLOR = vec4(rgb, tex.a * shown) * COLOR;
}
