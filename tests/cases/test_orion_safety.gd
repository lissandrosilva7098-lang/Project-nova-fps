extends TestCase
## Valida o mesmo lobby lançado pelo menu e usado ao regressar da Terra.


func test_orion_safety_geometry_chassis_and_openings() -> void:
	var saved := LobbyTestSupport.backup()
	LobbyTestSupport.remove_slot_files()
	GameManager.prepare_lobby_save()
	SceneManager.change_scene(SceneIds.LOBBY, {&"skip_arrival": true})
	var entered := await wait_until(func() -> bool:
		return SceneManager.get_current_scene_id() == SceneIds.LOBBY and not SceneManager.is_changing_scene() \
			and GameManager.state == GameState.Id.GAMEPLAY, 1200)
	check(entered, "A Estação Limiar abriu pelo fluxo normal")
	var hub := tree.current_scene as HubWorld
	if hub != null and hub.player != null:
		await _verify_physics(hub)
		_verify_hub_finish(hub)
	LobbyTestSupport.leave_current_scene(tree)
	await wait_frames(2)
	LobbyTestSupport.restore(saved)


func _verify_physics(hub: HubWorld) -> void:
	await wait_until(func() -> bool: return hub.has_arrived(), 120)
	await wait_physics_frames(2)
	var space := hub.get_world_3d().direct_space_state
	# Raio de cada lado e a 1,8 m verifica a continuidade acima do salto,
	# inclusive nas emendas do terraço com a passarela.
	_check_hit(space, Vector3(0, 1.8, 20), Vector3(0, 1.8, 26), &"PlazaSouth")
	_check_hit(space, Vector3(21.5, 1.8, 14.0), Vector3(25, 1.8, 14.0), &"PlazaEast")
	_check_hit(space, Vector3(-21.5, 1.8, 15.0), Vector3(-25, 1.8, 15.0), &"PlazaWest")
	_check_hit(space, Vector3(12, 4.2, -44), Vector3(12, 4.2, -48), &"TerraceBackEast")
	_check_hit(space, Vector3(18.5, 4.2, -39), Vector3(22, 4.2, -39), &"TerraceSideEast")
	_check_hit(space, Vector3(1, 4.2, -66.0), Vector3(7, 4.2, -66.0), &"FarolEast")
	_check_hit(space, Vector3(-1, 4.2, -66.0), Vector3(-7, 4.2, -66.0), &"FarolWest")
	_check_hit(space, Vector3(0, 3.8, -85.5), Vector3(0, 3.8, -89.4), &"FarolBulkhead")
	_check_hit(space, Vector3(0, 10.0, -20), Vector3(0, 10.0, -34), &"Orb")
	_check_hit(space, Vector3(7.5, 2.52, -27), Vector3(4.5, 2.52, -27), &"PedestalTier0")
	_check_hit(space, Vector3(-19, .85, 16), Vector3(-19, .85, 18), &"DeskBody")
	_check_hit(space, Vector3(-7.8, 2, -1), Vector3(-7.8, -.25, -1), &"PadRampBodyEast")
	check(_ray(space, Vector3(0, 3.6, -44), Vector3(0, 3.6, -80)).is_empty(),
		"o vão da passarela não virou parede")
	check(_ray(space, Vector3(0, 3, 34), Vector3(0, -2, 34)).is_empty(),
		"não resta piso invisível atrás do limite visual")
	check(not hub.has_node(^"Colliders/BoundsWest") and not hub.has_node(^"Colliders/BoundsNorth"),
		"os antigos muros invisíveis foram retirados")

	await _verify_parked_ship(hub, space)

	var player := hub.player
	var start := Vector3(0, .10, 18.8)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, start).looking_at(start + Vector3.BACK))
	await wait_physics_frames(5)
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in range(108):
		if i == 16:
			Input.action_press(InputActions.JUMP)
		elif i == 17:
			Input.action_release(InputActions.JUMP)
		await wait_physics_frames(1)
	Input.action_release(InputActions.MOVE_FORWARD)
	check(player.global_position.z > 21.1 and player.global_position.z < 21.8,
		"o jogador pode correr e pular no mirante sem atravessar o vidro (z=%.3f)" % player.global_position.z)
	check(player.is_on_floor() and player.global_position.y > -.03, "o jogador continua sobre o piso físico")

	var ramp_start := Vector3(-6.0, .05, -1)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, ramp_start).looking_at(ramp_start + Vector3.LEFT))
	await wait_physics_frames(4)
	Input.action_press(InputActions.MOVE_FORWARD)
	for i in range(100):
		await wait_physics_frames(1)
		if player.global_position.x <= -9.1:
			break
	Input.action_release(InputActions.MOVE_FORWARD)
	check(player.global_position.x < -9.0 and player.global_position.y > .26,
		"a rampa do hangar permite subir ao disco sem saltar (x=%.3f; y=%.3f)" % [
			player.global_position.x, player.global_position.y])

	var hud := hub.get_node(^"LobbyHud") as LobbyHud
	for item: Array in [
		[Vector3(-19, .03, 15.35), Vector3.BACK, &"orion_maintenance", LobbyPanels.INVENTORY],
		[Vector3(19, .03, 15.35), Vector3.BACK, &"orion_outfit", LobbyPanels.CHARACTER],
		[Vector3(13, 2.45, -37.75), Vector3.FORWARD, &"orion_cartography", LobbyPanels.MAP],
	]:
		var position: Vector3 = item[0]
		var direction: Vector3 = item[1]
		player.place_at_spawn(Transform3D(Basis.IDENTITY, position).looking_at(position + direction))
		await wait_physics_frames(4)
		var use := player.get_interaction()
		var target := use.find_best_target() as Interactable
		check(target != null and target.interaction_id == item[2], "o terminal de %s recebe foco" % item[2])
		check(use.interact(), "a ação de jogo usa a estação")
		await wait_frames(2)
		check_eq(hud.get_open_panel_id(), item[3], "a estação abre o serviço existente")
		hud.close_panel()
		await wait_frames(2)

	var back := Vector3(-19, .03, 19.8)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, back).looking_at(back + Vector3.FORWARD))
	await wait_physics_frames(4)
	var maintenance := hub.get_node(^"Geometry/OrionSafety/Stations/Maintenance/ConsoleArea") as Interactable
	check(not maintenance.can_interact(player), "não é possível acionar o painel pelo lado de trás")



func _verify_parked_ship(hub: HubWorld, space: PhysicsDirectSpaceState3D) -> void:
	var hull := hub.get_node(^"Geometry/ParkedShip") as MeshInstance3D
	for side: float in [-1.0, 1.0]:
		# Both wing rays are outside the old three-metre-half-width box.
		_check_hit(space, hull.to_global(Vector3(4.35 * side, 2.5, 3.0)),
			hull.to_global(Vector3(4.35 * side, 1.25, 3.0)), &"ParkedShipBody")
		check(_ray(space, hull.to_global(Vector3(4.35 * side, 2.5, -.25)),
			hull.to_global(Vector3(4.35 * side, 1.25, -.25))).is_empty(),
			"o espaço livre à frente de cada asa não ficou bloqueado")
		check(_ray(space, hull.to_global(Vector3(2.8 * side, 2.5, -3.0)),
			hull.to_global(Vector3(2.8 * side, 1.25, -3.0))).is_empty(),
			"a caixa invisível antiga não impede contornar a fuselagem")

	var start := hull.to_global(Vector3(5.68, .04, 3.0))
	var direction := (hull.global_basis * Vector3.LEFT).normalized()
	hub.player.place_at_spawn(Transform3D(Basis.IDENTITY, start).looking_at(start + direction))
	await wait_physics_frames(5)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(50)
	Input.action_release(InputActions.MOVE_FORWARD)
	var stopped_x := hull.to_local(hub.player.global_position).x
	check(stopped_x > 4.7 and stopped_x < 5.62,
		"o jogador anda até a asa no jogo e não passa através dela (x local=%.2f)" % stopped_x)


func _verify_hub_finish(hub: HubWorld) -> void:
	var ambience := hub.get_node_or_null(^"Ambience") as HubAmbience
	check(ambience != null and ambience.is_playing(), "a ventilação da estação continua em laço")
	check(ambience != null and not ambience.has_node(^"SphereHum"), "a esfera central ficou silenciosa")
	check(hub.find_children("Figurant*", "Node3D", true, false).is_empty(),
		"figurantes decorativos não aparecem mais na praça nem no terraço")
	check_eq(hub.get_npcs().size(), 3, "permanecem os três NPCs com serviços")
	# As peças viram lotes na cena ativa. Leia a geometria original sem ativar
	# outro mundo; as colisões acima são verificadas na cena ativa.
	var visual_hub := (load("res://world/hub/hub_orion.tscn") as PackedScene).instantiate()
	var supports := visual_hub.get_node(^"Geometry/SkybridgeSupports") as Node3D
	var bridge := visual_hub.get_node(^"Geometry/Skybridge") as MeshInstance3D
	for suffix: String in ["West", "East"]:
		var x := -27.0 if suffix == "West" else 27.0
		var gallery_y := 10.5 if suffix == "West" else 11.7
		var bridge_end := Vector3(x, 15.5, -47)
		var gallery_end := Vector3(signf(x) * 28.8, gallery_y, -24.0)
		check(bridge.get_aabb().has_point(bridge.transform.affine_inverse() * bridge_end), "o tabuleiro original termina na junção")
		_check_geometry_point(supports, "Junction" + suffix, bridge_end)
		_check_geometry_point(supports, "Junction" + suffix, Vector3(x, 15.5, -43.1))
		_check_geometry_point(supports, "GalleryDeck" + suffix, Vector3(x, 15.5, -43.1))
		_check_geometry_point(supports, "GalleryDeck" + suffix, gallery_end)
		_check_geometry_point(supports, "Bearing" + suffix, Vector3(x, 14.6, -45.4))
		_check_geometry_point(supports, "Pylon" + suffix, Vector3(x, 14.6, -45.4))
		_check_geometry_point(supports, "Pylon" + suffix, Vector3(x, -3.45, -45.0))
		_check_geometry_point(supports, "Keel" + suffix, Vector3(x, -3.45, -45.0))
		_check_geometry_point(supports, "Keel" + suffix, Vector3(signf(x) * 19, -3.45, -44.0))
		check(hub.has_node(NodePath("Colliders/SkybridgeSupports/Pylon" + suffix + "/Shape")),
			"a coluna do corredor tem forma física")
	for index: int in range(4):
		var conifer := visual_hub.get_node(NodePath("Decor/Conifer%d" % index)) as Node3D
		check(conifer.scene_file_path.ends_with("conifer.glb"), "a conífera usa a malha botânica")
		check(visual_hub.has_node(NodePath("Decor/ConiferPlanter%d" % index)), "a conífera tem vaso apoiado")
	var ring := visual_hub.get_node(^"Geometry/FarolRingSubstructure") as Node3D
	var bridge_ring := visual_hub.get_node(^"Geometry/ArchRing") as MeshInstance3D
	for idx: int in range(0, 28, 4):
		var angle := deg_to_rad(-15.0 + (idx + .5) * 210.0 / 28.0)
		var foot := Vector3(cos(angle) * 52.5, -8.0, -92.0 - sin(angle) * 52.5)
		_check_geometry_point(ring, "PierFoot%02d" % idx, foot)
		_check_geometry_point(ring, "LowerRing%02d" % idx, foot)
		check(bridge_ring.get_aabb().grow(.03).has_point(bridge_ring.transform.affine_inverse() * foot),
			"o pé do pilar pertence ao anel original")
	_check_geometry_point(ring, "ServiceSpine", Vector3(0, -8.15, -46.0))
	_check_geometry_point(ring, "ServiceSpine", Vector3(0, -8.15, -90.0))
	_check_geometry_point(ring, "FarolAnchor", Vector3(0, -8.15, -90.0))
	visual_hub.free()


func _check_geometry_point(container: Node3D, mesh_name: String, point: Vector3) -> void:
	var mesh := container.get_node(NodePath(mesh_name)) as MeshInstance3D
	# A tolerância de 2 cm cobre o arredondamento do arquivo de cena, não vãos visíveis.
	check(mesh.get_aabb().grow(.02).has_point(mesh.transform.affine_inverse() * point), "%s cobre %s" % [mesh_name, point])


func _check_hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, expected: StringName) -> void:
	var collision := _ray(space, from, to)
	var body := collision.get("collider") as StaticBody3D
	check(body != null and body.name == expected, "%s bloqueia a travessia (encontrado: %s)" % [expected, body])


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
