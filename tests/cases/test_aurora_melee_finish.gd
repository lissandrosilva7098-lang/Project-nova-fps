extends TestCase

const INSPECTION := preload("res://weapons/models/eclipse_glaive_inspection.tscn")


func test_woven_katana_imports_as_textile_not_plastic() -> void:
	if not PlayerKatana.model_is_available():
		return
	var prop := (load(PlayerKatana.MODEL_PATH) as PackedScene).instantiate() as Node3D
	add_node(prop)
	var part: MeshInstance3D = prop.find_children("*", "MeshInstance3D", true, false)[0]
	var cloth_count := 0
	var edge_found := false
	for slot: int in part.mesh.get_surface_count():
		var m := part.get_active_material(slot) as StandardMaterial3D
		if m.resource_name.begins_with("06") or m.resource_name.begins_with("07"):
			cloth_count += 1
			check(m.albedo_texture != null and m.normal_texture != null and m.normal_enabled,
				"tecido importa textura e microrrelevo reais no GLB em execução")
			check_near(m.metallic, 0.0, 0.01, "a trama não é metal")
			check(m.roughness > 0.60, "a trama é mais fosca que o gume")
		if m.resource_name.begins_with("02"):
			edge_found = m.metallic > 0.80 and m.roughness < 0.30
	check_eq(cloth_count, 2, "duas faces da trama recebem o acabamento")
	check(edge_found, "gume permanece distinto do aço acetinado e da trama")


func test_eclipse_material_finish_is_instance_local_keeps_pbr_and_tempers_glare() -> void:
	var prop := INSPECTION.instantiate() as Node3D
	add_node(prop)
	var finish_count := 0
	var mapped_count := 0
	var violet_count := 0
	var original_scene := (load("res://assets/models/weapons/eclipse/eclipse_glaive.glb") as PackedScene).instantiate()
	add_node(original_scene)
	var original_parts := original_scene.find_children("*", "MeshInstance3D", true, false)
	var finished_parts := prop.find_children("*", "MeshInstance3D", true, false)
	check_eq(finished_parts.size(), original_parts.size(), "número de partes preservado")
	for i: int in finished_parts.size():
		var part := finished_parts[i] as MeshInstance3D
		var original := original_parts[i] as MeshInstance3D
		check_eq(part.get_aabb(), original.get_aabb(), "nenhuma alteração da silhueta ou dimensões")
		for slot: int in part.mesh.get_surface_count():
			var src := original.mesh.surface_get_material(slot) as StandardMaterial3D
			var new := part.get_active_material(slot) as StandardMaterial3D
			if new == null or src == null:
				continue
			finish_count += 1
			check(src != new and new.metallic_specular < src.metallic_specular, "reflexo amortecido sem alterar o GLB")
			if src.albedo_texture != null and src.normal_texture != null:
				mapped_count += 1
				check(src.albedo_texture == new.albedo_texture and src.normal_texture == new.normal_texture
					and src.roughness_texture == new.roughness_texture, "mapas PBR originais preservados")
			if src.emission_enabled:
				violet_count += 1
				check(new.emission_enabled and new.emission == src.emission
					and new.emission_energy_multiplier < src.emission_energy_multiplier
					and new.emission_energy_multiplier > 0.70, "filete violeta preservado com leitura menos estourada")
	check_eq(finish_count, 12, "acabamento aplicado à haste e à cabeça inteiras")
	check_eq(mapped_count, 4, "materiais mapeados continuam nas duas partes")
	check(violet_count >= 2, "geometria violeta continua ativa")


func test_eclipse_blade_head_is_visible_and_handle_stays_on_palm() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	var saved := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, &"eclipse_glaive")
	await wait_physics_frames(32)
	var katana := player.get_node("Katana") as PlayerKatana
	check(katana.toggle_drawn(), "Eclipse saca o modelo original")
	await wait_physics_frames(18)
	var model := katana.get_fps_blade()
	if model != null:
		var camera := player.get_camera_rig().get_camera()
		var head := model.find_child("*Crescente*", true, false) as MeshInstance3D
		check(head != null and head.is_visible_in_tree(), "cabeça da Eclipse é a malha real")
		if head != null:
			var center := head.to_global(head.get_aabb().get_center())
			check(camera.is_position_in_frustum(center), "a cabeça da Eclipse aparece em primeira pessoa")
			check(model.to_local(center).z < -0.60, "a lâmina aponta para a frente da empunhadura")
		var arm := player.find_child("FpsArmRig", true, false)
		var sk := arm.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var palm := sk.to_global(sk.get_bone_global_pose(sk.find_bone(&"hand.R")) * FpsArmRig.RIGHT_PALM)
		check(model.global_position.distance_to(palm) < 0.025, "cabo segue a palma em primeira pessoa")
	else:
		check(false, "lâmina de primeira pessoa presente após sacar")
	katana.cancel()
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, saved)
