extends TestCase
const ID := &"assault_polyy_containment"
const ROSTER := preload("res://world/missions/polyy_containment/crew_manifest.gd")
var _backup: Dictionary
var _items: Array
var _progression: Dictionary
var _active := false


func test_polyy_containment_rescue_and_all_16_rigs() -> void:
	_backup = LobbyTestSupport.backup()
	_items = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _scene(SceneIds.LOBBY), "Limiar carregou")
	var hub := tree.current_scene as WorldRoot
	var hud := hub.get_node_or_null(^"LobbyHud") as LobbyHud if hub != null else null
	if hud == null:
		return
	hud.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(3)
	var panel := hud.get_open_panel()
	var tab := panel.find_child("Tab_assaults", true, false) as Button
	tab.pressed.emit()
	var launch := panel.find_child("Start_assault_polyy_containment", true, false) as Button
	check(launch != null and launch.is_visible_in_tree(), "cartão de assalto sai diretamente da Estação")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _scene(ID), "carrega mapa independente")
	var world := tree.current_scene as WorldRoot
	if world == null or SceneManager.get_current_scene_id() != ID:
		return
	var runner := world.get_node(^"MissionRunner") as MissionRunner
	runner.return_delay_seconds = .5
	var models: Dictionary = {}
	check(await _stage(runner, 0), "tripulação pede retirada")
	await _check_crew(world, 0, models)
	var protected := PhysicsRayQueryParameters3D.create(Vector3(-4.1, 1.4, -1.32),
		Vector3(-5.7, 1.4, -1.32), PhysicsLayers.WORLD)
	check(not world.get_world_3d().direct_space_state.intersect_ray(protected).is_empty(),
		"vidro protege os civis de combate")
	check(await _use(world.player, runner.find_interactable(&"polyy_call")), "diplomata aciona retirada")
	check(await _stage(runner, 1), "eclusa libera a rampa")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, .065, -4.2)))
	await wait_physics_frames(8)
	Input.action_press(InputActions.MOVE_FORWARD)
	var crossed := await wait_until(func() -> bool: return world.player.global_position.z < -7.6, 190)
	release_all_input()
	check(crossed and world.player.is_on_floor(), "eclusa e piso permitem atravessar andando")
	var spawner := runner.get_encounter_spawner()
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 420), "primeiros três corsários próprios")
	_check_hostiles(spawner, models, world.player)
	check(await _stage(runner, 2), "guarda derrotada libera manutenção")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(1, .06, -24.8)))
	await _check_crew(world, 1, models)
	check(await _use(world.player, runner.find_interactable(&"polyy_power")), "mecânico restabelece energia")
	check(await _stage(runner, 3), "energia abre depósitos")
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 460), "segunda ala recebe outros três")
	_check_hostiles(spawner, models, world.player)
	check(await _stage(runner, 4), "depósitos livres abrem nó")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(1, .06, -47.7)))
	await _check_crew(world, 2, models)
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 1, 420), "Executor chega sozinho")
	var units := spawner.get_alive_enemies()
	if units.is_empty():
		return
	var boss := units[0] as Enemy
	boss.set_physics_process(false)
	boss.set_target(world.player)
	boss.call(&"_begin_attack")
	boss.call(&"_strike")
	check(spawner.find_child("PulsoDeContencao", false, false) != null, "executor usa aviso energético")
	_check_hostiles(spawner, models, world.player)
	check_eq(models.size(), 16, "dezesseis GLBs originais distintos e vivos no assalto")
	check(await _stage(runner, 5), "chefia derrotada libera a saída")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"polyy_extract")), "piloto recebe autorização")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "concluiu roteiro inteiro")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 6, "seis fragmentos entregues")
	check(await _scene(SceneIds.LOBBY), "retorno real à Estação")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 6, "loot preservado no slot")


func _check_crew(world: WorldRoot, bay: int, models: Dictionary) -> void:
	var pocket := world.get_node("TripulacaoResgatada/Abrigados_%02d" % (bay + 1))
	check(await wait_until(func() -> bool: return pocket.get_child_count() == 3, 800), "três civis carregados no abrigo")
	for person: Node in pocket.get_children():
		models[person.scene_file_path] = true
		var players := person.find_children("*", "AnimationPlayer", true, false)
		var anim := (players[0] as AnimationPlayer) if not players.is_empty() else null
		check(person.scene_file_path.contains("/polyy_native/") and anim != null and anim.is_playing() and anim.get_animation_list().size() >= 20,
			"civil usa modelo original, animação ativa")
		check(not person.is_in_group(&"radar_hostiles"), "civil não é alvo de combate")


func _check_hostiles(spawner: EncounterSpawner, models: Dictionary, player: Player) -> void:
	for unit: Node in spawner.get_alive_enemies():
		var hostile := unit as Enemy
		var appearance := hostile.get_node(^"Model") as CharacterVisual
		var animation := appearance.get_animation_player()
		check(appearance.model_scene != null and appearance.model_scene.resource_path.contains("/polyy_native/"),
			"modelo original da variante " + String(hostile.enemy_id))
		if appearance.model_scene != null:
			models[appearance.model_scene.resource_path] = true
		check(animation != null and ROSTER.clip(animation, "Float Forward") != &""
			and ROSTER.clip(animation, "Hand Over") != &"" and animation.get_animation_list().size() >= 20,
			"vinte clipes nativos verificados")
		hostile.get_health().apply_damage(DamageInfo.create(9999.0, player))


func _use(actor: Player, device: Interactable) -> bool:
	if device == null or not device.is_available():
		return false
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, device.global_position + Vector3(0, -.94, 1.50)))
	await wait_physics_frames(9)
	var action := actor.get_interaction()
	action.refresh()
	return action.get_focused() == device and action.interact()


func _scene(id: StringName) -> bool:
	return await wait_until(func() -> bool: return SceneManager.get_current_scene_id() == id 		and not SceneManager.is_changing_scene() and GameManager.state == GameState.Id.GAMEPLAY, 2200)


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool: return runner.state == MissionRunner.State.RUNNING 		and runner.current_index == index, 420)


func cleanup() -> void:
	if _active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_items)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_active = false
	super()
