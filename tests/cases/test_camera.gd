extends TestCase
## Testa as câmeras jogáveis e suas transições e prévias.

const PLAYER_SCENE := preload("res://player/player.tscn")
const SPAWN_POSITION := Vector3(0.0, 0.05, 0.0)
const SETTLE_FRAMES := 30

var _saved_touch_sensitivity: float = 1.0
var _saved_aim_mode: String = "hold"


func _spawn_player(perspective: CameraRig.Perspective) -> Player:
	_saved_touch_sensitivity = GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_SENSITIVITY)
	_saved_aim_mode = GameSettings.get_string(SettingKeys.CONTROLS_AIM_MODE)
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.get_camera_rig().set_preview_perspective(perspective)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, SPAWN_POSITION))
	await wait_physics_frames(SETTLE_FRAMES)
	return player


func _restore_settings() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SENSITIVITY, _saved_touch_sensitivity)
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, _saved_aim_mode)


func test_gameplay_camera_starts_in_first_person_and_obeys_the_saved_option() -> void:
	var before := GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	var spec := GameSettings.get_spec(SettingKeys.CAMERA_PERSPECTIVE)
	check(spec != null and spec.default_value == "first_person", "primeira pessoa é o padrão da configuração")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
	add_node(make_floor())
	var player := add_node(PLAYER_SCENE.instantiate()) as Player
	player.place_at_spawn(Transform3D(Basis.IDENTITY, SPAWN_POSITION))
	await wait_physics_frames(SETTLE_FRAMES)
	var rig := player.get_camera_rig()
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "instância jogável estreia na câmera padrão")
	check(not player.is_body_visible(), "corpo não tapa a visão")
	check(rig.get_pivot_distance() < 0.03, "câmera alinhada ao olho")

	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "third_person")
	await wait_physics_frames(60)
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "preferência altera câmera em jogo sem reiniciar")
	check(player.is_body_visible(), "modelo do personagem aparece em terceira pessoa")
	check(rig.get_pivot_distance() > 1.0, "câmera se afasta do personagem")

	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
	await wait_physics_frames(60)
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "configuração restaura primeira pessoa")
	check(not player.is_body_visible(), "modelo volta a sair da vista FPS")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, before)


func test_camera_option_from_settings_tab_uses_localized_labels_and_persists() -> void:
	var previous := GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
	var scene := load("res://ui/settings/settings_screen.tscn") as PackedScene
	var settings := add_node(scene.instantiate()) as Control
	check(settings.call(&"select_category", &"camera"), "aba Câmera acessível na tela real")
	var rows: Dictionary = settings.get("_rows")
	var perspective_row := rows.get(SettingKeys.CAMERA_PERSPECTIVE) as SettingRow
	check(perspective_row != null, "existe linha de Perspectiva na aba real")
	if perspective_row != null:
		var button := perspective_row.get("_option_button") as OptionButton
		check(button != null and button.item_count == 2, "a linha possui as duas perspectivas")
		if button != null and button.item_count == 2:
			check_eq(button.get_item_text(0), "Primeira pessoa", "primeira opção localizada")
			check_eq(button.get_item_text(1), "Terceira pessoa", "segunda opção localizada")
			button.select(1)
			button.item_selected.emit(1)
			check_eq(GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE), "third_person", "evento da interface grava terceira pessoa")
			settings.call(&"close")
			var saved := ConfigFile.new()
			check_eq(saved.load(GameSettings.SETTINGS_PATH), OK, "menu fecha salvando em disco")
			check_eq(saved.get_value("camera", "perspective", ""), "third_person", "terceira pessoa consta no arquivo de configuração")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, previous)
	GameSettings.save_now()


func test_fps_camera_stays_inside_capsule_when_walking_against_walls() -> void:
	var player := await _spawn_player(CameraRig.Perspective.FIRST_PERSON)
	var rig := player.get_camera_rig()
	add_node(make_block(Vector3(0.0, 2.0, -1.0), Vector3(12.0, 4.0, 0.50)))
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(50)
	release_all_input()
	var eye := rig.get_camera().global_position
	check(eye.z > -0.70, "câmera fica antes da parede frontal")
	check_near(eye.y - player.global_position.y, 1.62, 0.06, "altura do olho após parar")
	_restore_settings()


func test_transition_is_gradual_not_instant() -> void:
	var player := await _spawn_player(CameraRig.Perspective.FIRST_PERSON)
	var rig := player.get_camera_rig()
	check(rig.get_pivot_distance() < 0.3, "em primeira pessoa a câmera fica no pivô (%.2f)" % rig.get_pivot_distance())
	check(not player.is_body_visible(), "corpo escondido em primeira pessoa")
	rig.set_preview_perspective(CameraRig.Perspective.THIRD_PERSON)
	await wait_physics_frames(2)
	var early := rig.get_pivot_distance()
	await wait_physics_frames(90)
	var late := rig.get_pivot_distance()
	check(early < late, "a câmera se afasta gradualmente (%.2f -> %.2f)" % [early, late])
	check(early < rig.get_active_profile().arm_length * 0.95, "logo após a troca ainda não chegou ao destino")
	check_near(late, rig.get_active_profile().arm_length, 0.2, "chega à distância configurada")
	check(player.is_body_visible(), "corpo visível em terceira pessoa")
	_restore_settings()


func test_movement_continues_while_toggling() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(30)
	var z_before := player.global_position.z
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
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
	var player := await _spawn_player(CameraRig.Perspective.FIRST_PERSON)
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


func test_third_person_idle_orbits_without_turning_and_transfers_heading_on_walk() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var camera := player.get_camera_rig().get_camera()
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_SENSITIVITY, 1.0)
	InputService.clear_look_delta()
	var initial_basis := player.global_basis
	var rear := camera.global_position
	var turn := 178.0 / InputService.TOUCH_DEGREES_PER_PIXEL
	InputService.add_touch_look_drag(Vector2(turn, 0.0))
	await wait_physics_frames(10)
	check(player.global_basis.is_equal_approx(initial_basis), "personagem parado mantém seu rumo")
	check(rear.z - player.position.z > 1.0 and camera.global_position.z - player.position.z < -1.0,
		"câmera chega à frente para inspecionar o personagem")
	var heading := -camera.global_basis.z
	var start := player.global_position
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(20)
	Input.action_release(InputActions.MOVE_FORWARD)
	check((-player.global_basis.z).dot(heading) > 0.98, "andar volta a seguir o rumo da vista")
	check((-camera.global_basis.z).dot(heading) > 0.98, "retomar o movimento não gira a câmera de repente")
	check((player.global_position - start).dot(heading) > 0.45, "personagem avança na direção da vista")
	_restore_settings()


func test_leaving_idle_orbit_preserves_world_view_in_first_person() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	rig.add_orbit_yaw(1.25)
	rig.add_pitch(12.0)
	var heading := -rig.get_camera().global_basis.z
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	await wait_physics_frames(30)
	check((-rig.get_camera().global_basis.z).dot(heading) > 0.999,
		"entrar na primeira pessoa conserva o ponto que o jogador observava")
	check_near(player.rotation.y, 1.25, 0.004, "a vista FPS volta ao eixo do corpo")
	_restore_settings()


func test_third_person_orbit_respects_wall_on_opposite_side() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var free_distance := rig.get_pivot_distance()
	add_node(make_block(Vector3(0.0, 2.0, -2.0), Vector3(12.0, 4.0, 1.0)))
	rig.add_orbit_yaw(PI)
	await wait_physics_frames(30)
	check(rig.get_pivot_distance() < free_distance - 0.5, "braço respeita parede durante a órbita")
	check(rig.get_camera().global_position.z > -1.50, "câmera não atravessa a parede na frente")
	check_near(player.rotation.y, 0.0, 0.004, "a colisão da câmera não altera a rotação do corpo")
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


func test_view_socket_follows_pitch_and_the_first_person_presentation() -> void:
	var player := await _spawn_player(CameraRig.Perspective.THIRD_PERSON)
	var rig := player.get_camera_rig()
	var socket := rig.get_view_socket()
	check(socket != null, "o rig oferece um ponto de encaixe para armas")
	var profile := rig.get_active_profile()
	check(socket.position.distance_to(profile.view_socket_offset) < 0.05, "encaixe na posição do perfil de 3ª pessoa")
	rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON)
	await wait_physics_frames(60)
	var fps_offset := socket.position - rig.get_active_profile().view_socket_offset
	# O perfil é o ponto de partida. O visor FPS passa pela pose de combate da
	# arma; terceiro/editor continua no encaixe literal do respectivo perfil.
	var combat_muzzle := player.get_weapon().get_muzzle()
	var in_camera := rig.get_camera().to_local(combat_muzzle.global_position)
	check(fps_offset.length() < 0.29 and in_camera.x > 0.035,
		"a arma de repouso fica à direita da mira depois da transição")
	# O novo enquadramento muda a origem do encaixe. O suporte de câmera
	# é medido na profundidade do cano; test_fps_ready_framing testa também
	# a margem de toda a geometria visível durante o recuo real.
	check(in_camera.z < -(rig.get_camera().near + ViewmodelFeedback.KICK_BACK_METERS),
		"mantém o cano além do plano próximo durante a folga de recuo")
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


func test_weapon_rests_in_reference_pose_and_sprint_sways_around_it() -> void:
	var player := await _spawn_player(CameraRig.Perspective.FIRST_PERSON)
	var rig := player.get_camera_rig()
	var camera := rig.get_camera()
	var socket := rig.get_view_socket()
	var firearm := player.get_weapon()
	firearm.set_loadout([&"lumen", &"nemesis_vortex"])
	for id: StringName in [&"lumen", &"nemesis_vortex"]:
		check(firearm.equip_by_id(id), "modelo do catálogo disponível")
		await wait_physics_frames(25)
		var model := firearm.get_view_model()
		var reference := model.get_node(^"SightAnchor") as Node3D
		var muzzle := model.get_node(^"Muzzle") as Node3D
		check(_ready_reference_diagonal(camera, reference, muzzle, id), "repouso mostra o cano à esquerda e ligeiramente acima da ótica")
		var stationary := socket.rotation_degrees
		Input.action_press(InputActions.MOVE_FORWARD)
		Input.action_press(InputActions.SPRINT)
		await wait_physics_frames(24)
		var low := 20.0
		var high := -20.0
		var same_direction := true
		var running := false
		var carried := true
		for _i in 33:
			await wait_physics_frames(1)
			running = running or rig.is_ground_sprinting()
			same_direction = same_direction and _ready_reference_diagonal(camera, reference, muzzle, id)
			var variation := socket.rotation_degrees - stationary
			low = minf(low, variation.x)
			high = maxf(high, variation.x)
			carried = carried and variation.length() < 5.0
		check(running, "sprint está ativo de verdade")
		check(same_direction and carried, "corrida não troca a diagonal do repouso")
		check(low < -0.65 and high > 0.65, "passadas balançam a arma para os dois lados")
		Input.action_release(InputActions.SPRINT)
		Input.action_release(InputActions.MOVE_FORWARD)
		await wait_physics_frames(29)
		check(socket.rotation_degrees.distance_to(stationary) < 0.45, "ao parar volta à mesma pose")


func _ready_reference_diagonal(cam: Camera3D, reference: Node3D, muzzle: Node3D, id: StringName) -> bool:
	var screen_ref := cam.unproject_position(reference.global_position)
	var screen_muzzle := cam.unproject_position(muzzle.global_position)
	# P4 tem ótica mais alta e cano curto; a referência principal é o rifle.
	return screen_muzzle.x < screen_ref.x - 12.0 and (id == &"lumen" or screen_muzzle.y < screen_ref.y - 12.0)
