extends TestCase

const ID := &"assault_orbital_relay"
var _backup: Dictionary
var _inventory: Array
var _progression: Dictionary
var _scene_active := false


func test_orbital_relay_mission_from_limiar_to_saved_reward() -> void:
	var definition := DataRegistry.get_definition(MissionDefinition.CATEGORY, ID) as MissionDefinition
	check(definition != null and definition.validate().is_empty(), "assalto registrado e válido")
	if definition == null:
		return
	check_eq(definition.get_objective_count(), 5, "circuito progride da eclusa ao enlace")
	_backup = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	_scene_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "entrou na Estação Limiar")
	var hub := tree.current_scene as WorldRoot
	var hud := hub.get_node_or_null(^"LobbyHud") as LobbyHud if hub != null else null
	if hud == null:
		return
	hud.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(4)
	var panel := hud.get_open_panel()
	var raids := panel.find_child("Tab_assaults", true, false) as Button if panel != null else null
	if raids == null:
		check(false, "aba de assaltos no menu real")
		return
	raids.pressed.emit()
	var launch := panel.find_child("Start_assault_orbital_relay", true, false) as Button
	check(launch != null and launch.is_visible_in_tree(), "cartão em Assaltos, sem entrar num planeta antes")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _at_scene(ID), "lançamento chega ao mapa orbital independente")
	var world := tree.current_scene as WorldRoot
	if world == null or SceneManager.get_current_scene_id() != ID:
		return
	var runner := world.get_node(^"MissionRunner") as MissionRunner
	runner.return_delay_seconds = 0.5
	check(await _stage(runner, 0), "primeira tarefa é a eclusa física")
	_check_assets(world)
	check(not runner.find_interactable(&"relay_uplink").is_available(), "terminal final não pode antecipar objetivo")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1, -4.9), Vector3(0, 1, -6.8), PhysicsLayers.WORLD)
	var space := world.get_world_3d().direct_space_state
	check(not space.intersect_ray(ray).is_empty(), "eclusa tem colisão antes de abrir")
	check(await _use(world.player, runner.find_interactable(&"relay_airlock")), "interação física na eclusa")
	check(await _stage(runner, 1), "galeria ativada")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, .07, -4.12)))
	await wait_physics_frames(7)
	Input.action_press(InputActions.MOVE_FORWARD)
	var passed := await wait_until(func() -> bool: return world.player.global_position.z < -8.1, 180)
	release_all_input()
	check(passed and world.player.is_on_floor(), "jogador atravessou a eclusa andando")
	var spawner := runner.get_encounter_spawner()
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 300), "patrulha de três hostis reais")
	_clear(spawner, world.player)
	check(await _stage(runner, 2), "patrulha libera circuito")
	check(await _use(world.player, runner.find_interactable(&"relay_feed")), "manutenção de alimentação usa terminal físico")
	check_eq(runner.progress, 1, "uma válvula só não inicia defesa")
	check(await _use(world.player, runner.find_interactable(&"relay_return")), "manutenção de retorno usa terminal físico")
	check(await _stage(runner, 3), "rede ligada inicia defesa com checkpoint")
	check_eq(runner.get_checkpoint().spawn_id, &"relay_cp_chamber", "reanimação dentro da operação")
	check_near(runner.get_defend_elapsed(), 0.0, .06, "defesa não avança fora do círculo")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, .065, -32.4)))
	await wait_physics_frames(36)
	check(runner.get_defend_elapsed() > .2, "defesa avança com presença real na área")
	var defeated := 0
	for i: int in 1320:
		if runner.current_index != 3:
			break
		if i % 12 == 0:
			defeated += _clear(spawner, world.player)
		await wait_physics_frames(1)
	check(defeated >= 4, "quatro inimigos nas duas ondas da defesa")
	check(await _stage(runner, 4), "defesa completa libera o enlace")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	var xp_before := PlayerData.progression.get_total_xp()
	check(await _use(world.player, runner.find_interactable(&"relay_uplink")), "transmissão final pela mesa da instalação")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "missão concluída pelo jogador")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 5, "cinco fragmentos recebidos")
	check_eq(PlayerData.progression.get_total_xp() - xp_before, 230, "XP de conclusão")
	check(await _at_scene(SceneIds.LOBBY), "retornou à Estação Limiar")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 5, "recompensa persistiu no save")


func _check_assets(world: WorldRoot) -> void:
	var hull := world.get_node(^"EstruturaOrbital/Station02Exterior")
	for name_path: String in ["Station02_base", "Station02_ring"]:
		var mesh := hull.find_child(name_path, true, false) as MeshInstance3D
		check(mesh != null and mesh.mesh != null, "malha original presente: " + name_path)
	var kinds: Dictionary = {}
	var root := world.get_node(^"EstruturaOrbital/CircuitoRefrigeracao")
	for rail: Node in root.get_children():
		for part: Node in rail.get_children():
			if part.scene_file_path.contains("/kenney_station/"):
				kinds[part.scene_file_path.get_file()] = true
	check_eq(kinds.size(), 3, "todos os três módulos Kenney montados no circuito")
	var query := PhysicsRayQueryParameters3D.create(Vector3(6.4, 1.2, -13), Vector3(8.05, 1.2, -13), PhysicsLayers.WORLD)
	check(not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "visor orbital transparente tem colisão")


func _clear(spawner: EncounterSpawner, actor: Player) -> int:
	var dropped := 0
	for node: Node in spawner.get_alive_enemies():
		var enemy := node as Enemy
		if enemy != null and not enemy.is_dead():
			enemy.get_health().apply_damage(DamageInfo.create(9999.0, actor))
			dropped += 1
	return dropped


func _use(actor: Player, device: Interactable) -> bool:
	if device == null or not device.is_available():
		return false
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, device.global_position + Vector3(0, -.94, 1.52)))
	await wait_physics_frames(9)
	var interaction := actor.get_interaction()
	interaction.refresh()
	return interaction.get_focused() == device and interaction.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.state == MissionRunner.State.RUNNING and runner.current_index == index, 320)


func _at_scene(id: StringName) -> bool:
	return await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() 			and tree.current_scene != null and GameManager.state == GameState.Id.GAMEPLAY, 1900)


func cleanup() -> void:
	if _scene_active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_scene_active = false
	super()
