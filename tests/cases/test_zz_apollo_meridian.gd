extends TestCase

const ID := &"apollo_meridian"
const MAP := preload("res://world/missions/apollo_meridian/apollo_meridian.tscn")
var _backup: Dictionary
var _inventory: Array
var _progression: Dictionary
var _scene_active := false


func test_meridian_all_authentic_modules_and_two_walkable_ramps() -> void:
	var world := MAP.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(18)
	check(world.player != null and world.player.is_on_floor(), "galeria superior tem piso físico desde a chegada")
	for asset: String in ["HoneycombFloor", "UtilityBulkhead", "ServiceCanopy", "PowerDiagnosticsDesk",
			"ServiceCart", "pipe", "pipe-ring-colored", "pipe-end-colored"]:
		var unit := world.find_child(asset, true, false)
		check(unit != null and not unit.find_children("*", "MeshInstance3D", true, false).is_empty(),
			"malha original instanciada: " + asset)
	check(world.find_children("*", "MultiMeshInstance3D", true, false).size() >= 5,
		"lotes estáticos por setor")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1.0, -15.9), Vector3(0, 1.0, -19.05),
		PhysicsLayers.WORLD)
	check(not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),
		"eclusa de despacho bloqueia antes da transferência")
	for x: float in [-7.42, 7.42]:
		check(await _walk_ramp(world.player, x), "rampa %s tem descida contínua com controles reais" % x)


func test_meridian_real_board_four_banks_defend_and_return_with_saved_reward() -> void:
	_backup = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	_scene_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "Estação Limiar abre pelo fluxo real")
	var hub := tree.current_scene as WorldRoot
	if hub == null:
		return
	var lobby := hub.find_child("LobbyHud", true, false) as LobbyHud
	check(lobby != null, "HUD real instalado")
	if lobby == null:
		return
	lobby.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(5)
	var panel := lobby.get_open_panel()
	var start := panel.find_child("Start_apollo_meridian", true, false) as Button if panel != null else null
	check(start != null and not start.disabled, "painel abre Operação Lastro")
	if start == null:
		return
	start.pressed.emit()
	check(await _at_scene(ID), "chega ao terminal orbital registrado")
	var world := tree.current_scene as WorldRoot
	if world == null or not world.has_node(^"MissionRunner"):
		return
	var runner := world.get_node(^"MissionRunner") as MissionRunner
	runner.return_delay_seconds = 0.4
	check(await _stage(runner, 0), "missão inicia na galeria")
	check(not runner.find_interactable(&"meridian_extract").is_available(), "despacho inicialmente bloqueado")
	check(await _use(world.player, runner.find_interactable(&"meridian_restore")), "distribuidor APOLLO ligado através do controle padrão")
	check(await _stage(runner, 1), "rearme libera quatro braços")
	var sorted := [&"meridian_b2", &"meridian_a1", &"meridian_b1", &"meridian_a2"]
	for i: int in sorted.size():
		var switch := runner.find_interactable(sorted[i])
		check(await _use(world.player, switch), "braço independente %s" % sorted[i])
		check_eq(runner.progress, i + 1, "uma interação contabiliza uma vez")
		check(not switch.is_available(), "braço ativo não conta duas vezes")
	check(await _stage(runner, 2), "quarta interação libera descida")
	check(await _walk_ramp(world.player, -7.42), "jogador chega a pé ao piso de carga")
	check(await _stage(runner, 3), "gatilho real inicia defesa")
	check_eq(runner.get_checkpoint().spawn_id, &"meridian_cp_lower", "defesa tem reaparecimento no convés")
	var spawner := runner.get_encounter_spawner()
	check(await wait_until(func() -> bool: return spawner.get_total_spawned() >= 2, 140),
		"inimigos reais chegam pelos flancos")
	var frozen := runner.get_defend_elapsed()
	await wait_physics_frames(18)
	check_eq(runner.get_defend_elapsed(), frozen, "fora da área o vínculo não avança")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, -11.35)))
	world.player.get_health().invulnerable = true
	check(await wait_until(func() -> bool: return runner.get_defend_elapsed() >= 0.35, 120),
		"entrar na área acende transferência e inicia cronômetro")
	var rounds := 0
	while runner.current_index == 3 and rounds < 23:
		await wait_physics_frames(60)
		for hostile: Node in spawner.get_alive_enemies():
			var enemy := hostile as Enemy
			if enemy != null and is_instance_valid(enemy):
				enemy.get_health().apply_damage(DamageInfo.create(9999.0, world.player))
		rounds += 1
	check(spawner.get_total_spawned() >= 5, "invasores dos flancos, galeria e sul ao longo da defesa")
	check(await _stage(runner, 4), "cronômetro real libera o despacho")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, -15.38)))
	await wait_physics_frames(12)
	Input.action_press(InputActions.MOVE_FORWARD)
	var inside := await wait_until(func() -> bool: return world.player.global_position.z < -18.38, 110)
	release_all_input()
	check(inside and world.player.is_on_floor(), "eclusa antes fechada agora é caminhável")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"meridian_extract")), "despacho físico fecha operação")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "missão concluída")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 5, "cinco fragmentos reais")
	check(await _at_scene(SceneIds.LOBBY), "despacho retorna a Limiar")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 5, "recompensa persistida no slot")


func _walk_ramp(player: Player, x: float) -> bool:
	if player == null:
		return false
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(x, 4.34, 2.85)))
	await wait_physics_frames(11)
	Input.action_press(InputActions.MOVE_FORWARD)
	var crossed := await wait_until(func() -> bool:
		return player.global_position.z < -11.43, 320)
	release_all_input()
	return crossed and absf(player.global_position.y) < 0.19 and player.is_on_floor()


func _use(player: Player, device: Interactable) -> bool:
	if device == null or not device.is_available():
		return false
	player.place_at_spawn(Transform3D(Basis.IDENTITY, device.global_position + Vector3(0.0, -1.04, 1.41)))
	await wait_physics_frames(10)
	var interaction := player.get_interaction()
	interaction.refresh()
	return interaction.get_focused() == device and interaction.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.is_running() and runner.current_index == index, 220)


func _at_scene(id: StringName) -> bool:
	return await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() \
			and tree.current_scene != null and GameManager.state == GameState.Id.GAMEPLAY, 1800)


func cleanup() -> void:
	if _scene_active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_scene_active = false
	super()
