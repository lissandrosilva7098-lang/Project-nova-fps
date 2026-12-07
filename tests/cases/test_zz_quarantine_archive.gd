extends TestCase

const ID := &"quarantine_archive"
var _backup: Dictionary
var _inventory: Array
var _progression: Dictionary
var _scene_active := false


func test_quarantine_asset_shells_and_campaign_catalog() -> void:
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, ID) as MissionDefinition
	var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, ID) as SceneDefinition
	check(mission != null and scene != null, "campanha e cena registradas")
	if mission == null or scene == null:
		return
	check(mission.validate().is_empty(), "sequência de objetivos válida")
	check_eq(mission.get_objective_count(), 6, "seis objetivos amarrados à instalação")
	check_eq(mission.return_scene_id, SceneIds.LOBBY, "retorno registrado")
	for item: StringName in mission.reward_items:
		check(PlayerData.catalog.has_item(item), "recompensa existe de verdade")
	var world := (load(scene.scene_path) as PackedScene).instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(10)
	check(world.player != null and world.player.is_on_floor(), "chegada tem corpo e piso")
	for name_path: String in ["HoneycombFloor", "UtilityBulkhead", "ServiceCanopy", "ServiceCart",
			"PowerDiagnosticsDesk", "Platform_Metal2", "Platform_Squares", "Door_DarkMetal",
			"Column_Pipes", "Prop_Crate3", "Prop_Computer"]:
		var mounted := world.find_child(name_path, true, false)
		check(mounted != null and mounted.find_children("*", "MeshInstance3D", true, false).size() > 0,
			"peça original montada com malha visível: " + name_path)
	for index: int in [1, 2, 3]:
		var chamber := world.get_node("Arquitetura/Ala_%02d" % index)
		var batches := chamber.find_children("*", "MultiMeshInstance3D", true, false)
		check(not batches.is_empty(), "módulos estáticos instanciados por ala")
	var wall := PhysicsRayQueryParameters3D.create(Vector3(0, 1, -5.5), Vector3(0, 1, -8.5), PhysicsLayers.WORLD)
	check(not world.get_world_3d().direct_space_state.intersect_ray(wall).is_empty(), "eclusa fechada no início")


func test_quarantine_activities_button_to_real_completion_save_and_return() -> void:
	_backup = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	var _created := GameManager.prepare_lobby_save()
	_scene_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "Estação Limiar carregou")
	var hub := tree.current_scene as WorldRoot
	if hub == null:
		return
	var lobby_hud := hub.find_child("LobbyHud", true, false) as LobbyHud
	check(lobby_hud != null, "HUD real de Limiar")
	if lobby_hud == null:
		return
	lobby_hud.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(4)
	var panel := lobby_hud.get_open_panel()
	var launch := panel.find_child("Start_quarantine_archive", true, false) as Button if panel != null else null
	check(launch != null and not launch.disabled, "cartão lançável pelo painel Atividades")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _at_scene(ID), "botão chegou ao novo mapa, não à Arena")
	var world := tree.current_scene as WorldRoot
	if world == null or SceneManager.get_current_scene_id() != ID:
		return
	var runner := world.get_node(^"MissionRunner") as MissionRunner
	runner.return_delay_seconds = 0.45
	check(await _stage(runner, 0), "HUD inicia eclusa na entrada")
	check(not runner.find_interactable(&"archive_extract").is_available(), "sem extração antes do combate")
	check(await _use(world.player, runner.find_interactable(&"archive_pressure")), "interação física na eclusa")
	check(await _stage(runner, 1), "pressão abre primeira comporta")
	# Travessia contínua com os controles do personagem de verdade.
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -4.03)))
	await wait_physics_frames(9)
	Input.action_press(InputActions.MOVE_FORWARD)
	var in_chamber := await _stage(runner, 2)
	release_all_input()
	check(in_chamber and world.player.is_on_floor(), "passou a pé pela comporta e acionou ala")
	check_eq(runner.get_checkpoint().spawn_id, &"archive_cp_decon", "retorno local durante descontaminação")
	var spawner := runner.get_encounter_spawner()
	var score := world.get_node("MissionScore") as MissionScore
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 250), "ronda real: dois Cíclopes e um Óculo")
	check(score.get_band() == MissionScore.Band.COMBAT, "trilha reage às ondas reais")
	var first_ids: Array[StringName] = []
	for node: Node in spawner.get_alive_enemies():
		var enemy := node as Enemy
		first_ids.append(enemy.enemy_id)
		enemy.get_health().apply_damage(DamageInfo.create(9999.0, world.player))
	check(first_ids.count(&"cyclop") == 2 and first_ids.count(&"terra_oculo") == 1, "espécies corretas no primeiro combate")
	check(await _stage(runner, 3), "primeira ala libera selos")
	check(await _use(world.player, runner.find_interactable(&"archive_seal_a")), "selo físico A")
	check_eq(runner.progress, 1, "um selo não abre a sala")
	check(await _use(world.player, runner.find_interactable(&"archive_seal_b")), "selo físico B")
	check(await _stage(runner, 4), "segundo selo inicia guardião")
	check_eq(runner.get_checkpoint().spawn_id, &"archive_cp_vault", "segundo ponto de controle")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -21.36)))
	await wait_physics_frames(9)
	Input.action_press(InputActions.MOVE_FORWARD)
	var passed_final_gate := await wait_until(func() -> bool: return world.player.global_position.z < -27.0, 155)
	release_all_input()
	check(passed_final_gate and world.player.is_on_floor(), "arquivo acessível a pé depois dos dois selos")
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 2, 340), "guardião real e reforço chegam")
	var second_ids: Array[StringName] = []
	for node: Node in spawner.get_alive_enemies():
		var enemy := node as Enemy
		second_ids.append(enemy.enemy_id)
		enemy.get_health().apply_damage(DamageInfo.create(9999.0, world.player))
	check(second_ids.has(&"terra_coletor_guardiao") and second_ids.has(&"knighty"), "elenco do arquivo correto")
	check(await _stage(runner, 5), "só depois abre transmissão")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"archive_extract")), "transmissão pelo terminal físico")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "objetivo final fecha a missão")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "quatro fragmentos repassados ao inventário")
	check(await _at_scene(SceneIds.LOBBY), "extração retorna à Estação Limiar")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "inventário permanece correto após troca")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "recompensa sobrevive recarga do slot")


func _use(player: Player, device: Interactable) -> bool:
	if device == null or not device.is_available():
		return false
	var at := device.global_position + Vector3(0, -0.94, 1.50)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, at))
	await wait_physics_frames(10)
	var interaction := player.get_interaction()
	interaction.refresh()
	return interaction.get_focused() == device and interaction.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.state == MissionRunner.State.RUNNING and runner.current_index == index, 250)


func _at_scene(id: StringName) -> bool:
	return await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() \
			and tree.current_scene != null and GameManager.state == GameState.Id.GAMEPLAY, 1900)


func cleanup() -> void:
	if _scene_active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_scene_active = false
	super()
