extends TestCase
## Confirma montagem no lobby real, passagem e diagnóstico por input normal.

func test_apollo_bay_in_live_orion() -> void:
	var saved := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	var entered := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, 1200)
	check(entered, "Órion carrega com APOLLO")
	var hub := tree.current_scene as HubWorld
	if entered and hub != null:
		await _verify_bay(hub)
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(2)
	LobbyTestSupport.restore(saved)

func _verify_bay(hub: HubWorld) -> void:
	var bay := hub.get_node_or_null(^"Geometry/ApolloMaintenanceBay") as Node3D
	check(bay != null, "oficina instanciada no mapa em uso")
	if bay == null:
		return
	await wait_until(func() -> bool: return hub.has_arrived(), 120)
	await wait_physics_frames(3)
	var models := bay.get_node(^"Models")
	var authentic := {}
	for model in models.get_children():
		if model.scene_file_path.begins_with("res://assets/thirdparty/apollo_orion/"):
			authentic[model.scene_file_path] = true
	check_eq(authentic.size(), 5, "cinco modelos APOLLO distintos importados")
	var batching := bay.get_node(^"AlcoveBatcher") as StaticMeshBatcher
	check(batching.get_meshes_merged() > 30, "a geometria numerosa é agrupada por material na oficina")
	var work_light := bay.get_node(^"WorkLight") as OmniLight3D
	check(bay.find_children("*", "OmniLight3D", true, false).size() == 1
		and work_light.light_cull_mask == (1 << 13), "luz pontual única e restrita ao volume da oficina")
	for mesh: MeshInstance3D in batching.find_children("*", "MeshInstance3D", false, false):
		check((mesh.layers & work_light.light_cull_mask) != 0, "a malha agrupada continua recebendo a luz local")
	var vista := hub.get_node(^"OrionVistaDepth") as MeshInstance3D
	check((vista.layers & work_light.light_cull_mask) == 0, "a luz não afeta a vista ampla da estação")
	var player := hub.player
	var begin := bay.to_global(Vector3(-3.55,.10,-.8))
	player.place_at_spawn(Transform3D(Basis.IDENTITY, begin).looking_at(begin + Vector3.RIGHT))
	await wait_physics_frames(5)
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in 100:
		await wait_physics_frames(1)
		if bay.to_local(player.global_position).x > .15:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	var local := bay.to_local(player.global_position)
	check(local.x > .15 and local.y >= -.03, "é possível caminhar da praça para a oficina sem saltar %.3f" % local.x)
	var target := player.get_interaction().find_best_target() as Interactable
	check(target != null and target.interaction_id == &"orion_dock_maintenance_status",
		"o terminal é focado pelo sensor normal do jogador")
	check(player.get_interaction().interact(), "acionamento real do diagnóstico")
	var readout := bay.get_node(^"DiagnosticReadout") as Label3D
	check(readout.text.contains("PÁTIO LIBERADO"), "painel físico muda para resultado")
	(bay.get_node(^"DiagnosticReset") as Timer).timeout.emit()
	check(readout.text.contains("AGUARDANDO CONSULTA"), "o painel volta ao modo de espera")
	var space := bay.get_world_3d().direct_space_state
	for item: Array in [
		[Vector3(1.8,1.8,1.3), Vector3(3.1,1.8,1.3), &"WallPhysical"],
		[Vector3(0.0,2.5,0.0), Vector3(0.0,3.6,0.0), &"CanopyPhysical"],
		[Vector3(.5,.8,-.8),Vector3(2,.8,-.8), &"DeskPhysical"],
	]:
		var ray := PhysicsRayQueryParameters3D.create(bay.to_global(item[0]),bay.to_global(item[1]),1)
		var hit := space.intersect_ray(ray)
		var node := hit.get("collider") as Node
		check(node != null and node.name == item[2], "colisão simples em %s" % item[2])
