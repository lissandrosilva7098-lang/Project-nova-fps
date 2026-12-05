extends TestCase
## Testes da câmera: alternância FPS/TPS, transição suave, limites verticais,
## sensibilidade, colisão com paredes e continuidade do movimento.

const PLAYER_SCENE := preload("res://player/player.tscn")
const SPAWN_POSITION := Vector3(0.0, 0.05, 0.0)
const SETTLE_FRAMES := 30

var _saved_perspective: String = ""
var _saved_touch_sensitivity: float = 1.0
var _saved_aim_mode: String = "hold"


func _spawn_player(perspective: CameraRig.Perspective) -> Player:
	_saved_perspective = GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	_saved_touch_sensitivity = GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_SENSITIVITY)
	_saved_aim_mode = GameSettings.get_string(SettingKeys.CONTROLS_AIM_MODE)
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE,
		"first_person" if perspective == CameraRig.Perspective.FIRST_PERSON else "third_person")
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, SPAWN_POSITION))
	await wait_physics_frames(SETTLE_FRAMES)
	return player


func _restore_settings() -> void:
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, _saved_perspective)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SENSITIVITY, _saved_touch_sensitivity)
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, _saved_aim_mode)


func test_toggle_switches_perspective_and_emits_signals() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var rig_signals: Array[int] = []
	rig.perspective_changed.connect(func(value: CameraRig.Perspective) -> void: rig_signals.append(int(value)))
	var bus_signals: Array[int] = []
	EventBus.camera_perspective_changed.connect(func(value: int) -> void: bus_signals.append(value))
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "começa em terceira pessoa")
	rig.toggle_perspective()
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "alterna para primeira pessoa")
	rig.toggle_perspective()
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "volta para terceira pessoa")
	check_eq(rig_signals.size(), 2, "sinal do rig emitido a cada troca")
	check_eq(bus_signals.size(), 2, "evento global emitido a cada troca")
	_restore_settings()


func test_toggle_action_switches_perspective() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var event := InputEventAction.new()
	event.action = InputActions.TOGGLE_CAMERA
	event.pressed = true
	Input.parse_input_event(event)
	await wait_frames(2)
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "a ação toggle_camera (botão de toque/tecla V) troca a câmera")
	_restore_settings()


func test_transition_is_gradual_not_instant() -> void:
	var player := await _spawn_player(CameraRig.Perspective.FIRST_PERSON)
	var rig := player.get_camera_rig()
	check(rig.get_pivot_distance() < 0.3, "em primeira pessoa a câmera fica no pivô (%.2f)" % rig.get_pivot_distance())
	check(not player.is_body_visible(), "corpo escondido em primeira pessoa")
	rig.set_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(2)
	var early := rig.get_pivot_distance()
	await wait_physics_frames(90)
	var late := rig.get_pivot_distance()
	check(early < late, "a câmera se afasta gradualmente (%.2f -> %.2f)" % [early, late])
	check(early < GameSettings.get_float(SettingKeys.CAMERA_TP_DISTANCE) * 0.95, "logo após a troca ainda não chegou ao destino")
	check_near(late, GameSettings.get_float(SettingKeys.CAMERA_TP_DISTANCE), 0.2, "chega à distância configurada")
	check(player.is_body_visible(), "corpo visível em terceira pessoa")
	_restore_settings()


func test_movement_continues_while_toggling() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(30)
	var z_before := player.global_position.z
	rig.toggle_perspective()
	await wait_physics_frames(30)
	var z_after := player.global_position.z
	release_all_input()
	check(z_after < z_before - 1.0, "o personagem continua andando durante a troca (%.2f -> %.2f)" % [z_before, z_after])
	check(is_instance_valid(player) and player.is_inside_tree(), "a cena não foi reiniciada")
	_restore_settings()


func test_pitch_is_clamped_to_profile_limits() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var profile := rig.get_active_profile()
	rig.add_pitch(1000.0)
	var pivot := rig.get_node("Pivot") as Node3D
	check_near(pivot.rotation_degrees.x, profile.pitch_max_degrees, 0.01, "limite superior de inclinação")
	rig.add_pitch(-1000.0)
	check_near(pivot.rotation_degrees.x, profile.pitch_min_degrees, 0.01, "limite inferior de inclinação")
	check(profile.pitch_max_degrees <= 89.0 and profile.pitch_min_degrees >= -89.0, "limites nunca chegam a ±90°")
	_restore_settings()


func test_touch_drag_rotates_player_and_scales_with_sensitivity() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SENSITIVITY, 1.0)
	InputService.clear_look_delta()
	var yaw_start := player.rotation_degrees.y
	InputService.add_touch_look_drag(Vector2(100.0, 0.0))
	await wait_physics_frames(2)
	var normal_turn := absf(player.rotation_degrees.y - yaw_start)
	check_near(normal_turn, 100.0 * InputService.TOUCH_DEGREES_PER_PIXEL, 0.5, "arrasto horizontal gira o personagem")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SENSITIVITY, 2.0)
	var yaw_mid := player.rotation_degrees.y
	InputService.add_touch_look_drag(Vector2(100.0, 0.0))
	await wait_physics_frames(2)
	var double_turn := absf(player.rotation_degrees.y - yaw_mid)
	check_near(double_turn, normal_turn * 2.0, 1.0, "o dobro da sensibilidade gira o dobro")
	_restore_settings()


func test_vertical_drag_tilts_camera_within_limits() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var pivot := rig.get_node("Pivot") as Node3D
	InputService.clear_look_delta()
	InputService.add_touch_look_drag(Vector2(0.0, -100.0))
	await wait_physics_frames(2)
	check(pivot.rotation_degrees.x > 1.0, "arrastar para cima inclina a câmera para cima (%.2f)" % pivot.rotation_degrees.x)
	for _i in 30:
		InputService.add_touch_look_drag(Vector2(0.0, -400.0))
		await wait_physics_frames(1)
	check(pivot.rotation_degrees.x <= rig.get_active_profile().pitch_max_degrees + 0.01, "inclinação respeita o limite")
	_restore_settings()


func test_camera_does_not_go_through_wall_behind_player() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var free_distance := rig.get_pivot_distance()
	# Parede a 1,5 m atrás do jogador (que olha para -Z): a face fica em z = 1,5.
	add_node(make_block(Vector3(0.0, 2.0, 2.0), Vector3(12.0, 4.0, 1.0)))
	await wait_physics_frames(60)
	var camera := rig.get_camera()
	check(camera.global_position.z < 1.5, "a câmera fica antes da parede (z=%.2f)" % camera.global_position.z)
	check(rig.get_pivot_distance() < free_distance - 0.5,
		"o braço encurta junto à parede (%.2f -> %.2f)" % [free_distance, rig.get_pivot_distance()])
	_restore_settings()


func test_view_socket_follows_pitch_and_profile() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var socket := rig.get_view_socket()
	check(socket != null, "o rig oferece um ponto de encaixe para armas")
	var profile := rig.get_active_profile()
	check(socket.position.distance_to(profile.view_socket_offset) < 0.05, "encaixe na posição do perfil de 3ª pessoa")
	rig.set_perspective(CameraRig.Perspective.FIRST_PERSON)
	await wait_physics_frames(60)
	check(socket.position.distance_to(rig.get_active_profile().view_socket_offset) < 0.05, "encaixe migra para a posição de 1ª pessoa")
	var forward_before := -socket.global_basis.z
	rig.add_pitch(30.0)
	var forward_after := -socket.global_basis.z
	check(forward_after.y > forward_before.y + 0.3, "o encaixe acompanha a inclinação da câmera")
	_restore_settings()


func test_first_person_camera_moves_with_steps_and_settles_at_rest_and_while_ads() -> void:
	var player := await _spawn_player(CameraRig.Perspective.FIRST_PERSON)
	var rig := player.get_camera_rig()
	var camera := rig.get_camera()
	var rest_y := (camera.global_position - player.global_position).y
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(20)
	var walk_span := await _relative_camera_height_span(player, 36)
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(24)
	var sprint_span := await _relative_camera_height_span(player, 36)
	check(walk_span > 0.021, "caminhada move a Camera3D para cima e para baixo")
	check(sprint_span > walk_span * 1.15, "corrida tem passada mais marcada que caminhada")
	release_all_input()
	await wait_physics_frames(35)
	check_near((camera.global_position - player.global_position).y, rest_y, 0.004, "câmera se estabiliza ao parar")
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(18)
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, "hold")
	# O player produz o estado de mira na física; use o Input ali para testar ADS.
	Input.action_press(InputActions.AIM)
	await wait_physics_frames(30)
	check(rig.is_aiming(), "ADS permanece disponível durante a caminhada")
	check((await _relative_camera_height_span(player, 30)) < 0.010, "ADS não oscila com a passada")
	release_all_input()
	_restore_settings()


func _relative_camera_height_span(player: Player, frames: int) -> float:
	var camera := player.get_camera_rig().get_camera()
	var lowest := INF
	var highest := -INF
	for _frame in frames:
		await wait_physics_frames(1)
		var height := (camera.global_position - player.global_position).y
		lowest = minf(lowest, height)
		highest = maxf(highest, height)
	return highest - lowest
