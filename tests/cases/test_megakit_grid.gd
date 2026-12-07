extends TestCase

const ID := &"megakit_grid"
const Kit = preload("res://world/missions/megakit_grid/grid_kit.gd")
const World = preload("res://world/missions/megakit_grid/megakit_grid.gd")
var _snapshot: Dictionary
var _inventory: Array
var _progress: Dictionary
var _active := false


func test_megakit_grid_mounts_original_kit_with_supported_paths() -> void:
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, ID) as MissionDefinition
	var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, ID) as SceneDefinition
	check(mission != null and scene != null, "campanha e cena independentes registradas")
	if mission == null or scene == null:
		return
	check_eq(scene.kind, SceneDefinition.Kind.MISSION, "não substitui o mundo aberto no salvamento")
	check_eq(mission.return_scene_id, SceneIds.LOBBY, "missão retorna à Estação Limiar")
	check(mission.validate().is_empty(), "objetivos válidos")
	var facility := (load(scene.scene_path) as PackedScene).instantiate() as World
	add_node(facility)
	await wait_physics_frames(12)
	check(facility.player != null and facility.player.is_on_floor(), "ponto inicial tem piso físico")
	var placements := facility.architecture.kit.placed
	check_eq(placements.size(), Kit.PARTS.size(), "todo modelo anunciado aparece nesta operação, com materiais originais")
	check_eq(placements.size(), 188, "todos os modelos estáticos do fornecedor foram montados na arquitetura")
	var mounts: Dictionary = {}
	for renderer: Node in facility.architecture.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := renderer as MultiMeshInstance3D
		var id: StringName = batch.get_meta(&"kit_module", &"")
		if id != &"" and batch.multimesh.mesh.get_surface_count() > 0:
			mounts[id] = int(mounts.get(id, 0)) + batch.multimesh.instance_count
	# The console kit meshes live under the interactive wing, not the walls.
	for renderer: Node in facility.get_node("Perifericos").find_children("*", "MultiMeshInstance3D", true, false):
		var batch := renderer as MultiMeshInstance3D
		var id: StringName = batch.get_meta(&"kit_module", &"")
		if id != &"" and batch.multimesh.mesh.get_surface_count() > 0:
			mounts[id] = int(mounts.get(id, 0)) + batch.multimesh.instance_count
	check_eq(mounts.size(), placements.size(), "instâncias renderizadas, não somente registros de catálogo")
	var samples := facility.architecture.find_child("Leituras_de_Especies", true, false)
	check(samples != null, "observatório monta as três leituras originais")
	if samples != null:
		for j: int in 3:
			var holder := samples.get_node("Amostra%d" % (j + 1))
			var model := holder.get_child(0) as Node3D
			var rig := model.find_children("*", "Skeleton3D", true, false)
			var clips := model.find_children("*", "AnimationPlayer", true, false)
			check(model.scene_file_path.contains("/quaternius_megakit/Aliens/") and not rig.is_empty(),
				"GLTF original com esqueleto no observatório")
			check(not clips.is_empty() and (clips[0] as AnimationPlayer).is_playing(),
				"amostra reproduz o clipe de repouso nativo")
	for p: Vector3 in [
		Vector3(0, 0, -7.95), Vector3(0, 0, -8.05), Vector3(-10.03, 0, -17),
		Vector3(10.03, 0, -17), Vector3(-21, 0, -20), Vector3(20, 0, -14),
		Vector3(0, 0, -24.98), Vector3(0, 0, -25.02), Vector3(0, 0, -48.03),
		Vector3(-6, 0, -57),
	]:
		var floor := _ray(facility, p + Vector3.UP, p + Vector3.DOWN)
		check(not floor.is_empty() and absf((floor.position as Vector3).y) < 0.02, "costura de piso vigiada: %s" % p)
	check(not _ray(facility, Vector3(6, 1.2, -10), Vector3(6, 1.2, -6)).is_empty(),
		"parede frontal fecha o trecho que excede a largura da eclusa")
	check(not _ray(facility, Vector3(0, 1.2, -7), Vector3(0, 1.2, -9)).is_empty(),
		"comporta inicial impede saída prematura")
	check(_ray(facility, Vector3(-9.4, 1.2, -17), Vector3(-11.6, 1.2, -17)).is_empty(),
		"diferença de largura não cria barreira invisível na ala oeste")


func test_megakit_grid_catalog_launch_to_enemy_objectives_loot_and_return() -> void:
	_snapshot = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progress = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	var _created := GameManager.prepare_lobby_save()
	_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "Estação Limiar chegou para lançamento pelo menu")
	var hub := tree.current_scene as WorldRoot
	if hub == null:
		return
	var lobby_hud := hub.find_child("LobbyHud", true, false) as LobbyHud
	check(lobby_hud != null, "HUD da estação real")
	if lobby_hud == null:
		return
	lobby_hud.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(4)
	var panel := lobby_hud.get_open_panel()
	var launch := panel.find_child("Start_megakit_grid", true, false) as Button if panel != null else null
	check(launch != null and not launch.disabled, "cartão de campanha lança o mapa próprio")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _at_scene(ID), "não entrou em Terra aberta ou Aurora")
	var world := tree.current_scene as World
	if world == null:
		return
	var runner := world.mission_runner
	runner.return_delay_seconds = 0.65
	check(await _stage(runner, 0), "eclusa é o primeiro objetivo")
	check(not runner.find_interactable(&"grid_extract").is_available(), "sem extrair antes de objetivos")
	check(await _use(world.player, runner.find_interactable(&"grid_start")), "painel físico na eclusa")
	check(await _stage(runner, 1), "trânsito liberado após usar o painel")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -5.9)))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var reached := await _stage(runner, 2)
	release_all_input()
	check(reached and world.player.is_on_floor(), "jogador caminhou pelo vão liberado e acionou a sala")
	if not reached:
		return
	check_eq(runner.get_checkpoint().spawn_id, &"grid_transfer_cp", "primeiro checkpoint seguro")
	check(await _wait_and_defeat(world, 2, [&"knighty", &"wolf"]), "dois inimigos reais na distribuição")
	check(await _stage(runner, 3), "combate abre as alas de serviço")
	check(await _use(world.player, runner.find_interactable(&"grid_coolant")), "painel da ala oeste acessível")
	check_eq(runner.progress, 1, "um painel não encerra objetivo duplo")
	check(await _use(world.player, runner.find_interactable(&"grid_switching")), "painel da ala leste acessível")
	check(await _stage(runner, 4), "dois painéis liberam o reator")
	check_eq(runner.get_checkpoint().spawn_id, &"grid_reactor_cp", "checkpoint muda à entrada do reator")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -22.8)))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var crossed := await wait_until(func() -> bool: return world.player.position.z < -28.0, 180)
	release_all_input()
	check(crossed and world.player.is_on_floor(), "piso e comporta do reator navegáveis a pé")
	check(await _wait_and_defeat(world, 3, [&"scolitex", &"carapaca", &"trilobita"]), "três unidades físicas no reator")
	check(await _stage(runner, 5), "último combate abre a extração")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"grid_extract")), "uplink físico encerra a missão")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "conclusão do runner real")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 5, "recompensa do inventário")
	check(await _at_scene(SceneIds.LOBBY), "retorno automático à Estação Limiar")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 5, "recompensa persistida ao recarregar")


func test_megakit_grid_service_landing_climbs_by_real_player_input() -> void:
	var scene := load("res://world/missions/megakit_grid/megakit_grid.tscn") as PackedScene
	var world := scene.instantiate() as World
	add_node(world)
	await wait_physics_frames(12)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(9.70, 0.06, -27.7)))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var ascended := await wait_until(func() -> bool:
		return world.player.position.z < -33.25 and world.player.position.y > 0.86, 180)
	release_all_input()
	check(ascended and world.player.is_on_floor(), "rampa/escada opcional tem colisão utilizável até a plataforma")


func _wait_and_defeat(world: World, count: int, ids: Array[StringName]) -> bool:
	var spawner := world.encounter
	if not await wait_until(func() -> bool: return spawner.get_alive_count() == count, 300):
		return false
	var actual: Array[StringName] = []
	for entry: Node in spawner.get_alive_enemies():
		var actor := entry as Enemy
		if actor == null:
			continue
		actual.append(actor.enemy_id)
		actor.get_health().apply_damage(DamageInfo.create(9999.0, world.player))
	actual.sort()
	ids.sort()
	return actual == ids


func _ray(facility: World, from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, PhysicsLayers.WORLD)
	return facility.get_world_3d().direct_space_state.intersect_ray(ray)


func _use(player: Player, device: Interactable) -> bool:
	if device == null:
		return false
	player.place_at_spawn(Transform3D(Basis.IDENTITY, device.global_position + Vector3(0, -0.94, 1.55)))
	await wait_physics_frames(9)
	var interaction := player.get_interaction()
	interaction.refresh()
	return interaction.get_focused() == device and interaction.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.state == MissionRunner.State.RUNNING and runner.current_index == index, 300)


func _at_scene(id: StringName) -> bool:
	return await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() \
			and tree.current_scene != null and GameManager.state == GameState.Id.GAMEPLAY, 2100)


func cleanup() -> void:
	if _active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_snapshot)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progress, PlayerData.progression_section.get_section_version())
		_active = false
	super()
