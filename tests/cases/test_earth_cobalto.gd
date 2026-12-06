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
	var patrol := world.get_node_or_null("PatrulhaOculoCobalto")
	check(patrol != null and patrol.get_child_count() == 2, "dois batedores reais no setor")
	if patrol != null:
		for scout: Enemy in patrol.get_children():
			check(scout.definition != null and scout.definition.id == &"terra_oculo", "não é um modelo decorativo")
			var ground: Vector3 = world.call(&"surface_point", Vector2(scout.position.x, scout.position.z))
			check(absf(scout.position.y - ground.y) < 0.5, "batedor nasce junto ao terreno")
			check(Vector2(scout.position.x, scout.position.z).distance_to(Vector2(121.0, 11.0)) > 21.0,
				"ponto inicial do batedor fica fora do refúgio")
	var panel := world.get_node_or_null("Vegetacao/VedacaoAcoCobalto")
	check(panel != null, "módulo de aço importado está realmente na entrada")
	if panel != null:
		var actual := false
		for mesh: MeshInstance3D in panel.find_children("*", "MeshInstance3D", true, false):
			for surface: int in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as ORMMaterial3D
				actual = actual or (material != null and material.orm_texture != null and material.normal_texture != null)
		check(actual, "a vedação usa material PBR e texturas reais no mundo")
