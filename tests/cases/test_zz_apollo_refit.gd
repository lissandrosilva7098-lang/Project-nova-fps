extends TestCase

const ARCHIVIST := preload("res://world/missions/apollo_archive_full/apollo_archive_full.tscn")
const REFIT := preload("res://world/missions/apollo_refit/apollo_refit.tscn")
const ID := &"apollo_refit"
var _backup: Dictionary
var _inventory: Array
var _progression: Dictionary
var _scene_active := false


func test_refit_exact_native_union_and_three_closed_doors() -> void:
	var old := ARCHIVIST.instantiate() as WorldRoot
	add_node(old)
	await wait_physics_frames(6)
	var before: Dictionary = (old.get(&"station") as Node).get(&"source_paths")
	old.queue_free()
	await wait_physics_frames(4)
	var world := REFIT.instantiate() as WorldRoot
	add_node(world)
	var shell := world.get(&"refit") as Node3D
	await wait_physics_frames(11)
	check(world.player != null and world.player.is_on_floor(), "cúpula integrada original sustenta o jogador")
	var added: Dictionary = shell.get(&"source_paths")
	var union := before.duplicate()
	union.merge(added)
	var additional := 0
	for path: String in added:
		if not before.has(path):
			additional += 1
	check_eq(before.size(), 28, "28 arquivos na Arquivista")
	check_eq(additional, 38, "38 outros arquivos montados de verdade no Estaleiro")
	check_eq(union.size(), 66, "união sem repetir arquivos de origem")
	for prefix: String in ["01_Standard", "02_Raummodule", "03_Objektassets"]:
		var base := "res://assets/thirdparty/apollo_native/" + prefix + "/"
		var directory := DirAccess.open(base)
		check(directory != null, "diretório original " + prefix)
		if directory == null:
			continue
		for name: String in directory.get_files():
			if name.ends_with(".gltf"):
				check(union.has(base + name), "origem nativa montada em uma das missões: " + name)
	var gates: Dictionary = shell.get(&"refit_doors")
	for label: StringName in [&"factory", &"cargo", &"dispatch"]:
		check_eq((gates[label]["leaves"] as Array).size(), 2, "duas folhas autênticas " + String(label))
		check(not (gates[label]["collider"] as CollisionShape3D).disabled, "barreira física fechada " + String(label))
	var connections: Array[Dictionary] = shell.get(&"links")
	for link: Dictionary in connections:
		var point: Vector3 = link["point"]
		var outward: Vector3 = link["out"]
		check(point.distance_to(link["resolved"]) < 0.002 and outward.dot(link["entry"]) < -0.999,
			"encaixe nativo ou manual sem folga: " + String(link["to"]))
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.4, point + Vector3.DOWN * 0.5,
			PhysicsLayers.WORLD)
		check(not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),
			"chão na junção " + String(link["to"]))


func test_refit_real_board_power_factory_workstations_cargo_and_save() -> void:
	_backup = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	_scene_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "carrega Limiar como no jogo")
	var hub := tree.current_scene as WorldRoot
	var ui := hub.find_child("LobbyHud", true, false) as LobbyHud if hub != null else null
	if ui == null:
		check(false, "HUD necessário")
		return
	ui.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(5)
	var panel := ui.get_open_panel()
	var launch := panel.find_child("Start_apollo_refit", true, false) as Button if panel != null else null
	check(launch != null and not launch.disabled, "atividade aparece na seção Campanha")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _at_scene(ID), "cartão chega ao Estaleiro, não a reaproveitamento de outra cena")
	var world := tree.current_scene as WorldRoot
	if world == null or SceneManager.get_current_scene_id() != ID:
		return
	var shell := world.get(&"refit") as Node3D
	var runner := world.get_node(^"MissionRunner") as MissionRunner
	runner.return_delay_seconds = 0.42
	check(await _stage(runner, 0), "objetivo inicial conferido")
	check(await _use(world.player, runner.find_interactable(&"refit_power")), "reator na usina combinada")
	check(await _stage(runner, 1), "porta de fábrica liberada")
	var gates: Dictionary = shell.get(&"refit_doors")
	check(await _walk(world.player, shell, &"refit_hall", Vector3(0, 0.1, 7.1),
		Vector3.FORWARD, 2.9), "atravessou porta original de 4 m a pé")
	check(await _stage(runner, 2), "gatilho físico de combate")
	var spawner := runner.get_encounter_spawner()
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 4, 225), "dois pares de hostis reais")
	for alive: Node in spawner.get_alive_enemies():
		(alive as Enemy).get_health().apply_damage(DamageInfo.create(9999.0, world.player))
	check(await _stage(runner, 3), "combate libera bancadas")
	check(await _use(world.player, runner.find_interactable(&"refit_nav")), "bancada independente de navegação")
	check_eq(runner.progress, 1, "ainda é necessário certificar medicina")
	check(await _use(world.player, runner.find_interactable(&"refit_med")), "bancada independente médica")
	check(await _stage(runner, 4), "portão de 8 m liberado")
	check(await _walk(world.player, shell, &"refit_hall", Vector3(0, 0.1, -4.9),
		Vector3.FORWARD, 2.43), "piso emendado e passagem real para carga")
	check(await _use(world.player, runner.find_interactable(&"refit_cargo")), "despacho vinculado ao terminal original de logística")
	check(await _stage(runner, 5), "despacho final liberado")
	check(await _walk(world.player, shell, &"refit_end", Vector3(0, 0.1, 2.63),
		Vector3.FORWARD, 1.76), "porta APOLLO independente abre no fim")
	for row: StringName in [&"factory", &"cargo", &"dispatch"]:
		check(bool(gates[row]["open"]) and (gates[row]["collider"] as CollisionShape3D).disabled,
			"portela original e colisor sincronizados " + String(row))
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"refit_exit")), "terminal da ponta encerra missão")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "concluída")
	check(await _at_scene(SceneIds.LOBBY), "voltou para Limiar")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 6, "mesmo inventário e recompensa persistida")


func _walk(player: Player, scene: Node3D, part: StringName, local: Vector3,
		direction: Vector3, length: float) -> bool:
	var start: Vector3 = scene.call(&"get_point", part, local)
	var outward: Vector3 = scene.call(&"get_front", part)
	var facing := Basis(Vector3.UP, atan2(outward.x, outward.z))
	var wanted := facing * direction
	player.place_at_spawn(Transform3D(facing, start))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var crossed := await wait_until(func() -> bool:
		return (player.global_position - start).dot(wanted) >= length, 110)
	release_all_input()
	return crossed and player.is_on_floor()


func _use(player: Player, terminal: Interactable) -> bool:
	if terminal == null or not terminal.is_available():
		return false
	player.place_at_spawn(Transform3D(terminal.global_basis,
		terminal.global_position + terminal.global_basis.z * 1.27 - Vector3.UP * 1.04))
	await wait_physics_frames(11)
	var interaction := player.get_interaction()
	interaction.refresh()
	return interaction.get_focused() == terminal and interaction.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.is_running() and runner.current_index == index, 235)


func _at_scene(scene_id: StringName) -> bool:
	return await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == scene_id and not SceneManager.is_changing_scene() \
			and tree.current_scene != null and GameManager.state == GameState.Id.GAMEPLAY, 2000)


func cleanup() -> void:
	if _scene_active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_scene_active = false
	super()
