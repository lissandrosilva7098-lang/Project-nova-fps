extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")

func test_service_cabinet_has_real_mobile_mesh_and_clear_approach() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	var cabinet := world.find_child("BastilleServiceCupboard", true, false) as Node3D
	check(cabinet != null, "armário importado na Bastilha")
	if cabinet == null:
		return
	var meshes := cabinet.find_children("*", "MeshInstance3D", true, false)
	if cabinet is MeshInstance3D:
		meshes.push_front(cabinet)
	check_eq(meshes.size(), 1, "uma malha, sem peças decorativas extras")
	if not meshes.is_empty():
		var mesh := meshes[0] as MeshInstance3D
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		check(mat != null and mat.albedo_texture != null and mat.normal_texture != null and mat.roughness_texture != null, "PBR vinculado")
		check(mesh.mesh.surface_get_array_index_len(0) < 3000, "até 1.000 triângulos")
	var state := world.get_world_3d().direct_space_state
	var center := cabinet.global_position + Vector3.UP * 0.8
	var query := PhysicsRayQueryParameters3D.create(center + Vector3.FORWARD * -1.2, center, PhysicsLayers.WORLD)
	var hit := state.intersect_ray(query)
	check(hit.get("collider") == cabinet.get_node_or_null("CabinetCollision"), "colisão simplificada alcança o modelo")
	var lane := center + Vector3(2.0, 0, 4.0)
	var clear := PhysicsRayQueryParameters3D.create(lane, lane + Vector3(0, 0, 2), PhysicsLayers.WORLD)
	check(state.intersect_ray(clear).is_empty(), "acesso ao posto de comando continua livre")

func test_conifer_shrub_has_masked_material_and_local_visibility_budget() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	var batches := world.find_children("SubBosqueConiferas*", "MultiMeshInstance3D", true, false)
	check(not batches.is_empty() and batches.size() <= 42, "variação aparece no mapa em lotes limitados")
	var needles := false
	var budget_ok := true
	for node: Node in batches:
		var batch := node as MultiMeshInstance3D
		budget_ok = budget_ok and batch.multimesh.instance_count == 1 and is_equal_approx(batch.visibility_range_end, 64.0)
		budget_ok = budget_ok and batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := batch.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			needles = needles or (mat.albedo_texture != null and mat.normal_texture != null)
	check(budget_ok, "uma instância por peça/região, sem sombra dinâmica")
	check(needles, "folhas texturizadas usam recorte alfa")
