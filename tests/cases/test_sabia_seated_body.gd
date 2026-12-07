extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Driver := preload("res://player/components/rover_seated_body.gd")


func test_sabia_seated_body_fits_the_cabin_and_restores_the_walking_view() -> void:
	var sector := add_node(Node3D.new()) as Node3D
	sector.add_to_group(ExplorationRover.WORLD_GROUP)
	sector.add_child(make_floor())
	var actor := PLAYER_SCENE.instantiate() as Player
	sector.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await wait_physics_frames(14)
	var rig := actor.get_camera_rig()
	var camera := rig.get_camera()
	var initial_mask := camera.cull_mask
	var body := actor.get_node(^"BodyMesh") as CharacterVisual
	var skeleton := body.get_skeleton()
	var body_transform := body.transform
	check(actor.summon_exploration_vehicle(), "chama o veículo real")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	check(actor.board_exploration_vehicle(rover), "jogador real entra no Sabiá")
	await wait_physics_frames(12)
	var seat := rover.get_driver_hip()
	check(seat != null and body.visible, "personagem tem pose renderizável no assento")
	if seat != null:
		var hips := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone(&"hips")).origin)
		check(hips.distance_to(seat.global_position) < 0.016, "pelve ancorada no assento, sem ficar de pé")
	check(camera.cull_mask & Driver.DRIVER_MASK == 0, "corpo externo não atravessa a câmera do motorista")
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "dirigir mantém câmera jogável em primeira pessoa")
	var grips := rover.get_steering_grips()
	for i in 2:
		var side := "L" if i == 0 else "R"
		var knee := rover.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("shin." + side)).origin))
		var foot := rover.to_local(skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("foot." + side)).origin))
		check(knee.z < 0.35 and foot.y < knee.y and foot.y > 0.15, "%s: perna dobrada no espaço dos pedais" % side)
		var wrist := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("hand." + side)).origin)
		check(grips[i] != null and wrist.distance_to(grips[i].global_position) < 0.30, "%s: braço alcança o volante" % side)
	if seat != null and grips[0] != null and grips[1] != null:
		var center := (grips[0].global_position + grips[1].global_position) * 0.5
		var before := camera.to_local(center)
		var cockpit := seat.get_parent().get_parent() as Node3D
		cockpit.rotation.x += 0.25
		cockpit.rotation.z += 0.19
		actor.call(&"_sync_rover_seat", rover)
		center = (grips[0].global_position + grips[1].global_position) * 0.5
		check(before.distance_to(camera.to_local(center)) < 0.025,
			"as rampas não deslocam o volante em relação aos olhos do piloto")
	check(actor.leave_exploration_vehicle(), "desembarca em piso livre")
	check(actor.global_basis.y.distance_to(Vector3.UP) < 0.001, "desembarca de pé após a inclinação da cabine")
	await wait_physics_frames(3)
	check_eq(camera.cull_mask, initial_mask, "restaura máscara da câmera ao sair")
	check_eq(body.transform, body_transform, "pose sentada não desloca corpo a pé")
	check(not body.visible and actor.is_combat_enabled(), "restaura visão de caminhada e combate")
