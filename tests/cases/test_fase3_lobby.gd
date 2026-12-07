extends TestCase
## Fase 3 (L1): ENTRAR -> lobby 3D "Estação Limiar" direto, sem o menu intermediário.
##
## Cobre: definição e cena do lobby; primeira inicialização (sem save -> cria slot);
## save existente (carrega, não sobrescreve, mantém os dados); save ilegível
## (preservado, sem slot ativo); a cena carrega pelo SceneManager sem erros do
## motor; protagonista em 3ª pessoa sem combate; NPCs orientados a dados com
## marcadores e interação; menu do lobby (Configurações abrem e fecham, Novo jogo
## com confirmação dupla); painéis com dados reais do PlayerData; "voltar" do
## Android no lobby abre/fecha o menu e não fecha o jogo; falha de carga do lobby
## volta à tela de entrada com aviso. Os arquivos do save de quem roda os testes
## são guardados e devolvidos intactos.

const LOAD_TIMEOUT_FRAMES := 1200
## Cena do menu intermediário removido (montada por partes: o validador estático
## reprova caminhos inexistentes, e aqui a ausência é justamente o que se confere).
const REMOVED_MENU_SCENE := "res:/" + "/ui/main_menu/main_menu.tscn"
const HUB_SCENE := "res://world/hub/hub_orion.tscn"
const HUB_TEXTURES := "res://assets/textures/hub"
## Orçamento mobile do lobby (medido em 2026-11-27; ver docs/ESPECIFICACOES/hub.md).
const MAX_OMNI_LIGHTS := 4
const MAX_MESH_OBJECTS := 110
## O acabamento botânico e estrutural fica limitado a 175k (medido: ~170k).
const MAX_TRIANGLES := 175000
const MAX_TEXTURE_SIDE := 1024
const MAX_PARTICLES_PER_EMITTER := 120
const BACK_DEBOUNCE_SECONDS := 0.3

var _saved: Dictionary = {}
var _original_scheme: int = -1


func _begin() -> void:
	if _saved.is_empty():
		_saved = LobbyTestSupport.backup()
	if _original_scheme < 0:
		_original_scheme = InputService.current_scheme


func _end() -> void:
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(2)
	LobbyTestSupport.restore(_saved)
	if _original_scheme >= 0:
		InputService.call(&"_set_scheme", _original_scheme)


## Carrega o lobby pelo SceneManager (como o ENTRAR) e espera o jogador.
func _enter_lobby(skip_arrival: bool = true) -> HubWorld:
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": skip_arrival})
	var arrived := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, LOAD_TIMEOUT_FRAMES)
	check(arrived, "o lobby carrega pelo SceneManager e o jogo fica em GAMEPLAY")
	var hub := tree.current_scene as HubWorld
	if hub != null:
		await wait_until(func() -> bool: return hub.has_arrived(), 120)
	return hub


func _hud() -> LobbyHud:
	return tree.get_first_node_in_group(LobbyHud.GROUP) as LobbyHud


func _back() -> void:
	# O GameManager ignora "voltar" repetido em menos de 250 ms (gesto + botão B).
	await tree.create_timer(BACK_DEBOUNCE_SECONDS).timeout
	GameManager.request_back()
	await wait_frames(3)


func test_lobby_definition_and_scene_are_registered() -> void:
	var definition := DataRegistry.get_definition(SceneDefinition.CATEGORY, SceneIds.LOBBY) as SceneDefinition
	check(definition != null, "a cena do lobby (hub_orion) está registrada")
	if definition != null:
		check_eq(definition.kind, SceneDefinition.Kind.WORLD, "o lobby é um mundo (local salvo do jogador)")
		check(ResourceLoader.exists(definition.scene_path), "a cena do lobby existe")
		check(definition.validate().is_empty(), "a definição do lobby é válida")
	check_eq(SceneIds.LOBBY, &"hub_orion", "o id segue o contrato da Fase 3")
	check(not DataRegistry.has_definition(SceneDefinition.CATEGORY, &"main_menu"), "o menu intermediário não está registrado")
	check(not ResourceLoader.exists(REMOVED_MENU_SCENE), "a cena do menu intermediário foi removida")
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, SceneIds.ASSAULT) as MissionDefinition
	check(mission != null and mission.return_scene_id == SceneIds.LOBBY, "o assalto volta para o lobby")
	for npc_id: StringName in [&"strategist_iara", &"quartermaster_brann", &"archivist_oren"]:
		var npc := DataRegistry.get_definition(NpcDefinition.CATEGORY, npc_id) as NpcDefinition
		check(npc != null and npc.validate().is_empty(), "NPC '%s' definido e válido" % npc_id)
	var strategist := DataRegistry.get_definition(NpcDefinition.CATEGORY, &"strategist_iara") as NpcDefinition
	check(strategist != null and strategist.panel_id == LobbyPanels.ACTIVITIES, "a Estrategista abre as Atividades")
	var quartermaster := DataRegistry.get_definition(NpcDefinition.CATEGORY, &"quartermaster_brann") as NpcDefinition
	check(quartermaster != null and quartermaster.panel_id == LobbyPanels.WEAPON_VENDOR, "o Intendente abre o Vendedor de Armas")


func test_first_run_without_save_creates_slot() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	check(not GameManager.has_saved_game(), "começa sem save")
	var entry := GameManager.prepare_lobby_save()
	check_eq(entry, GameManager.LobbyEntry.FIRST_RUN, "sem save, a entrada é a primeira inicialização")
	check(GameManager.has_saved_game(), "a primeira inicialização cria o save")
	check_eq(SaveManager.get_active_slot(), GameManager.ACTIVE_SLOT, "o slot criado fica ativo")
	check_eq(PlayerData.get_level(), 1, "o jogo novo começa no nível 1")
	check(not PlayerData.get_weapon_loadout().is_empty(), "o jogo novo tem o loadout inicial")
	await _end()


func test_existing_save_is_loaded_and_not_overwritten() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	check(SaveManager.create_new_slot(GameManager.ACTIVE_SLOT), "prepara um save")
	PlayerData.grant_xp(700)
	PlayerData.grant_item(PlayerDataService.SALVAGE_ITEM_ID, 37)
	GameManager.profile.profile_name = "Piloto de Teste"
	check(SaveManager.save_active_slot(), "grava o save preparado")
	var level := PlayerData.get_level()
	var bytes := FileAccess.get_file_as_bytes(SaveManager.get_slot_path(GameManager.ACTIVE_SLOT))
	# Simula o jogo recém-aberto: nada em memória, só o arquivo.
	LobbyTestSupport.deactivate_slot()
	PlayerData.reset_to_new_game()
	GameManager.profile.reset_to_defaults()
	var entry := GameManager.prepare_lobby_save()
	check_eq(entry, GameManager.LobbyEntry.CONTINUED, "com save, a entrada continua o jogo")
	check(FileAccess.get_file_as_bytes(SaveManager.get_slot_path(GameManager.ACTIVE_SLOT)) == bytes, "carregar não reescreve o arquivo")
	check_eq(PlayerData.get_level(), level, "o nível salvo volta")
	check_eq(PlayerData.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID), 37, "os fragmentos salvos voltam")
	check_eq(GameManager.profile.profile_name, "Piloto de Teste", "o nome do perfil volta")
	# Entrar no lobby salva o progresso: os dados continuam os mesmos.
	var hub := await _enter_lobby()
	check(hub != null, "o lobby abre com o save carregado")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "o save continua legível depois do lobby")
	check_eq(PlayerData.get_level(), level, "o lobby não zerou o nível")
	check_eq(PlayerData.inventory.get_amount(PlayerDataService.SALVAGE_ITEM_ID), 37, "o lobby não zerou o inventário")
	var hud := _hud()
	if hud != null:
		check(hud.get_profile_text().contains("Piloto de Teste") and hud.get_profile_text().contains("Nível %d" % level),
			"o perfil do HUD mostra nome e nível do PlayerData (%s)" % hud.get_profile_text())
		check_eq(hud.get_currency_text(), "37", "as moedas do HUD vêm do PlayerData")
	await _end()


func test_unreadable_save_is_preserved() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	var path := SaveManager.get_slot_path(GameManager.ACTIVE_SLOT)
	var junk := "não é um save".to_utf8_buffer()
	for target: String in [path, path + SaveFileIO.BACKUP_SUFFIX]:
		var file := FileAccess.open(target, FileAccess.WRITE)
		file.store_buffer(junk)
		file.close()
	# Os erros registrados aqui são esperados (o save está ilegível de propósito):
	# silenciados só durante a chamada, para o runner não contá-los como falha do motor.
	var previous_level: Log.Level = Log._min_level
	Log.set_min_level((Log.Level.ERROR + 1) as Log.Level)
	var entry := GameManager.prepare_lobby_save()
	Log.set_min_level(previous_level)
	check_eq(entry, GameManager.LobbyEntry.SAVE_UNREADABLE, "save ilegível é reconhecido")
	check(FileAccess.get_file_as_bytes(path) == junk, "o save ilegível fica intacto (não é sobrescrito)")
	check_eq(SaveManager.get_active_slot(), -1, "sem slot ativo: nada será gravado por cima")
	check(not GameManager.save_progress(), "salvar o progresso não grava sobre o save ilegível")
	check(FileAccess.get_file_as_bytes(path) == junk, "o arquivo continua intacto depois de tentar salvar")
	await _end()


func test_lobby_scene_player_npcs_and_markers() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var hub := await _enter_lobby()
	if hub == null:
		await _end()
		return
	var player := hub.player
	check(player != null, "o protagonista surge no lobby")
	if player != null:
		var previous_perspective := GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
		GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
		check(not player.is_combat_enabled(), "o combate fica desligado no lobby")
		var rig := player.get_camera_rig()
		check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "o lobby também usa primeira pessoa")
		GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "third_person")
		await wait_physics_frames(50)
		check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "a Estação Limiar também permite jogar em terceira pessoa")
		check(player.is_body_visible(), "personagem aparece em terceira pessoa na praça")
		GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, previous_perspective)
		check(player.get_body_animator() != null, "o corpo do protagonista é o do jogo (animado)")
		# L2: parado no hub, a pose de repouso é a do lobby (`idle_lobby` do GLB v3).
		var visual := player.get_node(^"%BodyMesh") as CharacterVisual
		check_eq(player.get_body_animator().get_rest_animation(), &"idle_lobby", "o repouso no hub é idle_lobby")
		await wait_physics_frames(6)
		check_eq(visual.get_current_animation(), &"idle_lobby", "parado no hub toca idle_lobby")
		# Disparo desligado: apertar o gatilho não gasta munição.
		var ammo := player.get_weapon().magazine
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(10)
		Input.action_release(InputActions.FIRE)
		check_eq(player.get_weapon().magazine, ammo, "o gatilho não dispara no lobby")
		# Andar funciona.
		var start := player.global_position
		Input.action_press(InputActions.MOVE_FORWARD)
		await wait_physics_frames(30)
		Input.action_release(InputActions.MOVE_FORWARD)
		check(player.global_position.distance_to(start) > 1.0, "o protagonista anda pela praça")
	var npcs := hub.get_npcs()
	check(npcs.size() >= 2, "o lobby tem NPCs (%d)" % npcs.size())
	for npc: HubNpc in npcs:
		check(npc.get_definition() != null, "NPC '%s' tem definição" % npc.npc_id)
		check(npc.get_model() != null, "NPC '%s' tem modelo" % npc.npc_id)
		check_eq(npc.kind, Interactable.KIND_NPC, "NPC '%s' é interativo do tipo npc" % npc.npc_id)
		check(npc.is_in_group(HubMarker.GROUP), "NPC '%s' tem marcador" % npc.npc_id)
	var hud := _hud()
	check(hud != null, "a interface do lobby está na cena")
	if hud != null and player != null:
		player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 9.0)))
		await wait_frames(4)
		var labels := hud.get_markers().get_visible_entries().map(func(e: Dictionary) -> String: return str(e["label"]))
		check(labels.has("Estrategista Iara Vex"), "o marcador da Estrategista aparece (%s)" % [labels])
		for entry: Dictionary in hud.get_markers().get_visible_entries():
			check(float(entry["distance"]) > 0.0 and not str(entry["role"]).is_empty() or entry["label"] != "Estrategista Iara Vex",
				"marcador com função e distância")
		check(hud.get_mission_text().contains("Assalto"), "a missão principal aparece no HUD (%s)" % hud.get_mission_text())
	await _end()


func test_npc_interaction_opens_activities_and_back_closes() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var hub := await _enter_lobby()
	var hud := _hud()
	if hub == null or hud == null:
		await _end()
		return
	var npc := hub.find_npc(&"strategist_iara")
	check(npc != null, "a Estrategista está no lobby")
	if npc == null:
		await _end()
		return
	# Jogador de frente para ela, perto: a interação real (ação `interact`) a aciona.
	var spot := npc.global_position + Vector3(0, 0, 2.0)
	hub.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.1, spot.z)))
	await wait_physics_frames(4)
	hub.player.get_interaction().refresh()
	check(hub.player.get_interaction().get_focused() == npc, "a Estrategista entra em foco")
	check(hud.get_prompt_text().contains("Estrategista"), "o aviso de interação mostra o NPC (%s)" % hud.get_prompt_text())
	var press := InputEventAction.new()
	press.action = InputActions.INTERACT
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await wait_frames(3)
	var release := InputEventAction.new()
	release.action = InputActions.INTERACT
	Input.parse_input_event(release)
	check_eq(hud.get_open_panel_id(), LobbyPanels.ACTIVITIES, "interagir com a Estrategista abre as Atividades")
	check_eq(GameManager.state, GameState.Id.PAUSED, "painel aberto pausa o jogo")
	var panel := hud.get_open_panel() as LobbyPanel
	if panel != null:
		check(panel.find_child("Start_assault_zenith_core", true, false) is Button, "as Atividades oferecem o Assalto")
		check(panel.find_child("Greeting", true, false) is Label, "a fala da Estrategista abre o painel")
	await _back()
	check(hud.get_open_panel() == null, "voltar fecha o painel")
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "fechar o painel aberto pelo NPC volta a andar")
	await _end()


func test_panels_show_real_player_data() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var hub := await _enter_lobby()
	var hud := _hud()
	if hub == null or hud == null:
		await _end()
		return
	for id: StringName in LobbyPanels.BAR_ORDER:
		if id == LobbyPanels.MAP:
			check(hud.get_bar_button(id) == null, "Mapa não fica na barra de gameplay")
		else:
			check(hud.get_bar_button(id) != null, "a barra de gameplay tem %s" % LobbyPanels.title_of(id))
	check(hud.get_bar_button(LobbyPanels.ACTIVITIES) != null, "o botão ATIVIDADES existe")
	var kinetic := PlayerData.loadout.get_equipped(LoadoutSlots.KINETIC)
	var kinetic_name := PlayerData.catalog.get_item(kinetic).display_name
	var expectations := {
		LobbyPanels.CHARACTER: "Nível",
		LobbyPanels.ARSENAL: kinetic_name,
		LobbyPanels.INVENTORY: PlayerData.catalog.get_item(PlayerData.inventory.get_item_ids()[0]).display_name,
		LobbyPanels.ABILITIES: EquipmentStats.get_display_name(EquipmentStats.FOCUS),
		LobbyPanels.ACTIVITIES: "Assalto",
		LobbyPanels.INFO: "APARELHO",
	}
	for id: StringName in [LobbyPanels.CHARACTER, LobbyPanels.ARSENAL, LobbyPanels.INVENTORY, LobbyPanels.ABILITIES,
			LobbyPanels.MAP, LobbyPanels.ACTIVITIES, LobbyPanels.INFO]:
		# Pela barra (toque/clique) quando há botão; os outros pela API.
		var button := hud.get_bar_button(id)
		if button != null:
			button.pressed.emit()
		else:
			hud.open_panel(id)
		await wait_frames(3)
		check_eq(hud.get_open_panel_id(), id, "o painel %s abre" % LobbyPanels.title_of(id))
		var panel := hud.get_open_panel() as LobbyPanel
		if panel == null:
			continue
		check(panel.get_content().get_child_count() > 0, "o painel %s tem conteúdo" % LobbyPanels.title_of(id))
		if expectations.has(id):
			var text := _collect_text(panel)
			check(text.contains(str(expectations[id])), "o painel %s mostra dado real (%s)" % [LobbyPanels.title_of(id), expectations[id]])
		if id == LobbyPanels.MAP:
			var view := panel.find_child("MapView", true, false) as LobbyMapView
			check(view != null and view.get_marker_count() >= 3, "o mapa mostra os marcadores da cena")
		if id == LobbyPanels.INVENTORY:
			check(_collect_text(panel).contains("x1"), "o inventário lista as quantidades")
		hud.close_panel()
		await wait_frames(2)
		check(hud.get_open_panel() == null, "o painel %s fecha" % LobbyPanels.title_of(id))
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "depois dos painéis o jogador volta a andar")
	# Ponto de extensão: um painel registrado (cena salva, como os painéis
	# completos serão entregues) substitui o mínimo. Uma cena montada com
	# PackedScene.pack() em tempo de execução deixava um StyleBox do tema do
	# projeto preso na saída do motor; por isso o teste usa uma cena .tscn.
	var custom := load("res://tests/fixtures/lobby_custom_panel.tscn") as PackedScene
	check(custom != null, "a cena do painel registrado carrega")
	hud.register_panel(LobbyPanels.INVENTORY, custom)
	hud.open_panel(LobbyPanels.INVENTORY)
	await wait_frames(3)
	check(hud.get_open_panel() != null and hud.get_open_panel().name == "CustomInventory", "register_panel troca o painel do id")
	check(hud.get_open_panel() != null and _collect_text(hud.get_open_panel()).contains("painel registrado"), "o painel registrado mostra o próprio conteúdo")
	hud.close_panel()
	hud.register_panel(LobbyPanels.INVENTORY, null)
	await wait_frames(2)
	await _end()


func test_menu_settings_open_and_close_and_android_back() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var hub := await _enter_lobby()
	var hud := _hud()
	if hub == null or hud == null:
		await _end()
		return
	InputService.call(&"_set_scheme", InputService.Scheme.GAMEPAD)
	# "Voltar" do Android andando no lobby: abre o menu do lobby (não fecha o jogo).
	await tree.create_timer(BACK_DEBOUNCE_SECONDS).timeout
	GameManager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_frames(3)
	check_eq(GameManager.state, GameState.Id.PAUSED, "voltar no lobby pausa")
	check(hud.is_menu_open(), "voltar no lobby abre o menu do lobby")
	check(tree.root.gui_get_focus_owner() == hud.get_menu().get_button(&"ResumeButton"), "com controle, Continuar recebe o foco")
	# Configurações abrem dentro do menu e fecham com "voltar".
	hud.get_menu().get_button(&"SettingsButton").pressed.emit()
	await wait_frames(3)
	check(hud.get_menu().is_settings_open(), "Configurações abrem no lobby")
	var settings := hud.get_menu().get_settings_screen()
	check(settings != null and settings.find_child("Tabs", true, false) is TabContainer, "é a tela de configurações do jogo")
	await _back()
	check(not hud.get_menu().is_settings_open(), "voltar fecha as Configurações")
	check(hud.is_menu_open(), "o menu continua aberto depois das Configurações")
	# Voltar com o menu aberto: fecha o menu e o jogador volta a andar.
	await _back()
	check(not hud.is_menu_open(), "voltar fecha o menu do lobby")
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "o jogo volta a GAMEPLAY")
	check(tree.current_scene == hub, "o jogo não saiu do lobby")
	# Botão de pausa (toque/Start) também abre o menu do lobby.
	GameManager.toggle_pause()
	await wait_frames(2)
	check(hud.is_menu_open(), "pausar no lobby abre o menu do lobby")
	hud.get_menu().get_button(&"ResumeButton").pressed.emit()
	await wait_frames(2)
	check_eq(GameManager.state, GameState.Id.GAMEPLAY, "Continuar fecha o menu")
	# Atalho de teclado: M abre o mapa.
	var key := InputEventKey.new()
	key.keycode = KEY_M
	key.physical_keycode = KEY_M
	key.pressed = true
	hud._unhandled_input(key)
	await wait_frames(2)
	check_eq(hud.get_open_panel_id(), LobbyPanels.MAP, "a tecla M abre o mapa")
	hud.close_panel()
	await wait_frames(2)
	hud.open_menu()
	await wait_frames(2)
	hud.get_menu().get_button(&"MapButton").pressed.emit()
	await wait_frames(2)
	check_eq(hud.get_open_panel_id(), LobbyPanels.MAP, "o menu da Estação Limiar mantém o botão Mapa")
	hud.close_panel()
	GameManager.set_paused(false)
	await wait_frames(2)
	await _end()


func test_new_game_requires_double_confirmation() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	PlayerData.grant_xp(900)
	GameManager.save_progress()
	var level := PlayerData.get_level()
	check(level > 1, "progresso preparado (nível %d)" % level)
	var hub := await _enter_lobby()
	var hud := _hud()
	if hub == null or hud == null:
		await _end()
		return
	var bytes_before := FileAccess.get_file_as_bytes(SaveManager.get_slot_path(GameManager.ACTIVE_SLOT))
	var hub_id := hub.get_instance_id()
	hud.open_menu()
	await wait_frames(2)
	var menu := hud.get_menu()
	menu.get_button(&"NewGameButton").pressed.emit()
	await wait_frames(2)
	check_eq(menu.get_new_game_step(), 1, "Novo jogo abre o aviso (passo 1)")
	var message := menu.get_dialog().find_child("Message", true, false) as Label
	check(message != null and message.text.contains("APAGA"), "o aviso diz claramente que apaga o progresso")
	check_eq(PlayerData.get_level(), level, "o primeiro toque não apaga nada")
	# Cancelar e "voltar" fecham sem apagar.
	(menu.get_dialog().find_child("CancelButton", true, false) as Button).pressed.emit()
	await wait_frames(2)
	check(not menu.is_dialog_open(), "Cancelar fecha o aviso")
	menu.get_button(&"NewGameButton").pressed.emit()
	await wait_frames(2)
	await _back()
	check(not menu.is_dialog_open(), "voltar fecha o aviso")
	check(hud.is_menu_open(), "o menu continua aberto")
	check_eq(PlayerData.get_level(), level, "fechar o aviso não apaga nada")
	# Passo 1 -> passo 2 (ainda nada apagado) -> confirmação final.
	menu.get_button(&"NewGameButton").pressed.emit()
	await wait_frames(2)
	(menu.get_dialog().find_child("ConfirmButton", true, false) as Button).pressed.emit()
	await wait_frames(2)
	check_eq(menu.get_new_game_step(), 2, "a primeira confirmação leva à confirmação final (passo 2)")
	check_eq(PlayerData.get_level(), level, "a primeira confirmação ainda não apaga")
	check(FileAccess.get_file_as_bytes(SaveManager.get_slot_path(GameManager.ACTIVE_SLOT)) == bytes_before, "o save continua igual até a confirmação final")
	(menu.get_dialog().find_child("ConfirmButton", true, false) as Button).pressed.emit()
	var reloaded := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY and tree.current_scene != null \
			and tree.current_scene.get_instance_id() != hub_id, LOAD_TIMEOUT_FRAMES)
	check(reloaded, "a confirmação final recomeça no lobby")
	check_eq(PlayerData.get_level(), 1, "o progresso foi apagado só depois da confirmação dupla")
	check(GameManager.has_saved_game(), "o jogo novo tem save")
	await _end()


func test_lobby_load_failure_returns_to_title_with_notice() -> void:
	_begin()
	LobbyTestSupport.leave_current_scene(tree)
	await SceneManager._recover_after_failure(SceneIds.LOBBY)
	await wait_frames(3)
	var title := tree.current_scene as TitleScreen
	check(title != null, "falha no lobby volta à tela de entrada (sem tela preta)")
	if title != null:
		check(title.get_load_error_text().contains("Estação Limiar"), "a tela de entrada avisa a falha (%s)" % title.get_load_error_text())
		check_eq(GameManager.state, GameState.Id.MAIN_MENU, "a entrada fica fora do gameplay, pronta para tentar de novo")
	await _end()


@warning_ignore("integer_division")
func test_lobby_mobile_budget() -> void:
	var hub := (load(HUB_SCENE) as PackedScene).instantiate() as HubWorld
	hub.play_arrival = false
	add_node(hub)
	await wait_frames(3)  # o StaticMeshBatcher une as malhas no _ready
	var lights := hub.find_children("*", "Light3D", true, false)
	var omnis := lights.filter(func(n: Node) -> bool: return n is OmniLight3D)
	var directionals := lights.filter(func(n: Node) -> bool: return n is DirectionalLight3D)
	check(omnis.size() <= MAX_OMNI_LIGHTS, "poucas luzes pontuais (%d <= %d)" % [omnis.size(), MAX_OMNI_LIGHTS])
	check(lights.filter(func(n: Node) -> bool: return n is SpotLight3D).is_empty(), "sem spots")
	check_eq(directionals.size(), 1, "uma luz direcional (a lua)")
	for light: Light3D in lights:
		if light is OmniLight3D:
			check(not light.shadow_enabled, "%s não projeta sombra" % light.name)
			check((light.light_cull_mask & 1) == 0, "%s só ilumina a própria zona (não a camada 1)" % light.name)
	var probe := hub.find_children("*", "ReflectionProbe", true, false)
	check_eq(probe.size(), 1, "uma sonda de reflexo")
	if not probe.is_empty():
		check_eq((probe[0] as ReflectionProbe).update_mode, ReflectionProbe.UPDATE_ONCE, "a sonda é estática (atualiza uma vez)")
	var environment := (hub.get_node("WorldEnvironment") as WorldEnvironment).environment
	check(not environment.ssr_enabled and not environment.sdfgi_enabled and not environment.volumetric_fog_enabled
		and not environment.ssao_enabled and not environment.ssil_enabled, "sem SSR/SDFGI/névoa volumétrica/SSAO/SSIL")
	# Superfícies: no máximo uma luz pontual em cada (regra do Mobile; ver a arena).
	var meshes: Array = hub.find_children("*", "MeshInstance3D", true, false).filter(
		func(n: Node) -> bool: return not n.is_queued_for_deletion() and (n as MeshInstance3D).is_visible_in_tree() \
			and not hub.player.is_ancestor_of(n))
	var triangles := 0
	for instance: MeshInstance3D in meshes:
		var box := instance.global_transform * instance.get_aabb()
		var omni_count := 0
		for light: OmniLight3D in omnis:
			var center := light.global_position
			if (light.light_cull_mask & instance.layers) != 0 and center.clamp(box.position, box.end).distance_to(center) <= light.omni_range:
				omni_count += 1
		check(omni_count <= 1, "%s recebe no máximo 1 luz pontual (%d)" % [instance.name, omni_count])
		if instance.mesh != null:
			for surface in instance.mesh.get_surface_count():
				var arrays := instance.mesh.surface_get_arrays(surface)
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				triangles += indices.size() / 3 if not indices.is_empty() else vertices.size() / 3
	check(meshes.size() <= MAX_MESH_OBJECTS, "poucos objetos de malha depois da união (%d <= %d)" % [meshes.size(), MAX_MESH_OBJECTS])
	check(triangles <= MAX_TRIANGLES, "triângulos do cenário dentro do orçamento (%d <= %d)" % [triangles, MAX_TRIANGLES])
	for particles: GPUParticles3D in hub.find_children("*", "GPUParticles3D", true, false):
		check(particles.amount <= MAX_PARTICLES_PER_EMITTER, "%s com poucas partículas (%d)" % [particles.name, particles.amount])
	# Colisões: piso, terraço, rampa da escadaria e limites.
	for body_name: String in ["GroundBody", "TerraceBody", "StairsRamp", "PlazaWest", "PlazaEast", "PlazaSouth", "TerraceBackWest", "TerraceBackEast"]:
		var body := hub.find_child(body_name, true, false) as StaticBody3D
		check(body != null and body.find_children("*", "CollisionShape3D", false, false).size() == 1, "colisão %s presente" % body_name)
	var count := 0
	for file_name: String in DirAccess.get_files_at(HUB_TEXTURES):
		if not file_name.ends_with(".png"):
			continue
		var texture := load(HUB_TEXTURES.path_join(file_name)) as Texture2D
		check(texture != null and texture.get_width() <= MAX_TEXTURE_SIDE and texture.get_height() <= MAX_TEXTURE_SIDE,
			"%s com no máximo %d px" % [file_name, MAX_TEXTURE_SIDE])
		count += 1
	check(count >= 4, "texturas do hub verificadas (%d)" % count)
	# Rastros do piso unidos em lotes; não há figurantes sem interação.
	var glint_batcher := hub.find_child("GlintBatcher", true, false) as HubGlintBatcher
	check(glint_batcher != null and glint_batcher.get_batch_count() >= 2, "rastros do piso em lotes (%d)" % (
		glint_batcher.get_batch_count() if glint_batcher != null else 0))
	check((hub.get_node(^"Glints") as Node3D).get_child_count() <= 4, "poucos objetos de rastro depois da união")
	var ambience := hub.get_node_or_null(^"Ambience") as HubAmbience
	check(ambience != null and ambience.ambience != null, "ambiência sonora do hub na cena")
	if ambience != null:
		check(ambience.is_playing(), "a ambiência toca em laço")
		check(ambience.find_children("*", "AudioStreamPlayer3D", false, false).is_empty(),
			"a esfera central não emite zumbido nem outros sons localizados")
	check(hub.find_children("*", "HubFigurant", true, false).is_empty(),
		"figurantes puramente decorativos foram retirados")
	check_eq(hub.get_npcs().size(), 3, "os três vendedores continuam funcionais")
	print("ORCAMENTO_LOBBY objetos=%d triangulos=%d omni=%d" % [meshes.size(), triangles, omnis.size()])


func test_stairs_reach_the_terrace() -> void:
	var hub := (load(HUB_SCENE) as PackedScene).instantiate() as HubWorld
	hub.play_arrival = false
	add_node(hub)
	await wait_physics_frames(3)
	var player := hub.player
	if player == null:
		check(false, "o protagonista surge")
		return
	# Da base da escadaria, andando para a torre, o protagonista sobe ao terraço.
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -8.0)))
	await wait_physics_frames(5)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(150)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(player.global_position.y > 2.0, "a escadaria leva ao terraço (y = %.2f)" % player.global_position.y)
	check(player.global_position.z < -16.0, "o protagonista chegou ao terraço (z = %.2f)" % player.global_position.z)


func test_assault_completion_returns_to_lobby() -> void:
	_begin()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, SceneIds.ASSAULT) as MissionDefinition
	# Fora da cena ativa (instanciada à parte, como em testes e ferramentas), não volta.
	var loose := MissionRunner.new()
	loose.auto_start = false
	loose.return_delay_seconds = 0.2
	add_node(loose)
	loose.mission = mission
	loose.state = MissionRunner.State.RUNNING
	loose._finish_success()
	await wait_physics_frames(30)
	check(SceneManager.get_current_scene_id() != SceneIds.LOBBY, "missão fora da cena ativa não troca de cena")
	loose.queue_free()
	# Como cena ativa: concluir volta sozinho ao lobby depois do painel de resultado.
	var holder := Node3D.new()
	var runner := MissionRunner.new()
	runner.auto_start = false
	runner.return_delay_seconds = 0.3
	holder.add_child(runner)
	tree.root.add_child(holder)
	tree.current_scene = holder
	runner.mission = mission
	runner.state = MissionRunner.State.RUNNING
	runner._finish_success()
	var back := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, LOAD_TIMEOUT_FRAMES)
	check(back, "concluir o assalto volta à Estação Limiar")
	await _end()


func _collect_text(node: Node) -> String:
	var parts := PackedStringArray()
	for child: Node in node.find_children("*", "Label", true, false):
		parts.append((child as Label).text)
	for child: Node in node.find_children("*", "Button", true, false):
		parts.append((child as Button).text)
	return "\n".join(parts)


func test_orion_texture_quality_and_holstered_weapon() -> void:
	_begin()
	var previous := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	var hub := await _enter_lobby()
	if hub != null:
		var material := load("res://world/hub/materials/hub_facade_metal.tres") as StandardMaterial3D
		var sky := (hub.get_node("WorldEnvironment") as WorldEnvironment).environment.sky.sky_material as ShaderMaterial
		for ultra: bool in [false, true, false]:
			GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, ultra)
			check_eq(material.albedo_texture.get_width(), 2048 if ultra else 1024, "resolução efetiva da fachada")
			var clouds := sky.get_shader_parameter(&"cloud_panorama") as Texture2D
			check_eq(clouds.get_width(), 4096 if ultra else 2048, "resolução efetiva do céu")
			check_eq(sky.get_shader_parameter(&"volume_clouds"), ultra and not OS.has_feature("android"), "nuvens adicionais independem da resolução das texturas")
		var weapon := hub.player.get_node("Weapon") as WeaponController
		check(not weapon.get_body_model().visible, "arma guardada no lobby em terceira pessoa")
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, previous)
	await _end()
