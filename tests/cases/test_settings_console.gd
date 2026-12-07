extends TestCase

const SCREEN := preload("res://ui/settings/settings_screen.tscn")
const THEME := preload("res://ui/settings/settings_console_style.gd")


func test_console_uses_oled_black_and_routeable_controller_tabs() -> void:
	var original := InputService.current_scheme
	InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
	var screen := SCREEN.instantiate() as Control
	add_node(screen)
	await wait_frames(4)
	var tabs := screen.get_node("%Tabs") as TabContainer
	var panel := screen.get_node("SafeArea/Panel") as PanelContainer
	var plate := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	check_eq(plate.bg_color, Color.BLACK, "preto OLED real no console")
	check_eq(tabs.get_tab_count(), SettingsSchema.SECTION_ORDER.size() + 1, "todas as seções, inclusive créditos, continuam presentes")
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



func test_menu_icon_palette_defaults_to_red_and_saves_from_selector() -> void:
	var initial := GameSettings.get_string(SettingKeys.INTERFACE_ICON_ACCENT)
	GameSettings.reset_section(&"interface")
	check_eq(MenuPalette.accent(), MenuPalette.RED, "o padrão de menu é vermelho")
	var screen := SCREEN.instantiate() as Control
	add_node(screen)
	await wait_frames(3)
	check(bool(screen.call(&"select_category", &"interface")), "Interface aparece no menu nativo")
	var rows := screen.get("_rows") as Dictionary
	var row := rows.get(SettingKeys.INTERFACE_ICON_ACCENT) as SettingRow
	var selector := row.primary_control() as OptionButton
	var glyph := screen.find_child("SettingsGlyph", true, false) as LobbyIcon
	check_eq(glyph.tint, MenuPalette.RED, "ícone vermelho no cabeçalho")
	selector.select(3)
	selector.item_selected.emit(3)
	await wait_frames(2)
	check_eq(MenuPalette.accent(), MenuPalette.color_for("purple"), "seleção troca a cor da interface")
	check_eq(glyph.tint, MenuPalette.color_for("purple"), "mudança aparece no mesmo menu")
	check_eq(glyph.get_parent().find_child("Title", true, true).get_theme_color(&"font_color"),
		Color.WHITE, "o texto não segue a cor do ícone")
	check(GameSettings.save_now(), "preferência gravada")
	var saved := ConfigFile.new()
	check_eq(saved.load(GameSettings.SETTINGS_PATH), OK, "arquivo de configuração pode ser relido")
	check_eq(saved.get_value("interface", "icon_accent"), "purple", "identificador persistido")
	# Novo serviço simula nova execução, incluindo validação pelo esquema real, sem
	# tocar no singleton atual ou nos controles ocultos que outros testes usam.
	var reload_settings := preload("res://core/settings/game_settings.gd").new() as Node
	reload_settings.call(&"_register_specs", SettingsSchema.build([]))
	reload_settings.call(&"_load_from_disk")
	check_eq(reload_settings.call(&"get_string", SettingKeys.INTERFACE_ICON_ACCENT), "purple",
		"o serviço relê a cor escolhida")
	reload_settings.free()
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, initial)
	GameSettings.save_now()


func test_lobby_menu_and_modal_follow_selected_icon_color() -> void:
	var original := GameSettings.get_string(SettingKeys.INTERFACE_ICON_ACCENT)
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, "red")
	var menu := LobbyMenu.new()
	add_node(menu)
	var modal := LobbyPanel.new().setup(&"color_check", "Título branco", "Descrição", LobbyIcon.INFO)
	add_node(modal)
	await wait_frames(3)
	var resume := menu.find_child("ResumeButton", true, false) as Button
	var resume_icon := resume.get_child(0) as LobbyIcon
	check_eq((menu.get_child(0) as ColorRect).color, Color.BLACK, "menu do lobby tem fundo preto OLED")
	check_eq((modal.get_child(0) as ColorRect).color, Color.BLACK, "modal tem fundo preto OLED")
	check_eq(resume_icon.tint, MenuPalette.RED, "ícone padrão vermelho no lobby")
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, "green")
	await wait_frames(2)
	check_eq(resume_icon.tint, MenuPalette.color_for("green"), "ícone do lobby atualiza sem reabrir")
	var title := modal.find_child("Title", true, false) as Label
	var header := title.get_parent().get_parent()
	var badge := header.get_child(0) as LobbyIcon
	check_eq(badge.tint, MenuPalette.color_for("green"), "ícone do modal reflete a escolha")
	check_eq(resume.get_theme_color(&"font_color"), Color.WHITE, "texto do botão não muda")
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, original)


func test_pause_and_orbital_navigation_keep_black_and_white() -> void:
	var old_color := GameSettings.get_string(SettingKeys.INTERFACE_ICON_ACCENT)
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, "red")
	var pause_scene := load("res://ui/pause/pause_menu.tscn") as PackedScene
	var pause := pause_scene.instantiate() as Control
	add_node(pause)
	var source := TravelPortDefinition.new()
	source.id = &"ui_test_origin"
	source.display_name = "Origem"
	var orbit := NovaNavigationPanel.new()
	orbit.configure(source, [])
	add_node(orbit)
	await wait_frames(3)
	var button := pause.get_node("%SettingsButton") as Button
	check_eq((pause.get_node("Dim") as ColorRect).color, Color.BLACK, "pausa de campo é preto OLED")
	check_eq(button.get_theme_color(&"font_color"), Color.WHITE, "escrita branca na pausa")
	check_eq(button.get_theme_color(&"icon_normal_color"), MenuPalette.RED, "ícone vermelho na pausa")
	check_eq((orbit.get_child(0) as ColorRect).color, Color.BLACK, "navegação usa preto OLED")
	var emblem := orbit.get_child(0).get_child(0).get_child(0).get_child(0).get_child(0) as LobbyIcon
	check_eq(emblem.tint, MenuPalette.RED, "símbolo orbital usa valor escolhido")
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, "cyan")
	await wait_frames(2)
	check_eq(button.get_theme_color(&"icon_normal_color"), MenuPalette.color_for("cyan"), "pausa atualiza ao trocar a cor")
	check_eq(emblem.tint, MenuPalette.color_for("cyan"), "navegação atualiza ao trocar a cor")
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, old_color)
