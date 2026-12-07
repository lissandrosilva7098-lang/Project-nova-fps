extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")


func _spawn(start: Vector3) -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, start + Vector3.UP * 0.04))
	await wait_physics_frames(16)
	return player


func test_walks_onto_low_platform_without_jumping_or_taking_impact() -> void:
	var player := await _spawn(Vector3.ZERO)
	add_node(make_block(Vector3(0.0, 0.145, -3.6), Vector3(4.0, 0.29, 3.2)))
	await wait_physics_frames(2)
	Input.action_press(InputActions.MOVE_FORWARD)
	var airborne := false
	var camera_smoothed := false
	var camera := player.get_camera_rig().get_camera()
	var old_y := player.global_position.y
	var old_eye := camera.global_position.y
	for i in 49:
		await tree.physics_frame
		airborne = airborne or not player.is_on_floor()
		var y := player.global_position.y
		var eye := camera.global_position.y
		if y - old_y >= 0.16:
			camera_smoothed = eye - old_eye < 0.12
		old_y = y
		old_eye = eye
	release_all_input()
	check(player.global_position.z < -2.4, "andar sobe ressalto de 29 cm")
	check_near(player.global_position.y, 0.29, 0.032, "termina em cima da plataforma")
	check(not airborne and not player.has_air_jump_charge(), "não simula salto nem libera carga aérea")
	check(camera_smoothed, "câmera absorve a subida do corpo em vez de subir num único quadro")
	check_near(player.get_health().current_health, Player.MAX_HEALTH, 0.1, "não causa dano de queda")


func test_tall_wall_stays_solid_without_jump() -> void:
	var player := await _spawn(Vector3.ZERO)
	add_node(make_block(Vector3(0.0, 0.8, -3.6), Vector3(4.0, 1.6, 3.2)))
	await wait_physics_frames(2)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(48)
	release_all_input()
	check(player.is_on_wall() and player.global_position.z > -2.0, "parede alta continua bloqueando")
	check_near(player.global_position.y, 0.0, 0.06, "não sobe uma parede aos poucos")


func test_step_is_rejected_if_standing_capsule_cannot_fit_under_ceiling() -> void:
	var player := await _spawn(Vector3.ZERO)
	add_node(make_block(Vector3(0.0, 0.145, -3.6), Vector3(4.0, 0.29, 3.2)))
	add_node(make_block(Vector3(0.0, 2.08, -2.7), Vector3(5.0, 0.30, 4.0)))
	await wait_physics_frames(2)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(48)
	release_all_input()
	check(player.is_on_wall() and player.global_position.z > -2.0, "não atravessa teto sobre degrau")
	check_near(player.global_position.y, 0.0, 0.06, "continua no piso original")



func test_ground_step_checks_the_capsule_side_before_advancing() -> void:
	var player := await _spawn(Vector3.ZERO)
	add_node(make_block(Vector3(0.0, 0.145, -3.6), Vector3(4.0, 0.29, 3.2)))
	add_node(make_block(Vector3(0.43, 1.40, -2.9), Vector3(0.12, 2.80, 7.0)))
	await wait_physics_frames(2)
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.MOVE_RIGHT)
	await wait_physics_frames(42)
	release_all_input()
	check(player.global_position.x < 0.045, "a parede lateral não pode ser cruzada")
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(26)
	release_all_input()
	check(player.global_position.z < -2.5, "o corredor permite subir quando o movimento fica livre")



func test_surmounts_curb_from_rest_across_physics_rates() -> void:
	var player := await _spawn(Vector3(0.0, 0.0, -1.65))
	add_node(make_block(Vector3(0.0, 0.155, -3.6), Vector3(4.0, 0.31, 3.2)))
	var previous := Engine.physics_ticks_per_second
	for rate: int in [30, 120]:
		Engine.physics_ticks_per_second = rate
		player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, -1.65)))
		await wait_physics_frames(10)
		Input.action_press(InputActions.MOVE_FORWARD)
		await wait_physics_frames(rate / 2)
		release_all_input()
		check(player.global_position.z < -2.5, "sai do contato inicial mesmo a %d Hz" % rate)
		check_near(player.global_position.y, 0.31, 0.04, "mesma altura no piso superior a %d Hz" % rate)
	Engine.physics_ticks_per_second = previous
