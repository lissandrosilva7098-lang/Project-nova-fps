extends TestCase

func test_all_weapon_silhouettes_at_wide_and_narrow_fov() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.047))
	var gun := player.get_weapon()
	var rig := player.get_camera_rig()
	var camera := rig.get_camera()
	var old := GameSettings.get_float(SettingKeys.CAMERA_FOV)
	var ids: Array[StringName] = []
	for definition: GameDefinition in DataRegistry.get_all(WeaponDefinition.CATEGORY):
		var weapon := definition as WeaponDefinition
		if weapon != null and not weapon.is_melee():
			ids.append(weapon.id)
	gun.set_loadout(ids)
	for fov in [50.0,65.0,90.0]:
		GameSettings.set_value(SettingKeys.CAMERA_FOV,fov)
		for id: StringName in ids:
			check(gun.equip_by_id(id), "arma %s" % id)
			await wait_physics_frames(18)
			var gun_model := gun.get_view_model()
			var view := camera.global_transform.affine_inverse()
			var anchor := gun_model.get_node(^"SightAnchor") as Marker3D
			var muzzle := gun.get_muzzle()
			for aspect in [16.0/9.0,20.0/9.0]:
				var coord_anchor := _ndc(view*anchor.global_position,camera.fov,aspect)
				var coord_muzzle := _ndc(view*muzzle.global_position,camera.fov,aspect)
				var clips_view := false
				var blocks_reticle := false
				for mesh: MeshInstance3D in gun_model.find_children("*","MeshInstance3D",true,false):
					if mesh.mesh == null or not mesh.visible or str(mesh.name).contains("Muzzle"): continue
					var tr := view * mesh.global_transform
					var bb := mesh.get_aabb()
					var closest := -INF
					var min_project := Vector2(10.0, 10.0)
					var max_project := Vector2(-10.0, -10.0)
					for i in 8:
						var v := tr*bb.get_endpoint(i)
						closest = maxf(v.z,closest)
						var projected := _ndc(v, camera.fov, aspect)
						min_project = min_project.min(projected)
						max_project = max_project.max(projected)
					if closest >= -0.105:
						clips_view = clips_view or _mesh_in_frustum(mesh, tr, camera.fov, aspect, 1.0, camera.near, 0.105)
					if closest > 0.0 or min_project.x < 0.030 and max_project.x > -0.030 \
							and min_project.y < 0.030 and max_project.y > -0.030:
						blocks_reticle = blocks_reticle or _mesh_in_frustum(mesh, tr, camera.fov, aspect, 0.03, camera.near, camera.far)
				var case_label := "%s, FOV %.0f, proporção %.2f" % [id, fov, aspect]
				check(not clips_view, "sem atravessar o plano do visor: " + case_label)
				check(coord_muzzle.x < coord_anchor.x,
					"cano aponta à esquerda da ótica: " + case_label)
				if id == &"nemesis_vortex" and is_equal_approx(fov, 65.0) and aspect < 1.9:
					# Referência: foco do cano em ~55% da largura e 57% da altura.
					check(absf(coord_muzzle.x - 0.10) < 0.066 and absf(coord_muzzle.y + 0.14) < 0.11,
						"repouso da Vórtice corresponde ao quadro-alvo em 16:9")
				check(coord_muzzle.y > -1.10 and coord_muzzle.x > -0.27 and not blocks_reticle,
					"cano não sai da composição lateral nem ocupa a mira: " + case_label)
				if is_equal_approx(fov, 65.0) and aspect > 1.9:
					check(coord_muzzle.x > 0.045 and coord_muzzle.x < 0.33
						and coord_muzzle.y > -0.28 and coord_muzzle.y < 0.13,
						"cano ocupa a faixa perto do centro direito em 20:9: %s (%s)" % [id, coord_muzzle])
	GameSettings.set_value(SettingKeys.CAMERA_FOV,old)


func _ndc(v: Vector3,fov: float,aspect: float) -> Vector2:
	var f := -v.z * tan(deg_to_rad(fov/2.0))
	return Vector2(v.x/(f*aspect),v.y/f)


func test_challenger_keeps_its_grip_when_walking_then_sprinting() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.047))
	var rig := player.get_camera_rig()
	var gun := player.get_weapon()
	gun.set_loadout([&"challenger"])
	check(gun.equip_by_id(&"challenger"), "carabina equipada")
	await wait_physics_frames(36)
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var grip := gun.get_view_model().get_node("GripRight") as Node3D
	var weapon_bone := skeleton.find_bone(&"fp_weapon")
	for i in 3:
		if i == 1:
			Input.action_press(InputActions.MOVE_FORWARD)
		elif i == 2:
			Input.action_press(InputActions.SPRINT)
		await wait_physics_frames(20)
		var grip_world := skeleton.to_global(skeleton.get_bone_global_pose(weapon_bone).origin)
		check(grip_world.distance_to(grip.global_position) < 0.038,
			"mão dominante presa à Challenger em repouso/andando/correndo: %d" % i)
		check_eq(arms.get_clip(), &"fp_sprint" if i == 2 else &"fp_idle", "clipe da locomoção")
	Input.action_release(InputActions.SPRINT)
	Input.action_release(InputActions.MOVE_FORWARD)


func test_challenger_glove_and_muzzle_at_rest_and_reload() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * .047))
	var gun := player.get_weapon()
	gun.set_loadout([&"challenger"])
	check(gun.equip_by_id(&"challenger"), "equipou a arma das capturas")
	await wait_physics_frames(38)
	var rig := player.get_camera_rig()
	var camera := rig.get_camera()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	if arms == null:
		check(false, "rig FPS presente")
		return
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var grip := gun.get_view_model().get_node("GripRight") as Node3D
	var previous := GameSettings.get_float(SettingKeys.CAMERA_FOV)
	for fov: float in [50.0, 65.0, 90.0]:
		GameSettings.set_value(SettingKeys.CAMERA_FOV, fov)
		await wait_physics_frames(24)
		var wrist := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")).origin)
		var elbow := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"forearm.L")).origin)
		var cuff := wrist.lerp(elbow, 0.28)
		var knuckle := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"middle.01.L")).origin)
		var local_wrist := camera.to_local(wrist)
		var local_cuff := camera.to_local(cuff)
		var grip_os := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"fp_weapon")).origin)
		check(local_wrist.z < -.14 and local_cuff.z < -.11, "pulso e manga estão à frente do plano próximo")
		for aspect: float in [16.0 / 9.0, 20.0 / 9.0]:
			var palm_uv := _screen_uv(camera.to_local(knuckle), camera.fov, aspect)
			var wrist_uv := _screen_uv(local_wrist, camera.fov, aspect)
			var cuff_uv := _screen_uv(local_cuff, camera.fov, aspect)
			check(palm_uv.x > 0.50 and palm_uv.x < 0.67 and palm_uv.y > 0.65 and palm_uv.y < 0.86,
				"luva sob o guarda-mão: FOV %.0f, %s" % [fov, palm_uv])
			check(wrist_uv.y > 0.86 and wrist_uv.y < 1.03 and cuff_uv.y > 0.98,
				"só a boca da manga entra pela borda: FOV %.0f, pulso %s, manga %s" % [fov, wrist_uv, cuff_uv])
			if is_equal_approx(fov, 65.0) and aspect < 1.9:
				var muzzle_uv := _screen_uv(camera.to_local(gun.get_muzzle().global_position), camera.fov, aspect)
				check(muzzle_uv.distance_to(Vector2(0.55, 0.57)) < 0.025, "cano da Challenger na referência em repouso")
		check(grip_os.distance_to(grip.global_position) < .04, "mão dominante acompanha a pega")

	GameSettings.set_value(SettingKeys.CAMERA_FOV, 65.0)
	await wait_physics_frames(24)
	gun.magazine -= 1
	check(gun.request_reload(), "recarga da Challenger iniciada")
	var samples := 0
	for i in range(ceili(gun.definition.reload_seconds * Engine.physics_ticks_per_second)):
		await wait_physics_frames(1)
		var phase := gun.get_reload_progress()
		if phase < 0.63 or phase > 0.72:
			continue
		samples += 1
		var muzzle := _screen_uv(camera.to_local(gun.get_muzzle().global_position), camera.fov, 16.0 / 9.0)
		var grip_uv := _screen_uv(camera.to_local(grip.global_position), camera.fov, 16.0 / 9.0)
		var wrist := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")).origin)
		var finger := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"middle.01.L")).origin)
		var wrist_uv := _screen_uv(camera.to_local(wrist), camera.fov, 16.0 / 9.0)
		var finger_uv := _screen_uv(camera.to_local(finger), camera.fov, 16.0 / 9.0)
		check(muzzle.distance_to(Vector2(0.47, 0.06)) < 0.06, "cano no alto durante a inserção: %s" % muzzle)
		check(grip_uv.x > muzzle.x + 0.09 and grip_uv.y > muzzle.y + 0.41, "arma sobe na diagonal durante a recarga")
		check(wrist_uv.y > 0.85 and wrist_uv.x > 0.48 and wrist_uv.x < 0.66
			and finger_uv.y < 0.92 and finger_uv.y < wrist_uv.y - 0.06,
			"luva visível junto ao carregador, punho na borda: %s, %s" % [finger_uv, wrist_uv])
	check(samples > 0, "fase de inserção observada")
	GameSettings.set_value(SettingKeys.CAMERA_FOV, previous)


func test_challenger_real_recoil_keeps_weapon_outside_the_near_plane() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.047))
	var gun := player.get_weapon()
	var camera := player.get_camera_rig().get_camera()
	var old := GameSettings.get_float(SettingKeys.CAMERA_FOV)
	gun.set_loadout([&"challenger"])
	check(gun.equip_by_id(&"challenger"), "carabina equipada para medir o recuo real")
	for fov: float in [50.0, 65.0, 90.0]:
		GameSettings.set_value(SettingKeys.CAMERA_FOV, fov)
		await wait_physics_frames(25)
		var rounds := gun.magazine
		gun.set_trigger(true)
		await wait_physics_frames(2)
		gun.set_trigger(false)
		check_eq(gun.magazine, rounds - 1, "disparo real pós-transição em FOV %.0f" % fov)
		var hit_near := false
		for i: int in 6:
			var view := camera.global_transform.affine_inverse()
			for mesh: MeshInstance3D in gun.get_view_model().find_children("*", "MeshInstance3D", true, false):
				if mesh.mesh == null or not mesh.is_visible_in_tree() or str(mesh.name).contains("Muzzle"):
					continue
				var pose := view * mesh.global_transform
				var aabb := pose * mesh.get_aabb()
				if aabb.end.z < -(camera.near + 0.012):
					continue
				hit_near = hit_near or _mesh_in_frustum(mesh, pose, camera.fov, 16.0 / 9.0,
					1.0, 0.003, camera.near + 0.012)
			await wait_physics_frames(1)
		check(not hit_near, "nenhuma parte da arma atravessa o plano de visão com recuo em FOV %.0f" % fov)
	GameSettings.set_value(SettingKeys.CAMERA_FOV, old)


func _screen_uv(point: Vector3, fov: float, aspect: float) -> Vector2:
	return Vector2(0.5, 0.5) + _ndc(point, fov, aspect) * Vector2(0.5, -0.5)


# Uma caixa girada que abrange a coronha pode cobrir a mira mesmo com toda
# a geometria fora do quadro. Recorte os triângulos nos casos ambíguos.
func _mesh_in_frustum(mesh: MeshInstance3D, view_transform: Transform3D, fov: float,
		aspect: float, radius: float, near_z: float, far_z: float) -> bool:
	var y := tan(deg_to_rad(fov * 0.5)) * radius
	var x := y * aspect
	var planes: Array[Plane] = [Plane(Vector3.BACK, -near_z), Plane(Vector3.FORWARD, far_z)]
	for normal: Vector3 in [Vector3(1, 0, x), Vector3(-1, 0, x), Vector3(0, 1, y), Vector3(0, -1, y)]:
		planes.append(Plane(normal.normalized(), 0.0))
	var faces := view_transform * mesh.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var polygon := faces.slice(i, i + 3)
		for plane: Plane in planes:
			polygon = Geometry3D.clip_polygon(polygon, plane)
			if polygon.is_empty():
				break
		if not polygon.is_empty():
			return true
	return false


func test_all_firearm_gloves_remain_at_bottom_in_ready_and_reload() -> void:
	add_node(make_floor())
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.047))
	var previous := GameSettings.get_float(SettingKeys.CAMERA_FOV)
	GameSettings.set_value(SettingKeys.CAMERA_FOV, 65.0)
	var gun := player.get_weapon()
	var rig := player.get_camera_rig()
	var camera := rig.get_camera()
	var arms := rig.find_child("FpsArmRig", true, false) as FpsArmRig
	var skeleton := arms.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ids: Array[StringName] = []
	for definition: GameDefinition in DataRegistry.get_all(WeaponDefinition.CATEGORY):
		var weapon := definition as WeaponDefinition
		if weapon != null and not weapon.is_melee():
			ids.append(weapon.id)
	gun.set_loadout(ids)
	for id: StringName in ids:
		check(gun.equip_by_id(id), "equipou %s" % id)
		await wait_physics_frames(40)
		for state in 2:
			if state == 1:
				gun.magazine -= 1
				check(gun.request_reload(), "recarga de %s" % id)
				var reached := await wait_until(func() -> bool: return gun.get_reload_progress() >= 0.65,
					ceili(gun.definition.reload_seconds * Engine.physics_ticks_per_second) + 2)
				check(reached, "o carregador chegou à fase de inserção: %s" % id)
			var wrist := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.L")).origin)
			var elbow := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"forearm.L")).origin)
			for aspect: float in [16.0 / 9.0, 20.0 / 9.0]:
				var wrist_uv := _screen_uv(camera.to_local(wrist), camera.fov, aspect)
				var cuff_uv := _screen_uv(camera.to_local(wrist.lerp(elbow, 0.28)), camera.fov, aspect)
				check(wrist_uv.y > 0.85 and wrist_uv.y < 1.08 and cuff_uv.y > 0.97,
					"punho na borda inferior %s, estado %d, pulso %s, manga %s" % [id, state, wrist_uv, cuff_uv])
			gun.cancel_reload()
	GameSettings.set_value(SettingKeys.CAMERA_FOV, previous)
