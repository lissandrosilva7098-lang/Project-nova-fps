extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")


func test_cobalto_routes_join_existing_terra_without_terrain_changes() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(3)
	for marker: StringName in [&"cobalto", &"cobalto_refuge", &"cobalto_threshold", &"lab_surface", &"forest_patrol"]:
		check(world.call(&"get_anchor", marker) is Marker3D, "marcador navegável: %s" % marker)
	var routes: Array = [
		[Vector2(65, 0), Vector2(77, 13), Vector2(88, 22), Vector2(108, 26), Vector2(121, 43)],
		[Vector2(108, 26), Vector2(112, 15), Vector2(121, 11)]]
	for route: Array in routes:
		check(route.size() > 2, "trilha segue múltiplos pontos")
		for i: int in range(route.size() - 1):
			var previous := Vector3.ZERO
			for j: int in 13:
				var p: Vector2 = route[i].lerp(route[i + 1], float(j) / 12.0)
				var ground: Vector3 = world.call(&"surface_point", p)
				var ray := PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 0.5,
					ground - Vector3.UP * 0.5, PhysicsLayers.WORLD)
				var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
				check(not hit.is_empty(), "chão sólido em %s" % p)
				if j > 0:
					var run := Vector2(ground.x - previous.x, ground.z - previous.z).length()
					check(absf(ground.y - previous.y) <= run * 0.82, "inclinação transitável")
				previous = ground
	check(world.get_node_or_null("Instalacoes/Entrada do coletor lacrado") is MeshInstance3D,
		"boca física do setor futuro, ainda selada")


func test_player_can_walk_cobalto_slope_and_refuge_detour() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	if world.player == null:
		check(false, "personagem no mapa")
		return
	for leg: Array in [[Vector2(65, 0), Vector2(77, 13)], [Vector2(112, 15), Vector2(121, 11)]]:
		var a: Vector3 = world.call(&"surface_point", leg[0], 0.1)
		var target: Vector3 = world.call(&"surface_point", leg[1], 0.1)
		var forward := Vector3(target.x - a.x, 0.0, target.z - a.z).normalized()
		world.player.place_at_spawn(Transform3D(Basis.looking_at(forward), a))
		await wait_physics_frames(9)
		Input.action_press(InputActions.MOVE_FORWARD)
		await wait_physics_frames(104)
		release_all_input()
		var moved := world.player.global_position - a
		check(moved.dot(forward) > 5.0 and world.player.is_on_floor(),
			"corredor permite caminhar de verdade até o próximo ponto: %s" % moved)


func test_cobalto_real_scouts_and_steel_are_bound_to_the_world() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(3)
	var patrol := world.get_node_or_null("PatrulhasLocais")
	check(patrol != null and patrol.has_node("PatrulhaOculoCobalto"), "base fixa de Cobalto integra o mapa")
	if patrol != null:
		var roster: Array[StringName] = patrol.roster_at(&"PatrulhaOculoCobalto")
		check_eq(roster.count(&"terra_oculo"), 2, "dois batedores reais prontos para a aproximação")
		check_eq(patrol.living_at(&"PatrulhaOculoCobalto").size(), 0, "batedores não aparecem no pouso")
		var approach: Vector3 = world.call(&"surface_point", Vector2(102.0, 68.0), 0.21)
		world.player.place_at_spawn(Transform3D(Basis.IDENTITY, approach))
		check(await wait_until(func() -> bool:
			return patrol.living_at(&"PatrulhaOculoCobalto").size() == roster.size(), 60),
			"todos os guardas saem dos pontos físicos após a aproximação")
		var scouts := 0
		for scout: Enemy in patrol.living_at(&"PatrulhaOculoCobalto"):
			if scout.enemy_id != &"terra_oculo":
				continue
			scouts += 1
			var ground: Vector3 = world.call(&"surface_point", Vector2(scout.global_position.x, scout.global_position.z))
			check(absf(scout.global_position.y - ground.y) < 0.5, "batedor nasce junto ao terreno")
			check(Vector2(scout.global_position.x, scout.global_position.z).distance_to(Vector2(121.0, 11.0)) > 21.0,
				"ponto inicial do batedor fica fora do refúgio")
		check_eq(scouts, 2, "dois modelos com definição de batedor")
	var panel := world.get_node_or_null("Vegetacao/VedacaoAcoCobalto")
	check(panel != null, "módulo de aço importado está realmente na entrada")
	if panel != null:
		var actual := false
		for mesh: MeshInstance3D in panel.find_children("*", "MeshInstance3D", true, false):
			for surface: int in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as ORMMaterial3D
				actual = actual or (material != null and material.orm_texture != null and material.normal_texture != null)
		check(actual, "a vedação usa material PBR e texturas reais no mundo")


func test_cobalto_refuge_has_a_supported_floor_roof_and_clear_entrance() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(4)
	var center: Vector3 = world.call(&"surface_point", Vector2(121, 11))
	var space := world.get_world_3d().direct_space_state
	var roof := PhysicsRayQueryParameters3D.create(center + Vector3.UP * 4.0,
		center + Vector3.UP * 1.9, PhysicsLayers.WORLD)
	var floor_ray := PhysicsRayQueryParameters3D.create(center + Vector3.UP,
		center - Vector3.UP, PhysicsLayers.WORLD)
	var entry := PhysicsRayQueryParameters3D.create(center + Vector3(-3.4, 1.3, 0),
		center + Vector3(0.0, 1.3, 0), PhysicsLayers.WORLD)
	var back := PhysicsRayQueryParameters3D.create(center + Vector3(0.0, 1.3, 0),
		center + Vector3(3.1, 1.3, 0), PhysicsLayers.WORLD)
	check(not space.intersect_ray(roof).is_empty(), "cobertura apoiada e física")
	check(not space.intersect_ray(floor_ray).is_empty(), "piso sólido contínuo")
	check(space.intersect_ray(entry).is_empty(), "entrada tem altura e passagem livre")
	check(not space.intersect_ray(back).is_empty(), "abrigo tem fundos, sem atravessar a parede")


func test_cobalto_station_porch_is_clear_and_collector_door_is_solid() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(4)
	var station: Vector3 = world.call(&"surface_point", Vector2(111, 31))
	var threshold: Vector3 = world.call(&"surface_point", Vector2(121, 44))
	var space := world.get_world_3d().direct_space_state
	for height: float in [0.65, 1.45, 2.05]:
		var line := Vector3(0, height, 0)
		var porch := PhysicsRayQueryParameters3D.create(station + line - Vector3.BACK * 2.0,
			station + line + Vector3.BACK * 2.0, PhysicsLayers.WORLD)
		check(space.intersect_ray(porch).is_empty(), "o pórtico mantém um corredor útil")
		var door := PhysicsRayQueryParameters3D.create(threshold + line - Vector3.BACK * 2.0,
			threshold + line + Vector3.BACK * 2.0, PhysicsLayers.WORLD)
		check(not space.intersect_ray(door).is_empty(), "a vedação não substitui o elevador")
	var gate := world.get_node_or_null("CollectorEntryGate") as Node3D
	check(gate != null and gate.position.x > threshold.x + 2.0, "terminal continua lateral e alcançável")
