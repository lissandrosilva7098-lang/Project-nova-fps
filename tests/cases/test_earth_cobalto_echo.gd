extends TestCase

const MISSION_ID := &"earth_cobalto_echo"
const WORLD_ID := &"earth_frontier"
const SHARDS := PlayerDataService.SALVAGE_ITEM_ID


func test_cobalto_echo_surface_mission_walks_awards_and_reopens_once() -> void:
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION_ID) as EarthActivityDefinition
	check(mission != null and mission.validate().is_empty(), "Eco da Várzea registrado na Terra")
	if mission == null:
		return
	check(mission.one_time and mission.reward_items == [SHARDS], "uma recompensa real, sem repetir a missão")
	var saved := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	SceneManager.change_scene(WORLD_ID)
	if await _wait_for_earth():
		var world := tree.current_scene as WorldRoot
		await _play_mission(world, mission)
	else:
		check(false, "Terra abre pelo fluxo normal")
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(3)
	LobbyTestSupport.restore(saved)


func _play_mission(world: WorldRoot, mission: EarthActivityDefinition) -> void:
	var director := world.get_node_or_null(^"EarthActivities") as EarthActivityDirector
	if director == null or world.player == null:
		check(false, "jogador e atividades terrestres presentes")
		return
	check(director._starts.has(MISSION_ID), "console do Eco instalado no posto")
	var runner := director.mission_runner
	var sensor := runner.find_interactable(&"earth_cobalto_sensor")
	var recorder := runner.find_interactable(&"earth_cobalto_recorder")
	var uplink := runner.find_interactable(&"earth_cobalto_uplink")
	if not director._starts.has(MISSION_ID) or sensor == null or recorder == null or uplink == null:
		check(false, "três dispositivos físicos separados")
		return
	check(not sensor.can_interact(world.player) and not recorder.can_interact(world.player)
		and not uplink.can_interact(world.player), "a missão exige sequência real")
	var terminal := director._starts[MISSION_ID]["terminal"] as Interactable
	if not await _walk_and_interact(world, terminal, Vector2(102.8, 24.9)):
		return
	check_eq(runner.mission.id, MISSION_ID, "posto iniciou o Eco, não uma missão antiga")
	check(sensor.is_available() and not recorder.is_available(), "sensor liberado antes do gravador")
	if not await _walk_and_interact(world, sensor, Vector2(117.8, 37.4)):
		return
	check(await wait_until(func() -> bool: return recorder.is_available(), 100), "ler o sensor libera o refúgio")
	if not await _walk_and_interact(world, recorder, Vector2(116.5, 12.2)):
		return
	check(await wait_until(func() -> bool: return uplink.is_available(), 100), "recuperar o gravador libera retransmissão")
	var inventory := PlayerData.inventory
	var remaining_to_cap := inventory.get_max_stack(SHARDS) - inventory.get_amount(SHARDS)
	inventory.add_item(SHARDS, remaining_to_cap)
	check(not uplink.can_interact(world.player), "uplink não consome a missão com pilha cheia")
	uplink.interact(world.player)
	check(runner.is_running() and not director.record.has_claimed(MISSION_ID), "recompensa não é perdida")
	inventory.remove_item(SHARDS, remaining_to_cap)
	var balance := inventory.get_amount(SHARDS)
	var xp := PlayerData.progression.get_total_xp()
	if not await _walk_and_interact(world, uplink, Vector2(112.5, 26.5)):
		return
	check_eq(runner.state, MissionRunner.State.COMPLETED, "transmitir conclui a missão")
	check_eq(inventory.get_amount(SHARDS), balance + 1, "fragmento entregue ao inventário")
	check_eq(PlayerData.progression.get_total_xp(), xp + mission.reward_xp, "XP entregue pela progressão")
	check(director.record.has_claimed(MISSION_ID), "registro único gravado junto ao saque")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "save ativo pode ser recarregado")
	check_eq(inventory.get_amount(SHARDS), balance + 1, "o fragmento veio do arquivo salvo")
	var previous_world_id := world.get_instance_id()
	SceneManager.reload_current_scene()
	if not await _wait_for_earth(previous_world_id):
		check(false, "Terra abre outra vez")
		return
	var revisited := tree.current_scene.get_node(^"EarthActivities") as EarthActivityDirector
	var used := revisited._starts[MISSION_ID]["terminal"] as Interactable
	check(revisited.record.has_claimed(MISSION_ID) and not used.can_interact(null), "outra visita respeita a missão concluída")
	used.interact(null)
	check_eq(inventory.get_amount(SHARDS), balance + 1, "não há duplicação de fragmentos")
	check_eq(PlayerData.progression.get_total_xp(), xp + mission.reward_xp, "não há duplicação de XP")


func _wait_for_earth(prior_id: int = 0) -> bool:
	return await wait_until(func() -> bool:
		var current := tree.current_scene
		if current == null or current.get_instance_id() == prior_id or SceneManager.is_changing_scene() \
				or SceneManager.get_current_scene_id() != WORLD_ID:
			return false
		var director := current.get_node_or_null(^"EarthActivities") as EarthActivityDirector
		return director != null and director.mission_runner != null and director._starts.has(MISSION_ID), 1000)


func _walk_and_interact(world: WorldRoot, target: Interactable, start_planar: Vector2) -> bool:
	var player := world.player
	var start: Vector3 = world.call(&"surface_point", start_planar, 0.18)
	var forward := target.global_position - start
	forward.y = 0.0
	player.place_at_spawn(Transform3D(Basis.looking_at(forward.normalized()), start))
	await wait_physics_frames(6)
	var interaction := player.get_interaction()
	Input.action_press(InputActions.MOVE_FORWARD)
	var found := await wait_until(func() -> bool:
		return interaction.find_best_target() == target, 110)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(found and player.is_on_floor(), "caminhou até a interação no terreno: %s" % target.interaction_id)
	if not found:
		return false
	check(player.global_position.distance_to(start) > 0.9, "a estação não foi acionada à distância: %s" % target.interaction_id)
	var performed := interaction.interact()
	check(performed, "a ação normal de interação funciona: %s" % target.interaction_id)
	return performed
