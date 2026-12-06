extends TestCase


func _player(at: Vector3 = Vector3.UP * 0.06) -> Player:
	add_node(make_floor())
	var scene := load("res://player/player.tscn") as PackedScene
	var player := scene.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, at))
	await wait_physics_frames(18)
	return player


func _tap(player: Player, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	e.strength = 1.0
	player._input(e)
	e.pressed = false
	e.strength = 0.0
	player._input(e)


func _press_b(player: Player) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_B
	e.pressed = true
	player._input(e)
	e.pressed = false
	player._input(e)


func _release_travel() -> void:
	Input.action_release(InputActions.MOVE_FORWARD)
	Input.action_release(InputActions.MOVE_BACK)
	Input.action_release(InputActions.SPRINT)


func _move_sprint() -> void:
	Input.action_press(InputActions.MOVE_FORWARD)
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(18)


func test_b_starts_physical_slide_only_while_running_and_stands_afterward() -> void:
	var player := await _player()
	_press_b(player)
	await wait_physics_frames(4)
	check(player.is_crouched() and player.get_slide_animation_progress() < 0.0, "B parado só agacha")
	_press_b(player)
	await wait_physics_frames(4)
	check(not player.is_crouched(), "o agachamento normal continua alternável")
	await _move_sprint()
	var before := player.global_position.z
	_press_b(player)
	await wait_physics_frames(3)
	check(player.is_crouched() and player.get_slide_animation_progress() >= 0.0, "B na corrida abaixa a cápsula")
	_release_travel()
	await wait_physics_frames(17)
	check(player.global_position.z < before - 2.0, "desliza com impulso mesmo depois de soltar o movimento")
	check(await wait_until(func() -> bool: return not player.is_crouched(), 50), "fica de pé no fim sem outro toque")
	check(player.get_slide_animation_progress() < 0.0, "gesto encerrou")


func test_slide_defers_standing_until_underpass_is_clear() -> void:
	var player := await _player()
	add_node(make_block(Vector3(0.0, 1.38, -6.0), Vector3(4.0, 0.18, 5.0)))
	await _move_sprint()
	_press_b(player)
	_release_travel()
	await wait_physics_frames(42)
	check(player.global_position.z < -3.7, "cápsula baixa entra sob a passagem")
	check(player.get_slide_animation_progress() < 0.0 and player.is_crouched(), "não cresce dentro do teto no fim")
	Input.action_press(InputActions.MOVE_BACK)
	var recovered := await wait_until(func() -> bool: return not player.is_crouched(), 105)
	_release_travel()
	check(recovered, "levanta sozinho quando sai debaixo do teto")


func test_forward_jump_grabs_and_pulls_up_with_actual_floor_contact() -> void:
	var player := await _player(Vector3(0.0, 0.06, 0.30))
	add_node(make_block(Vector3(0.0, 1.01, -2.95), Vector3(4.0, 2.02, 3.5)))
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(3)
	_tap(player, InputActions.JUMP)
	var grabbed := await wait_until(func() -> bool: return player.get_mantle_animation_progress() >= 0.0, 58)
	_release_travel()
	check(grabbed, "primeiro pulo para a frente agarra bordo de 2,02 m")
	if grabbed:
		var hand_contact := player.get_mantle_visual_contact()
		check_near(hand_contact.z, -1.20, 0.012, "as mãos recebem a frente real, não o centro da aterrissagem")
		check_near(hand_contact.y, 2.02, 0.012, "altura de apoio acompanha a face superior")
		check(player.get_mantle_visual_right().dot(Vector3.RIGHT) > 0.99, "tangente para ancorar as mãos")
	check(not player.has_air_jump_charge(), "subir não guarda um salto extra")
	check(await wait_until(func() -> bool: return player.is_on_floor() and player.global_position.y > 1.94, 75), "puxa o jogador até pousar em cima")
	check(player.global_position.z < -1.62, "cápsula inteira passou por cima, não atravessou a parede")


func test_ledge_is_disabled_in_safe_mode_like_orion() -> void:
	var player := await _player(Vector3(0.0, 0.06, 0.30))
	player.set_combat_enabled(false)
	add_node(make_block(Vector3(0.0, 1.01, -2.95), Vector3(4.0, 2.02, 3.5)))
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(3)
	_tap(player, InputActions.JUMP)
	var grabbed := await wait_until(func() -> bool: return player.get_mantle_animation_progress() >= 0.0, 65)
	_release_travel()
	check(not grabbed, "Órion não permite agarrar saliências")
	check(player.global_position.z > -1.20, "parede continua bloqueando")


func test_roof_and_narrow_rails_do_not_allow_mantling() -> void:
	var player := await _player(Vector3(0.0, 0.06, 0.30))
	add_node(make_block(Vector3(0.0, 1.01, -2.95), Vector3(4.0, 2.02, 3.5)))
	add_node(make_block(Vector3(0.0, 3.38, -2.80), Vector3(4.0, 0.28, 3.4)))
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(3)
	_tap(player, InputActions.JUMP)
	check(not await wait_until(func() -> bool: return player.get_mantle_animation_progress() >= 0.0, 65), "não sobe por dentro de cobertura baixa")
	_release_travel()

	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(4.7, 0.06, 0.30)))
	add_node(make_block(Vector3(4.70, 1.11, -1.36), Vector3(2.1, 2.22, 0.20)))
	await wait_physics_frames(18)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(3)
	_tap(player, InputActions.JUMP)
	var climbed := await wait_until(func() -> bool: return player.get_mantle_animation_progress() >= 0.0, 65)
	_release_travel()
	check(not climbed, "saliência fina não dá apoio falso")


func test_r3_and_analog_forward_then_b_slide_into_wall_without_clipping() -> void:
	var player := await _player()
	var wall := make_block(Vector3(0.0, 1.15, -3.4), Vector3(3.5, 2.3, 0.2))
	add_node(wall)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_RIGHT_STICK
	button.device = 17
	button.pressed = true
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	await wait_physics_frames(2)
	button.pressed = false
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	var axis := InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_LEFT_Y
	axis.device = 17
	axis.axis_value = -1.0
	Input.parse_input_event(axis)
	Input.flush_buffered_events()
	await wait_physics_frames(18)
	check(player.get_real_velocity().length() > 6.0, "R3 + analógico para frente dispara corrida real")
	_press_b(player)
	await wait_physics_frames(3)
	check(player.get_slide_animation_progress() >= 0.0, "B aproveita o impulso real do controle")
	axis.axis_value = 0.0
	Input.parse_input_event(axis)
	Input.flush_buffered_events()
	check(await wait_until(func() -> bool: return player.get_slide_animation_progress() < 0.0, 16),
		"parede encerra o deslize sem esperar o tempo completo")
	check(player.global_position.z > -3.01, "cápsula ficou no lado inicial da parede")
	Input.joy_connection_changed.emit(17, false)
