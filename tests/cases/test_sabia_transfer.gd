extends TestCase

const ACTOR := preload("res://player/player.tscn")


func test_sabia_transfer_camera_travels_and_input_releases_at_both_ends() -> void:
	var world := add_node(Node3D.new()) as Node3D
	world.add_to_group(ExplorationRover.WORLD_GROUP)
	world.add_child(make_floor(Vector2(32, 32)))
	var actor := ACTOR.instantiate() as Player
	world.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await wait_physics_frames(15)
	check(actor.summon_exploration_vehicle(), "chama o Sabiá real")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	await wait_physics_frames(14)
	var real_cam := actor.get_camera_rig().get_camera()
	var origin := real_cam.global_position
	var parked := rover.global_position
	check(actor.request_board_exploration_vehicle(rover), "entrada do jogo inicia movimento")
	check(actor.is_rover_transition_active(), "câmera não teletransporta direto ao volante")
	var animation_cam := actor.get_viewport().get_camera_3d()
	check(animation_cam != real_cam and animation_cam.name == &"SabiaTransferCamera", "câmera de transferência ativa")
	check(animation_cam.global_position.distance_to(origin) < 0.09, "começa na posição dos olhos do jogador")
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(20)
	check(animation_cam.global_position.distance_to(origin) > 0.30, "trajetória tem posição intermediária")
	check(rover.global_position.distance_to(parked) < 0.08, "pedais não movem carro durante embarque")
	Input.action_release(InputActions.MOVE_FORWARD)
	check(await wait_until(func() -> bool: return not actor.is_rover_transition_active(), 55), "entrada termina")
	check_eq(actor.get_viewport().get_camera_3d(), real_cam, "devolve a câmera ao piloto")
	check(actor.is_riding_exploration_vehicle() and not actor.is_combat_enabled(), "fica dirigindo sem disparar")
	var before_exit := real_cam.global_position
	check(actor.request_leave_exploration_vehicle(), "saída real inicia movimento")
	check(actor.is_riding_exploration_vehicle(), "colisão e direção não retornam no meio do desembarque")
	var exit_cam := actor.get_viewport().get_camera_3d()
	check(exit_cam != real_cam, "usa movimento de subida para fora")
	await wait_physics_frames(16)
	check(exit_cam.global_position.distance_to(before_exit) > 0.25, "a saída passa pela lateral da cabine")
	check(await wait_until(func() -> bool: return not actor.is_rover_transition_active(), 55), "saída termina")
	check_eq(actor.get_viewport().get_camera_3d(), real_cam, "devolve a câmera de caminhada")
	check(not actor.is_riding_exploration_vehicle() and actor.is_combat_enabled(), "devolve movimento e combate")
	check(actor.collision_mask == PhysicsLayers.WORLD, "devolve a colisão normal no chão")


func test_sabia_transfer_keeps_body_visible_in_optional_third_person() -> void:
	var world := add_node(Node3D.new()) as Node3D
	world.add_to_group(ExplorationRover.WORLD_GROUP)
	world.add_child(make_floor(Vector2(32, 32)))
	var actor := ACTOR.instantiate() as Player
	world.add_child(actor)
	actor.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await wait_physics_frames(15)
	var rig := actor.get_camera_rig()
	rig.set_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(15)
	check(actor.summon_exploration_vehicle(), "chama o Sabiá na terceira pessoa")
	var rover := actor.get_exploration_vehicle()
	if rover == null:
		return
	await wait_physics_frames(12)
	check(actor.request_board_exploration_vehicle(rover), "a terceira pessoa usa a mesma animação de embarque")
	var pursuit := actor.get_viewport().get_camera_3d()
	check(pursuit != rig.get_camera() and pursuit.get_cull_mask_value(8), "câmera de embarque desenha o corpo")
	await wait_physics_frames(17)
	var body := actor.get_node(^"BodyMesh") as Node3D
	check(body.visible and pursuit.global_position.distance_to(body.global_position) > 2.0,
		"a câmera acompanha o corpo por fora")
	check(await wait_until(func() -> bool: return not actor.is_rover_transition_active(), 55), "retorna à câmera de jogo")
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "embarcar não troca a preferência")
	check(rig.get_camera().get_cull_mask_value(8), "o motorista é visível na terceira pessoa enquanto dirige")
