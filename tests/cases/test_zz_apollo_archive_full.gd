extends TestCase

const ID := &"apollo_archive_full"
const MAP := preload("res://world/missions/apollo_archive_full/apollo_archive_full.tscn")
var _backup: Dictionary
var _inventory: Array
var _progression: Dictionary
var _scene_active := false


func test_full_apollo_archive_six_original_rooms_and_physics_ports() -> void:
	var world := MAP.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(17)
	check(world.player != null and world.player.is_on_floor(), "jogador sobre o piso da cúpula")
	var station: Node3D = world.get(&"station")
	var branch: Dictionary = station.get(&"rooms")
	check_eq(branch.size(), 7, "cúpula e seis ambientes")
	check_eq(station.call(&"get_modules_used"), 28, "28 originais nativos distintos realmente usados")
	for prop: String in ["Lager_Regalkiste", "Lager_Seitenregalbox", "Neu_Fluessigkeitskanister", "Neu_Versorgungsfass"]:
		check(station.find_child(prop, true, false) != null, "prop independente extra montado: " + prop)
	for item: StringName in [&"cupula", &"engenharia", &"seguranca", &"enfermaria", &"deposito", &"comando", &"sanitario"]:
		var sector: Dictionary = branch[item]
		var holder := sector["root"] as Node3D
		check(String(holder.get_meta(&"source_path", "")).contains("/apollo_native/02_Raummodule/"),
			"malha original da sala " + String(item))
		check(int(holder.get_meta(&"material_batches", 0)) > 0, "batched GLTF original " + String(item))
	var safety_leaves: Array = branch[&"seguranca"]["leaves"]
	check_eq(safety_leaves.size(), 2, "duas folhas originais preservadas na eclusa de segurança")
	var links: Array[Dictionary] = station.get(&"links")
	check(links.size() >= 18, "ramificações ligadas à cúpula")
	var spaces := world.get_world_3d().direct_space_state
	for link: Dictionary in links:
		var point: Vector3 = link["point"]
		var heading: Vector3 = link["out"]
		check(point.distance_to(link["resolved"]) < 0.002 and heading.dot(link["entry"]) < -0.999,
			"portas originais com posição e orientação opostas")
		var entrance := PhysicsRayQueryParameters3D.create(point - heading * 0.51 + Vector3.UP * 1.12,
			point + heading * 0.54 + Vector3.UP * 1.12, PhysicsLayers.WORLD)
		var expected_closed: bool = link["to"] == &"seguranca"
		check_eq(not spaces.intersect_ray(entrance).is_empty(), expected_closed, "passagem de %s para %s" % [link["from"], link["to"]])
		for shift: float in [-0.62, 0.0, 0.62]:
			var foot := point + heading * shift
			var floor_query := PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.31,
				foot + Vector3.DOWN * 0.19, PhysicsLayers.WORLD)
			check(not spaces.intersect_ray(floor_query).is_empty(), "piso no encontro %s" % link["to"])


func test_full_apollo_archive_real_board_mission_and_persistent_reward() -> void:
	_backup = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progression = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	_scene_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "Limiar abre com o fluxo real")
	var hub := tree.current_scene as WorldRoot
	var lobby := hub.find_child("LobbyHud", true, false) as LobbyHud if hub != null else null
	check(lobby != null, "HUD existente")
	if lobby == null:
		return
	lobby.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(5)
	var panel := lobby.get_open_panel()
	var card := panel.find_child("Start_apollo_archive_full", true, false) as Button if panel != null else null
	check(card != null and not card.disabled, "campanha registrada em Atividades")
	if card == null:
		return
	card.pressed.emit()
	check(await _at_scene(ID), "lançamento usa o mapa dedicado")
	var world := tree.current_scene as WorldRoot
	if world == null or SceneManager.get_current_scene_id() != ID:
		return
	var station := world.get(&"station") as Node3D
	var runner := world.get_node(^"MissionRunner") as MissionRunner
	runner.return_delay_seconds = 0.5
	check(await _stage(runner, 0), "dois pontos de triagem aparecem")
	check(await _use(world.player, runner.find_interactable(&"archivist_wash")), "sanitário tem interação real")
	check_eq(runner.progress, 1, "um circuito sozinho não basta")
	check(await _use(world.player, runner.find_interactable(&"archivist_med")), "prontuário na enfermaria nativa")
	check(await _stage(runner, 1), "dois registros liberam engenharia")
	check(await _use(world.player, runner.find_interactable(&"archivist_energy")), "barramento na sala de engenharia")
	check(await _stage(runner, 2), "energia libera comando")
	var branches: Dictionary = station.get(&"rooms")
	var leaves: Array = branches[&"seguranca"]["leaves"]
	var leaf := leaves[0] as Node3D if not leaves.is_empty() else null
	var closed := leaf.position if leaf != null else Vector3.ZERO
	check(await _use(world.player, runner.find_interactable(&"archivist_command")), "comando libera a porta física")
	check(await _stage(runner, 3), "entre no posto de segurança")
	var outside: Vector3 = station.call(&"get_point", &"seguranca", Vector3(0, 0.091, 5.48))
	var out: Vector3 = station.call(&"get_front", &"seguranca")
	var yaw := atan2(out.x, out.z)
	world.player.place_at_spawn(Transform3D(Basis(Vector3.UP, yaw), outside))
	await wait_physics_frames(10)
	Input.action_press(InputActions.MOVE_FORWARD)
	var admitted := await _stage(runner, 4)
	release_all_input()
	check(admitted and world.player.is_on_floor(), "atravessa porta nativa a pé")
	await wait_physics_frames(32)
	check(leaf != null and leaf.position.distance_to(closed) > 0.97, "folha original deslizou, não apenas a física")
	var spawner := runner.get_encounter_spawner()
	check(await wait_until(func() -> bool: return spawner.get_alive_count() == 3, 180), "onda real de segurança")
	for mob: Node in spawner.get_alive_enemies():
		(mob as Enemy).get_health().apply_damage(DamageInfo.create(9999.0, world.player))
	check(await _stage(runner, 5), "combate libera depósito")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"archivist_dispatch")), "envio físico no depósito")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "campanha conclui")
	check(await _at_scene(SceneIds.LOBBY), "extração retorna à Limiar")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 6, "seis fragmentos no save recarregado")


func _use(player: Player, device: Interactable) -> bool:
	if device == null or not device.is_available():
		return false
	var at := device.global_position + device.global_basis.z * 1.2 - Vector3.UP * 1.03
	player.place_at_spawn(Transform3D(device.global_basis, at))
	await wait_physics_frames(11)
	var interaction := player.get_interaction()
	interaction.refresh()
	return interaction.get_focused() == device and interaction.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.is_running() and runner.current_index == index, 245)


func _at_scene(id: StringName) -> bool:
	return await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() \
			and tree.current_scene != null and GameManager.state == GameState.Id.GAMEPLAY, 2200)


func cleanup() -> void:
	if _scene_active:
		LobbyTestSupport.leave_current_scene(tree)
		LobbyTestSupport.restore(_backup)
		if SaveManager.get_active_slot() <= 0:
			PlayerData.inventory.load_save_data(_inventory)
			PlayerData.progression_section.restore_state(_progression, PlayerData.progression_section.get_section_version())
		_scene_active = false
	super()
