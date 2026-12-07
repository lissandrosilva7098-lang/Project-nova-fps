extends TestCase

const SCREEN := preload("res://ui/settings/settings_screen.tscn")
const THEME := preload("res://ui/settings/settings_console_style.gd")


func test_console_uses_graphite_and_routeable_controller_tabs() -> void:
	var original := InputService.current_scheme
	InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
	var screen := SCREEN.instantiate() as Control
	add_node(screen)
	await wait_frames(4)
	var tabs := screen.get_node("%Tabs") as TabContainer
	var panel := screen.get_node("SafeArea/Panel") as PanelContainer
	var plate := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	check_eq(plate.bg_color, THEME.BACK, "acabamento grafite local do console")
	check_eq(tabs.get_tab_count(), 6, "todas as seções, inclusive créditos, continuam presentes")
	check_eq(tree.root.gui_get_focus_owner(), tabs.get_tab_bar(), "controle entra pelas abas")
	var right := InputEventAction.new()
	right.action = &"ui_right"
	right.pressed = true
	tree.root.push_input(right)
	await wait_frames(2)
	check_eq(tabs.current_tab, 1, "direcional troca de aba focada")
	check_eq((screen.get_node("%SectionNote") as Label).text, "Volumes e mixagem", "status acompanha a aba")
	var down := InputEventAction.new()
	down.action = &"ui_down"
	down.pressed = true
	tree.root.push_input(down)
	await wait_frames(2)
	check(tree.root.gui_get_focus_owner() is HSlider, "direcional desce para o primeiro ajuste de áudio")
	check(bool(screen.call(&"select_category", &"camera")), "aba de câmera segue acessível")
	var rows := screen.get("_rows") as Dictionary
	var perspective := (rows.get(SettingKeys.CAMERA_PERSPECTIVE) as SettingRow).get("_option_button") as OptionButton
	check_eq(perspective.get_item_text(1), "Terceira pessoa", "terceira pessoa existe no seletor real")
	check(bool(screen.call(&"select_category", &"credits")), "aba de licenças segue acessível")
	check((screen.get_node("%ResetButton") as Button).disabled, "créditos não oferecem reset")
	InputService.call(&"_set_scheme", original)


func test_console_does_not_clip_setting_controls_on_mobile_viewport() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	add_node(viewport)
	var screen := SCREEN.instantiate() as Control
	viewport.add_child(screen)
	await wait_frames(4)
	var rows := screen.get("_rows") as Dictionary
	var option := rows.get(SettingKeys.GRAPHICS_PRESET) as SettingRow
	var dropdown := option.get("_option_button") as OptionButton
	var trigger := (rows.get(SettingKeys.GRAPHICS_ULTRA_TEXTURES) as SettingRow).get("_toggle") as CheckButton
	check(dropdown.get_global_rect().end.x <= screen.get_global_rect().end.x - 15.0,
		"seletor respeita as margens em tela compacta")
	check(trigger.size.y >= 44.0, "alvo de toque mantém altura legível")
	var original := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	trigger.button_pressed = not original
	check_eq(GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES), not original, "chave ainda altera o serviço")
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, original)
