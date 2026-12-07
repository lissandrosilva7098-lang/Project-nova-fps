extends TestCase

const ID := &"assault_kenney_lookout"
const BASE := "res://world/missions/kenney_lookout/kenney_lookout.tscn"
const Activities = preload("res://ui/lobby/lobby_activities.gd")
const Lookout = preload("res://world/missions/kenney_lookout/kenney_lookout.gd")
var _snapshot: Dictionary
var _inventory: Array
var _progress: Dictionary
var _active := false


func test_kenney_lookout_mounts_every_original_with_real_floor_and_guard() -> void:
	var data := DataRegistry.get_definition(MissionDefinition.CATEGORY, ID) as MissionDefinition
	var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, ID) as SceneDefinition
	check(data != null and scene != null and scene.kind == SceneDefinition.Kind.MISSION, "assalto registrado e fechado em cena própria")
	if data == null or scene == null:
		return
	check(data.validate().is_empty(), "definição de objetivos válida")
	check_eq(data.return_scene_id, SceneIds.LOBBY, "retorna a Limiar")
	check_eq(Activities.classify(data), &"assaults", "classificação de assalto")
	var room := (load(BASE) as PackedScene).instantiate() as Lookout
	add_node(room)
	await wait_physics_frames(20)
	check(room.player != null and room.player.is_on_floor(), "piso da doca suporta jogador")
	var mounted := room.layout.kit.placed
	check_eq(mounted.size(), 97, "os 97 módulos GLB Kenney estão montados em ambientes reais")
	var real: Dictionary = {}
	for raw: Node in room.find_children("*", "MultiMeshInstance3D", true, false):
		var renderer := raw as MultiMeshInstance3D
		var id: StringName = renderer.get_meta(&"kit_module", &"")
		if id != &"" and renderer.multimesh.mesh.get_surface_count() > 0:
			real[id] = true
	check_eq(real.size(), 97, "todos com malha renderizada")
	for floor: Vector3 in [Vector3(-11.0, 0, 0), Vector3(11.0, 0, 0), Vector3(0, 1.75, -9.0),
			Vector3(0, 1.75, -21.95), Vector3(0, 1.75, -25.0)]:
		var beam := PhysicsRayQueryParameters3D.create(floor + Vector3.UP * 0.70, floor - Vector3.UP,
			PhysicsLayers.WORLD)
		var hit := room.get_world_3d().direct_space_state.intersect_ray(beam)
		check(not hit.is_empty() and absf((hit.position as Vector3).y - floor.y) < 0.02, "costura física %s" % floor)
	var gate := PhysicsRayQueryParameters3D.create(Vector3(0, 2.5, -8.2), Vector3(0, 2.5, -9.6),
		PhysicsLayers.WORLD)
	check(not room.get_world_3d().direct_space_state.intersect_ray(gate).is_empty(), "bloqueio real até ler cápsula")


func test_kenney_lookout_full_activity_with_timed_hold_and_persisted_reward() -> void:
	_snapshot = LobbyTestSupport.backup()
	_inventory = PlayerData.inventory.to_save_data()
	_progress = PlayerData.progression_section.capture_state()
	LobbyTestSupport.remove_slot_files()
	var _ready_save := GameManager.prepare_lobby_save()
	_active = true
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	check(await _at_scene(SceneIds.LOBBY), "Estação Limiar carrega")
	var base := tree.current_scene as WorldRoot
	if base == null:
		return
	var hud := base.find_child("LobbyHud", true, false) as LobbyHud
	hud.open_panel(LobbyPanels.ACTIVITIES)
	await wait_frames(4)
	var panel := hud.get_open_panel()
	var assaults := panel.find_child("Tab_assaults", true, false) as Button
	check(assaults != null, "aba real de assaltos")
	if assaults == null:
		return
	assaults.pressed.emit()
	await wait_frames(2)
	var launch := panel.find_child("Start_assault_kenney_lookout", true, false) as Button
	check(launch != null and not launch.disabled and launch.is_visible_in_tree(), "cartão de assalto tem lançamento direto")
	if launch == null:
		return
	launch.pressed.emit()
	check(await _at_scene(ID), "assalto carrega a Vigília, não Revezamento")
	var world := tree.current_scene as Lookout
	if world == null:
		return
	var runner := world.mission_runner
	runner.return_delay_seconds = 0.65
	check(await _stage(runner, 0), "registro médico é objetivo inicial")
	check(not runner.find_interactable(&"lookout_extract").is_available(), "extração não está aberta cedo")
	check(await _use(world.player, runner.find_interactable(&"lookout_lifesupport")), "ação real no alojamento")
	check(await _stage(runner, 1), "hangar de triagem vem depois")
	check(await _use(world.player, runner.find_interactable(&"lookout_probe")), "cápsula reconhecida no terminal")
	check(await _stage(runner, 2), "ponte liberada")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 1.31)))
	await wait_physics_frames(12)
	Input.action_press(InputActions.MOVE_FORWARD)
	var reached := await _stage(runner, 3)
	release_all_input()
	check(reached and world.player.is_on_floor() and world.player.position.y > 1.68,
		"subiu a rampa e atravessou a comporta com os controles reais")
	if not reached:
		return
	check_eq(runner.get_checkpoint().spawn_id, &"lookout_balcony_checkpoint", "defesa tem checkpoint elevado")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 1.81, -9.80)))
	await wait_physics_frames(8)
	var frozen := runner.get_defend_elapsed()
	await wait_physics_frames(45)
	check_near(runner.get_defend_elapsed(), frozen, 0.08, "temporizador não corre fora da área")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 1.81, -14.71)))
	await wait_physics_frames(18)
	check(runner.get_defend_elapsed() > frozen, "dentro do círculo, o enlace progride")
	var seen: Dictionary = {}
	var done := await wait_until(func() -> bool:
		for raw: Node in world.encounter.get_alive_enemies():
			var enemy := raw as Enemy
			if enemy != null:
				seen[enemy.enemy_id] = true
				enemy.get_health().apply_damage(DamageInfo.create(9999.0, world.player))
		return runner.current_index == 4, 850)
	check(done, "concluiu a defesa com tempo definido")
	check(seen.has(&"cyclop") and seen.has(&"terra_oculo"), "ondas reais com dois tipos de inimigo")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	check(await _use(world.player, runner.find_interactable(&"lookout_extract")), "confirmação física da extração")
	check_eq(runner.state, MissionRunner.State.COMPLETED, "assalto encerrado pelo runner")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "crédito real de quatro fragmentos")
	check(await _at_scene(SceneIds.LOBBY), "transição retorna à Limiar")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	SaveManager.load_slot(GameManager.ACTIVE_SLOT)
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 4, "fragmentos persistidos")


func _use(player: Player, device: Interactable) -> bool:
	if device == null:
		return false
	player.place_at_spawn(Transform3D(Basis.IDENTITY, device.global_position + Vector3(0, -0.94, 1.50)))
	await wait_physics_frames(12)
	var inter := player.get_interaction()
	inter.refresh()
	return inter.get_focused() == device and inter.interact()


func _stage(runner: MissionRunner, index: int) -> bool:
	return await wait_until(func() -> bool:
		return runner.state == MissionRunner.State.RUNNING and runner.current_index == index, 420)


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
