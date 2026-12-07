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
	var broken_start := active.find_child("Start_earth_campaign_broken_signal", true, false) as Button
	check(broken_start != null, "Sinal Partido pode ser selecionada direto pelo cartão")
	check_eq(campaign.find_valid_focus_neighbor(SIDE_BOTTOM), broken_start, "aba Campanha leva o D-pad ao cartão em vez de Fechar")
	if broken_start != null:
		check_eq(broken_start.find_valid_focus_neighbor(SIDE_TOP), campaign, "para cima no primeiro cartão retorna à aba de Campanha")
		campaign.grab_focus()
		await _tap_pad(JOY_BUTTON_DPAD_DOWN)
		check(broken_start.has_focus(), "pressionar para baixo no controle real foca o cartão")
		var still := broken_start.get_parent().find_child("LocationStill", true, false) as TextureRect
		check(broken_start.get_global_rect().has_point(still.get_global_rect().get_center()), "a foto faz parte do alvo de toque")
		check_eq(broken_start.mouse_filter, Control.MOUSE_FILTER_PASS, "o botão passa gestos de rolagem")
		check_eq((broken_start.get_parent() as Control).mouse_filter, Control.MOUSE_FILTER_PASS,
			"o cartão não interrompe o arrasto antes da área rolável")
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


func test_lobby_activities_dispatches_only_confirmed_real_scenes() -> void:
	var panel := LobbyPanel.new().setup(LobbyPanels.ACTIVITIES, "Atividades", "Operações", LobbyIcon.ACTIVITIES)
	var activity := DOSSIER.new()
	panel.add_custom(activity)
	var requests: Array = []
	activity.setup(panel, PlayerData, func(id: StringName, mission: StringName) -> void:
		requests.append([id, mission]), LobbyPanels.TRAINING_SCENE_ID)
	add_node(panel)
	await wait_frames(2)
	var confirm := panel.find_child("ConfirmActivity", true, false) as Button
	var cancel := panel.find_child("CancelActivity", true, false) as Button
	var tab := panel.find_child("Tab_assaults", true, false) as Button
	tab.pressed.emit()
	var start := panel.find_child("Start_assault_zenith_core", true, false) as Button
	start.grab_focus()
	await _tap_pad(JOY_BUTTON_A)
	check(confirm.is_visible_in_tree() and confirm.has_focus(), "cartão abre e foca Começar")
	if not confirm.is_visible_in_tree():
		return
	check(requests.is_empty(), "selecionar o cartão ainda não troca de cena")
	check_eq(confirm.find_valid_focus_neighbor(SIDE_LEFT), cancel, "controle volta de Começar a Cancelar")
	await _tap_pad(JOY_BUTTON_B)
	check(requests.is_empty() and start.has_focus(), "B cancela sem iniciar e volta ao cartão")
	start.pressed.emit()
	confirm.pressed.emit()
	check_eq(requests, [[&"assault_zenith_core", &"assault_zenith_core"]], "Assalto confirmado envia mapa e missão")
	(panel.find_child("Tab_training", true, false) as Button).pressed.emit()
	(panel.find_child("Start_training", true, false) as Button).pressed.emit()
	confirm.pressed.emit()
	check_eq(requests.back(), [LobbyPanels.TRAINING_SCENE_ID, &""], "Treino envia a cena sem missão")
	(panel.find_child("Tab_campaign", true, false) as Button).pressed.emit()
	(panel.find_child("Start_earth_campaign_broken_signal", true, false) as Button).pressed.emit()
	confirm.pressed.emit()
	check_eq(requests.back(), [&"earth_frontier", &"earth_campaign_broken_signal"], "Sinal Partido mantém o id da atividade ao entrar na Terra")
	(panel.find_child("Start_collector_calibration", true, false) as Button).pressed.emit()
	check(confirm.disabled, "não pula o pré-requisito do Coletor")
	cancel.pressed.emit()
	if DataRegistry.has_definition(MissionDefinition.CATEGORY, &"quarantine_archive"):
		(panel.find_child("Start_quarantine_archive", true, false) as Button).pressed.emit()
		confirm.pressed.emit()
		check_eq(requests.back(), [&"quarantine_archive", &"quarantine_archive"], "o Arquivo aciona a cena real de Campanha")


func test_lobby_activities_travel_earth_starts_at_selected_insertion() -> void:
	var mission_id := &"earth_patrol_recover"
	LobbyPanels.start_activity(ActivityLaunch.EARTH, mission_id)
	var reached := await wait_until(func() -> bool:
		return not SceneManager.is_changing_scene() and SceneManager.get_current_scene_id() == ActivityLaunch.EARTH, 3600)
	check(reached, "confirmação chega ao mundo configurado")
	if not reached:
		return
	var earth := tree.current_scene as WorldRoot
	check(earth != null, "Terra fornece personagem jogável")
	if earth != null:
		var director := earth.get_node_or_null(^"EarthActivities") as EarthActivityDirector
		check(director != null and director.mission_runner.is_running(), "atividade já está em execução sem tocar no terminal")
		if director != null and director.mission_runner != null:
			check_eq(director.mission_runner.mission_id, mission_id, "na Terra, outras atividades não começam juntas")
		var terminal := earth.call(&"get_anchor", &"recover") as Marker3D
		check(earth.player.global_position.distance_to(terminal.global_position) < 8.0,
			"jogador chega no setor da missão, não no pouso genérico")
	SceneManager.change_scene(SceneIds.TITLE)
	await wait_until(func() -> bool: return not SceneManager.is_changing_scene(), 360)


func test_lobby_activities_travel_aurora_starts_reactor_sequence() -> void:
	LobbyPanels.start_activity(ActivityLaunch.AURORA, ActivityLaunch.REACTOR_RECOVERY)
	var reached := await wait_until(func() -> bool:
		return not SceneManager.is_changing_scene() and SceneManager.get_current_scene_id() == ActivityLaunch.AURORA, 420)
	check(reached, "Pulso de Reserva chega à instalação real")
	if not reached:
		return
	var station := tree.current_scene as WorldRoot
	check(station != null, "Aurora dá controle do personagem")
	if station != null:
		var objectives := station.get_node_or_null(^"SectorObjectives")
		check(objectives != null and bool(objectives.call(&"is_reactor_powered")),
			"chegada ativa o mesmo reator do terminal, com o primeiro objetivo já processado")
		var console := station.call(&"get_anchor", &"ReactorConsole") as Marker3D
		check(station.player.global_position.distance_to(console.global_position) < 5.0,
			"jogador entra perto do reator, não na eclusa distante")
	SceneManager.change_scene(SceneIds.TITLE)
	await wait_until(func() -> bool: return not SceneManager.is_changing_scene(), 360)


func _tap_pad(button: JoyButton) -> void:
	# A tela inicial aceita qualquer tecla antes da GUI. A tela real de
	# Atividades nunca é aberta em cima dela, mas outra suite pode deixá-la ativa.
	var title := tree.current_scene if SceneManager.get_current_scene_id() == SceneIds.TITLE else null
	var title_had_input: bool = title != null and title.is_processing_input()
	if title_had_input:
		title.set_process_input(false)
	var down := InputEventJoypadButton.new()
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await wait_frames(2)
	var up := down.duplicate() as InputEventJoypadButton
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await wait_frames(2)
	if title_had_input and is_instance_valid(title):
		title.set_process_input(true)
