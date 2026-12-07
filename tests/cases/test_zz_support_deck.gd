extends TestCase

const ID := &"campaign_support_deck"
var _backup: Dictionary
var _inventory: Array
var _progression: Dictionary
var _active := false


func test_support_deck_real_campaign_and_nine_native_props() -> void:
	var mission := DataRegistry.get_definition(MissionDefinition.CATEGORY, ID) as MissionDefinition
	check(mission != null and mission.validate().is_empty(), "campanha nova está registrada")
	if mission == null:
		return
	_backup = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _scene(SceneIds.LOBBY), "entrada na Estação Limiar")
	var hub := tree.current_scene as WorldRoot
	var hud := hub.get_node_or_null(^"LobbyHud") as LobbyHud if hub != null else null
	if hud == null:
		return
	hud.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(3)
	var panel := hud.get_open_panel()
	var launch := panel.find_child("Start_campaign_support_deck", true, false) as Button if panel != null else null
	check(launch != null and launch.is_visible_in_tree(), "Convés registrado na aba Campanha")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _scene(ID), "botão carrega mapa próprio")
	var world := tree.current_scene as WorldRoot
	var runner := world.get_node_or_null(^"MissionRunner") as MissionRunner if world != null else null
	if runner == null or SceneManager.get_current_scene_id() != ID:
		return
	runner.return_delay_seconds = .52
	check(await _stage(runner, 0), "gerador é o primeiro objetivo")
	_check_props(world)
	var lamp := world.get_node_or_null(^"Compartimentos/OmniLight3D") as OmniLight3D
	if lamp == null:
		lamp = world.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D
	var initial := lamp.light_energy
	check(await _use(world.player, runner.find_interactable(&"support_generator")), "gerador é utilizável")
	check(await _stage(runner, 1) and lamp.light_energy > initial, "liga iluminação e acesso")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, .07, -5.79)))
	await wait_physics_frames(9)
	Input.action_press(InputActions.MOVE_FORWARD)
	var cross := await wait_until(func() -> bool: return world.player.global_position.z < -9.6, 170)
	release_all_input()
	check(cross and world.player.is_on_floor(), "travessia real da primeira comporta")
	var spawner := runner.get_encounter_spawner()
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 360), "patrulha de carga de três inimigos reais")
	_defeat(spawner, world.player)
	check(await _stage(runner, 2), "contêiner liberado")
	check(await _use(world.player, runner.find_interactable(&"support_container")), "retira módulo do contêiner")
	check(await _stage(runner, 3), "a câmara tem seu próprio vigia")
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 1, 360), "vigia presente")
	_defeat(spawner, world.player)
	check(await _stage(runner, 4), "equipamentos de leitura liberados")
	check(await _use(world.player, runner.find_interactable(&"support_locker")), "armário de reserva tem ação própria")
	check_eq(runner.progress, 1, "armário e câmara são ações distintas")
	check(await _use(world.player, runner.find_interactable(&"support_chamber")), "câmara de leitura original tem ação própria")
	check(await _stage(runner, 5), "duas operações liberam o painel")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	var start_xp := PlayerData.progression.get_total_xp()
	check(await _use(world.player, runner.find_interactable(&"support_panel")), "painel completa transmissão")
	check_eq(PlayerData.progression.get_total_xp() - start_xp, 195, "XP da missão entregue")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "quatro fragmentos no inventário")
	check(await _scene(SceneIds.LOBBY), "retorno real à Estação")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "fragmentos persistem")


func _check_props(world: WorldRoot) -> void:
	var root := world.get_node(^"ScifiProps")
	var seen: Dictionary = {}
	for node: Node in root.get_children():
		if not node.scene_file_path.contains("/scifiprops_native/"):
			continue
		seen[node.scene_file_path.get_file()] = true
		var bodies := node.find_children("*", "MeshInstance3D", true, false)
		var pbr := false
		for item: Node in bodies:
			var mesh := item as MeshInstance3D
			for index: int in range(mesh.mesh.get_surface_count()):
				var mat := mesh.get_active_material(index) as BaseMaterial3D
				if mat != null and mat.albedo_texture != null and mat.normal_texture != null:
					pbr = true
		check(pbr, "material PBR e geometria para " + node.name)
	check_eq(seen.size(), 9, "todos os nove FBX originais aparecem via GLB")
	var chair := root.get_node(^"Cadeira").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var chair_mat := chair.get_active_material(0) as BaseMaterial3D
	check_eq(chair_mat.albedo_texture.get_width(), 4096, "mapa nativo 4K da cadeira sem resize")
	var glass := root.get_node(^"Camara").find_child("Glass", true, false) as MeshInstance3D
	check(glass != null and (glass.get_active_material(0) as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
		"vidro original translúcido na câmara")


func _defeat(spawner: EncounterSpawner, actor: Player) -> void:
	for node: Node in spawner.get_alive_enemies():
		(node as Enemy).get_health().apply_damage(DamageInfo.create(9999.0, actor))


func _use(actor: Player, device: Interactable) -> bool:
	if device == null or not device.is_available():
		return false
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, device.global_position + Vector3(0, -.94, 1.51)))
	await wait_physics_frames(9)
	var input := actor.get_interaction()
	input.refresh()
	return input.get_focused() == device and input.interact()


func _scene(id: StringName) -> bool:
	return await wait_until(func() -> bool: return SceneManager.get_current_scene_id() == id 		and not SceneManager.is_changing_scene() and GameManager.state == GameState.Id.GAMEPLAY, 2100)


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool: return runner.state == MissionRunner.State.RUNNING 		and runner.current_index == index, 360)


func cleanup() -> void:
	if _active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_active = false
	super()
