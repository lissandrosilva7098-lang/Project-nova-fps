extends TestCase
const PASS := preload("res://core/rendering/snapdragon_gsr_pass.gd")

func test_sgsr_is_a_real_graphics_option_and_retains_render_scale() -> void:
	var settings := tree.root.get_node("GameSettings")
	var before: String = settings.get_string(SettingKeys.GRAPHICS_UPSCALER)
	var old_scale: float = settings.get_float(SettingKeys.GRAPHICS_RENDER_SCALE)
	var original_disabled := tree.root.disable_3d
	settings.set_value(SettingKeys.GRAPHICS_RENDER_SCALE, 0.75)
	settings.set_value(SettingKeys.GRAPHICS_UPSCALER, "sgsr1")
	await wait_frames(2)
	check_eq(settings.get_string(SettingKeys.GRAPHICS_UPSCALER), "sgsr1", "opção pública no esquema de gráficos")
	check_eq(settings.get_float(SettingKeys.GRAPHICS_RENDER_SCALE), 0.75, "escolher o filtro não altera a escala")
	check(tree.root.find_child("GSRSource",true,false) == null, "headless não aloja textura/câmera de produção")
	check_eq(tree.root.disable_3d, original_disabled, "sem efeito colateral quando falta câmera ou GPU")
	settings.set_value(SettingKeys.GRAPHICS_UPSCALER, before)
	settings.set_value(SettingKeys.GRAPHICS_RENDER_SCALE, old_scale)

func test_sgsr_input_matches_actual_fractional_window_size() -> void:
	check_eq(PASS.target_size(Vector2i(1600, 900), 0.65), Vector2i(1040, 585), "fonte menor em relação à saída")
	check_eq(PASS.target_size(Vector2i(2688, 1216), 0.80), Vector2i(2150, 973), "janela Android larga")
	check_eq(PASS.target_size(Vector2i(0, 0), 0.50), Vector2i(2, 2), "não aloca alvo degenerado")
