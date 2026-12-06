extends TestCase
## Regressão em jogo: tecidos distintos no GLB e flexão moderada do punho
## durante aquisição da pega, mira de repouso e recarga em uma arma curta e longa.


func _player() -> Player:
	add_node(make_floor())
	var scene := load("res://player/player.tscn") as PackedScene
	var player := scene.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(23)
	return player


func test_real_glove_and_cuff_use_different_material_maps() -> void:
	var player := await _player()
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	check(arms != null, "rig de primeira pessoa dedicado")
	if arms == null:
		return
	for name_key: String in ["Gloves", "GloveTextile"]:
		var mesh := arms.find_child(name_key, true, false) as MeshInstance3D
		var expected := "leather_" if name_key == "Gloves" else "textile_"
		check(mesh != null and mesh.is_visible_in_tree(), "peça visível no rig: " + name_key)
		if mesh == null:
			continue
		var m := mesh.get_active_material(0) as StandardMaterial3D
		check(m != null, "material real: " + name_key)
		if m == null:
			continue
		check(m.normal_enabled and not m.emission_enabled and m.metallic < 0.01,
			"acabamento não emissivo e não metálico: " + name_key)
		for map_item: Texture2D in [m.albedo_texture, m.normal_texture, m.roughness_texture]:
			check(map_item != null and map_item.resource_path.get_file().begins_with(expected)
				and map_item.get_size() == Vector2(1024, 1024), "mapa do material correto: " + name_key)


func test_wrist_flex_stays_bounded_for_short_and_long_weapon_through_reload() -> void:
	var player := await _player()
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "rig de mão presente")
		return
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var weapon := player.get_weapon()
	var ids: Array[StringName] = [&"nemesis_vortex", &"lumen", &"vesper"]
	weapon.set_loadout(ids)
	for id: StringName in ids:
		weapon.equip_by_id(id)
		await wait_physics_frames(23)
		check_eq(weapon.definition.id, id, "arma real equipada")
		check(_angle(skeleton, "L") < 64.0 and _angle(skeleton, "R") < 68.0,
			"punhos no repouso: %s, %.1f / %.1f" % [id, _angle(skeleton, "L"), _angle(skeleton, "R")])
		weapon.magazine = 3
		if not weapon.request_reload():
			check(false, "recarga real deve começar: " + String(id))
			continue
		var peak_left := 0.0
		var peak_right := 0.0
		for j in 42:
			await wait_physics_frames(2)
			peak_left = maxf(peak_left, _angle(skeleton, "L"))
			peak_right = maxf(peak_right, _angle(skeleton, "R"))
		check(peak_left < 65.0 and peak_right < 70.0,
			"sem dobra brusca ao tirar e recolocar o carregador: %s, %.1f / %.1f" % [id, peak_left, peak_right])
	await wait_frames(2)


func _angle(skeleton: Skeleton3D, side: String) -> float:
	var elbow := skeleton.get_bone_global_pose(skeleton.find_bone("forearm." + side)).origin
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("hand." + side)).origin
	var palm := skeleton.get_bone_global_pose(skeleton.find_bone("middle.01." + side)).origin
	return rad_to_deg((wrist - elbow).angle_to(palm - wrist))


func test_vortex_glove_has_adult_span_and_violet_magazine_indicator() -> void:
	var player := await _player()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "Vórtex real equipado")
	await wait_physics_frames(18)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for side: String in ["L", "R"]:
		var knuckle := skeleton.find_bone("middle.01." + side)
		var palm_span := skeleton.get_bone_rest(knuckle).origin.length()
		check(palm_span >= 0.108 and palm_span <= 0.116, "palma adulta esculpida: %s, %.3f m" % [side, palm_span])
	var model := weapon.get_view_model()
	var lamp := model.get_node(^"Magazine/MagazineGlow") as MeshInstance3D
	var core := model.get_node(^"Core") as MeshInstance3D
	var violet := (lamp.get_active_material(0) as StandardMaterial3D).emission
	var core_tint := (core.get_active_material(0) as StandardMaterial3D).emission
	check(violet.b > violet.r and violet.r > violet.g and absf(violet.h - core_tint.h) < 0.05,
		"placa emissiva do carregador está na mesma família violeta que o núcleo")
	check(_angle(skeleton, "L") < 40.0, "pulso de apoio alinhado no repouso: %.1f°" % _angle(skeleton, "L"))


func test_combat_finish_covers_the_whole_glove_without_retexturing_the_sleeve() -> void:
	var player := await _player()
	var rig := player.get_camera_rig().find_child("FpsArmRig", true, false)
	check(rig != null, "malha real de primeira pessoa")
	if rig == null:
		return
	var seen := 0
	for name_key: String in ["Gloves", "GloveTextile", "Suit"]:
		var mesh := rig.find_child(name_key, true, false) as MeshInstance3D
		check(mesh != null, "peça presente: " + name_key)
		if mesh == null:
			continue
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		check(mat != null and (name_key == "Suit" or mat.vertex_color_use_as_albedo), "mantém a leitura das regiões da malha")
		if mat == null:
			continue
		var maps: Array[Texture2D] = [mat.albedo_texture, mat.normal_texture, mat.roughness_texture]
		for texture: Texture2D in maps:
			check(texture != null and texture.get_size() == Vector2(1024, 1024)
				and ("_combat_" in texture.resource_path) == (name_key != "Suit"),
				"mapa Combat exclusivo da mão e do punho: " + name_key)
		if name_key != "Suit":
			seen += 1
			check(mat.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED and mat.ao_enabled
				and mat.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN,
				"canais de rugosidade e oclusão separados: " + name_key)
	check_eq(seen, 2, "couro e partes tecidas cobrem a luva")
