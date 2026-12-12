extends TestCase
## Exercita uma instância real do Player/GLB, não um mock do esqueleto.

const SCENE := preload("res://player/player.tscn")


func _spawn() -> Player:
	add_node(make_floor())
	var player := SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)))
	await wait_physics_frames(35)
	return player


func test_equipped_arms_fit_grip_and_follow_actual_shot_and_reload() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	var weapon := player.get_weapon()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	check(arms != null and arms.is_visible_in_tree(), "braços com rig e malha são visíveis na partida")
	if arms == null:
		return
	check_eq(arms.get_clip(), &"fp_idle", "clipe de repouso importado está tocando")
	var bones := arms.find_children("*", "Skeleton3D", true, false)
	check_eq(bones.size(), 1, "rig dedicado à câmera, não é o corpo inteiro")
	var model := weapon.get_view_model()
	var grip := model.get_node_or_null("GripRight") as Node3D
	if bones.is_empty() or grip == null:
		check(false, "o equipamento tem esqueleto e ponto de encaixe")
		return
	var skeleton := bones[0] as Skeleton3D
	var grip_bone := skeleton.find_bone(&"fp_weapon")
	check(grip_bone >= 0, "osso de encaixe existe")
	if grip_bone < 0:
		return
	var grip_world := skeleton.to_global(skeleton.get_bone_global_pose(grip_bone).origin)
	check(grip_world.distance_to(grip.global_position) < 0.025, "mão principal acompanhando o encaixe da arma")
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(3)
	Input.action_release(InputActions.FIRE)
	check_eq(arms.get_clip(), &"fp_fire", "disparo real toca o clipe do gatilho")
	await wait_physics_frames(20)
	weapon.magazine -= 1
	Input.action_press(InputActions.RELOAD)
	await wait_physics_frames(2)
	Input.action_release(InputActions.RELOAD)
	var half := int(weapon.definition.reload_seconds * 60.0 * 0.5)
	await wait_physics_frames(half)
	check(weapon.is_reloading(), "recarga real ainda em curso")
	check_eq(arms.get_clip(), &"fp_reload", "animação de mão acompanha a recarga")
	check_near(arms.get_clip_position(), 1.8 * weapon.get_reload_progress(), 0.10, "relógio visual segue o progresso da arma")
	await wait_physics_frames(half + 25)
	check_eq(arms.get_clip(), &"fp_idle", "repouso reaparece ao concluir a recarga")
	player.set_combat_enabled(false)
	await wait_physics_frames(4)
	check(not arms.is_visible_in_tree(), "sem braços de combate no hub seguro")


func test_swap_lowers_weapon_and_arms_then_new_model_is_ready() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "braços presentes")
		return
	var alternate: StringName = &"nemesis_vortex" if weapon.definition.id != &"nemesis_vortex" else &"zephyr_pulse"
	weapon.set_loadout([weapon.definition.id, alternate])
	var previous := weapon.get_view_model()
	check(weapon.switch_to_slot(1), "comando real inicia troca")
	await wait_physics_frames(5)
	check_eq(arms.get_clip(), &"fp_equip", "clipe de equipar toca durante a troca")
	await wait_physics_frames(55)
	check(weapon.get_view_model() != previous and weapon.definition.id == alternate, "equipamento trocou")
	check_eq(arms.get_clip(), &"fp_idle", "mãos retornam ao repouso com a nova arma")


func test_vesper_support_skin_has_no_stretched_triangles_during_repeated_shots() -> void:
	var player := await _spawn()
	player.place_at_spawn(Transform3D(Basis(Vector3.UP, 1.1), Vector3(126.0, 10.0, -30.0)))
	var weapon := player.get_weapon()
	weapon.set_loadout([&"vesper"])
	check(weapon.equip_by_id(&"vesper"), "a Vésper das capturas foi equipada")
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "rig FPS presente")
		return
	var skeleton := arms.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		var skeletons := arms.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			skeleton = skeletons[0] as Skeleton3D
	var suit := arms.find_child("NOVA_R216_Mangas_e_Luvas", true, false) as MeshInstance3D
	check(skeleton != null and suit != null and suit.skin != null, "manga visível usa a pele importada")
	if skeleton == null or suit == null or suit.skin == null:
		return
	check(suit.lod_bias >= 64.0, "vista próxima não simplifica a topologia da manga")
	var cloth := _material_surface(suit, &"Tecido preto")
	check(cloth >= 0, "manga de tecido presente")
	if cloth < 0:
		return
	var peak := 0.0
	for shot in 5:
		player.get_camera_rig().add_pitch(3.0 if shot % 2 == 0 else -4.0)
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(4)
		Input.action_release(InputActions.FIRE)
		peak = maxf(peak, _max_skin_edge(suit, skeleton, cloth))
		await wait_physics_frames(10)
	weapon.magazine -= 1
	weapon.request_reload()
	await wait_physics_frames(28)
	peak = maxf(peak, _max_skin_edge(suit, skeleton, cloth))
	check(peak > 0.0 and peak < 0.22, "triângulo mais longo da manga %.3f m; não estica em tiro e recarga" % peak)


func _material_surface(model: MeshInstance3D, material_name: StringName) -> int:
	for index in model.mesh.get_surface_count():
		var source := model.mesh.surface_get_material(index)
		if source != null and source.resource_name == material_name:
			return index
	return -1


func _max_skin_edge(suit: MeshInstance3D, skeleton: Skeleton3D, cloth: int) -> float:
	var surface := suit.mesh.surface_get_arrays(cloth)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	var joints: PackedInt32Array = surface[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
	if vertices.is_empty() or joints.is_empty():
		return INF
	var width := int(float(joints.size()) / float(vertices.size()))
	var bind_matrices: Array[Transform3D] = []
	for bind in suit.skin.get_bind_count():
		var bone := skeleton.find_bone(suit.skin.get_bind_name(bind))
		if bone < 0:
			bone = suit.skin.get_bind_bone(bind)
		if bone < 0:
			return INF
		bind_matrices.append(skeleton.get_bone_global_pose(bone) * suit.skin.get_bind_pose(bind))
	var skinned := PackedVector3Array()
	skinned.resize(vertices.size())
	for i in vertices.size():
		var v := Vector3.ZERO
		for k in width:
			var ii := i * width + k
			v += (bind_matrices[joints[ii]] * vertices[i]) * weights[ii]
		if not v.is_finite():
			return INF
		skinned[i] = v
	var peak := 0.0
	for i in range(0, indices.size(), 3):
		var v0 := skinned[indices[i]]
		var v1 := skinned[indices[i + 1]]
		var v2 := skinned[indices[i + 2]]
		peak = maxf(peak, maxf(v0.distance_to(v1), maxf(v1.distance_to(v2), v2.distance_to(v0))))
	return peak


func test_lumen_sidearm_grips_use_a_compact_two_handed_pose() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"lumen"])
	check(weapon.equip_by_id(&"lumen"), "Lúmen P4 equipada pelo catálogo")
	await wait_physics_frames(12)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	check(arms != null, "rig FPS disponível")
	if arms == null:
		return
	var nodes := arms.find_children("*", "Skeleton3D", true, false)
	if nodes.is_empty():
		check(false, "esqueleto FPS disponível")
		return
	var skeleton := nodes[0] as Skeleton3D
	var model := weapon.get_view_model()
	var support := model.get_node("GripLeft") as Node3D
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L"))
	var palm := skeleton.to_global(hand * Vector3(0.0, 0.05, -0.026))
	check(palm.distance_to(support.global_position) < 0.08, "palma esquerda junto à empunhadura curta")
	var back := skeleton.global_basis * hand.basis.z
	check(back.normalized().dot(-model.global_basis.x.normalized()) > 0.45, "palma de suporte fica de lado, não sob um guarda-mão inexistente")


func test_sprint_keeps_upper_manga_outside_wide_frame_and_hands_on_weapon() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	var weapon := player.get_weapon()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var camera := rig.get_camera()
	weapon.set_loadout([&"nemesis_vortex", &"vesper", &"caldera"])
	for id: StringName in [&"nemesis_vortex", &"vesper", &"caldera"]:
		check(weapon.equip_by_id(id), "modelo real equipado para a passada")
		for sample in 32:
			rig.set_ground_gait(sample * TAU / 32.0, 1.0, true)
			arms._process(1.0 / 60.0)
			if sample < 18: # Deixa o encaixe de transição assentar.
				continue
			check_eq(arms.get_clip(), &"fp_sprint", "clipe de corrida ativo")
			for side: StringName in [&"upperarm.L", &"upperarm.R"]:
				var shoulder := skeleton.find_bone(side)
				var cap_world := skeleton.to_global(skeleton.get_bone_global_pose(shoulder).origin)
				var cap := camera.to_local(cap_world)
				# Cota vertical conservadora: até 90 graus e 6cm de volume,
				# independe de o visor horizontal ser 16:9 ou 21:9.
				check(cap.y + 0.06 < cap.z, "a boca da manga não surge flutuando (%s)" % cap)
			var gun_model := weapon.get_view_model()
			var grip := gun_model.get_node(^"GripRight") as Node3D
			var grip_world := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"fp_weapon")).origin)
			check(grip_world.distance_to(grip.global_position) < 0.045, "mão direita segura a arma durante a corrida")


func test_leather_gloves_keep_visible_articulated_fingers() -> void:
	var player := await _spawn()
	var arm := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	var gloves := arm.find_child("NOVA_R216_Mangas_e_Luvas", true, false) as MeshInstance3D if arm != null else null
	check(gloves != null and gloves.skin != null and gloves.is_visible_in_tree(), "luvas registradas no rig de gameplay")
	if gloves == null or gloves.skin == null:
		return
	var leather := _material_surface(gloves, &"Couro preto")
	check(leather >= 0, "superfície de couro da luva presente")
	if leather < 0:
		return
	var material := gloves.get_active_material(leather) as ShaderMaterial
	check(material != null and material.get_shader_parameter("kind") == 1, "acabamento de couro aplicado às mãos")
	var skin_bones := {}
	var arrays := gloves.mesh.surface_get_arrays(leather)
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for i in joints.size():
		if weights[i] > 0.2:
			skin_bones[gloves.skin.get_bind_name(joints[i])] = true
	for side: String in ["R", "L"]:
		for digit: String in ["thumb", "index", "middle", "ring", "pinky"]:
			for joint: int in [1, 2]:
				var bone_name := StringName("%s.0%d.%s" % [digit, joint, side])
				check(skin_bones.has(bone_name), "%s dobra a sua própria malha" % bone_name)


func test_mantle_pose_places_both_gloves_in_frame_and_never_touches_weapon_visibility_state() -> void:
	var player := await _spawn()
	var arm := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	if arm == null:
		check(false, "rig FPS para animação de escalada")
		return
	var gun := player.get_weapon().get_view_model()
	var piece := gun.find_children("*", "GeometryInstance3D", true, false)[0] as GeometryInstance3D
	var before := piece.layers
	var was_visible := gun.visible
	arm._pose_mantle(0.18, null)
	check_eq(piece.layers, 0, "só a câmera deixa de desenhar arma durante a pegada")
	check_eq(gun.visible, was_visible, "nenhum estado de arma é alterado")
	var skeleton := arm.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var left := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")) * FpsArmRig.LEFT_PALM)
	var right := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.R")) * FpsArmRig.RIGHT_PALM)
	var cam := player.get_camera_rig().get_camera()
	check(cam.is_position_in_frustum(left) and cam.is_position_in_frustum(right), "duas palmas visíveis no alcance")
	check(left.distance_to(right) > 0.18 and left.distance_to(right) < 0.38, "as mãos não se cruzam ao segurar")
	arm._restore_mantle_layers()
	check_eq(piece.layers, before, "arma volta à camada exata ao soltar")
