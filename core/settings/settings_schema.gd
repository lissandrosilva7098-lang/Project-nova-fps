class_name SettingsSchema
extends RefCounted
## Declaração central de todas as configurações do jogo.
##
## Para criar uma configuração nova:
##   1. acrescente a chave em `SettingKeys`;
##   2. acrescente uma linha em `build()`.
## Ela passa a ser validada, salva em `user://settings.cfg` e exibida no menu
## de configurações automaticamente. Quem reage à mudança escuta
## `GameSettings.setting_changed`.

## Valor de `SettingKeys.GRAPHICS_PRESET` quando o jogador ajustou algo à mão.
const CUSTOM_PRESET := "custom"

## Ordem das abas no menu de configurações.
const SECTION_ORDER := [&"graphics", &"audio", &"controls", &"camera", &"interface", &"debug"]

const SECTION_TITLES := {
	&"graphics": "Gráficos",
	&"audio": "Áudio",
	&"controls": "Controles",
	&"camera": "Câmera",
	&"interface": "Interface",
	&"debug": "Depuração",
}


## Monta a lista de especificações. `graphics_presets` vem do `DataRegistry`.
static func build(graphics_presets: Array[GameDefinition]) -> Array[SettingSpec]:
	var specs: Array[SettingSpec] = []

	# --- Gráficos ---
	specs.append(SettingSpec.create_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES,
		"Texturas Ultra HD", false))
	specs.append(SettingSpec.create_bool(SettingKeys.GRAPHICS_SKY_PHOTO,
		"Céu por imagem (mais leve)", false))
	specs.append(SettingSpec.create_bool(SettingKeys.GRAPHICS_PLANET_VIBRANCE,
		"Visual vibrante (Terra e Marte)", false))
	specs.append(SettingSpec.create_option(SettingKeys.GRAPHICS_PRESET,
		"Qualidade gráfica", "medium", _build_preset_options(graphics_presets)))
	specs.append(SettingSpec.create_float(SettingKeys.GRAPHICS_RENDER_SCALE,
		"Escala de resolução 3D", 0.85, 0.5, 1.0, 0.05, true))
	specs.append(SettingSpec.create_option(SettingKeys.GRAPHICS_UPSCALER,
		"Upscaling", "bilinear", [
			{"value": "bilinear", "label": "Bilinear"},
			{"value": "fsr1", "label": "FSR 1.0"},
			{"value": "sgsr1", "label": "Snapdragon GSR 1 · Fidelidade"},
		]))
	specs.append(SettingSpec.create_option(SettingKeys.GRAPHICS_MSAA,
		"Anti-aliasing MSAA", 0, [
			{"value": 0, "label": "Desligado"},
			{"value": 2, "label": "2x"},
			{"value": 4, "label": "4x"},
		]))
	specs.append(SettingSpec.create_bool(SettingKeys.GRAPHICS_FXAA,
		"Anti-aliasing FXAA", true))
	specs.append(SettingSpec.create_option(SettingKeys.GRAPHICS_SHADOW_QUALITY,
		"Sombras", "medium", [
			{"value": "off", "label": "Desligadas"},
			{"value": "low", "label": "Baixas"},
			{"value": "medium", "label": "Médias"},
			{"value": "high", "label": "Altas"},
		]))
	specs.append(SettingSpec.create_bool(SettingKeys.GRAPHICS_GLOW,
		"Brilho (glow)", true))
	specs.append(SettingSpec.create_option(SettingKeys.GRAPHICS_FPS_LIMIT,
		"Limite de FPS", 60, [
			{"value": 30, "label": "30 (economiza bateria)"},
			{"value": 45, "label": "45"},
			{"value": 60, "label": "60 (padrão)"},
			{"value": 90, "label": "90 (precisa de tela de 90 Hz ou mais)"},
			{"value": 120, "label": "120 (precisa de tela de 120 Hz ou mais)"},
			{"value": 0, "label": "Sem limite (a tela e a sincronização vertical ainda mandam)"},
		]))
	specs.append(SettingSpec.create_bool(SettingKeys.GRAPHICS_VSYNC,
		"Sincronização vertical", true))
	specs.append(SettingSpec.create_float(SettingKeys.GRAPHICS_LOD_THRESHOLD,
		"Redução de detalhe à distância", 1.0, 0.5, 4.0, 0.25))
	specs.append(SettingSpec.create_float(SettingKeys.GRAPHICS_DRAW_DISTANCE,
		"Distância de visão (m)", 300.0, 100.0, 1000.0, 50.0))
	specs.append(SettingSpec.create_float(SettingKeys.GRAPHICS_UI_SCALE,
		"Tamanho da interface", 1.0, 0.75, 1.5, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.GRAPHICS_HUD_MARGIN,
		"Margem da interface (monitor/TV)", 0.0, 0.0, 96.0, 4.0))

	# --- Áudio ---
	specs.append(SettingSpec.create_float(SettingKeys.AUDIO_MASTER_VOLUME,
		"Volume geral", 1.0, 0.0, 1.0, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.AUDIO_MUSIC_VOLUME,
		"Música", 0.8, 0.0, 1.0, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.AUDIO_SFX_VOLUME,
		"Efeitos", 1.0, 0.0, 1.0, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.AUDIO_VOICE_VOLUME,
		"Vozes", 1.0, 0.0, 1.0, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.AUDIO_UI_VOLUME,
		"Interface", 0.8, 0.0, 1.0, 0.05, true))

	# --- Controles ---
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_TOUCH_SENSITIVITY,
		"Sensibilidade (toque)", 1.0, 0.2, 3.0, 0.1))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY,
		"Sensibilidade (mouse)", 1.0, 0.2, 3.0, 0.1))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_GAMEPAD_SENSITIVITY,
		"Sensibilidade (controle)", 1.0, 0.2, 3.0, 0.1))
	specs.append(SettingSpec.create_bool(SettingKeys.CONTROLS_INVERT_Y,
		"Inverter eixo vertical", false))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_GAMEPAD_DEADZONE,
		"Zona morta dos analógicos (controle)", 0.2, 0.05, 0.5, 0.05, true))
	specs.append(SettingSpec.create_bool(SettingKeys.CONTROLS_VIBRATION,
		"Vibração do controle", true))
	specs.append(SettingSpec.create_bool(SettingKeys.CONTROLS_FIRE_AIM,
		"Atirar e mirar junto", false))
	specs.append(SettingSpec.create_bool(SettingKeys.CONTROLS_AUTO_FIRE,
		"Disparo contínuo ao segurar (todas as armas)", true))
	specs.append(SettingSpec.create_option(SettingKeys.CONTROLS_AIM_MODE,
		"Mira", "hold", [
			{"value": "hold", "label": "Segurar o botão"},
			{"value": "toggle", "label": "Alternar (toque liga, toque desliga)"},
		]))
	specs.append(SettingSpec.create_option(SettingKeys.CONTROLS_GAMEPAD_LAYOUT,
		"Layout do controle", "auto", [
			{"value": "auto", "label": "Automático (padrão Android)"},
			{"value": "swapped_triggers", "label": "Gatilhos trocados (LT/RT invertidos)"},
			{"value": "dinput_ps", "label": "DInput estilo PlayStation"},
			{"value": "dinput_triggers_z", "label": "DInput com gatilhos em Z/RZ"},
		]))
	specs.append(SettingSpec.create_option(SettingKeys.CONTROLS_TOUCH_MODE,
		"Controles na tela", "auto", [
			{"value": "auto", "label": "Automático"},
			{"value": "always", "label": "Sempre visíveis"},
			{"value": "never", "label": "Ocultos"},
		]))
	specs.append(SettingSpec.create_bool(SettingKeys.CONTROLS_TOUCH_SHOW_STICK,
		"Exibir analógico virtual", true))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_TOUCH_OPACITY,
		"Opacidade dos botões de toque", 0.85, 0.2, 1.0, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_TOUCH_SCALE,
		"Tamanho dos botões de toque", 1.0, 0.7, 1.4, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_TOUCH_SCALE_MOVE,
		"Tamanho do lado do movimento (toque)", 1.0, 0.8, 1.25, 0.05, true))
	specs.append(SettingSpec.create_float(SettingKeys.CONTROLS_TOUCH_SCALE_COMBAT,
		"Tamanho dos botões de combate (toque)", 1.0, 0.8, 1.25, 0.05, true))
	specs.append(SettingSpec.create_bool(SettingKeys.CONTROLS_TOUCH_LEFT_FIRE,
		"Botão de tiro também à esquerda (toque)", true))

	# --- Câmera ---
	specs.append(SettingSpec.create_option(SettingKeys.CAMERA_PERSPECTIVE,
		"Perspectiva", "first_person", [
			{"value": "first_person", "label": "Primeira pessoa"},
			{"value": "third_person", "label": "Terceira pessoa"},
		]))
	specs.append(SettingSpec.create_float(SettingKeys.CAMERA_FOV,
		"Campo de visão (vertical)", 65.0, 50.0, 90.0, 1.0))

	# --- Interface ---
	specs.append(SettingSpec.create_option(SettingKeys.INTERFACE_ICON_ACCENT,
		"Cor dos ícones dos menus", "red", [
			{"value": "red", "label": "Vermelho"},
			{"value": "cyan", "label": "Ciano"},
			{"value": "green", "label": "Verde"},
			{"value": "purple", "label": "Roxo"},
			{"value": "amber", "label": "Âmbar"},
			{"value": "white", "label": "Branco"},
		]))

	# --- Depuração ---
	specs.append(SettingSpec.create_bool(SettingKeys.DEBUG_PERFORMANCE_OVERLAY,
		"Painel de desempenho (F10)", false))
	specs.append(SettingSpec.create_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS,
		"Diagnóstico de entrada e teste do controle (F9)", false))

	return specs


static func _build_preset_options(graphics_presets: Array[GameDefinition]) -> Array:
	var presets: Array[GraphicsPreset] = []
	for definition: GameDefinition in graphics_presets:
		if definition is GraphicsPreset:
			presets.append(definition as GraphicsPreset)
	presets.sort_custom(func(a: GraphicsPreset, b: GraphicsPreset) -> bool: return a.sort_order < b.sort_order)
	var options: Array = []
	for preset: GraphicsPreset in presets:
		options.append({"value": String(preset.id), "label": preset.display_name})
	options.append({"value": CUSTOM_PRESET, "label": "Personalizado"})
	return options
