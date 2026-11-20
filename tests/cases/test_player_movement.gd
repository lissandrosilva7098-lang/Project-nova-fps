extends TestCase
## Testes do personagem: movimento relativo à câmera, corrida, pulo,
## gravidade, colisão, consistência entre taxas de quadros, vida e morte.

const PLAYER_SCENE := preload("res://player/player.tscn")
const SPAWN_POSITION := Vector3(0.0, 0.05, 0.0)
const SETTLE_FRAMES := 20
## Deslocamento esperado em 1 s andando: aceleração de 40 m/s² até 5 m/s.
const EXPECTED_WALK_DISTANCE_1S := 4.69


func _spawn_player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, SPAWN_POSITION))
	await wait_physics_frames(SETTLE_FRAMES)
	return player


func _distance_after(player: Player, action: StringName, frames: int, extra_action: StringName = &"") -> Vector3:
	player.place_at_spawn(Transform3D(Basis.IDENTITY, SPAWN_POSITION))
	await wait_physics_frames(SETTLE_FRAMES)
	var start := player.global_position
	Input.action_press(action)
	if extra_action != &"":
		Input.action_press(extra_action)
	await wait_physics_frames(frames)
	var end := player.global_position
	release_all_input()
	return end - start


func _note_air_state(new_state: PlayerLocomotion.State, _previous: PlayerLocomotion.State, seen: Array[bool]) -> void:
	if new_state == PlayerLocomotion.State.JUMP or new_state == PlayerLocomotion.State.FALL:
		seen[0] = true


func test_player_settles_on_floor() -> void:
	var player := await _spawn_player()
	check(player.is_on_floor(), "o jogador pousa no chão")
	check_near(player.global_position.y, 0.0, 0.1, "altura sobre o chão")
	check_eq(player.get_locomotion().state, PlayerLocomotion.State.IDLE, "parado = IDLE")


func test_forward_moves_along_facing_direction() -> void:
	var player := await _spawn_player()
	var moved := await _distance_after(player, InputActions.MOVE_FORWARD, 60)
	check(moved.z < -3.5, "andar para frente avança em -Z (obtido %.2f)" % moved.z)
	check(absf(moved.x) < 0.05, "sem desvio lateral")


func test_movement_is_relative_to_camera_yaw() -> void:
	var player := await _spawn_player()
	player.global_basis = Basis(Vector3.UP, PI * 0.5)
	await wait_physics_frames(2)
	var start := player.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(60)
	release_all_input()
	var moved := player.global_position - start
	check(moved.x < -3.5, "virado 90° à esquerda, 'frente' vai para -X (obtido %.2f)" % moved.x)
	check(absf(moved.z) < 0.1, "sem desvio em Z")


func test_backward_and_strafe_directions() -> void:
	var player := await _spawn_player()
	var back := await _distance_after(player, InputActions.MOVE_BACK, 45)
	check(back.z > 2.0, "para trás avança em +Z (obtido %.2f)" % back.z)
	var right := await _distance_after(player, InputActions.MOVE_RIGHT, 45)
	check(right.x > 2.0, "direita avança em +X (obtido %.2f)" % right.x)
	var left := await _distance_after(player, InputActions.MOVE_LEFT, 45)
	check(left.x < -2.0, "esquerda avança em -X (obtido %.2f)" % left.x)


func test_sprint_is_faster_than_walk() -> void:
	var player := await _spawn_player()
	var walk := await _distance_after(player, InputActions.MOVE_FORWARD, 60)
	var sprint := await _distance_after(player, InputActions.MOVE_FORWARD, 60, InputActions.SPRINT)
	check(sprint.length() > walk.length() * 1.3,
		"correr percorre mais que andar (%.2f vs %.2f)" % [sprint.length(), walk.length()])


func test_analog_input_scales_speed() -> void:
	var player := await _spawn_player()
	Input.action_press(InputActions.MOVE_FORWARD, 1.0)
	await wait_physics_frames(60)
	var full := absf(player.velocity.z)
	release_all_input()
	await wait_physics_frames(30)
	Input.action_press(InputActions.MOVE_FORWARD, 0.5)
	await wait_physics_frames(60)
	var half := absf(player.velocity.z)
	release_all_input()
	check(half > 0.5, "meio analógico já move o personagem (%.2f)" % half)
	check(half < full * 0.85, "meio analógico é mais lento que o analógico cheio (%.2f vs %.2f)" % [half, full])


func test_jump_rises_and_lands() -> void:
	var player := await _spawn_player()
	var start_y := player.global_position.y
	var peak := start_y
	Input.action_press(InputActions.JUMP)
	await wait_physics_frames(3)
	release_all_input()
	for _i in 90:
		peak = maxf(peak, player.global_position.y)
		await wait_physics_frames(1)
	check(peak - start_y > 1.2 and peak - start_y < 1.8,
		"altura do pulo coerente com a física (obtido %.2f)" % (peak - start_y))
	check(player.is_on_floor(), "volta ao chão depois do pulo")


func test_jump_requires_floor() -> void:
	var player := await _spawn_player()
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 6.0, 0.0)))
	await wait_physics_frames(2)
	var velocity_before := player.velocity.y
	Input.action_press(InputActions.JUMP)
	await wait_physics_frames(3)
	release_all_input()
	check(player.velocity.y <= velocity_before, "não há pulo no ar (vy %.2f -> %.2f)" % [velocity_before, player.velocity.y])


func test_gravity_and_floor_collision() -> void:
	var player := await _spawn_player()
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 4.0, 0.0)))
	var landed := await wait_until(func() -> bool: return player.is_on_floor(), 120)
	check(landed, "cai e pousa no chão")
	check(player.global_position.y > -0.1, "não atravessa o chão (y=%.2f)" % player.global_position.y)


func test_wall_blocks_player() -> void:
	var player := await _spawn_player()
	add_node(make_block(Vector3(0.0, 1.5, -4.0), Vector3(10.0, 3.0, 1.0)))
	await wait_physics_frames(2)
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(150)
	release_all_input()
	check(player.global_position.z > -3.5, "a parede impede a passagem (z=%.2f)" % player.global_position.z)


func test_locomotion_states_follow_movement() -> void:
	var player := await _spawn_player()
	var locomotion := player.get_locomotion()
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(40)
	check_eq(locomotion.state, PlayerLocomotion.State.WALK, "andando = WALK")
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(40)
	check_eq(locomotion.state, PlayerLocomotion.State.SPRINT, "correndo = SPRINT")
	release_all_input()
	var seen_air: Array[bool] = [false]
	locomotion.state_changed.connect(_note_air_state.bind(seen_air))
	await wait_physics_frames(60)
	Input.action_press(InputActions.JUMP)
	await wait_physics_frames(3)
	release_all_input()
	await wait_physics_frames(100)
	check(seen_air[0], "o estado muda para JUMP/FALL no ar")
	check_eq(locomotion.state, PlayerLocomotion.State.IDLE, "volta a IDLE depois de pousar")


func test_movement_is_consistent_across_physics_rates() -> void:
	var player := await _spawn_player()
	var distances: Array[float] = []
	for rate: int in [30, 60, 120]:
		Engine.physics_ticks_per_second = rate
		await wait_physics_frames(3)
		var moved := await _distance_after(player, InputActions.MOVE_FORWARD, rate)
		distances.append(absf(moved.z))
	Engine.physics_ticks_per_second = 60
	for index in distances.size():
		check_near(distances[index], EXPECTED_WALK_DISTANCE_1S, 0.45,
			"deslocamento em 1 s na taxa #%d" % index)
	check_near(distances[0], distances[2], 0.35, "30 Hz e 120 Hz percorrem distâncias equivalentes")


func test_fall_below_limit_respawns_at_spawn() -> void:
	var player := await _spawn_player()
	player.global_position = Vector3(0.0, Player.FALL_LIMIT_Y - 5.0, 0.0)
	await wait_physics_frames(4)
	check(player.global_position.y > -1.0, "voltou ao ponto de surgimento (y=%.2f)" % player.global_position.y)


func test_player_has_health_and_group() -> void:
	var player := await _spawn_player()
	check(player.is_in_group(&"player"), "jogador no grupo 'player'")
	check_eq(player.get_health().current_health, Player.MAX_HEALTH, "vida inicial cheia")
	check(HealthComponent.find_on(player) == player.get_health(), "vida localizável por find_on")


func test_death_blocks_input_then_respawns_with_full_health() -> void:
	var player := await _spawn_player()
	var deaths: Array[int] = [0]
	player.died.connect(func() -> void: deaths[0] += 1)
	player.get_health().apply_damage(DamageInfo.create(Player.MAX_HEALTH * 2.0))
	check(player.is_dead(), "marcado como morto")
	check_eq(deaths[0], 1, "sinal died emitido")
	var before := player.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(30)
	release_all_input()
	check(player.global_position.distance_to(before) < 0.05, "morto não se move")
	var respawned := await wait_until(func() -> bool: return not player.is_dead(), 240)
	check(respawned, "reaparece depois do atraso")
	check_eq(player.get_health().current_health, Player.MAX_HEALTH, "volta com vida cheia")
