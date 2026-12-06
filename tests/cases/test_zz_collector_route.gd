extends TestCase
## Crosses the actual surface and collector scenes via physical interactions.

func test_collector_stays_locked_until_echo_and_returns_to_surface() -> void:
	var saved := LobbyTestSupport.backup()
	var inventory := PlayerData.inventory.to_save_data()
	var progression := PlayerData.progression_section.capture_state()
	# Keep the save file untouched; the same trip must work if Android storage
	# is unavailable, including the progress handoff back to the surface.
	LobbyTestSupport.deactivate_slot()
	SceneManager.change_scene(CollectorGate.SURFACE, {&"spawn_id": CollectorGate.RETURN_AT})
	if await _wait_for_world(CollectorGate.SURFACE):
		var surface := tree.current_scene as WorldRoot
		var entry := surface.get_node_or_null(^"CollectorEntryGate") as CollectorGate
		var director := surface.get_node_or_null(^"EarthActivities") as EarthActivityDirector
		check(entry != null and director != null, "a Várzea tem console físico e atividades")
		if entry != null and director != null:
			check(not entry.has_access() and entry.prompt_text.contains("Eco da Várzea"), "o selo indica o requisito real")
			_reach_console(surface, entry)
			await _await_console_focus(surface, entry, "o jogador foca o console selado da superfície")
			surface.player.get_interaction().interact()
			await wait_frames(3)
			check_eq(SceneManager.get_current_scene_id(), CollectorGate.SURFACE, "interagir com painel selado não troca a cena")
			if await _complete_echo(surface, director):
				check(entry.has_access(), "o registro real da missão libera o elevador")
				_reach_console(surface, entry)
				await _await_console_focus(surface, entry, "o jogador foca o mesmo console após concluir Eco")
				check(surface.player.get_interaction().interact(), "Interagir despacha a descida")
				if await _wait_for_world(CollectorGate.CHAMBER):
					var below := tree.current_scene as WorldRoot
					var exit_gate := below.get_node_or_null(^"CollectorExitGate") as CollectorGate
					_check_spawn(below, CollectorGate.ENTER_AT)
					check(exit_gate != null and exit_gate.has_access(), "a saída não depende de condição de missão")
					if exit_gate != null:
						_reach_console(below, exit_gate)
						await _await_console_focus(below, exit_gate, "o jogador foca o console real da câmara")
						check(below.player.get_interaction().interact(), "Interagir no painel inferior despacha a subida")
						if await _wait_for_world(CollectorGate.SURFACE):
							surface = tree.current_scene as WorldRoot
							_check_spawn(surface, CollectorGate.RETURN_AT)
							entry = surface.get_node_or_null(^"CollectorEntryGate") as CollectorGate
							check(entry != null and entry.has_access(), "retornar preserva o Eco concluído sem exigir escrita no slot")
	check(DataRegistry.get_definition(TravelPortDefinition.CATEGORY, CollectorGate.CHAMBER) == null,
		"o coletor não aparece na carta de navegação da nave")
	LobbyTestSupport.leave_current_scene(tree)
	PlayerData.inventory.load_save_data(inventory)
	PlayerData.progression_section.restore_state(progression, PlayerData.progression_section.get_section_version())
	LobbyTestSupport.restore(saved)


func _complete_echo(surface: WorldRoot, director: EarthActivityDirector) -> bool:
	var start: Interactable = director._starts[CollectorGate.ECHO_ID]["terminal"]
	var reward := PlayerDataService.SALVAGE_ITEM_ID
	if PlayerData.inventory.get_addable_amount(reward, 1) == 0:
		PlayerData.inventory.remove_item(reward, 1)
	start.interact(surface.player)
	for id: StringName in [&"earth_cobalto_sensor", &"earth_cobalto_recorder", &"earth_cobalto_uplink"]:
		var active := await wait_until(func() -> bool:
			var device := director.mission_runner.find_interactable(id)
			return device != null and device.can_interact(surface.player), 180)
		check(active, "estação do Eco liberada: " + String(id))
		if not active:
			return false
		director.mission_runner.find_interactable(id).interact(surface.player)
	var claimed := await wait_until(func() -> bool: return director.record.has_claimed(CollectorGate.ECHO_ID), 180)
	check(claimed, "o Eco da Várzea completo produz o registro de conclusão existente")
	return claimed


func _reach_console(world: WorldRoot, gate: CollectorGate) -> void:
	var position := gate.global_position + Vector3(0.0, -0.88, 1.42)
	world.player.place_at_spawn(Transform3D(Basis.IDENTITY, position))


func _await_console_focus(world: WorldRoot, gate: CollectorGate, message: String) -> void:
	var interaction := world.player.get_interaction()
	# Runtime scanning is periodic (physics), not one scan per rendered frame.
	# Do not force refresh: this also verifies the ordinary HUD prompt path.
	var found := await wait_until(func() -> bool: return interaction.get_focused() == gate, 30)
	check(found, message + " (distância ao painel: %.2f m)" % world.player.global_position.distance_to(gate.global_position))


func _check_spawn(world: WorldRoot, id: StringName) -> void:
	var point: SpawnPoint = null
	for node: Node in tree.get_nodes_in_group(&"spawn_points"):
		if node is SpawnPoint and world.is_ancestor_of(node) and (node as SpawnPoint).spawn_id == id:
			point = node as SpawnPoint
			break
	check_eq(SceneManager.get_scene_param(&"spawn_id", &""), id, "a troca solicita o spawn certo")
	check(point != null and world.player.global_position.distance_to(point.global_position) < 2.0,
		"o jogador realmente aparece no ponto " + String(id))


func _wait_for_world(id: StringName) -> bool:
	var loaded := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() \
			and tree.current_scene is WorldRoot and GameManager.state == GameState.Id.GAMEPLAY, 1800)
	check(loaded, "o mundo " + String(id) + " abriu pela transição existente")
	return loaded
