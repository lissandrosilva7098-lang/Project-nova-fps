extends TestCase

const RESERVE := preload("res://world/missions/lucerna/lucerna.gd")
const ACTIVITY_MENU := preload("res://ui/lobby/lobby_activities.gd")
const ID := &"terra_biodome_lucerna"
const SHARD := PlayerDataService.SALVAGE_ITEM_ID


func test_lucerna_campaign_traversal_native_vegetation_and_saved_reward() -> void:
	var saved := LobbyTestSupport.backup()
	var prior_ultra := GameSettings.get_bool(SettingKeys.GRAPHICS_ULTRA_TEXTURES)
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	var definition := DataRegistry.get_definition(MissionDefinition.CATEGORY, ID) as MissionDefinition
	check(definition != null and ACTIVITY_MENU.has_direct_launch(definition), "Lucerna tem lançamento como campanha independente")
	var panel := LobbyPanels.build(LobbyPanels.ACTIVITIES, tree)
	add_node(panel)
	var start := panel.find_child("Start_terra_biodome_lucerna", true, false) as Button
	check(start != null and start.is_visible_in_tree(), "Campanha exibe o botão de Lucerna")
	if start != null:
		start.pressed.emit()
	panel.hide()
	var arrived := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == ID and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, 800)
	check(arrived, "a seleção abre a reserva dedicada")
	if arrived:
		var world := tree.current_scene as RESERVE
		_check_lighting_and_foliage(world)
		await _play(world)
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(3)
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, prior_ultra)
	LobbyTestSupport.restore(saved)


func _check_lighting_and_foliage(world: RESERVE) -> void:
	var sky := (world.get_node(^"LuzDoVale") as WorldEnvironment).environment.sky.sky_material as PanoramaSkyMaterial
	check(sky != null and sky.panorama.resource_path == RESERVE.DAY_LDR and sky.panorama.get_width() == 4096,
		"panorama padrão usa DaySky 054A nativo 4K")
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, true)
	check(sky.panorama.resource_path == RESERVE.DAY_HDR and sky.panorama.get_width() == 4096,
		"alternar Ultra ativa o EXR nativo, não uma imagem ampliada")
	GameSettings.set_value(SettingKeys.GRAPHICS_ULTRA_TEXTURES, false)
	check(sky.panorama.resource_path == RESERVE.DAY_LDR, "é possível retornar à versão tonemapped")
	var trees := world.get_node(^"Bosque")
	for type: String in ["conifer", "deciduous", "boulder", "coniferous_shrub", "tree_small_02"]:
		var batches := trees.find_children(type + "_*", "MultiMeshInstance3D", true, false)
		check(not batches.is_empty(), "modelo nativo da reserva em lotes: " + type)
	for letter: String in ["a", "b", "c", "d"]:
		var batches := trees.find_children("fern_02_" + letter + "_*", "MultiMeshInstance3D", true, false)
		check(not batches.is_empty(), "a reserva usa a samambaia 4K variante " + letter)
		if not batches.is_empty():
			var first := batches[0] as MultiMeshInstance3D
			var paint := first.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
			check(paint != null and paint.albedo_texture != null and paint.albedo_texture.get_width() == 4096,
				"mapa das folhas " + letter + " preserva resolução nativa")
	check(trees.find_child("TroncosFisicos", true, false).get_child_count() > 40,
		"troncos do bosque têm corpos físicos e não atravessam o jogador")
	check(trees.find_child("RochasFisicas", true, false).get_child_count() > 0,
		"rochas grandes também fazem parte da colisão da reserva")


func _play(world: RESERVE) -> void:
	var runner := world.mission_runner
	if not await _stage(runner, 0):
		return
	# Place the player just before the bridge, then hold movement across both
	# bank ramps and the full physical crossing without jumping or warping.
	var position := Vector3(-7, world.height_at(Vector2(-7, 3.2)) + 0.075, 3.2)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, position))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var on_bridge := await wait_until(func() -> bool: return world.player.global_position.z < -9.0, 240)
	check(on_bridge and world.player.is_on_floor(), "travessia real tem piso contínuo")
	check_near(world.player.global_position.y, RESERVE.CAUSEWAY, 0.12, "pés sobre a passarela, acima do riacho")
	var reached := await _stage(runner, 1)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(reached and world.player.global_position.z < -22.0 and world.player.is_on_floor(),
		"caminhar pela margem de chegada dispara a entrada da estufa")
	if not reached:
		return
	check_eq(runner.get_checkpoint().spawn_id, &"lucerna_cp_glass", "a estufa recebe checkpoint real")
	if not await _walk_at_device(world, &"lucerna_power", Vector3.LEFT):
		return
	check_eq(runner.progress, 1, "painel de energia reativa só sua leitura")
	if not await _walk_at_device(world, &"lucerna_sampler", Vector3.BACK):
		return
	if not await _stage(runner, 2):
		return
	check_eq(runner.get_checkpoint().spawn_id, &"lucerna_cp_relay", "defesa recebe checkpoint no enlace")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(-7, RESERVE.GLASS_DECK + 0.07, -35.8)))
	await wait_physics_frames(8)
	Input.action_press(InputActions.MOVE_FORWARD)
	var stepped_out := await wait_until(func() -> bool: return world.player.global_position.z < -40.4, 190)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(stepped_out and world.player.is_on_floor(), "sai a pé pela rampa traseira rumo à defesa")
	if not stepped_out:
		return
	var contacted: Array[StringName] = []
	var defended := await wait_until(func() -> bool:
		for raw: Node in world.encounter.get_alive_enemies():
			var enemy := raw as Enemy
			if enemy == null or enemy.is_dead():
				continue
			contacted.append(enemy.enemy_id)
			enemy.get_health().apply_damage(DamageInfo.create(enemy.get_health().max_health * 3.0, world.player))
		return runner.current_index == 3, 960)
	check(defended and contacted.has(&"city_soldier") and contacted.has(&"terra_oculo") and contacted.has(&"carapaca"),
		"enlace cumpre o tempo de defesa contra três inimigos reais")
	if not defended:
		return
	var xp := PlayerData.progression.get_total_xp()
	var materials := PlayerData.inventory.get_amount(SHARD)
	if not await _walk_at_device(world, &"lucerna_extract", Vector3.BACK):
		return
	check_eq(runner.state, MissionRunner.State.COMPLETED, "transmissão pela sala de campo encerra a história")
	check_eq(PlayerData.progression.get_total_xp() - xp, 200, "experiência real")
	check_eq(PlayerData.inventory.get_amount(SHARD) - materials, 4, "recompensas lançadas no inventário")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "save válido ao recarregar")
	check_eq(PlayerData.inventory.get_amount(SHARD) - materials, 4, "fragmentos continuam no save")


func _stage(runner: MissionRunner, index: int) -> bool:
	var available := await wait_until(func() -> bool:
		return runner.current_index == index and runner.has_active_navigation_objective(), 470)
	check(available, "objetivo %d ativo" % index)
	return available


func _walk_at_device(world: RESERVE, id: StringName, approach: Vector3) -> bool:
	var device := world.get_node_or_null(NodePath("Dispositivos/" + String(id))) as Interactable
	if device == null:
		check(false, "terminal existe: " + String(id))
		return false
	var start := device.global_position + approach * 3.65
	start.y = world.height_at(Vector2(start.x, start.z)) + 0.11
	if id == &"lucerna_power":
		start.y = RESERVE.GLASS_DECK + 0.11
	world.player.place_at_spawn(Transform3D(Basis.looking_at(-approach), start))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var seen := await wait_until(func() -> bool: return world.player.get_interaction().find_best_target() == device, 135)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(seen and world.player.is_on_floor(), "terminal alcançado a pé: " + String(id))
	var used := seen and world.player.get_interaction().interact()
	check(used, "interação registrada: " + String(id))
	return used
