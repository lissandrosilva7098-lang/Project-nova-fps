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
				var closest := -2.0
				var blocks_reticle := false
				for mesh: MeshInstance3D in gun_model.find_children("*","MeshInstance3D",true,false):
					if mesh.mesh == null or not mesh.visible or str(mesh.name).contains("Muzzle"): continue
					var tr := view * mesh.global_transform
					var bb := mesh.get_aabb()
					var min_project := Vector2(10.0, 10.0)
					var max_project := Vector2(-10.0, -10.0)
					for i in 8:
						var v := tr*bb.get_endpoint(i)
						closest = maxf(v.z,closest)
						var projected := _ndc(v, camera.fov, aspect)
						min_project = min_project.min(projected)
						max_project = max_project.max(projected)
					if min_project.x < 0.030 and max_project.x > -0.030 \
							and min_project.y < 0.030 and max_project.y > -0.030:
						blocks_reticle = true
				var case_label := "%s, FOV %.0f, proporção %.2f" % [id, fov, aspect]
				check(closest < -0.105, "sem atravessar o plano do visor: " + case_label)
				check(coord_muzzle.x < coord_anchor.x,
					"cano aponta à esquerda da ótica: " + case_label)
				if id == &"nemesis_vortex" and is_equal_approx(fov, 65.0) and aspect < 1.9:
					# Referência: foco do cano em ~55% da largura e 51% da altura.
					check(absf(coord_muzzle.x - 0.10) < 0.066 and absf(coord_muzzle.y + 0.02) < 0.11,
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


func test_challenger_dominant_wrist_remains_in_frame_at_rest() -> void:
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
		var wrist := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hand.R")).origin)
		var elbow := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"forearm.R")).origin)
		var cuff := wrist.lerp(elbow, .15)
		var local_wrist := camera.to_local(wrist)
		var local_cuff := camera.to_local(cuff)
		var grip_os := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"fp_weapon")).origin)
		check(local_wrist.z < -.14 and local_cuff.z < -.11, "pulso e manga estão à frente do plano próximo")
		for aspect: float in [16.0 / 9.0, 20.0 / 9.0]:
			var projected := _ndc(local_cuff, camera.fov, aspect)
			check(absf(projected.x) < .97 and projected.y > -.96,
				"manga direita não é cortada do repouso: FOV %.0f / %.2f (%s)" % [fov, aspect, projected])
		check(grip_os.distance_to(grip.global_position) < .04, "encaixe segue a arma com manga visível")
	GameSettings.set_value(SettingKeys.CAMERA_FOV, previous)
