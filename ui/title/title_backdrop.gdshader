shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Fundo animado da tela de entrada e do menu, em UMA passada de tela cheia.
//
// A arte (ref. 1, sem os textos) é uma camada só; as máscaras geradas por
// tools/ui/build_title_assets.py dizem o que é o quê:
//   masks.r = profundidade (0 céu ... 1 herói)  -> paralaxe por deformação
//   masks.g = nuvens                             -> deriva (flow map em 2 fases)
//   masks.b = tecido (bandeira, capa)            -> ondulação
//   masks.a = feixe de luz da torre              -> pulso de energia
//   sparkle = estrelas e luzes pequenas          -> cintilação
// Custo: 2 leituras do fundo (só nas nuvens), 2 das máscaras, 1 dos brilhos e
// até 3 do ruído (256 px). Sem laços, sem luzes, sem texturas grandes extras.

uniform sampler2D background : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D masks : filter_linear, repeat_disable;
uniform sampler2D sparkle : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;

// Fração da imagem visível em cada eixo (preencher cortando, sem distorcer).
uniform vec2 cover_scale = vec2(1.0);
// Câmera "Ken Burns": zoom em torno de `focus`, deslocamento e paralaxe (UV).
uniform vec2 focus = vec2(0.5);
uniform float zoom = 1.05;
uniform vec2 pan = vec2(0.0);
uniform vec2 parallax = vec2(0.0);
uniform float depth_zoom = 0.02;
uniform float anim_time = 0.0;
// Intensidade de cada efeito (0 desliga).
uniform float cloud_flow = 1.0;
uniform float cloth_wave = 1.0;
uniform float star_twinkle = 1.0;
uniform float beam_pulse = 1.0;
// Acabamento.
uniform float exposure = 1.0;
uniform float dim = 0.0;
uniform float desaturate = 0.0;
uniform float vignette = 0.32;
uniform vec3 tint = vec3(1.0);

vec2 image_uv(vec2 v, float depth) {
	float z = zoom * (1.0 + depth * depth_zoom);
	return focus + (v - focus) / z + pan + parallax * depth;
}

void fragment() {
	float t = anim_time;
	vec2 v = 0.5 + (UV - 0.5) * cover_scale;
	// Profundidade lida no ponto sem paralaxe e refinada uma vez.
	float depth = texture(masks, image_uv(v, 0.0)).r;
	vec2 uv = image_uv(v, depth);
	vec4 m = texture(masks, uv);

	// Bandeira e capa: deslocamento ondulado, mais forte nas pontas soltas.
	vec2 n = texture(noise_tex, uv * vec2(2.0, 3.0) + vec2(t * 0.03, t * 0.02)).rg - 0.5;
	vec2 wave = vec2(sin(uv.y * 70.0 - t * 2.4 + uv.x * 25.0), cos(uv.y * 52.0 - t * 1.9 + uv.x * 40.0) * 0.6);
	uv += (wave * 0.0016 + n * 0.0014) * m.b * cloth_wave;

	vec3 col;
	float c = m.g * cloud_flow;
	if (c > 0.003) {
		// Flow map: duas cópias deslocadas que se alternam sem salto visível.
		float ph0 = fract(t * 0.06);
		float ph1 = fract(ph0 + 0.5);
		vec2 dir = vec2(0.013, 0.0012);
		vec2 turb = (texture(noise_tex, uv * vec2(3.0, 6.0) + vec2(t * 0.004, 0.0)).rg - 0.5) * 0.004;
		vec3 a = texture(background, uv - (dir * (ph0 - 0.5) + turb) * c).rgb;
		vec3 b = texture(background, uv - (dir * (ph1 - 0.5) + turb) * c).rgb;
		col = mix(a, b, abs(ph0 - 0.5) * 2.0);
		float mist = texture(noise_tex, uv * vec2(1.4, 3.2) + vec2(-t * 0.006, 0.0)).a;
		col += vec3(0.05, 0.055, 0.075) * smoothstep(0.45, 0.85, mist) * c;
	} else {
		col = texture(background, uv).rgb;
	}

	// Estrelas e luzes: cada ponto com fase e ritmo próprios.
	float s = texture(sparkle, uv).r * star_twinkle;
	if (s > 0.004) {
		float ph = texture(noise_tex, uv * 1.6).b;
		float tw = sin(t * (1.2 + ph * 2.8) + ph * 37.0);
		col += col * s * (0.6 * tw + 0.2) + vec3(s * pow(max(tw, 0.0), 12.0) * 0.3);
	}

	// Feixe da torre: respiração lenta + energia subindo.
	float beam = m.a * beam_pulse;
	float pulse = 0.5 + 0.25 * sin(t * 2.1) + 0.4 * max(sin(uv.y * 140.0 + t * 7.0), 0.0);
	col += vec3(0.45, 0.62, 1.0) * beam * pulse * 0.32;

	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(luma), desaturate) * tint * (1.0 - dim);
	vec2 q = (UV - 0.5) * vec2(1.15, 1.0);
	col *= 1.0 - vignette * smoothstep(0.12, 0.5, dot(q, q));
	COLOR = vec4(col * exposure, 1.0);
}
