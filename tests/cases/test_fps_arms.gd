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
	var driver := arms.get_node_or_null(^"Arms") as Node3D
	var bones := driver.find_children("*", "Skeleton3D", true, false) if driver != null else []
	check_eq(bones.size(), 1, "rig motor dedicado à câmera, não é o corpo inteiro")
	var presented := 0
	for candidate: Node in arms.find_children("*", "Skeleton3D", true, false):
		if (candidate as Skeleton3D).is_visible_in_tree():
			presented += 1
	check_eq(presented, 1, "somente um esqueleto FPS é desenhado")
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


func test_challenger_support_sleeve_leaves_the_frame_without_losing_the_grip() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	var previous_fov := GameSettings.get_float(SettingKeys.CAMERA_FOV)
	GameSettings.set_value(SettingKeys.CAMERA_FOV, 65.0)
	var weapon := player.get_weapon()
	weapon.set_loadout([&"challenger"])
	check(weapon.equip_by_id(&"challenger"), "carabina real equipada")
	await wait_physics_frames(45)
	var camera := rig.get_camera()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L"))
	var elbow := skeleton.get_bone_global_pose(skeleton.find_bone(&"forearm.L"))
	var model := weapon.get_view_model()
	var right_grip := model.get_node(^"GripRight") as Node3D
	var left_palm := skeleton.to_global(wrist * FpsArmRig.LEFT_PALM)
	var right_attachment := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"fp_weapon")).origin)
	check(camera.is_position_in_frustum(left_palm), "a mão de apoio continua visível")
	# A pose apoia a mão em outra parte do guarda-mão. Compare a malha real
	# em vez do marcador antigo, que não é a superfície da arma.
	var triangles := _world_grip_triangles(model)
	var palm_gap := _grip_mesh_distance(triangles, left_palm)
	check(palm_gap < 0.032, "a palma apoia a superfície da carabina: %.3f m" % palm_gap)
	var pads := 0
	for digit: String in ["index", "middle", "ring", "pinky"]:
		var tip := _visible_finger_pad(skeleton, digit + ".03.L")
		if _grip_mesh_distance(triangles, tip) < 0.030:
			pads += 1
	check(pads >= 2, "os dedos de apoio acompanham a superfície: %d" % pads)
	check(right_attachment.distance_to(right_grip.global_position) < 0.040, "a mão principal acompanha o cabo")
	var arm_midpoint := skeleton.to_global(wrist.origin.lerp(elbow.origin, 0.48))
	var midpoint := camera.unproject_position(arm_midpoint).y / camera.get_viewport().get_visible_rect().size.y
	check(camera.is_position_behind(arm_midpoint) or midpoint > 0.90,
		"a parte longa da manga cai perto ou fora da borda inferior (%.3f)" % midpoint)
	GameSettings.set_value(SettingKeys.CAMERA_FOV, previous_fov)


func test_challenger_reload_support_has_no_pose_cut_or_thumb_penetration() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var rig := player.get_camera_rig()
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	weapon.set_loadout([&"challenger"])
	check(weapon.equip_by_id(&"challenger"), "Challenger equipada para verificar a recarga completa")
	await wait_physics_frames(30)
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var receiver := weapon.get_view_model().find_child("Receiver", true, false) as MeshInstance3D
	if receiver == null or receiver.mesh == null:
		check(false, "a verificação precisa da malha real da Challenger")
		return
	var faces := receiver.mesh.get_faces()
	var bones: Array[int] = []
	for bone: StringName in [&"upperarm.L", &"forearm.L", &"hand.L"]:
		bones.append(skeleton.find_bone(bone))
	var previous := PackedVector3Array()
	var previous_phase := 0.0
	var peak := Vector3.ZERO
	var thumb_base := skeleton.find_bone(&"thumb.01.R")
	var thumb_tip := skeleton.find_bone(&"thumb.02.R")
	var gap := _challenger_thumb_gap(receiver, skeleton, faces, thumb_base, thumb_tip)
	check(gap > 0.002 and gap < 0.035, "polegar no lado de fora e junto à carcaça em repouso: %.3f m" % gap)
	var index_left := skeleton.find_bone(&"index.03.L")
	var index_right := skeleton.find_bone(&"index.03.R")
	var left_pad := receiver.to_local(skeleton.to_global(skeleton.get_bone_global_pose(index_left) * Vector3(0, 0.018, 0)))
	var right_pad := receiver.to_local(skeleton.to_global(skeleton.get_bone_global_pose(index_right) * Vector3(0, 0.018, 0)))
	var left_surface := INF
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(-0.20, left_pad.y, left_pad.z),
			Vector3.RIGHT, faces[i], faces[i + 1], faces[i + 2])
		if hit is Vector3:
			left_surface = minf(left_surface, hit.x)
	check(left_surface < INF and left_surface - left_pad.x > 0.002 and left_surface - left_pad.x < 0.029,
		"indicador esquerdo apoia na face externa do guarda-mão")
	check(right_pad.x > 0.014 and right_pad.y < -0.065, "indicador direito permanece no seu lado, junto ao gatilho")
	var thumb_left := skeleton.find_bone(&"thumb.02.L")
	var tip_world := skeleton.to_global(skeleton.get_bone_global_pose(index_left) * Vector3(0, 0.018, 0))
	var thumb_world := skeleton.to_global(skeleton.get_bone_global_pose(thumb_left) * Vector3(0, 0.018, 0))
	var camera := rig.get_camera()
	var first := camera.unproject_position(tip_world)
	var second := camera.unproject_position(thumb_world)
	check(first.y > second.y + camera.get_viewport().get_visible_rect().size.y * 0.015,
		"ponta do indicador dobra abaixo do polegar e não faz saliência no guarda-mão")

	var rounds := weapon.magazine
	weapon.set_trigger(true)
	await wait_physics_frames(2)
	weapon.set_trigger(false)
	check_eq(weapon.magazine, rounds - 1, "dispara antes de verificar a recarga")
	await wait_physics_frames(26)
	check(weapon.request_reload(), "carregador real vai ser trocado")
	var all_visible := true
	var checked_samples := 0
	for frame in ceili(weapon.definition.reload_seconds * Engine.physics_ticks_per_second) + 6:
		await wait_physics_frames(1)
		all_visible = all_visible and arms.is_visible_in_tree()
		var points := PackedVector3Array()
		for b in bones:
			points.append(weapon.get_view_model().to_local(skeleton.to_global(skeleton.get_bone_global_pose(b).origin)))
		var sampled_phase := arms.get_clip_position() / 1.8 if arms.get_clip() == &"fp_reload" else (0.0 if frame < 10 else 1.0)
		# Loaded render loops can run once for two physics ticks. Normalize
		# time between actual sampled poses instead of calling it a jump.
		var elapsed_ticks := maxf(1.0, (sampled_phase - previous_phase) * weapon.definition.reload_seconds * Engine.physics_ticks_per_second)
		if not previous.is_empty():
			for i in points.size():
				peak[i] = maxf(peak[i], points[i].distance_to(previous[i]) / elapsed_ticks)
		previous = points
		previous_phase = sampled_phase
		if frame % 8 == 0:
			gap = minf(gap, _challenger_thumb_gap(receiver, skeleton, faces, thumb_base, thumb_tip))
			checked_samples += 1
	check(peak.x < 0.075 and peak.y < 0.095 and peak.z < 0.083,
		"ombro, cotovelo e pulso não saltam entre quadros na recarga: %s" % peak)
	check(all_visible, "a recarga não alterna a visibilidade do rig")
	check(checked_samples >= 12 and gap > 0.002, "polegar fica fora da carcaça também na recarga: %.3f m" % gap)
	check_eq(weapon.magazine, rounds, "enchimento do carregador inalterado")
	check_eq(arms.get_clip(), &"fp_idle", "a recarga retorna a repouso")


func test_challenger_replacement_arrives_in_the_hand_before_seating() -> void:
	var player := await _spawn()
	var gun := player.get_weapon()
	gun.set_loadout([&"challenger"])
	check(gun.equip_by_id(&"challenger"), "Challenger equipada")
	await wait_physics_frames(30)
	var arms := player.find_child("FpsArmRig", true, false) as FpsArmRig
	var sk := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var left := sk.find_bone(&"hand.L")
	var magazine := gun.get_view_model().find_child("Magazine", true, false) as Node3D
	gun.magazine -= 1
	check(gun.request_reload(), "recarga da Challenger aceita")
	var removed := false
	var seen_at := 1.0
	var grip_gap := INF
	for sample in ceili(gun.definition.reload_seconds * Engine.physics_ticks_per_second):
		await wait_physics_frames(1)
		if not magazine.visible:
			removed = true
		elif removed:
			seen_at = gun.get_reload_progress()
			var palm := sk.to_global(sk.get_bone_global_pose(left) * FpsArmRig.LEFT_PALM)
			grip_gap = palm.distance_to(magazine.to_global(arms._magazine_contact))
			break
	check(removed and seen_at >= 0.39 and seen_at <= 0.455, "novo carregador volta no começo da subida: %.3f" % seen_at)
	check(grip_gap < 0.040, "carregador já está perto da mão quando entra: %.3f m" % grip_gap)
	var insert_at := gun.definition.reload_insert_fraction
	check_near(WeaponModelAnimator.magazine_pose(insert_at, insert_at, true).x, 0.0, 0.0001,
		"a chegada ao poço continua sincronizada ao sinal de encaixe")


func _challenger_thumb_gap(receiver: MeshInstance3D, sk: Skeleton3D, faces: PackedVector3Array,
		root_bone: int, distal_bone: int) -> float:
	var to_mesh := receiver.global_transform.affine_inverse() * sk.global_transform
	var root_point := to_mesh * sk.get_bone_global_pose(root_bone).origin
	var distal := sk.get_bone_global_pose(distal_bone)
	var hinge := to_mesh * distal.origin
	var pad := to_mesh * (distal * Vector3(0.0, 0.022, 0.0))
	var nearest := INF
	for point: Vector3 in [root_point, root_point.lerp(hinge, 0.5), hinge, hinge.lerp(pad, 0.5), pad]:
		# Compare a face direita medida por raio, não a caixa envolvente
		# do modelo: a mão pode naturalmente passar por baixo da carcaça.
		var surface := -INF
		var ray_from := Vector3(0.20, point.y, point.z)
		for i in range(0, faces.size(), 3):
			if point.z < minf(faces[i].z, minf(faces[i + 1].z, faces[i + 2].z)) or \
					point.z > maxf(faces[i].z, maxf(faces[i + 1].z, faces[i + 2].z)):
				continue
			var hit: Variant = Geometry3D.ray_intersects_triangle(ray_from, Vector3.LEFT, faces[i], faces[i + 1], faces[i + 2])
			if hit is Vector3:
				surface = maxf(surface, hit.x)
		if surface > -INF:
			nearest = minf(nearest, point.x - surface)
	return nearest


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
	var active := arms.get_node_or_null(^"R217Viewmodel") as Node3D
	var skeleton: Skeleton3D
	var suit: MeshInstance3D
	var cloth_surface := 0
	if active != null and active.is_visible_in_tree():
		skeleton = active.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		suit = active.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		for i in suit.mesh.get_surface_count():
			var material := suit.mesh.surface_get_material(i)
			if material != null and material.resource_name == "Tecido preto":
				cloth_surface = i
				break
	else:
		var skeletons := arms.find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			skeleton = skeletons[0] as Skeleton3D
		suit = arms.find_child("PilotSleeveCuff", true, false) as MeshInstance3D
	check(skeleton != null and suit != null and suit.skin != null and suit.is_visible_in_tree(),
		"a manga visível usa a pele importada")
	if skeleton == null or suit == null or suit.skin == null:
		return
	check(suit.lod_bias >= 64.0, "vista próxima não simplifica a topologia da manga")
	var peak := 0.0
	for shot in 5:
		player.get_camera_rig().add_pitch(3.0 if shot % 2 == 0 else -4.0)
		Input.action_press(InputActions.FIRE)
		await wait_physics_frames(4)
		Input.action_release(InputActions.FIRE)
		peak = maxf(peak, _max_skin_edge(suit, skeleton, cloth_surface))
		await wait_physics_frames(10)
	weapon.magazine -= 1
	weapon.request_reload()
	await wait_physics_frames(28)
	peak = maxf(peak, _max_skin_edge(suit, skeleton, cloth_surface))
	check(peak > 0.0 and peak < 0.22, "triângulo mais longo da manga %.3f m; não estica em tiro e recarga" % peak)


func _max_skin_edge(suit: MeshInstance3D, skeleton: Skeleton3D, surface_index := 0) -> float:
	var surface := suit.mesh.surface_get_arrays(surface_index)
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
	var magazine := model.get_node(^"Magazine") as Node3D
	var bounds: AABB = arms._magazine_bounds
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L"))
	var palm := skeleton.to_global(hand * FpsArmRig.LEFT_PALM)
	check(palm.distance_to(magazine.to_global(arms._magazine_contact)) < 0.018,
		"palma de apoio segue a lateral do pente real, não o marcador vazio ao lado da pistola")
	var back := skeleton.global_basis * hand.basis.z
	check(back.normalized().dot(-magazine.global_basis.x.normalized()) > 0.62, "palma de suporte fica de lado")
	var thumb := skeleton.get_bone_global_pose(skeleton.find_bone(&"thumb.02.L"))
	var thumb_pad := magazine.to_local(skeleton.to_global(thumb * Vector3(0.0, 0.030, 0.0)))
	check(thumb_pad.distance_to(arms._lumen_thumb_pad) < 0.010 and thumb_pad.y > bounds.position.y
		and thumb_pad.y < bounds.end.y and thumb_pad.z > bounds.position.z and thumb_pad.z < bounds.end.z,
		"polegar encosta na face do pente sem ficar suspenso ao lado")
	for digit in ["index", "middle", "ring", "pinky"]:
		var base := skeleton.get_bone_global_pose(skeleton.find_bone("%s.01.L" % digit))
		var tip := skeleton.get_bone_global_pose(skeleton.find_bone("%s.03.L" % digit))
		var from := magazine.to_local(skeleton.to_global(base.origin))
		var until := magazine.to_local(skeleton.to_global(tip.origin))
		check(until.x > from.x + 0.012 and until.z < from.z - 0.014,
			"o dedo %s contorna a quina em vez de ficar de fora" % digit)


func test_first_person_sleeve_and_gloves_use_separate_close_detail_maps() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"lumen"])
	check(weapon.equip_by_id(&"lumen"), "valida os materiais do personagem também na pistola")
	await wait_physics_frames(12)
	var rig := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	check(rig != null, "rig local")
	if rig == null:
		return
	var cloth_channels: Array[String] = ["PilotSleeveCuff", "PilotLeatherPanels", "PilotAnatomicalGlove"]
	var applied: Dictionary = {}
	for part in cloth_channels:
		var mesh := rig.find_child(part, true, false) as MeshInstance3D
		check(mesh != null, "malha atual de tecido ou couro: %s" % part)
		if mesh == null:
			continue
		var material := mesh.get_active_material(0) as StandardMaterial3D
		check(material != null and material.normal_enabled, "material PBR real: %s" % part)
		if material == null:
			continue
		applied[part] = material.resource_path
		check(material.albedo_texture != null and material.albedo_texture.get_width() == 1024, "albedo 1K do volume próximo")
		check(material.normal_texture != null and material.normal_texture.get_width() == 1024, "poros e trama no normal 1K")
		check(material.roughness_texture != null and material.metallic < 0.01 and not material.emission_enabled,
			"couro e tecido foscos, não metal nem luz")
		if part != "PilotSleeveCuff":
			check(material.ao_enabled and material.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN,
				"relevo da trama separado da rugosidade")
	check(str(applied.get("PilotSleeveCuff", "")).ends_with("protagonist_fp_vortex_draped_sleeve.tres"), "manga nova usa o tecido aprovado")
	check(str(applied.get("PilotAnatomicalGlove", "")) != str(applied.get("PilotLeatherPanels", "")), "a palma e os painéis retêm acabamentos distintos")


func test_sprint_keeps_upper_manga_outside_wide_frame_and_hands_on_weapon() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	var weapon := player.get_weapon()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var camera := rig.get_camera()
	var tested: Array[StringName] = [&"nemesis_vortex", &"vesper", &"caldera", &"challenger", &"hitpoints", &"point", &"codreanu"]
	weapon.set_loadout(tested)
	for id: StringName in tested:
		check(weapon.equip_by_id(id), "modelo real equipado para a passada")
		rig.set_ground_gait(0.0, 0.0, false)
		await wait_physics_frames(24)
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
			var error := grip_world.distance_to(grip.global_position)
			check(error < 0.045, "mão direita segura %s durante a corrida (%.3f m)" % [id, error])


func test_shared_anatomical_gloves_keep_visible_articulated_fingers() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"lumen"])
	check(weapon.equip_by_id(&"lumen"), "a Lúmen usa a mesma luva anatômica do personagem")
	await wait_physics_frames(12)
	var arm := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	var gloves := arm.find_child("PilotAnatomicalGlove", true, false) as MeshInstance3D if arm != null else null
	check(gloves != null and gloves.skin != null and gloves.is_visible_in_tree(), "luvas registradas no rig de gameplay")
	if gloves == null or gloves.skin == null:
		return
	var material := gloves.get_active_material(0) as StandardMaterial3D
	check(material != null and material.resource_path.ends_with("protagonist_fp_vortex_anatomical_leather.tres"), "material de couro da mão preservado")
	if material != null:
		check(material.normal_enabled and material.normal_texture != null and material.roughness_texture != null, "normal e relevo de couro reais")
	var skin_bones := {}
	var arrays := gloves.mesh.surface_get_arrays(0)
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for i in joints.size():
		if weights[i] > 0.2:
			skin_bones[gloves.skin.get_bind_name(joints[i])] = true
	var input_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var pitch := joints.size() / maxi(1, input_vertices.size())
	var blended_between_fingers := 0
	for v in input_vertices.size():
		var family := ""
		for j in pitch:
			var offset := v * pitch + j
			if weights[offset] < 0.12:
				continue
			var name := String(gloves.skin.get_bind_name(joints[offset])).get_slice(".", 0)
			if name in ["forearm", "hand"]:
				continue
			if not family.is_empty() and family != name:
				blended_between_fingers += 1
			family = name
	check_eq(blended_between_fingers, 0, "fechar um dedo não puxa a malha do dedo vizinho")
	var total_faces := 0
	for mesh: MeshInstance3D in arm.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree():
			total_faces += mesh.mesh.get_faces().size() / 3
	check(total_faces <= 7800, "articulação da luva mantém o orçamento do rig FPS")
	for side: String in ["R", "L"]:
		for digit: String in ["thumb", "index", "middle", "ring", "pinky"]:
			var joints_for_finger := [1, 2] if digit == "thumb" else [1, 2, 3]
			for joint: int in joints_for_finger:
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


func test_left_glove_follows_the_real_magazine_and_releases_in_the_empty_phase() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "rig independente de primeira pessoa")
		return
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var left := skeleton.find_bone(&"hand.L")
	weapon.set_loadout([&"lumen", &"nemesis_vortex", &"caldera"])
	for id: StringName in [&"lumen", &"nemesis_vortex", &"caldera"]:
		check(weapon.equip_by_id(id), "equipou o modelo real " + String(id))
		await wait_physics_frames(17)
		weapon.magazine = 1
		check(weapon.request_reload(), "iniciou a recarga normal da arma")
		var mag := weapon.get_view_model().get_node_or_null(^"Magazine") as Node3D
		check(mag != null, "carregador existe como nó animado")
		if mag == null:
			weapon.cancel_reload()
			continue
		for p in [0.12, 0.39, weapon.definition.reload_insert_fraction - 0.045]:
			# Põe a arma em três quadros da sua linha do tempo, sem atribuir a
			# pose da mão nem o estado do carregador diretamente.
			for i in 7:
				weapon._reload_remaining = weapon.definition.reload_seconds * (1.0 - p)
				await wait_physics_frames(1)
			var palm := skeleton.to_global(skeleton.get_bone_global_pose(left) * FpsArmRig.LEFT_PALM)
			var contact := mag.to_global(arms._magazine_contact)
			if p < 0.2 or p > 0.5:
				check(mag.visible, "mão pega no carregador quando ele aparece")
				check(palm.distance_to(contact) < 0.065, "palma ajusta ao volume do carregador: %s" % id)
			else:
				check(not mag.visible, "não desenha carregador na troca")
				check(palm.distance_to(contact) > 0.085, "a mão não fica presa no carregador invisível")
		weapon.cancel_reload()


func test_framing_keeps_hands_in_hip_view_without_moving_the_sight_in_ads() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	var weapon := player.get_weapon()
	var camera := rig.get_camera()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "rig de primeira pessoa para testar a composição")
		return
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	weapon.set_loadout([&"lumen", &"nemesis_vortex"])
	for id: StringName in [&"lumen", &"nemesis_vortex"]:
		check(weapon.equip_by_id(id), "equipou a arma de referência")
		await wait_physics_frames(26)
		var gun := weapon.get_view_model()
		var sight := gun.get_node(^"SightAnchor") as Node3D
		var left := skeleton.find_bone(&"hand.L")
		var tip := skeleton.find_bone(&"index.02.L")
		var at_palm := skeleton.to_global(skeleton.get_bone_global_pose(left) * FpsArmRig.LEFT_PALM)
		var at_tip := skeleton.to_global(skeleton.get_bone_global_pose(tip).origin)
		check(at_palm.is_finite() and at_tip.is_finite(), "sem inversão ou escala inválida")
		var palm_view := camera.to_local(at_palm)
		check(palm_view.z < -0.13, "luva não fica dentro do plano próximo da câmera")
		var wrist_view := camera.to_local(skeleton.to_global(skeleton.get_bone_global_pose(left).origin))
		var vertical := tan(deg_to_rad(camera.fov * 0.5))
		var wrist_limit := 0.66 if id == &"nemesis_vortex" else 0.82
		check(wrist_view.y / (wrist_view.z * vertical) > wrist_limit,
			"a manga começa na faixa inferior da composição de referência: %s (%.3f)" % [id, wrist_view.y / (wrist_view.z * vertical)])
		check(palm_view.y / (palm_view.z * vertical) < 1.02,
			"a palma continua no visor mesmo com o punho fora do quadro")
		for side in [&"upperarm.L", &"upperarm.R"]:
			var shoulder := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(side)).origin)
			check(not camera.is_position_in_frustum(shoulder), "sem manga solta cortada no enquadramento")
		Input.action_press(InputActions.AIM)
		await wait_physics_frames(28)
		var optic := camera.to_local(sight.global_position)
		check(Vector2(optic.x, optic.y).length() < 0.014, "mira permanece alinhada ao eixo da câmera")
		check(optic.z < -0.24, "mira não atravessa a câmera")
		Input.action_release(InputActions.AIM)
		await wait_physics_frames(12)


func test_rifle_reload_support_arm_enters_from_the_bottom_not_the_side() -> void:
	var player := await _spawn()
	var rig := player.get_camera_rig()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "rifle equipado para a recarga real")
	await wait_physics_frames(18)
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var camera := rig.get_camera()
	var viewport_size := camera.get_viewport().get_visible_rect().size
	check(weapon.magazine > 1, "carregador tem munição a remover")
	weapon.magazine -= 1
	check(weapon.request_reload(), "recarga iniciada")
	var prev := -1.0
	var sampled := 0
	var returns := 0
	var seated_samples := 0
	var return_samples := 0
	for i in range(ceili(weapon.definition.reload_seconds * Engine.physics_ticks_per_second) + 15):
		await wait_physics_frames(1)
		if not weapon.is_reloading():
			break
		var phase := weapon.get_reload_progress()
		if phase < 0.12 or phase > 0.91 or phase - prev < 0.055:
			continue
		prev = phase
		sampled += 1
		var wrist_local := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")).origin
		var wrist_world := skeleton.to_global(wrist_local)
		var wrist := camera.unproject_position(wrist_world) / viewport_size
		if camera.is_position_behind(wrist_world):
			continue
		var elbow_local := skeleton.get_bone_global_pose(skeleton.find_bone(&"forearm.L")).origin
		# Meça a bainha nesta fase mesmo quando o centro do punho está logo
		# abaixo da tela: a composição aprovada mostra a luva, não a manga.
		if phase >= 0.59 and phase <= 0.73:
			seated_samples += 1
			var cuff_end := wrist_local.lerp(elbow_local, 0.26)
			var cuff_screen := camera.unproject_position(skeleton.to_global(cuff_end)) / viewport_size
			var finger_index := skeleton.find_bone(&"middle.02.L")
			var finger := skeleton.to_global(skeleton.get_bone_global_pose(finger_index).origin)
			var finger_screen := camera.unproject_position(finger) / viewport_size
			check(wrist.y >= 0.89 and cuff_screen.y > 0.975,
				"na reinserção permanece só o punho junto à borda: fase %.2f, %s" % [phase, wrist])
			check(finger_screen.y < wrist.y - 0.045,
				"a luva continua legível no quadro, acima do punho")
		if wrist.y >= 1.0:
			continue
		returns += 1
		var elbow := camera.unproject_position(skeleton.to_global(elbow_local)) / viewport_size
		check(wrist.x > 0.30 and wrist.x < 0.85 and wrist.y > 0.60,
			"punho de apoio aparece no quadro de baixo, perto do rifle: fase %.2f, %s" % [phase, wrist])
		check(elbow.y > 1.0 and absf(wrist.x - elbow.x) < 0.36,
			"antebraço cruza a borda inferior, não a lateral: fase %.2f, %s" % [phase, elbow])
		if phase >= 0.78 and phase <= 0.91:
			return_samples += 1
			var upper_sleeve := wrist_local.lerp(elbow_local, 0.56)
			var sleeve_screen := camera.unproject_position(skeleton.to_global(upper_sleeve)) / viewport_size
			check(sleeve_screen.y > 1.01,
				"parte alta da manga não sobe no retorno à pegada: fase %.2f, %s" % [phase, sleeve_screen])

	check(return_samples >= 2, "mede a parte alta da manga na volta da mão")
	check(seated_samples >= 2, "mede a bainha e a luva ao reinserir o carregador")
	check(sampled >= 8 and returns >= 4, "observou o descarte, reinserção e volta à pegada")
	check(not weapon.is_reloading(), "recarga encerra normalmente")


func test_character_keeps_the_same_hands_through_the_whole_arsenal() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var arm := player.find_child("FpsArmRig", true, false) as FpsArmRig
	var blade := player.get_node(^"Katana") as PlayerKatana
	if arm == null or blade == null:
		check(false, "o jogador tem o rig e o controlador de lâminas")
		return
	var parts: Dictionary = {}
	var materials: Dictionary = {}
	for name_key: StringName in [&"PilotAnatomicalGlove", &"PilotLeatherPanels", &"PilotWristSkin",
			&"PilotKnitCuff", &"PilotSleeveCuff"]:
		var part := arm.find_child(name_key, true, false) as MeshInstance3D
		check(part != null and part.skin != null, "peça atual com skin: %s" % name_key)
		if part == null:
			return
		parts[name_key] = part
		materials[name_key] = part.get_active_material(0)
	var guns: Array[StringName] = [&"nemesis_vortex", &"relay", &"zephyr_pulse", &"lumen", &"vesper",
			&"meridian", &"caldera"]
	weapon.set_loadout(guns)
	for id: StringName in guns:
		check(weapon.equip_by_id(id), "equipamento real: %s" % id)
		await wait_physics_frames(6)
		_expect_character_hands(arm, parts, materials, id)
	if not PlayerKatana.model_is_available():
		# Repositórios de teste sem o asset licenciado ainda exercitam o saque.
		var preview := PackedScene.new()
		var preview_node := Node3D.new()
		preview.pack(preview_node)
		preview_node.free()
		blade.model_override = preview
	var previous := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	for id: StringName in [PlayerKatana.ID, PlayerKatana.DAGGER_ID]:
		PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, id)
		# A mudança de slot agenda para o próximo tick a sincronização das
		# armas do inventário. Aguarda a transição antes de testar o saque.
		await wait_physics_frames(32)
		check(blade.toggle_drawn(), "saque real: %s" % id)
		await wait_physics_frames(6)
		check_eq(arm.get_clip(), &"fp_melee", "lâmina conserva a pose dedicada")
		_expect_character_hands(arm, parts, materials, id)
		blade.cancel()
		await wait_physics_frames(3)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)
	check(weapon.equip_by_id(&"nemesis_vortex"), "retorna à Vórtice")
	await wait_physics_frames(6)
	_expect_character_hands(arm, parts, materials, &"nemesis_vortex")


func _expect_character_hands(arm: FpsArmRig, parts: Dictionary, materials: Dictionary, id: StringName) -> void:
	check(arm.is_visible_in_tree(), "rig visível: %s" % id)
	for part_name: StringName in parts:
		var part := arm.find_child(part_name, true, false) as MeshInstance3D
		var definition := DataRegistry.get_definition(WeaponDefinition.CATEGORY, id) as WeaponDefinition
		var old_visible := definition == null or definition.fps_grip_profile == null
		check(part != null and is_same(parts[part_name], part) and part.is_visible_in_tree() == old_visible
			and is_same(materials[part_name], part.get_active_material(0)),
			"mesma peça e material sem troca: %s / %s" % [id, part_name])
	for legacy_name: String in ["Gloves", "GloveTextile", "Suit"]:
		var legacy := arm.find_child(legacy_name, true, false) as MeshInstance3D
		check(legacy == null or not legacy.is_visible_in_tree(), "malha antiga não volta: %s / %s" % [id, legacy_name])


func test_palms_and_digits_follow_the_real_arsenal_meshes() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var arms := player.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var guns: Array[StringName] = [&"nemesis_vortex", &"lumen", &"caldera", &"vesper", &"relay", &"zephyr_pulse", &"meridian"]
	weapon.set_loadout(guns)
	for id: StringName in guns:
		check(weapon.equip_by_id(id), "equipa para medir a malha: %s" % id)
		await wait_physics_frames(6)
		var model := weapon.get_view_model()
		var triangles := _world_grip_triangles(model)
		check(triangles.size() > 60, "contato medido na geometria real: %s" % id)
		var right := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.R")) * FpsArmRig.RIGHT_PALM)
		check(_grip_mesh_distance(triangles, right) < 0.021, "a palma dominante não flutua: %s" % id)
		var left := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")) * FpsArmRig.LEFT_PALM)
		var max_gap := 0.032 if id in [&"lumen", &"nemesis_vortex"] else 0.019
		check(_grip_mesh_distance(triangles, left) < max_gap, "a palma de apoio chega à superfície real: %s" % id)
		var pads := 0
		for digit: String in ["index", "middle", "ring", "pinky"]:
			var pad := _visible_finger_pad(skeleton, digit + ".03.L")
			if _grip_mesh_distance(triangles, pad) < 0.029:
				pads += 1
		check(pads >= 2, "mão de apoio tem dedos sobre a malha, não apenas a palma: %s" % id)
		if id in [&"caldera", &"vesper"]:
			var hand := skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")).basis.y
			var forearm := skeleton.get_bone_global_pose(skeleton.find_bone(&"forearm.L")).basis.y
			check(rad_to_deg(hand.angle_to(forearm)) < 46.0, "punho de apoio acompanha o antebraço: %s" % id)
	var blade := player.get_node(^"Katana") as PlayerKatana
	var previous := PlayerData.loadout.get_equipped(LoadoutSlots.GLAIVE)
	for id: StringName in [PlayerKatana.ID, PlayerKatana.DAGGER_ID]:
		# A katana é opcional em checkouts que não incluem a arte licenciada.
		if id == PlayerKatana.ID and not PlayerKatana.model_is_available():
			continue
		PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, id)
		await wait_physics_frames(36)
		check(blade.toggle_drawn(), "saca a lâmina real: %s" % id)
		await wait_physics_frames(8)
		var model := blade.get_fps_blade()
		if model == null:
			continue
		var triangles := _world_grip_triangles(model)
		var palm := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.R")) * FpsArmRig.RIGHT_PALM)
		check(_grip_mesh_distance(triangles, palm) < 0.022, "palma segura o cabo: %s" % id)
		var index := _visible_finger_pad(skeleton, "index.03.R")
		check(_grip_mesh_distance(triangles, index) < 0.033, "indicador recolhe ao redor do cabo: %s" % id)
		var wrapped := 0
		for digit: String in ["middle", "ring", "pinky"]:
			if _grip_mesh_distance(triangles, _visible_finger_pad(skeleton, digit + ".03.R")) < 0.023:
				wrapped += 1
		check(wrapped >= 2, "outros dedos envolvem o cabo: %s" % id)
		blade.cancel()
		await wait_physics_frames(3)
	PlayerData.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, previous)


func _visible_finger_pad(skeleton: Skeleton3D, name_key: String) -> Vector3:
	var pose := skeleton.get_bone_global_pose(skeleton.find_bone(name_key))
	return skeleton.to_global(pose * Vector3(0.0, 0.013, 0.0))


func _world_grip_triangles(model: Node3D) -> PackedVector3Array:
	var triangles := PackedVector3Array()
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var faces := mesh.mesh.get_faces()
		var to_world := mesh.global_transform
		for point: Vector3 in faces:
			triangles.append(to_world * point)
	return triangles


func _grip_mesh_distance(triangles: PackedVector3Array, point: Vector3) -> float:
	var distance_sq := INF
	for i in range(0, triangles.size(), 3):
		var a := triangles[i]
		var b := triangles[i + 1]
		var c := triangles[i + 2]
		# Prune geometry far from the hand; both gun and skin use real meshes.
		if minf(a.distance_squared_to(point), minf(b.distance_squared_to(point),
				c.distance_squared_to(point))) > 0.20:
			continue
		var normal := (b - a).cross(c - a).normalized()
		if not normal.is_zero_approx():
			var projection := point - normal * normal.dot(point - a)
			if (b - a).cross(projection - a).dot(normal) >= -0.0000001 \
					and (c - b).cross(projection - b).dot(normal) >= -0.0000001 \
					and (a - c).cross(projection - c).dot(normal) >= -0.0000001:
				distance_sq = minf(distance_sq, projection.distance_squared_to(point))
				continue
		distance_sq = minf(distance_sq, Geometry3D.get_closest_point_to_segment(point, a, b).distance_squared_to(point))
		distance_sq = minf(distance_sq, Geometry3D.get_closest_point_to_segment(point, b, c).distance_squared_to(point))
		distance_sq = minf(distance_sq, Geometry3D.get_closest_point_to_segment(point, c, a).distance_squared_to(point))
	return sqrt(distance_sq)


func test_fps_view_shows_just_cloth_skin_and_glove_for_all_firearms() -> void:
	var player := await _spawn()
	var weapon := player.get_weapon()
	var rig := player.get_camera_rig()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var ids: Array[StringName] = [&"lumen", &"nemesis_vortex", &"vesper", &"caldera",
		&"zephyr_pulse", &"relay", &"meridian", &"challenger", &"hitpoints", &"point", &"codreanu"]
	weapon.set_loadout(ids)
	for id: StringName in ids:
		check(weapon.equip_by_id(id), "equipou %s" % id)
		await wait_physics_frames(12)
		var use_r217 := weapon.definition.fps_grip_profile != null
		var r217 := arms.get_node_or_null(^"R217Viewmodel") as Node3D
		check((r217 != null and r217.is_visible_in_tree()) == use_r217, "%s seleciona um único viewmodel" % id)
		for name in ["PilotSleeveCuff", "PilotKnitCuff", "PilotWristSkin", "PilotAnatomicalGlove"]:
			var piece := arms.find_child(name, true, false) as MeshInstance3D
			check(piece != null and piece.is_visible_in_tree() != use_r217, "%s seleção de %s" % [id, name])
		if use_r217 and r217 != null:
			var skins := r217.find_children("*", "MeshInstance3D", true, false)
			check_eq(skins.size(), 1, "R217 usa uma malha skinned; não soma outra mão à original")
			if not skins.is_empty():
				var fitted := skins[0] as MeshInstance3D
				check(fitted.is_visible_in_tree() and fitted.skin != null and fitted.layers == 4,
					"mangas, luvas e pulso R217 aparecem somente na camada FPS")
			var source := arms.get_node(^"Arms").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			var target := r217.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			for side: String in ["L", "R"]:
				var wrist := "hand." + side
				var source_pos := source.to_global(source.get_bone_global_pose(source.find_bone(wrist)).origin)
				var target_pos := target.to_global(target.get_bone_global_pose(target.find_bone(wrist)).origin)
				check(target_pos.distance_to(source_pos) < 0.001, "R217 segue o apoio do pulso " + side)
		for name in ["Armor", "Lights"]:
			var old := arms.find_child(name, true, false) as MeshInstance3D
			check(old == null or not old.is_visible_in_tree(), "%s não mostra placas antigas" % id)
