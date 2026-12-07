extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")

func test_walkable_city_has_authored_silhouettes_collision_and_clear_street() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	var district := world.find_child("DistritoHelix", true, false)
	check(district != null, "Distrito Hélix integrado ao mapa")
	if district == null:
		return
	var meshes := district.find_children("*", "MeshInstance3D", true, false)
	check_eq(meshes.size(), 6, "seis edifícios diferentes do kit")
	var triangles := 0
	var shapes := {}
	var glows := 0
	for building: MeshInstance3D in meshes:
		shapes[building.get_aabb().size] = true
		check(building.get_node_or_null("ExteriorCollision") is StaticBody3D, "colisão externa de %s" % building.name)
		for i: int in building.mesh.get_surface_count():
			triangles += building.mesh.surface_get_array_index_len(i) / 3
			var material := building.mesh.surface_get_material(i) as StandardMaterial3D
			if material != null and material.emission_enabled:
				glows += 1
	check_eq(shapes.size(), 6, "silhuetas variadas")
	check(triangles > 6200 and triangles < 8000 and glows >= 6, "geometrias originais e fachadas emissivas com orçamento móvel")
	var state := world.get_world_3d().direct_space_state
	var previous := Vector3.ZERO
	for point: Vector2 in [Vector2(38, 11), Vector2(39, 16), Vector2(40, 21), Vector2(41, 28), Vector2(44.5, 31),
			Vector2(48, 34), Vector2(50, 38), Vector2(51, 42), Vector2(51, 52), Vector2(51, 62), Vector2(51, 73), Vector2(51, 79)]:
		var contact: Vector3 = world.call("surface_point", point, 0.0)
		var down := PhysicsRayQueryParameters3D.create(contact + Vector3.UP * 3.0, contact - Vector3.UP, PhysicsLayers.WORLD)
		var hit := state.intersect_ray(down)
		check(not hit.is_empty(), "piso contínuo em %s" % point)
		if hit.is_empty():
			continue
		var start: Vector3 = hit.position + Vector3.UP * 1.25
		if previous != Vector3.ZERO:
			var delta := start - previous
			check(absf(delta.y) < Vector2(delta.x, delta.z).length() * 0.64, "subida caminhável")
			var forward := PhysicsRayQueryParameters3D.create(previous, start, PhysicsLayers.WORLD)
			check(state.intersect_ray(forward).is_empty(), "passagem livre em %s" % point)
		previous = start
	if world.player == null:
		check(false, "personagem necessário para teste de caminhada")
		return
	var entry: Vector3 = world.call("surface_point", Vector2(51, 39), 0.18)
	world.player.place_at_spawn(Transform3D(Basis(Vector3.UP, PI), entry))
	await wait_physics_frames(12)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(160)
	release_all_input()
	check(world.player.global_position.z > 48.0 and absf(world.player.global_position.x - 51.0) < 1.0, "personagem atravessa a entrada e avança pela rua")
	check(world.player.is_on_floor(), "personagem permanece no chão")
