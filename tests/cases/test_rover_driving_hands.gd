extends TestCase
## Exercita a malha e o esqueleto reais do jogador com a geometria de contato do Sabiá.

const SCENE := preload("res://player/player.tscn")
const ROVER := preload("res://world/vehicle/exploration_rover.tscn")


func test_driving_palms_follow_rotating_wheel_through_free_look() -> void:
	add_node(make_floor())
	var player := SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)))
	await wait_physics_frames(14)
	var camera_rig := player.get_camera_rig()
	var arm_rig := camera_rig.find_child("FpsArmRig", true, false) as FpsArmRig
	check(arm_rig != null, "primeira pessoa disponibiliza braços com rig")
	if arm_rig == null:
		return
	var skeleton := arm_rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var rover := ROVER.instantiate() as ExplorationRover
	add_node(rover)
	# Keep the unloaded vehicle update from recentering the test wheel.
	rover.set_physics_process(false)
	rover.position.z = -0.37
	var grips := rover.get_steering_grips()
	check(grips.size() == 2 and grips[0] != null and grips[1] != null, "aro do Sabiá contém as duas marcas reais")
	if grips.size() != 2 or grips[0] == null or grips[1] == null:
		return
	var left: Node3D = grips[0]
	var right: Node3D = grips[1]
	var wheel := left.get_parent_node_3d()
	check_eq(right.get_parent_node_3d(), wheel, "ambas as marcas giram com a mesma peça")
	var viewmodel := player.get_weapon().get_view_model()
	var meshes := viewmodel.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), "arma de jogo tem geometria renderizada para ocultar")
	if meshes.is_empty():
		return
	var mesh := meshes[0] as MeshInstance3D
	var weapon_layers := mesh.layers
	var initial_upper := _bone_pos(skeleton, &"upperarm.L").distance_to(_bone_pos(skeleton, &"forearm.L"))
	var initial_lower := _bone_pos(skeleton, &"forearm.L").distance_to(_bone_pos(skeleton, &"hand.L"))
	arm_rig.set_driving_pose(left, right)
	var neutral_tip: Vector3
	for angle: float in [0.0, 0.56, -0.65, 0.969, -0.969]:
		wheel.basis = Basis(Vector3.BACK, angle)
		player.rotation.y = angle * -0.91
		await wait_physics_frames(4)
		await tree.create_timer(0.0).timeout
		check(arm_rig.is_visible_in_tree(), "ambas as luvas ficam visíveis ao dirigir")
		var lp := _palm_pos(skeleton, &"hand.L", FpsArmRig.LEFT_PALM)
		var rp := _palm_pos(skeleton, &"hand.R", FpsArmRig.RIGHT_PALM)
		check(lp.distance_to(left.global_position) < 0.006, "palma esquerda segue o aro em %.2f rad (%.3f m)" % [angle, lp.distance_to(left.global_position)])
		check(rp.distance_to(right.global_position) < 0.006, "palma direita segue o aro em %.2f rad (%.3f m)" % [angle, rp.distance_to(right.global_position)])
		check(absf(_bone_pos(skeleton, &"upperarm.L").distance_to(_bone_pos(skeleton, &"forearm.L")) - initial_upper) < 0.004, "volante não estica braço")
		check(absf(_bone_pos(skeleton, &"forearm.L").distance_to(_bone_pos(skeleton, &"hand.L")) - initial_lower) < 0.004, "volante não estica antebraço")
		for side: String in ["L", "R"]:
			var palm := wheel.to_local(lp if side == "L" else rp)
			var wrist := wheel.to_local(_bone_pos(skeleton, StringName("hand." + side)))
			var knuckle := wheel.to_local(_bone_pos(skeleton, StringName("middle.01." + side)))
			check(wrist.z > palm.z + 0.025 and wrist.y < palm.y - 0.015,
				"%s: pulso vem por trás e por baixo do aro (Δy %.3f; Δz %.3f)" %
					[side, wrist.y - palm.y, wrist.z - palm.z])
			check(knuckle.z < wrist.z - 0.035 and knuckle.y > wrist.y + 0.020,
				"%s: dedos saem do pulso para frente e para cima" % side)
			var elbow := wheel.to_local(_bone_pos(skeleton, StringName("forearm." + side)))
			var bend := rad_to_deg((wrist - elbow).angle_to(knuckle - wrist))
			check(bend <= 72.0, "%s: pulso não dobra além da pegada natural (%.1f graus)" % [side, bend])
			var marker := left if side == "L" else right
			var thumb_base := wheel.to_local(_bone_pos(skeleton, StringName("thumb.01." + side)))
			var thumb_pad := wheel.to_local(_bone_pos(skeleton, StringName("thumb.02." + side)))
			var curled_index := wheel.to_local(_bone_pos(skeleton, StringName("index.02." + side)))
			var curled_middle := wheel.to_local(_bone_pos(skeleton, StringName("middle.02." + side)))
			check(absf(thumb_pad.x - marker.position.x) < absf(thumb_base.x - marker.position.x) - 0.015,
				"%s: polegar fecha na direção do aro em vez de ficar aberto" % side)
			check(thumb_pad.z > marker.position.z - 0.026 and
				maxf(curled_index.z, curled_middle.z) < marker.position.z - 0.042,
				"%s: polegar e dedos fecham por lados opostos da borracha" % side)
		var tip_relative := wheel.to_local(_bone_pos(skeleton, &"middle.03.L"))
		if is_zero_approx(angle):
			neutral_tip = tip_relative
		else:
			check(tip_relative.distance_to(neutral_tip) < 0.08, "dedos giram com a empunhadura")
		check_eq(mesh.layers, 0, "arma não aparece na câmera ao dirigir")
	arm_rig.clear_driving_pose()
	await tree.process_frame
	await tree.process_frame
	check_eq(mesh.layers, weapon_layers, "ao sair a arma retorna na mesma camada")
	check_eq(arm_rig.get_clip(), &"fp_idle", "ao sair as mãos voltam ao repouso da arma")


func _bone_pos(skeleton: Skeleton3D, bone: StringName) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)


func _palm_pos(skeleton: Skeleton3D, bone: StringName, offset: Vector3) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(bone)) * offset)
