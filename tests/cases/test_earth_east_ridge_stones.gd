extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")

func test_stone_pack_landmark_has_pbr_and_leaves_ridge_clear() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	var group := world.find_child("EastRidgeStoneLandmark", true, false) as Node3D
	check(group != null, "marco da encosta presente")
	if group == null:
		return
	var meshes := group.find_children("*", "MeshInstance3D", true, false)
	check_eq(meshes.size(), 2, "duas formas físicas distintas")
	for mesh: MeshInstance3D in meshes:
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(material != null and material.albedo_texture != null and material.normal_texture != null and material.roughness_texture != null, "PBR originais")
		check(material != null and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "rocha opaca")
		check(mesh.mesh.surface_get_array_index_len(0) <= 5100, "orçamento retriangulado")
		check(mesh.find_children("*", "CollisionShape3D", true, false).size() == 1, "colisão simples")
		var contact: Vector3 = world.call("_terrain_point", Vector2(mesh.global_position.x, mesh.global_position.z))
		check(absf(contact.y - mesh.global_position.y) < 0.20, "rocha assentada no terreno")
	var state := world.get_world_3d().direct_space_state
	var a: Vector3 = world.call("_terrain_point", Vector2(45, -30), 1.5)
	var b: Vector3 = world.call("_terrain_point", Vector2(45, -32), 1.5)
	check(state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,PhysicsLayers.WORLD)).is_empty(), "trilha fora das colisões dos rochedos")
