extends TestCase
## Verifica a estação Modular Sci-Fi MegaKit, sem substituir colisão, jogador
## ou inimigos por seus equivalentes de fixture.

const COMPONENT := preload("res://world/earth/megakit/sector_objectives.gd")
const WORLD_ID := &"estacao_aurora"
const MISSION_ID := &"aurora_reactor_recovery"
const SHARDS := PlayerDataService.SALVAGE_ITEM_ID


func test_aurora_real_station_reactor_security_and_reward() -> void:
	var saved := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	SceneManager.change_scene(WORLD_ID)
	if await _wait_for_station():
		await _play_station(tree.current_scene as WorldRoot)
	else:
		check(false, "a Estação Aurora abre como mundo preparado")
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(3)
	LobbyTestSupport.restore(saved)


func _play_station(world: WorldRoot) -> void:
	var objectives := world.get_node_or_null(^"SectorObjectives") as COMPONENT
	if objectives == null or world.player == null:
		check(false, "estações reais têm jogador e objetivos")
		return
	var score := world.get_node_or_null(^"MissionScore") as MissionScore
	check(score != null, "há um diretor musical local na cena real")
	if score != null:
		var exploration := score.get_node(^"ExplorationMusic") as AudioStreamPlayer
		check(await wait_until(func() -> bool: return score.get_band() == MissionScore.Band.EXPLORATION and exploration.playing, 60),
			"exploração começa com a trilha calma, antes do combate")
		check(exploration.bus == &"Music" and (exploration.stream as AudioStreamOggVorbis).loop,
			"usa o volume de Música e um loop Ogg real")
	var reactor := objectives.get_device(&"aurora_sector_reactor")
	var cache := objectives.get_device(&"aurora_sector_cache")
	if reactor == null or cache == null:
		check(false, "reator e reserva são componentes físicos")
		return
	check(not cache.is_available() and not objectives.is_reactor_powered(), "sem energia e reserva lacrada")
	AudioManager.reset_cue_stats()
	check_eq(AudioManager.get_cue_play_count(AudioCueLibrary.AURORA_REACTOR_ENGAGE), 0, "reator inativo não toca")
	if not await _walk_to_device(world, reactor):
		return
	check_eq(objectives.mission_runner.mission.id, MISSION_ID, "o reator começa Pulso de Reserva")
	check(objectives.is_reactor_powered(), "acionar o reator muda o estado real")
	check_eq(AudioManager.get_cue_play_count(AudioCueLibrary.AURORA_REACTOR_ENGAGE), 1, "efeito posicional do reator toca uma vez")
	check(await wait_until(func() -> bool: return objectives.mission_runner.current_index == 1, 130),
		"reator libera a ala mas ainda não inicia o combate")
	check_eq(objectives.encounter.get_alive_count(), 0, "o combate exige entrada física")
	var security := world.call(&"get_anchor", &"SecurityTrigger") as Marker3D
	if security == null:
		check(false, "próxima etapa tem ponto físico")
		return
	if not await _start_walk(world, security.global_position):
		return
	Input.action_press(InputActions.MOVE_FORWARD)
	var entered := await wait_until(func() -> bool:
		return objectives.mission_runner.current_index == 2, 160)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(entered and world.player.is_on_floor(), "a passagem pela sala inicia o confronto")
	if not entered:
		return
	var spawned := await wait_until(func() -> bool: return objectives.encounter.get_alive_count() == 2, 220)
	check(spawned, "aparecem dois inimigos físicos na sala de segurança")
	if not spawned:
		return
	if score != null:
		var battle := score.get_node(^"CombatMusic") as AudioStreamPlayer
		var exploration := score.get_node(^"ExplorationMusic") as AudioStreamPlayer
		check(await wait_until(func() -> bool: return score.get_band() == MissionScore.Band.COMBAT and battle.playing, 48),
			"as sentinelas reais acionam a faixa de combate")
		check(not exploration.playing or await wait_until(func() -> bool: return not exploration.playing, 160),
			"o decodificador de exploração para ao fim da mistura")
	var ids: Array[StringName] = []
	for raw: Node in objectives.encounter.get_alive_enemies():
		var actor := raw as Enemy
		if actor == null:
			check(false, "defensor usa o personagem de combate")
			return
		ids.append(actor.enemy_id)
		var health := actor.get_health()
		health.apply_damage(DamageInfo.create(health.max_health * 2.0, world.player))
	check(ids.has(&"terra_oculo") and ids.has(&"cyclop"), "a sala contém Óculo e Cíclope reais")
	check(await wait_until(func() -> bool: return cache.is_available(), 130),
		"as duas derrotas desbloqueiam a reserva")
	if score != null:
		var battle := score.get_node(^"CombatMusic") as AudioStreamPlayer
		check(await wait_until(func() -> bool: return score.get_band() == MissionScore.Band.EXPLORATION and not battle.playing, 180),
			"a vitória retoma a exploração e encerra o tema de combate")
	var before_reload := world.get_instance_id()
	SceneManager.reload_current_scene()
	if not await _wait_for_station(before_reload):
		check(false, "a estação abre novamente após salvar a vitória")
		return
	world = tree.current_scene as WorldRoot
	objectives = world.get_node(^"SectorObjectives") as COMPONENT
	cache = objectives.get_device(&"aurora_sector_cache")
	check(objectives.record.cleared and not objectives.record.claimed and cache.is_available(),
		"reabrir mantém a vitória sem repetir a luta")
	var inventory := PlayerData.inventory
	var before := inventory.get_amount(SHARDS)
	var xp := PlayerData.progression.get_total_xp()
	if not await _walk_to_device(world, cache):
		return
	check(objectives.record.claimed and not cache.is_available(), "a reserva abriu e fica recolhida")
	check_eq(inventory.get_amount(SHARDS), before + 2, "fragmentos reais no inventário")
	check_eq(PlayerData.progression.get_total_xp(), xp + 110, "XP real na progressão")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "salvamento válido após saque")
	check_eq(inventory.get_amount(SHARDS), before + 2, "o prêmio permanece após carregar")
	check(String(cache.call(&"get_readout")).contains("ABERTO"), "a reserva recolhida permanece visualmente aberta")
	await _read_the_cold_lines(world, objectives)


func _read_the_cold_lines(world: WorldRoot, objectives: COMPONENT) -> void:
	var readout := objectives.get_device(&"aurora_sector_cold_readout")
	var archive := objectives.get_device(&"aurora_sector_cold_archive")
	if readout == null or archive == null:
		check(false, "Linhas Frias tem terminais físicos na estação")
		return
	check(readout.is_available() and not archive.is_available(), "a reserva libera o segundo contrato")
	if not await _walk_to_device(world, readout):
		return
	check_eq(objectives.mission_runner.mission.id, &"aurora_cold_lines", "a leitura aciona Linhas Frias")
	check_eq(AudioManager.get_cue_play_count(AudioCueLibrary.AURORA_READOUT_CONFIRM), 1, "efeito de confirmação acompanha a leitura")
	check(await wait_until(func() -> bool: return archive.is_available(), 130), "o arquivo aguarda o diagnóstico")
	var inventory := PlayerData.inventory
	var before := inventory.get_amount(SHARDS)
	var xp := PlayerData.progression.get_total_xp()
	if not await _walk_to_device(world, archive):
		return
	check(objectives.record.diagnostic_claimed and not archive.is_available(), "diagnóstico gravado como concluído")
	check_eq(inventory.get_amount(SHARDS), before + 1, "a leitura tem seu próprio material")
	check_eq(PlayerData.progression.get_total_xp(), xp + 55, "a leitura tem XP próprio")
	check_eq(objectives.encounter.get_alive_count(), 0, "o diagnóstico não repete a luta")


func _wait_for_station(prior: int = 0) -> bool:
	return await wait_until(func() -> bool:
		var scene := tree.current_scene
		if scene == null or scene.get_instance_id() == prior or SceneManager.is_changing_scene() \
				or GameManager.state != GameState.Id.GAMEPLAY or SceneManager.get_current_scene_id() != WORLD_ID:
			return false
		var objectives := scene.get_node_or_null(^"SectorObjectives") as COMPONENT
		return objectives != null and objectives.mission_runner != null,
		1200)


func _walk_to_device(world: WorldRoot, device: Interactable) -> bool:
	if not await _start_walk(world, device.global_position):
		return false
	var interaction := world.player.get_interaction()
	Input.action_press(InputActions.MOVE_FORWARD)
	var found := await wait_until(func() -> bool: return interaction.find_best_target() == device, 150)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(found and world.player.is_on_floor(), "caminhou até " + String(device.interaction_id))
	if not found:
		return false
	var pressed := interaction.interact()
	check(pressed, "a interação normal aciona " + String(device.interaction_id))
	return pressed


func _start_walk(world: WorldRoot, target: Vector3) -> bool:
	await wait_physics_frames(1)
	var space := world.get_world_3d().direct_space_state
	for dir: Vector3 in [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
		var candidate := target + dir * 3.9
		var ground := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 0.72,
			candidate - Vector3.UP * 0.76, PhysicsLayers.WORLD)
		var floor_hit := space.intersect_ray(ground)
		if floor_hit.is_empty():
			continue
		var normal: Vector3 = floor_hit["normal"]
		if normal.dot(Vector3.UP) < 0.74:
			continue
		var feet: Vector3 = floor_hit["position"]
		var clearance := PhysicsRayQueryParameters3D.create(feet + Vector3.UP,
			target + Vector3.UP, PhysicsLayers.WORLD)
		if not space.intersect_ray(clearance).is_empty():
			continue
		world.player.place_at_spawn(Transform3D(Basis.looking_at(-dir), feet + Vector3.UP * 0.16))
		await wait_physics_frames(7)
		return true
	check(false, "não há caminho cercado por piso até %s" % target)
	return false
