extends TestCase
## Testes de teclado e mouse: mapeamentos, movimento por teclas, olhar do mouse,
## sensibilidade, inversão vertical, captura do cursor, perda de foco e
## navegação pelos menus.
##
## Os eventos são SIMULADOS. A captura real do cursor (e o ponteiro do Android
## no modo desktop) só pode ser confirmada em um aparelho/monitor reais.

const PLAYER_SCENE := preload("res://player/player.tscn")
const PAUSE_SCENE := preload("res://ui/pause/pause_menu.tscn")

var _saved_sensitivity: float = 1.0
var _saved_invert: bool = false


func _key(code: Key, pressed: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	return event


func _mouse_button(index: MouseButton, pressed: bool = true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.position = Vector2(200.0, 200.0)
	return event


func _mouse_motion(relative: Vector2, device: int = InputEvent.DEVICE_ID_MOUSE) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.device = device
	event.position = Vector2(200.0, 200.0)
	event.relative = relative
	event.screen_relative = relative
	return event


func _set_state(new_state: GameState.Id, previous_state: GameState.Id = GameState.Id.MAIN_MENU) -> void:
	EventBus.game_state_changed.emit(previous_state, new_state)


func _spawn_player() -> Player:
	_saved_sensitivity = GameSettings.get_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY)
	_saved_invert = GameSettings.get_bool(SettingKeys.CONTROLS_INVERT_Y)
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(25)
	return player


func _restore() -> void:
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, _saved_sensitivity)
	GameSettings.set_value(SettingKeys.CONTROLS_INVERT_Y, _saved_invert)
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	InputService.clear_look_delta()
	# Eventos de controle simulados registram o controle #0: desfaz.
	Input.joy_connection_changed.emit(0, false)


func test_every_keyboard_binding_triggers_its_action() -> void:
	var bindings := {
		KEY_W: InputActions.MOVE_FORWARD, KEY_S: InputActions.MOVE_BACK,
		KEY_A: InputActions.MOVE_LEFT, KEY_D: InputActions.MOVE_RIGHT,
		KEY_UP: InputActions.MOVE_FORWARD, KEY_DOWN: InputActions.MOVE_BACK,
		KEY_LEFT: InputActions.MOVE_LEFT, KEY_RIGHT: InputActions.MOVE_RIGHT,
		KEY_SHIFT: InputActions.SPRINT, KEY_SPACE: InputActions.JUMP,
		KEY_R: InputActions.RELOAD, KEY_E: InputActions.INTERACT,
		# V continua sendo o comando corpo a corpo.
		KEY_V: InputActions.MELEE, KEY_T: InputActions.TOGGLE_CAMERA, KEY_C: InputActions.CROUCH,
		KEY_1: InputActions.WEAPON_SLOT_1, KEY_2: InputActions.WEAPON_SLOT_2,
		KEY_P: InputActions.PAUSE, KEY_F1: InputActions.OPTIONS,
	}
	for code: Key in bindings:
		var action: StringName = bindings[code]
		Input.parse_input_event(_key(code, true))
		await wait_frames(2)
		check(Input.is_action_pressed(action), "tecla %s aciona '%s'" % [OS.get_keycode_string(code), action])
		Input.parse_input_event(_key(code, false))
		await wait_frames(2)
		check(not Input.is_action_pressed(action), "soltar %s solta '%s'" % [OS.get_keycode_string(code), action])


func test_mouse_buttons_and_wheel_trigger_actions() -> void:
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_LEFT))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "botão esquerdo = disparar")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_LEFT, false))
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.AIM), "botão direito = mirar")
	check(not Input.is_action_pressed(InputActions.FIRE), "soltar o esquerdo solta o disparo")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_WHEEL_UP))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.CAMERA_ZOOM_IN), "roda para cima = aproximar a câmera")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_WHEEL_UP, false))
	await wait_frames(2)


func test_emulated_touch_mouse_does_not_trigger_mouse_actions() -> void:
	for index: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var event := _mouse_button(index)
		event.device = InputEvent.DEVICE_ID_EMULATION
		Input.parse_input_event(event)
		await wait_frames(2)
		check(not Input.is_action_pressed(InputActions.FIRE) and not Input.is_action_pressed(InputActions.AIM),
			"botão %d vindo do toque emulado não aciona ações" % index)
		event.pressed = false
		Input.parse_input_event(event)
		await wait_frames(2)


func test_keyboard_moves_the_player_in_all_directions_and_sprint_is_faster() -> void:
	var player := await _spawn_player()
	var results := {}
	for pair: Array in [[KEY_W, Vector3(0.0, 0.0, -1.0)], [KEY_S, Vector3(0.0, 0.0, 1.0)],
			[KEY_A, Vector3(-1.0, 0.0, 0.0)], [KEY_D, Vector3(1.0, 0.0, 0.0)]]:
		player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
		await wait_physics_frames(15)
		var start := player.global_position
		Input.parse_input_event(_key(pair[0], true))
		await wait_physics_frames(45)
		Input.parse_input_event(_key(pair[0], false))
		await wait_physics_frames(15)
		var moved := player.global_position - start
		var direction: Vector3 = pair[1]
		check(moved.dot(direction) > 2.0, "tecla %s move para %s (%.2f)" % [OS.get_keycode_string(pair[0]), direction, moved.dot(direction)])
		results[pair[0]] = moved.length()
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(15)
	var start_sprint := player.global_position
	Input.parse_input_event(_key(KEY_W, true))
	Input.parse_input_event(_key(KEY_SHIFT, true))
	await wait_physics_frames(45)
	Input.parse_input_event(_key(KEY_W, false))
	Input.parse_input_event(_key(KEY_SHIFT, false))
	var sprint_distance := (player.global_position - start_sprint).length()
	check(sprint_distance > float(results[KEY_W]) * 1.2, "Shift + W percorre mais que só W (%.2f vs %.2f)" % [sprint_distance, results[KEY_W]])


func test_space_makes_the_player_jump() -> void:
	var player := await _spawn_player()
	var start_y := player.global_position.y
	var peak := start_y
	Input.parse_input_event(_key(KEY_SPACE, true))
	await wait_physics_frames(3)
	Input.parse_input_event(_key(KEY_SPACE, false))
	for _i in 60:
		peak = maxf(peak, player.global_position.y)
		await wait_physics_frames(1)
	check(peak - start_y > 1.2, "Espaço pula (%.2f m)" % (peak - start_y))


func test_t_switches_camera_and_c_remains_crouch() -> void:
	var previous_preference := GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE)
	var previous_state := GameManager.state
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, "first_person")
	GameManager.call(&"_set_state", GameState.Id.GAMEPLAY)
	var player := await _spawn_player()
	var rig := player.get_camera_rig()
	Input.parse_input_event(_key(KEY_C, true))
	await wait_physics_frames(2)
	Input.parse_input_event(_key(KEY_C, false))
	await wait_physics_frames(2)
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "C não muda a câmera")
	check(player.is_crouched(), "C continua agachando")
	Input.parse_input_event(_key(KEY_T, true))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_T, false))
	await wait_frames(2)
	check_eq(rig.perspective, CameraRig.Perspective.THIRD_PERSON, "T alterna para terceira pessoa")
	check_eq(GameSettings.get_string(SettingKeys.CAMERA_PERSPECTIVE), "third_person", "atalho altera a mesma preferência salva")
	Input.parse_input_event(_key(KEY_T, true))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_T, false))
	await wait_frames(2)
	check_eq(rig.perspective, CameraRig.Perspective.FIRST_PERSON, "outro toque em T volta para FPS")
	GameSettings.set_value(SettingKeys.CAMERA_PERSPECTIVE, previous_preference)
	GameManager.call(&"_set_state", previous_state)
	_restore()


func test_mouse_look_only_works_in_gameplay_with_keyboard_and_mouse() -> void:
	InputService.clear_look_delta()
	Input.parse_input_event(_mouse_motion(Vector2(10.0, 0.0)))
	await wait_frames(2)
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "fora do gameplay o mouse não gira a câmera")
	_set_state(GameState.Id.GAMEPLAY)
	Input.parse_input_event(_mouse_motion(Vector2(10.0, -5.0)))
	await wait_frames(2)
	var look := InputService.consume_look_delta()
	check_near(look.x, 10.0 * InputService.MOUSE_DEGREES_PER_PIXEL * GameSettings.get_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY), 0.001, "10 px viram graus")
	check(look.y < 0.0, "movimento para cima do mouse = olhar para cima")
	Input.parse_input_event(_mouse_motion(Vector2(10.0, 0.0), InputEvent.DEVICE_ID_EMULATION))
	await wait_frames(2)
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "movimento emulado pelo toque nunca gira a câmera")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	Input.parse_input_event(_mouse_motion(Vector2(10.0, 0.0)))
	await wait_frames(2)
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "pausado: o mouse não gira a câmera")
	_restore()


func test_cursor_capture_follows_game_state_and_input_scheme() -> void:
	Input.parse_input_event(_mouse_motion(Vector2(1.0, 0.0)))
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "o mouse físico seleciona teclado e mouse")
	_set_state(GameState.Id.GAMEPLAY)
	check(InputService.is_mouse_look_active(), "gameplay + teclado/mouse: o cursor deve ser capturado")
	var captured_in_gameplay := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	print("TEST_INFO captura do cursor lida de volta neste ambiente (", DisplayServer.get_name(), "): ", captured_in_gameplay)
	check(captured_in_gameplay or DisplayServer.get_name() == "headless", "o modo de captura foi aplicado (ou o driver headless não o guarda)")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	check(not InputService.is_mouse_look_active(), "pausado: sem captura")
	check_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "pausar libera o cursor")
	_set_state(GameState.Id.GAMEPLAY, GameState.Id.PAUSED)
	check(InputService.is_mouse_look_active(), "voltar ao jogo recaptura o cursor")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	check_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "no menu o cursor está livre")


func test_cursor_is_released_when_switching_to_touch_or_gamepad() -> void:
	_set_state(GameState.Id.GAMEPLAY)
	Input.parse_input_event(_mouse_motion(Vector2(1.0, 0.0)))
	await wait_frames(2)
	check(InputService.is_mouse_look_active(), "começa capturado")
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.device = 0
	Input.parse_input_event(touch)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "um toque real seleciona o esquema de toque")
	check(not InputService.is_mouse_look_active(), "no esquema de toque o cursor é liberado")
	touch.pressed = false
	Input.parse_input_event(touch)
	var pad := InputEventJoypadButton.new()
	pad.device = 0
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	Input.parse_input_event(pad)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.GAMEPAD, "um botão de controle seleciona o esquema de controle")
	check(not InputService.is_mouse_look_active(), "com controle o cursor não fica capturado")
	pad.pressed = false
	Input.parse_input_event(pad)
	Input.parse_input_event(_key(KEY_W, true))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_W, false))
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "uma tecla volta ao teclado e mouse")
	check(InputService.is_mouse_look_active(), "e o cursor é capturado de novo")
	_restore()


func test_window_focus_loss_and_recovery() -> void:
	_set_state(GameState.Id.GAMEPLAY)
	Input.parse_input_event(_mouse_motion(Vector2(1.0, 0.0)))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_W, true))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.MOVE_FORWARD), "W pressionado")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not InputService.is_mouse_look_active(), "sem foco da janela o cursor é liberado")
	check(not Input.is_action_pressed(InputActions.MOVE_FORWARD), "sem foco nenhuma ação fica presa")
	check_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "o cursor está livre")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(InputService.is_mouse_look_active(), "ao recuperar o foco no gameplay o cursor é recapturado")
	Input.parse_input_event(_key(KEY_W, false))
	_restore()


func test_mouse_sensitivity_and_vertical_inversion_drive_the_camera() -> void:
	var player := await _spawn_player()
	var rig := player.get_camera_rig()
	var pivot := rig.get_node("Pivot") as Node3D
	_set_state(GameState.Id.GAMEPLAY)
	Input.parse_input_event(_mouse_motion(Vector2(1.0, 0.0)))
	await wait_frames(2)
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, 1.0)
	GameSettings.set_value(SettingKeys.CONTROLS_INVERT_Y, false)
	InputService.clear_look_delta()
	var yaw_start := player.rotation_degrees.y
	Input.parse_input_event(_mouse_motion(Vector2(100.0, 0.0)))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	var turn_1x := absf(player.rotation_degrees.y - yaw_start)
	check(turn_1x > 4.0, "o mouse gira o personagem (%.2f°)" % turn_1x)
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, 2.0)
	var yaw_mid := player.rotation_degrees.y
	Input.parse_input_event(_mouse_motion(Vector2(100.0, 0.0)))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	check_near(absf(player.rotation_degrees.y - yaw_mid), turn_1x * 2.0, 0.6, "o dobro da sensibilidade gira o dobro")
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, 1.0)
	rig.add_pitch(-rig.get_active_profile().pitch_max_degrees * 2.0)
	var pitch_start := pivot.rotation_degrees.x
	Input.parse_input_event(_mouse_motion(Vector2(0.0, -60.0)))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	var pitch_normal := pivot.rotation_degrees.x - pitch_start
	check(pitch_normal > 1.0, "mouse para cima olha para cima (%.2f°)" % pitch_normal)
	GameSettings.set_value(SettingKeys.CONTROLS_INVERT_Y, true)
	var pitch_mid := pivot.rotation_degrees.x
	Input.parse_input_event(_mouse_motion(Vector2(0.0, -60.0)))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	check(pivot.rotation_degrees.x - pitch_mid < -1.0, "com a inversão vertical o mesmo movimento olha para baixo")
	_restore()


func test_right_mouse_button_aims_with_zoom_and_slower_look() -> void:
	var player := await _spawn_player()
	var rig := player.get_camera_rig()
	var fov_before := rig.get_camera().fov
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT))
	await wait_physics_frames(60)
	check(player.is_aiming(), "botão direito = mirando")
	check(rig.get_camera().fov < fov_before - 5.0, "mirar aproxima a imagem (%.1f -> %.1f)" % [fov_before, rig.get_camera().fov])
	_set_state(GameState.Id.GAMEPLAY)
	Input.parse_input_event(_mouse_motion(Vector2(1.0, 0.0)))
	await wait_frames(2)
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, 1.0)
	InputService.clear_look_delta()
	var yaw_start := player.rotation_degrees.y
	Input.parse_input_event(_mouse_motion(Vector2(100.0, 0.0)))
	await wait_physics_frames(3)
	var aimed_turn := absf(player.rotation_degrees.y - yaw_start)
	check_near(aimed_turn, 100.0 * InputService.MOUSE_DEGREES_PER_PIXEL * Player.AIM_SENSITIVITY_FACTOR, 0.4, "mirando, a sensibilidade cai")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	await wait_physics_frames(60)
	check(not player.is_aiming(), "soltar o botão direito encerra a mira")
	check_near(rig.get_camera().fov, fov_before, 2.0, "o zoom volta ao normal")
	_restore()


func test_menus_can_be_navigated_with_the_keyboard() -> void:
	var pause_menu := PAUSE_SCENE.instantiate() as Control
	add_node(pause_menu)
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_W, true))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_W, false))
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	await wait_frames(2)
	check(pause_menu.visible, "o menu de pausa aparece")
	var resume := pause_menu.get_node("%ResumeButton") as Button
	var settings := pause_menu.get_node("%SettingsButton") as Button
	check(resume.has_focus(), "com teclado/mouse o primeiro botão já vem focado")
	Input.parse_input_event(_key(KEY_DOWN, true))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_DOWN, false))
	await wait_frames(2)
	check(settings.has_focus(), "seta para baixo move o foco para o próximo botão")
	Input.parse_input_event(_key(KEY_UP, true))
	await wait_frames(2)
	Input.parse_input_event(_key(KEY_UP, false))
	await wait_frames(2)
	check(resume.has_focus(), "seta para cima volta o foco")
	_set_state(GameState.Id.GAMEPLAY, GameState.Id.PAUSED)
	await wait_frames(2)
	check(not pause_menu.visible, "retomar esconde o menu")
	_restore()


func test_theme_has_visible_focus_styles_for_menu_controls() -> void:
	var theme := load("res://ui/theme/nova_theme.tres") as Theme
	check(theme != null, "o tema carrega")
	if theme == null:
		return
	for control_type: StringName in [&"Button", &"OptionButton", &"CheckButton", &"HSlider"]:
		check(theme.has_stylebox(&"focus", control_type), "o tema define o foco visível de %s" % control_type)
	check(theme.has_stylebox(&"tab_focus", &"TabContainer"), "o tema define o foco visível das abas")


class SimulatedDeskPadBridge extends AndroidInputBridge:
	var icons: Array[int] = []
	var requests := 0

	func _native_available() -> bool:
		return true

	func _native_window_focus() -> bool:
		return true

	func _native_view_focused() -> bool:
		return true

	func _native_external_pointer_window() -> bool:
		return true

	func _native_has_capture() -> bool:
		# Perfis desktop/monitor virtual que negam a captura absoluta.
		return false

	func _native_set_listeners(_enabled: bool) -> bool:
		return true

	func _native_request_capture() -> void:
		requests += 1

	func _native_set_pointer_icon(icon: int) -> void:
		icons.append(icon)


func test_deskpad_native_hover_moves_actual_camera_without_drag_and_menu_restores_pointer() -> void:
	var player := await _spawn_player()
	var rig := player.get_camera_rig()
	var pivot := rig.get_node(^"Pivot") as Node3D
	var bridge := SimulatedDeskPadBridge.new()
	InputService.set_android_bridge(bridge)
	InputService.call(&"_set_scheme", InputService.Scheme.TOUCH)
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, 1.0)
	GameSettings.set_value(SettingKeys.CONTROLS_INVERT_Y, false)
	_set_state(GameState.Id.GAMEPLAY)
	check(await wait_until(func() -> bool: return InputService.is_mouse_look_active() and bridge.requests > 0, 32),
		"janela desktop arma o mouse sem botão pressionado")
	var before := Vector2(player.rotation_degrees.y, pivot.rotation_degrees.x)
	bridge.push_uncaptured_pointer(8, AndroidInputBridge.MOTION_ACTION_HOVER_ENTER, Vector2(580, 260), Vector2.ZERO)
	bridge.push_uncaptured_pointer(8, AndroidInputBridge.MOTION_ACTION_HOVER_MOVE, Vector2(620, 240), Vector2.ZERO)
	await wait_physics_frames(4)
	check_near(absf(player.rotation_degrees.y - before.x), 3.2, 0.5, "hover nativo gira a câmera real em X")
	check_near(pivot.rotation_degrees.x - before.y, 1.6, 0.5, "hover nativo gira a câmera real em Y")
	check(InputService.get_mouse_buttons_down().is_empty(), "não simulou clique ou arraste")
	check_eq(bridge.icons.back(), AndroidInputBridge.POINTER_TYPE_NULL, "oculta o cursor nativo durante a partida")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	before = Vector2(player.rotation_degrees.y, pivot.rotation_degrees.x)
	bridge.push_raw_relative(Vector2(36, 27))
	await wait_physics_frames(3)
	check_eq(Vector2(player.rotation_degrees.y, pivot.rotation_degrees.x), before, "parado no menu não gira a câmera")
	check_eq(bridge.icons.back(), AndroidInputBridge.POINTER_TYPE_ARROW, "menu restaura a seta nativa")
	InputService.set_android_bridge(null)
	_restore()
