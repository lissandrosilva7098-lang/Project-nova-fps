extends TestCase

const DOSSIER := preload("res://ui/lobby/lobby_activities.gd")


func test_lobby_activities_grouping_and_controls() -> void:
	var active := LobbyPanels.build(LobbyPanels.ACTIVITIES, tree)
	add_node(active)
	await wait_frames(3)
	var campaign := active.find_child("Tab_campaign", true, false) as Button
	var assaults := active.find_child("Tab_assaults", true, false) as Button
	var patrols := active.find_child("Tab_patrols", true, false) as Button
	var training := active.find_child("Tab_training", true, false) as Button
	var story := active.find_child("Cards_campaign", true, false) as GridContainer
	var raids := active.find_child("Cards_assaults", true, false) as GridContainer
	var routes := active.find_child("Cards_patrols", true, false) as GridContainer
	check(campaign != null and campaign.button_pressed and story.visible, "Campanha abre por padrão")
	check(campaign.find_valid_focus_neighbor(SIDE_RIGHT) == assaults,
		"controle e teclado navegam da Campanha para Assaltos pela direita")
	check(assaults.custom_minimum_size.y >= 44.0, "categoria tem alvo de toque adequado")
	check(story.has_node(^"Card_earth_campaign_broken_signal"), "Sinal Partido é Campanha")
	check(story.has_node(^"Card_collector_calibration"), "Poço permanece na sequência de Campanha")
	check(active.find_child("Start_earth_campaign_broken_signal", true, false) == null,
		"missão física não finge começar automaticamente com uma viagem")
	check(active.find_child("Card_earth_cache_signal", true, false) == null, "achado oculto não aparece como missão")
	if DataRegistry.has_definition(MissionDefinition.CATEGORY, &"quarantine_archive"):
		check(story.has_node(^"Card_quarantine_archive"), "Arquivo de Quarentena entra na Campanha pelo registro")
		check(story.find_child("Start_quarantine_archive", true, false) is Button, "Arquivo tem acesso direto quando publicado")
	assaults.grab_focus()
	assaults.pressed.emit()
	await wait_frames(2)
	check(raids.visible and not story.visible and assaults.has_focus(), "assaltos mudam a grade sem perder o foco")
	check(raids.find_child("Start_assault_zenith_core", true, false) is Button, "Assalto Zênite continua lançável")
	patrols.pressed.emit()
	check(routes.visible and not raids.visible and routes.has_node(^"Card_earth_patrol_clear"), "patrulhas em grupo próprio")
	training.pressed.emit()
	check((active.find_child("Start_training", true, false) as Button).is_visible_in_tree(), "treino continua acessível")
	var frame := active.find_child("Frame", true, false) as PanelContainer
	var tabs := active.find_child("ActivityTabs", true, false) as HBoxContainer
	check(frame != null and frame.get_parent() is SafeAreaContainer, "Atividades preenche a área segura; sem janela central")
	check(frame != null and frame.get_theme_stylebox(&"panel") is StyleBoxEmpty,
		"a foto não é coberta por um painel opaco")
	check(tabs != null and tabs.get_parent() == frame.get_child(0), "abas permanecem fixas acima da rolagem")
	var backdrop := active.get_node_or_null(^"ActivitiesBackdrop") as TextureRect
	check(backdrop != null and backdrop.texture != null, "Atividades carrega o fundo Entre Mundos")
	if backdrop:
		check(backdrop.texture != null and backdrop.texture.resource_path.ends_with("/entre_mundos.webp"), "carrega a arte de Atividades e não a vista da Estação")
		check_eq(backdrop.mouse_filter, Control.MOUSE_FILTER_IGNORE, "o panorama não intercepta toque")
	var seen := {}
	for group: String in ["campaign", "assaults", "patrols", "training"]:
		var grid := active.find_child("Cards_" + group, true, false) as GridContainer
		for entry: Node in grid.get_children():
			var still := entry.find_child("LocationStill", true, false) as TextureRect
			check(still != null and still.texture != null, "%s tem imagem da localização" % entry.name)
			if still != null and still.texture != null:
				check_eq(still.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s não intercepta toque" % entry.name)
				seen[still.texture.resource_path] = true
	check(seen.size() >= 20, "o catálogo não repete a mesma vista para todos os locais")
	var broken := story.get_node(^"Card_earth_campaign_broken_signal").find_child("LocationStill", true, false) as TextureRect
	var flood := story.get_node(^"Card_earth_cobalto_echo").find_child("LocationStill", true, false) as TextureRect
	if broken and flood and broken.texture and flood.texture:
		check(broken.texture != flood.texture, "missões no mesmo mapa mostram locais diferentes")
	var previous := GameSettings.get_string(SettingKeys.INTERFACE_ICON_ACCENT)
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, "purple")
	var tab_style := training.get_theme_stylebox(&"focus") as StyleBoxFlat
	check_eq(tab_style.border_color, MenuPalette.color_for("purple"), "cor do ícone/foco atualiza ao alterar a opção")
	GameSettings.set_value(SettingKeys.INTERFACE_ICON_ACCENT, previous)


func test_lobby_activities_dispatches_only_real_scenes() -> void:
	var panel := LobbyPanel.new().setup(LobbyPanels.ACTIVITIES, "Atividades", "Operações", LobbyIcon.ACTIVITIES)
	var activity := DOSSIER.new()
	panel.add_custom(activity)
	var requests: Array[StringName] = []
	activity.setup(panel, PlayerData, func(id: StringName) -> void: requests.append(id), LobbyPanels.TRAINING_SCENE_ID)
	add_node(panel)
	await wait_frames(2)
	var tab := panel.find_child("Tab_assaults", true, false) as Button
	tab.pressed.emit()
	var start := panel.find_child("Start_assault_zenith_core", true, false) as Button
	start.pressed.emit()
	check_eq(requests, [&"assault_zenith_core"], "o botão do Assalto envia o id de cena registrado ao fluxo real")
	(panel.find_child("Tab_training", true, false) as Button).pressed.emit()
	(panel.find_child("Start_training", true, false) as Button).pressed.emit()
	check_eq(requests.back(), LobbyPanels.TRAINING_SCENE_ID, "o botão do Treino usa o fluxo de cena existente")
	if DataRegistry.has_definition(MissionDefinition.CATEGORY, &"quarantine_archive"):
		(panel.find_child("Tab_campaign", true, false) as Button).pressed.emit()
		(panel.find_child("Start_quarantine_archive", true, false) as Button).pressed.emit()
		check_eq(requests.back(), &"quarantine_archive", "o Arquivo aciona a cena real de Campanha")
