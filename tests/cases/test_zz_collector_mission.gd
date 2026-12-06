extends TestCase
## Integração da subcena real: caminha até os dispositivos, aciona o encontro
## físico, salva a vitória antes do saque, reentra e recolhe só uma vez.

const COMPONENT := preload("res://world/earth/varzea/collector/collector_objectives.gd")
const WORLD_ID := &"varzea_collector"
const SHARDS := PlayerDataService.SALVAGE_ITEM_ID
const MISSION_ID := &"collector_calibration"


func test_calibration_real_collector_rooms_guardian_chest_and_slot() -> void:
	var saved := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	SceneManager.change_scene(WORLD_ID, {&"spawn_id": &"varzea_collector_entry"})
	if await _wait_for_collector():
		var world := tree.current_scene as WorldRoot
		await _walk_to_the_earned_reward(world)
	else:
		check(false, "a subcena real do coletor abre pelo SceneManager")
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(3)
	LobbyTestSupport.restore(saved)


func _walk_to_the_earned_reward(world: WorldRoot) -> void:
	var objectives := world.get_node_or_null(^"CollectorObjectives") as COMPONENT
	check(world.player != null and objectives != null, "personagem e componentes reais no coletor")
	if world.player == null or objectives == null:
		return
	var intake := objectives.get_device(&"collector_intake")
	var valve := objectives.get_device(&"collector_machinery")
	var chest := objectives.get_device(&"collector_reward")
	if intake == null or valve == null or chest == null:
		check(false, "terminais e cofre estão na subcena")
		return
	check(intake.global_position.distance_to(valve.global_position) > 20.0, "admissão e válvulas ficam em salas distintas")
	check(not chest.is_available(), "cofre aparece lacrado na primeira descida")
	if not await _walk_and_interact(world, intake, Vector3(-1.0, -3.85, -23.7)):
		return
	check_eq(objectives.mission_runner.mission.id, MISSION_ID, "admissão iniciou a missão")
	check(await wait_until(func() -> bool: return valve.is_available(), 130), "primeira sala libera a segunda")
	if not await _walk_and_interact(world, valve, Vector3(3.0, -5.85, -52.8)):
		return
	check(await wait_until(func() -> bool: return objectives.mission_runner.current_index == 2, 130), "antes da travessia a luta não começou")
	check_eq(objectives.encounter.get_alive_count(), 0, "chegar ao poço é condição, sem inimigo antecipado")
	var player := world.player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, -7.85, -78.8)))
	await wait_physics_frames(8)
	Input.action_press(InputActions.MOVE_FORWARD)
	var reached := await wait_until(func() -> bool: return objectives.mission_runner.current_index == 3, 160)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(reached and player.is_on_floor(), "o jogador caminha no piso e dispara o círculo final")
	if not reached:
		return
	var defenders := await wait_until(func() -> bool: return objectives.encounter.get_alive_count() == 2, 220)
	check(defenders, "Guardião e Óculo surgem nos pontos da sala final")
	if not defenders:
		return
	var known: Array[StringName] = []
	for node: Node in objectives.encounter.get_alive_enemies():
		var enemy := node as Enemy
		if enemy == null:
			check(false, "defensor é um ator com vida real")
			return
		known.append(enemy.enemy_id)
		var health := enemy.get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0, player))
	check(known.has(&"terra_coletor_guardiao") and known.has(&"terra_oculo"), "defensores reais e diferentes no circuito")
	check(await wait_until(func() -> bool: return chest.is_available(), 130), "a luta real solta a tranca")
	var first_world_id := world.get_instance_id()
	SceneManager.reload_current_scene()
	if not await _wait_for_collector(first_world_id):
		check(false, "voltar após vitória e antes de recolher")
		return
	world = tree.current_scene as WorldRoot
	objectives = world.get_node(^"CollectorObjectives") as COMPONENT
	chest = objectives.get_device(&"collector_reward")
	check(objectives.record.cleared and not objectives.record.claimed and chest.is_available(), "vitória sobrevive a outra entrada, sem repetir combate")
	var inv := PlayerData.inventory
	var balance := inv.get_amount(SHARDS)
	var previous_xp := PlayerData.progression.get_total_xp()
	if not await _walk_and_interact(world, chest, Vector3(-1.65, -7.85, -87.6)):
		return
	check(objectives.record.claimed and not chest.is_available(), "cofre recolhido fica aberto e não fica acionável")
	check_eq(inv.get_amount(SHARDS), balance + 3, "reserva entra no inventário do perfil")
	check_eq(PlayerData.progression.get_total_xp(), previous_xp + 140, "XP entra na progressão comum")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "recarrega o slot verdadeiro")
	check_eq(inv.get_amount(SHARDS), balance + 3, "o prêmio persiste na leitura do arquivo")
	check(String(chest.call(&"get_readout")).contains("ABERTO"), "estado completo visível e honesto")


func _wait_for_collector(previous_id: int = 0) -> bool:
	return await wait_until(func() -> bool:
		var current := tree.current_scene
		if current == null or current.get_instance_id() == previous_id or SceneManager.is_changing_scene() \
				or GameManager.state != GameState.Id.GAMEPLAY or SceneManager.get_current_scene_id() != WORLD_ID:
			return false
		var component := current.get_node_or_null(^"CollectorObjectives") as COMPONENT
		return component != null and component.mission_runner != null,
		1200)


func _walk_and_interact(world: WorldRoot, target: Interactable, start: Vector3) -> bool:
	var player := world.player
	var forward := target.global_position - start
	forward.y = 0.0
	player.place_at_spawn(Transform3D(Basis.looking_at(forward.normalized()), start))
	await wait_physics_frames(7)
	var interaction := player.get_interaction()
	Input.action_press(InputActions.MOVE_FORWARD)
	var found := await wait_until(func() -> bool:
		return interaction.find_best_target() == target, 150)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(found and player.is_on_floor(), "caminhou até dispositivo físico: %s" % target.interaction_id)
	if not found:
		return false
	var pressed := interaction.interact()
	check(pressed, "aceita o botão normal de interação: %s" % target.interaction_id)
	return pressed

func test_orion_activities_cannot_bypass_the_surface_elevator() -> void:
	var panel := LobbyPanels.build(LobbyPanels.ACTIVITIES, tree)
	add_node(panel)
	await wait_frames(2)
	check(panel.find_child("Start_collector_calibration", true, false) == null,
		"o Arquivo não abre direto pelo menu de Órion")
	var explained := false
	for label: Label in panel.find_children("*", "Label", true, false):
		explained = explained or label.text.contains("use o elevador do Coletor")
	check(explained, "o menu aponta ao acesso físico e à missão da superfície")
	check(panel.find_child("Start_training", true, false) is Button,
		"atalho anterior do treino permanece")
