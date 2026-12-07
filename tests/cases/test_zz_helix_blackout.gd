extends TestCase

const CITY := preload("res://world/missions/helix/helix_blackout.gd")
const ACTIVITY_MENU := preload("res://ui/lobby/lobby_activities.gd")
const MISSION := &"assault_helix_blackout"
const REWARD := PlayerDataService.SALVAGE_ITEM_ID


func test_helix_real_district_raid_checkpoints_and_reward() -> void:
	var saved := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	var definition := DataRegistry.get_definition(MissionDefinition.CATEGORY, MISSION) as MissionDefinition
	check(definition != null and ACTIVITY_MENU.has_direct_launch(definition), "operação independente do mundo aberto")
	check(ACTIVITY_MENU.classify(definition) == &"assaults", "o dossiê classifica a operação como Assalto")
	var menu := LobbyPanels.build(LobbyPanels.ACTIVITIES, tree)
	add_node(menu)
	var tab := menu.find_child("Tab_assaults", true, false) as Button
	if tab != null:
		tab.pressed.emit()
	var launch := menu.find_child("Start_assault_helix_blackout", true, false) as Button
	check(launch != null and launch.is_visible_in_tree(), "botão real da missão aparece na aba Assaltos")
	if launch != null:
		launch.pressed.emit()
	menu.hide()
	var arrived := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == MISSION and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, 700)
	check(arrived, "Assalto abre sua própria cena jogável")
	if arrived:
		await _play(tree.current_scene as CITY)
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(3)
	LobbyTestSupport.restore(saved)


func _play(world: CITY) -> void:
	var runner := world.mission_runner
	var arch := world.get_node(^"Arquitetura")
	var buildings := arch.get_node(^"EdificiosHelix")
	var modules: Array[ArrayMesh] = []
	for id: StringName in CITY.SITE_LAYOUT:
		var building := buildings.get_node(NodePath(String(id))) as MeshInstance3D
		if building == null:
			check(false, "edifício original presente: " + String(id))
			return
		var collider := building.get_node(^"Casco/Fachada") as CollisionShape3D
		check(collider.shape is ConcavePolygonShape3D and building.mesh.get_surface_count() > 0, "fachada original tem colisão: " + String(id))
		modules.append(building.mesh as ArrayMesh)
	check_eq(buildings.get_child_count(), 6, "todos os seis modelos do autor")
	check_eq(modules.duplicate().filter(func(m: ArrayMesh) -> bool: return modules.count(m) == 1).size(), 6,
		"seis silhuetas genuinamente distintas")
	var gate_a := arch.get_node(^"Barreira1/Collider") as CollisionShape3D
	var gate_b := arch.get_node(^"Barreira2/Collider") as CollisionShape3D
	check(not gate_a.disabled and not gate_b.disabled, "duas barreiras realmente bloqueiam a avenida")
	if not await _at_objective(runner, 0):
		return
	var dispatch := _device(world, &"helix_dispatch")
	if not await _walk_up_and_use(world, dispatch, Vector3(1.0, 0, 0.0)):
		return
	if not await _at_objective(runner, 1):
		return
	await wait_physics_frames(6)
	check(gate_a.disabled and not gate_b.disabled, "primeiro dispositivo abre só o seu acesso")
	# Cross the actual movable barrier on foot, without teletransporting
	# through the gate or injecting a synthetic area event.
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.07, -10.75)))
	await wait_physics_frames(7)
	Input.action_press(InputActions.MOVE_FORWARD)
	var reached_clinic := await _at_objective(runner, 2)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(reached_clinic and world.player.global_position.z < -18.0 and world.player.is_on_floor(),
		"andar sobre a avenida atravessa o portão e entra na clínica")
	if not reached_clinic:
		return
	check_eq(runner.get_checkpoint().spawn_id, &"helix_cp_clinic", "checkpoint ativo acompanha o combate")
	var patrol_ready := await wait_until(func() -> bool: return world.encounter.get_alive_count() == 3, 240)
	check(patrol_ready, "ronda real tem batedores e óculo")
	if not patrol_ready:
		return
	var patrol: Array[StringName] = []
	_clear_wave(world, patrol)
	check(patrol.count(&"city_soldier") == 2 and patrol.has(&"terra_oculo"), "inimigos reutilizam modelos e tipos reais")
	if not await _at_objective(runner, 3):
		return
	if not await _walk_up_and_use(world, _device(world, &"helix_workshop_link"), Vector3.LEFT):
		return
	check_eq(runner.progress, 1, "primeiro enlace físico conta só uma vez")
	check(not gate_b.disabled, "a outra via ainda é necessária")
	if not await _walk_up_and_use(world, _device(world, &"helix_transit_link"), Vector3.BACK):
		return
	if not await _at_objective(runner, 4):
		return
	check_eq(runner.get_checkpoint().spawn_id, &"helix_cp_plaza", "praça tem checkpoint próprio")
	await wait_physics_frames(7)
	check(gate_b.disabled, "os dois enlaces removem a barreira cívica")
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -49.2)))
	await wait_physics_frames(7)
	Input.action_press(InputActions.MOVE_FORWARD)
	var defense_ready := await wait_until(func() -> bool: return world.player.global_position.z < -57.0, 150)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(defense_ready and world.player.is_on_floor(), "caminhou pela segunda barreira para defender a praça")
	if not defense_ready:
		return
	var defense: Array[StringName] = []
	var defended := await wait_until(func() -> bool:
		_clear_wave(world, defense)
		return runner.current_index == 5, 1000)
	check(defended and defense.has(&"city_soldier") and defense.has(&"trilobita") and defense.has(&"cyclop"),
		"defesa completa o cronômetro e cria três reforços reais")
	if not defended:
		return
	var xp := PlayerData.progression.get_total_xp()
	var shards := PlayerData.inventory.get_amount(REWARD)
	if not await _walk_up_and_use(world, _device(world, &"helix_extract"), Vector3.BACK):
		return
	check_eq(runner.state, MissionRunner.State.COMPLETED, "interagir na torre conclui o Assalto")
	check_eq(PlayerData.progression.get_total_xp() - xp, 225, "XP real da missão")
	check_eq(PlayerData.inventory.get_amount(REWARD) - shards, 5, "fragmentos reais da recompensa")
	check(SaveManager.load_slot(GameManager.ACTIVE_SLOT), "sessão da missão tem save válido")
	check_eq(PlayerData.inventory.get_amount(REWARD) - shards, 5, "o prêmio continua salvo")


func _at_objective(runner: MissionRunner, index: int) -> bool:
	var ready := await wait_until(func() -> bool:
		return runner.current_index == index and runner.has_active_navigation_objective(), 410)
	check(ready, "objetivo da missão %d ativado" % index)
	return ready


func _device(world: CITY, id: StringName) -> Interactable:
	return world.get_node_or_null(NodePath("Dispositivos/" + String(id))) as Interactable


func _walk_up_and_use(world: CITY, device: Interactable, approach: Vector3) -> bool:
	if device == null:
		check(false, "terminal físico existe")
		return false
	var from := device.global_position + approach * 3.7
	from.y = 0.25
	var player := world.player
	player.place_at_spawn(Transform3D(Basis.looking_at(-approach), from))
	await wait_physics_frames(7)
	Input.action_press(InputActions.MOVE_FORWARD)
	var seen := await wait_until(func() -> bool:
		return player.get_interaction().find_best_target() == device, 100)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(seen and player.is_on_floor(), "dispositivo alcançado a pé: " + String(device.interaction_id))
	var interacted := seen and player.get_interaction().interact()
	check(interacted, "a interação normal usa o dispositivo")
	return interacted


func _clear_wave(world: CITY, identities: Array[StringName]) -> void:
	for raw: Node in world.encounter.get_alive_enemies():
		var actor := raw as Enemy
		if actor == null or actor.is_dead():
			continue
		identities.append(actor.enemy_id)
		actor.get_health().apply_damage(DamageInfo.create(actor.get_health().max_health * 3.0, world.player))
