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
	var weapon := player.get_weapon()
	weapon.set_loadout([&"lumen"])
	check(weapon.equip_by_id(&"lumen"), "Lúmen equipa a mesma roupa do personagem")
	await wait_physics_frames(12)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false) as FpsArmRig
	check(arms != null, "rig de primeira pessoa dedicado")
	if arms == null:
		return
	for name_key: String in ["PilotAnatomicalGlove", "PilotSleeveCuff"]:
		var mesh := arms.find_child(name_key, true, false) as MeshInstance3D
		var expected := "leather_" if name_key == "PilotAnatomicalGlove" else "textile_"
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


func test_combat_glove_uses_skins_separate_from_the_black_sleeve() -> void:
	var player := await _player()
	var rig := player.get_camera_rig().find_child("FpsArmRig", true, false)
	check(rig != null, "malha real de primeira pessoa")
	if rig == null:
		return
	var seen := 0
	for name_key: String in ["PilotAnatomicalGlove", "PilotLeatherPanels", "PilotSleeveCuff"]:
		var mesh := rig.find_child(name_key, true, false) as MeshInstance3D
		check(mesh != null, "peça presente: " + name_key)
		if mesh == null:
			continue
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		check(mat != null and (name_key != "PilotAnatomicalGlove" or mat.vertex_color_use_as_albedo), "mantém a leitura das regiões da malha")
		if mat == null:
			continue
		var maps: Array[Texture2D] = [mat.albedo_texture, mat.normal_texture, mat.roughness_texture]
		for texture: Texture2D in maps:
			check(texture != null and texture.get_size() == Vector2(1024, 1024)
				and ("_combat_" in texture.resource_path) == (name_key != "PilotSleeveCuff"),
				"mapa Combat exclusivo da mão e do punho: " + name_key)
		if name_key != "PilotSleeveCuff":
			seen += 1
			check(mat.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED and mat.ao_enabled
				and mat.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN,
				"canais de rugosidade e oclusão separados: " + name_key)
	check_eq(seen, 2, "couro e painéis cobrem a luva")


func test_vortex_uses_two_leathers_with_bounded_wrist_twist() -> void:
	var player := await _player()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex", &"lumen"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "piloto Vórtex equipado")
	await wait_physics_frames(18)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false)
	var shell := arms.find_child("PilotAnatomicalGlove", true, false) as MeshInstance3D
	var panels := arms.find_child("PilotLeatherPanels", true, false) as MeshInstance3D
	var black := shell.get_active_material(0) as StandardMaterial3D
	var blue := panels.get_active_material(0) as StandardMaterial3D
	check(black.resource_path.ends_with("protagonist_fp_vortex_anatomical_leather.tres"), "couro preto no corpo da mão")
	check(blue.resource_path.ends_with("protagonist_fp_vortex_anatomical_panels.tres"), "reforço único tingido em azul-negro")
	check(blue.albedo_color.b > blue.albedo_color.r * 1.35 and is_equal_approx(black.albedo_color.r, black.albedo_color.b),
		"paleta preta/azul, não cinza uniforme")
	for m: StandardMaterial3D in [black, blue]:
		check(m.albedo_texture.resource_path.contains("/leather_") and m.normal_texture.resource_path.contains("/leather_"),
			"as duas partes mantêm grão de couro, sem trama de pano")
	var sk := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var lower := sk.find_bone(&"forearm.L")
	var hand := sk.find_bone(&"hand.L")
	var max_roll := 0.0
	var max_flex := 0.0
	var max_jump := 0.0
	var prior := Quaternion.IDENTITY
	var samples := 0
	weapon.magazine = 3
	check(weapon.request_reload(), "recarga real iniciada")
	for i in ceili(weapon.definition.reload_seconds * Engine.physics_ticks_per_second) + 3:
		await wait_physics_frames(1)
		var phase := weapon.get_reload_progress()
		if not weapon.is_reloading() or phase < 0.10 or phase > 0.85:
			continue
		var arm := sk.get_bone_global_pose(lower).basis.orthonormalized()
		var wrist := sk.get_bone_global_pose(hand).basis.orthonormalized()
		var untwisted := Quaternion(wrist.y, arm.y) * wrist.z
		max_roll = maxf(max_roll, absf(rad_to_deg(arm.z.signed_angle_to(untwisted, arm.y))))
		max_flex = maxf(max_flex, rad_to_deg(wrist.y.angle_to(arm.y)))
		var start_rotation := arm.get_rotation_quaternion()
		if samples > 0:
			max_jump = maxf(max_jump, rad_to_deg(prior.angle_to(start_rotation)))
		prior = start_rotation
		samples += 1
	check(samples >= 45, "amostras cobrem retirada e reinserção")
	check(max_roll < 27.0 and max_flex < 28.0, "punho apoiado: torção %.1f°, dobra %.1f°" % [max_roll, max_flex])
	check(max_jump < 26.0, "braço não vira de uma vez entre quadros: %.1f°" % max_jump)
	check(not weapon.is_reloading() and weapon.magazine > 3, "carregador encaixado normalmente")
	check(weapon.equip_by_id(&"lumen"), "arma seguinte equipada")
	await wait_physics_frames(16)
	check(panels.is_visible_in_tree() and shell.is_visible_in_tree()
		and panels.get_active_material(0) == blue and shell.get_active_material(0) == black,
		"a pistola usa as mesmas duas peças de couro do personagem")


func test_vortex_drawn_foregrip_seats_on_fixed_hand_without_moving_anchors() -> void:
	var player := await _player()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "Vórtex para verificar o encaixe")
	await wait_physics_frames(26)
	var camera := player.get_camera_rig()
	var arms := camera.find_child("FpsArmRig", true, false) as FpsArmRig
	var sk := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var model := weapon.get_view_model()
	var muzzle := model.get_node(^"Muzzle") as Node3D
	var sight := model.get_node(^"SightAnchor") as Node3D
	var right := model.get_node(^"GripRight") as Node3D
	var arm_bones := [&"upperarm.L", &"forearm.L", &"hand.L", &"hand.R"]
	var unchanged: Array[Transform3D] = []
	for bone: StringName in arm_bones:
		unchanged.append(sk.get_bone_global_pose(sk.find_bone(bone)))
	var mark := unchanged[2] * FpsArmRig.LEFT_PALM
	var origin := model.to_local(sk.to_global(mark))
	origin.x = -0.010 # nearby point under the same foregrip rail
	var muzzle_before := muzzle.global_transform
	var sight_before := sight.global_transform
	var grip_before := right.global_transform
	var seated := _foregrip_distance(model, origin)
	arms._restore_vortex_draw_seat()
	var original := _foregrip_distance(model, origin)
	check(is_finite(seated) and original - seated > 0.012,
		"a superfície do guarda-mão se aproxima da luva: %.3f → %.3f m" % [original, seated])
	arms._update_vortex_draw_seat(&"fp_idle", 0.0, 1.0 / 60.0)
	for i in arm_bones.size():
		check(sk.get_bone_global_pose(sk.find_bone(arm_bones[i])).is_equal_approx(unchanged[i]),
			"osso não move no ajuste cosmético: " + String(arm_bones[i]))
	check(muzzle.global_transform.is_equal_approx(muzzle_before) and sight.global_transform.is_equal_approx(sight_before)
		and right.global_transform.is_equal_approx(grip_before), "cano lógico, mira e pega dominante não se deslocam")
	Input.action_press(InputActions.AIM)
	await wait_physics_frames(12)
	check(camera.is_aiming() and arms._vortex_draw_offsets.is_empty(), "ao mirar o modelo volta ao alinhamento original")
	Input.action_release(InputActions.AIM)


func _foregrip_distance(model: Node3D, ray_origin: Vector3) -> float:
	var closest := INF
	for name_key: String in ["Body", "Frame"]:
		var part := model.get_node(NodePath(name_key)) as MeshInstance3D
		var triangles := part.mesh.get_faces()
		var to_model := part.transform
		for i in range(0, triangles.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(ray_origin, Vector3.UP,
				to_model * triangles[i], to_model * triangles[i + 1], to_model * triangles[i + 2])
			if hit is Vector3:
				closest = minf(closest, ray_origin.distance_to(hit as Vector3))
	return closest


func test_vortex_forearm_is_black_textured_and_keeps_the_original_geometry() -> void:
	var player := await _player()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex", &"lumen"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "piloto Vórtex")
	await wait_physics_frames(20)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false)
	var layers: Array[MeshInstance3D] = []
	var stored_geometry: Array[Mesh] = []
	var stored_materials: Array[Material] = []
	var inner := arms.find_child("Suit", true, false) as MeshInstance3D
	check(inner != null and not inner.visible, "o Vórtex não usa duas mangas sobrepostas")
	for slot: StringName in [&"PilotSleeveCuff", &"Armor", &"Lights"]:
		var part := arms.find_child(String(slot), true, false) as MeshInstance3D
		var surface := part.get_active_material(0) as StandardMaterial3D
		layers.append(part)
		stored_geometry.append(part.mesh)
		stored_materials.append(surface)
		check(surface != null and surface.resource_path.contains("_vortex_"),
			"material do braço do piloto: " + String(slot))
		if surface == null:
			continue
		check(not surface.emission_enabled and (slot == &"PilotSleeveCuff" or not surface.vertex_color_use_as_albedo),
			"sem emissão nem cinza pintado de fábrica: " + String(slot))
		check(part.is_visible_in_tree(), "a camada correta fica visível: " + String(slot))
		check(surface.albedo_texture != null and surface.normal_enabled
			and surface.normal_texture.get_width() == 1024 and surface.roughness_texture != null,
			"cor e relevo real 1K com rugosidade: " + String(slot))
		if slot != &"PilotSleeveCuff":
			check(surface.albedo_texture.resource_path.contains("leather_ambient032_"),
				"proteção e detalhes usam couro preto Leather032")
	check(weapon.equip_by_id(&"lumen"), "pistola equipada após o rifle")
	await wait_physics_frames(12)
	check(not inner.visible and layers[0].is_visible_in_tree(), "a pistola conserva a manga nova, sem camada antiga")
	for i in layers.size():
		check(layers[i].mesh == stored_geometry[i], "a geometria do braço não mudou")
		check(is_same(layers[i].get_active_material(0), stored_materials[i]),
			"a manga, proteção e detalhes mantêm o mesmo material preto")


func test_vortex_exposed_wrist_follows_the_arm_and_replaces_the_old_fastener() -> void:
	var player := await _player()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex", &"lumen"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "piloto equipado para quadrar o ajuste da manga")
	await wait_physics_frames(18)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false)
	check(arms.find_child("PilotWristStrap", true, false) == null, "fecho antigo removido")
	for label: String in ["PilotSleeveCuff", "PilotKnitCuff", "PilotWristSkin"]:
		var part := arms.find_child(label, true, false) as MeshInstance3D
		check(part != null and part.is_visible_in_tree() and part.skin != null, "peça real no punho: " + label)
		if part == null or part.skin == null:
			continue
		var surface := part.get_active_material(0) as StandardMaterial3D
		check(surface != null and not surface.emission_enabled, "superfície sem emissão: " + label)
		if surface != null and label == "PilotWristSkin":
			check(surface.resource_path.ends_with("protagonist_fp_vortex_wrist_skin.tres")
				and surface.metallic < .01 and surface.albedo_color.r > surface.albedo_color.g,
				"a faixa entre manga e luva é pele, não fecho")
		elif surface != null:
			check(surface.normal_enabled, "a manga continua preta com relevo")
		var data := part.mesh.surface_get_arrays(0)
		var joints: PackedInt32Array = data[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
		var sides := {}
		for i in weights.size():
			if weights[i] >= 0.20:
				sides[part.skin.get_bind_name(joints[i])] = true
		var expected: Array[StringName] = [&"forearm.L", &"forearm.R"]
		# The sleeve body ends upstream; the separate sewn cuff now carries
		# the hand blend at the wrist opening.
		if label != "PilotSleeveCuff":
			expected.append_array([&"hand.L", &"hand.R"])
		for bone: StringName in expected:
			check(sides.has(bone), "peso de deformação do antebraço/punho: %s, %s" % [label, bone])
	var sleeve := arms.find_child("PilotSleeveCuff", true, false) as MeshInstance3D
	if sleeve != null:
		var verts: PackedVector3Array = sleeve.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var sk := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var wrist := sk.get_bone_global_rest(sk.find_bone(&"hand.L"))
		var radius := 0.0
		var distal_vertices: Dictionary[Vector3, bool] = {}
		for v: Vector3 in verts:
			var d := v - wrist.origin
			var lengthwise := d.dot(wrist.basis.y.normalized())
			if absf(d.x) <= 0.065 and lengthwise <= -0.030 and lengthwise >= -0.105:
				var projected := d - lengthwise * wrist.basis.y.normalized()
				radius = maxf(radius, projected.length())
				distal_vertices[v.snapped(Vector3.ONE * .00005)] = true
		check(distal_vertices.size() >= 130 and radius < 0.044,
			"dobras modeladas sem alargar a barra: %d vértices únicos, raio %.3f m" % [distal_vertices.size(), radius])
		# Require several distinct depressions in the mesh itself. Checking only
		# vertex count or the normal map would also pass on a smooth sleeve.
		var sectors: Dictionary[int, Dictionary] = {}
		for v: Vector3 in verts:
			var p := wrist.affine_inverse() * v
			var r := Vector2(p.x, p.z).length()
			if r > .06 or r < .018 or p.y < -.22 or p.y > -.032:
				continue
			var sector := roundi(atan2(p.z, p.x) * 6.0 / PI)
			if not sectors.has(sector):
				sectors[sector] = {}
			var row := roundi(p.y*10000.0)
			sectors[sector][row] = maxf(r, sectors[sector].get(row, 0.0))
		var deepest_profile := 0
		for sector in sectors.values():
			var rows: Array = sector.keys()
			rows.sort()
			var troughs := 0
			for i in range(2, rows.size()-2):
				var r: float = sector[rows[i]]
				var low: float = maxf(sector[rows[i-2]], sector[rows[i-1]])
				var high: float = maxf(sector[rows[i+2]], sector[rows[i+1]])
				if r < sector[rows[i-1]] and r <= sector[rows[i+1]] and minf(low, high)-r > .003:
					troughs += 1
			deepest_profile = maxi(deepest_profile, troughs)
		check(deepest_profile >= 5,
			"o perfil tem pelo menos cinco vincos físicos de 3 mm: %d" % deepest_profile)
		var material := sleeve.get_active_material(0) as StandardMaterial3D
		check(material.resource_path.ends_with("protagonist_fp_vortex_draped_sleeve.tres"),
			"corte da jaqueta usa seu próprio acabamento de tecido")
	var pilot_faces := 0
	for part: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			pilot_faces += part.mesh.get_faces().size() / 3
	check(pilot_faces <= 7800, "volume e dobras não estouram o orçamento da jaqueta FPS")
	weapon.magazine = 3
	check(weapon.request_reload(), "recarga exercita o tecido e o pulso em movimento")
	await wait_physics_frames(53)
	for label: String in ["PilotSleeveCuff", "PilotKnitCuff", "PilotWristSkin"]:
		var part := arms.find_child(label, true, false) as MeshInstance3D
		check(part != null and part.is_visible_in_tree(), "detalhe não some durante a animação: " + label)
	weapon.cancel_reload()
	check(weapon.equip_by_id(&"lumen"), "muda a arma sem mudar luvas ou manga")
	await wait_physics_frames(15)
	for label: String in ["PilotSleeveCuff", "PilotKnitCuff", "PilotWristSkin"]:
		var part := arms.find_child(label, true, false) as MeshInstance3D
		check(part != null and part.is_visible_in_tree(), "o detalhe permanece após trocar de arma: " + label)


func test_vortex_glove_preserves_separate_fingers_and_replaces_the_legacy_shell() -> void:
	var player := await _player()
	var gun := player.get_weapon()
	gun.set_loadout([&"nemesis_vortex", &"lumen"])
	check(gun.equip_by_id(&"nemesis_vortex"), "modelo-piloto de luva equipado")
	await wait_physics_frames(18)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false)
	var pilot := arms.find_child("PilotAnatomicalGlove", true, false) as MeshInstance3D
	var old := arms.find_child("Gloves", true, false) as MeshInstance3D
	check(pilot.skin != null and pilot.is_visible_in_tree() and not old.visible,
		"uma única luva, sem sobrepor cascas e falanges a outro modelo")
	var a := pilot.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	check(verts.size() > old.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),
		"mais resolução para a anatomia e as dobras da luva")
	var per_vertex := joints.size() / maxi(1, verts.size())
	var mixed := 0
	for v in verts.size():
		var digit := ""
		for k in per_vertex:
			var i := v*per_vertex + k
			if weights[i] < 0.12:
				continue
			var family := String(pilot.skin.get_bind_name(joints[i])).get_slice(".", 0)
			if family in ["forearm", "hand"]:
				continue
			if not digit.is_empty() and digit != family:
				mixed += 1
			digit = family
	check_eq(mixed, 0, "cada dedo fecha sem puxar o vizinho")
	var pixels := 0
	for m: MeshInstance3D in arms.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			pixels += m.mesh.get_faces().size() / 3
	check(pixels <= 7800, "o piloto mostra só as próprias luvas e fica no orçamento móvel")
	check(gun.equip_by_id(&"lumen"), "troca da Vórtice para a Lúmen")
	await wait_physics_frames(14)
	check(not old.visible and pilot.is_visible_in_tree(), "trocar de arma não restaura a antiga luva")


func test_vortex_wrist_keeps_its_width_and_the_glove_hem_sits_level() -> void:
	var player := await _player()
	var weapon := player.get_weapon()
	weapon.set_loadout([&"nemesis_vortex"])
	check(weapon.equip_by_id(&"nemesis_vortex"), "equipamento-piloto")
	await wait_physics_frames(20)
	var arms := player.get_camera_rig().find_child("FpsArmRig", true, false)
	var sk := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var wrist := sk.get_bone_global_rest(sk.find_bone(&"hand.L"))
	var glove := arms.find_child("PilotAnatomicalGlove", true, false) as MeshInstance3D
	var points: PackedVector3Array = glove.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var hem_count := 0
	for p: Vector3 in points:
		var v := wrist.affine_inverse() * p
		if absf(v.x) < .051 and absf(v.y + .0061) < .00022:
			hem_count += 1
	check(hem_count >= 16, "a abertura do couro tem uma linha reta no punho")
	var skin := arms.find_child("PilotWristSkin", true, false) as MeshInstance3D
	var rest_span := _skin_span(skin, sk, wrist)
	check(rest_span > .045 and rest_span < .068, "dimensão de pulso adulto: %.3f m" % rest_span)
	# The exposed surface is a straight transition between the actual hems,
	# not a narrow ring that falls inward ahead of the leather.
	var start_width := _skin_rest_half_width(skin, wrist, -.017)
	var mid_width := _skin_rest_half_width(skin, wrist, -.010)
	var end_width := _skin_rest_half_width(skin, wrist, -.0061)
	var expected := lerpf(start_width, end_width, (.017-.010)/(.017-.0061))
	check(start_width > .022 and end_width > .022 and absf(mid_width-expected)<.00065,
		"perfil de pele contínuo entre as duas bordas, sem recuo no meio")
	var knit := arms.find_child("PilotKnitCuff", true, false) as MeshInstance3D
	check(knit != null and knit.is_visible_in_tree(), "barra canelada fica separada da pele")
	var rib_normal := (knit.get_active_material(0) as StandardMaterial3D).normal_texture
	check(rib_normal != null and rib_normal.resource_path.ends_with("vortex_knit_cuff_normal.webp"),
		"nervuras do punho vêm da trama canelada própria")
	weapon.magazine = 3
	check(weapon.request_reload(), "recarga real")
	var peak_min := rest_span
	var peak_max := rest_span
	for i in 41:
		await wait_physics_frames(2)
		var span := _skin_span(skin, sk, wrist)
		peak_min = minf(peak_min, span)
		peak_max = maxf(peak_max, span)
	check(peak_min >= rest_span*.975 and peak_max <= rest_span*1.025,
		"o pulso não perde volume durante a recarga: %.3f–%.3f m" % [peak_min, peak_max])
	var sleeve := arms.find_child("PilotSleeveCuff", true, false) as MeshInstance3D
	var mat := sleeve.get_active_material(0) as StandardMaterial3D
	check(mat.normal_texture.resource_path.ends_with("textile_softfold_normal_1024.webp"),
		"as ondulações estão no mapa de normal do tecido")


func _skin_rest_half_width(mesh: MeshInstance3D, wrist: Transform3D, along: float) -> float:
	var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var best := 0.0
	for p: Vector3 in points:
		var v := wrist.affine_inverse() * p
		if absf(v.x) < .06 and absf(v.y-along) < .00019:
			best = maxf(best, absf(v.x))
	return best


func _skin_span(mesh: MeshInstance3D, sk: Skeleton3D, wrist: Transform3D) -> float:
	var a := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per_vertex := joints.size() / vertices.size()
	var first := -1
	var last := -1
	var lx := INF
	var rx := -INF
	for i in vertices.size():
		var v := wrist.affine_inverse() * vertices[i]
		if absf(v.x) > .06 or absf(v.y + .010) > .0002:
			continue
		if v.x < lx:
			lx = v.x
			first = i
		if v.x > rx:
			rx = v.x
			last = i
	if first == -1 or last == -1:
		return 0.0
	var samples: Array[Vector3] = []
	for i: int in [first, last]:
		var posed := Vector3.ZERO
		for j in per_vertex:
			var pos := i*per_vertex+j
			var weight := weights[pos]
			if weight < .00001:
				continue
			var idx := joints[pos]
			var bone := sk.find_bone(mesh.skin.get_bind_name(idx))
			if bone < 0:
				bone = mesh.skin.get_bind_bone(idx)
			var transform := sk.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(idx)
			posed += (transform * vertices[i]) * weight
		samples.append(posed)
	return samples[0].distance_to(samples[1])
