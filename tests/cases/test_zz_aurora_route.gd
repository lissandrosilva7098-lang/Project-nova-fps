extends TestCase
## Crosses both registered scenes with the actual prompt and spawn points.

func test_aurora_access_round_trip_preserves_surface_records_without_a_slot() -> void:
	var saved := LobbyTestSupport.backup()
	var saved_items := PlayerData.inventory.to_save_data()
	var saved_progress := PlayerData.progression_section.capture_state()
	LobbyTestSupport.deactivate_slot()
	SceneManager.change_scene(AuroraPassage.SURFACE, {&"spawn_id": AuroraPassage.RETURN})
	if await _wait_world(AuroraPassage.SURFACE):
		var surface := tree.current_scene as WorldRoot
		var exterior := surface.get_node_or_null(^"AuroraEntryGate") as AuroraPassage
		var director := surface.get_node_or_null(^"EarthActivities") as EarthActivityDirector
		check(exterior != null and director != null, "eclusa e diretor reais na Terra")
		_check_spawn(surface, AuroraPassage.RETURN)
		if exterior != null and director != null:
			director.record.claim(&"earth_cobalto_echo")
			if await _use_panel(surface, exterior, true):
				await _verify_interior()
	check(DataRegistry.get_definition(TravelPortDefinition.CATEGORY, AuroraPassage.STATION) == null,
		"a estação não é um destino espacial da nave")
	LobbyTestSupport.leave_current_scene(tree)
	PlayerData.inventory.load_save_data(saved_items)
	PlayerData.progression_section.restore_state(saved_progress, PlayerData.progression_section.get_section_version())
	LobbyTestSupport.restore(saved)


func _verify_interior() -> void:
	if not await _wait_world(AuroraPassage.STATION):
		return
	var below := tree.current_scene as WorldRoot
	_check_spawn(below, AuroraPassage.INGRESS)
	var passage := below.get_node_or_null(^"AuroraExitGate") as AuroraPassage
	var objectives := below.get_node_or_null(^"SectorObjectives")
	check(passage != null and objectives != null, "eclusa de volta e objetivos reais na estação")
	if passage == null or not await _use_panel(below, passage):
		return
	if not await _wait_world(AuroraPassage.SURFACE):
		return
	var surface := tree.current_scene as WorldRoot
	_check_spawn(surface, AuroraPassage.RETURN)
	var director := surface.get_node_or_null(^"EarthActivities") as EarthActivityDirector
	check(director != null and await wait_until(func() -> bool: return director.record.has_claimed(&"earth_cobalto_echo"), 40),
		"o registro de outra missão volta intacto sem depender do slot")


func _use_panel(world: WorldRoot, panel: AuroraPassage, walk_from_spawn := false) -> bool:
	var front := panel.to_global(Vector3(0.0, -0.98, 1.14))
	var look := Vector3(panel.global_position.x, front.y, panel.global_position.z)
	var actor := world.player
	var interaction := actor.get_interaction()
	if walk_from_spawn:
		var to_panel := panel.global_position - actor.global_position
		actor.global_rotation.y = atan2(-to_panel.x, -to_panel.z)
		Input.action_press(InputActions.MOVE_FORWARD, 0.80)
	else:
		actor.place_at_spawn(Transform3D(Basis.IDENTITY, front).looking_at(look))
	var focused := await wait_until(func() -> bool: return interaction.get_focused() == panel, 80)
	Input.action_release(InputActions.MOVE_FORWARD)
	if walk_from_spawn:
		check(actor.is_on_floor(), "o ramal e a rampa podem ser percorridos a pé")
	check(focused, "mira e alcance reais focam o painel " + String(panel.name))
	if not focused:
		return false
	check(interaction.interact(), "o mesmo comando de interação aciona " + String(panel.name))
	return true


func _check_spawn(world: WorldRoot, key: StringName) -> void:
	check_eq(SceneManager.get_scene_param(&"spawn_id", &""), key, "a troca entrega o identificador de spawn")
	var requested := world.call(&"_find_spawn_point", key) as SpawnPoint
	check(requested != null and world.player != null and
		world.player.global_position.distance_to(requested.global_position) < 1.8,
		"o jogador nasce no lado esperado da eclusa")


func _wait_world(id: StringName) -> bool:
	var active := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == id and not SceneManager.is_changing_scene() \
			and tree.current_scene is WorldRoot and GameManager.state == GameState.Id.GAMEPLAY, 1800)
	check(active, "transição realmente abre " + String(id))
	return active
