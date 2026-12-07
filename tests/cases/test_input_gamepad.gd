extends TestCase
## Testes de controle (gamepad): mapeamento padrão, analógicos, gatilhos,
## zona morta, conexão/desconexão a quente, troca de esquema, vibração e
## navegação de menu pelo D-pad.
##
## IMPORTANTE: os eventos são SIMULADOS (`Input.parse_input_event` e emissão de
## `Input.joy_connection_changed`). Isso valida a lógica do jogo; NÃO prova que
## um controle Bluetooth/USB específico funciona. Isso exige teste físico.

const PLAYER_SCENE := preload("res://player/player.tscn")
const PAUSE_SCENE := preload("res://ui/pause/pause_menu.tscn")
const PAD := 0

var _saved_deadzone: float = 0.2
var _saved_vibration: bool = true


func _button(button: JoyButton, pressed: bool = true, device: int = PAD) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	return event


func _axis(axis: JoyAxis, value: float, device: int = PAD) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _connect_pad(device: int = PAD) -> void:
	Input.joy_connection_changed.emit(device, true)


func _disconnect_pad(device: int = PAD) -> void:
	Input.joy_connection_changed.emit(device, false)


func _begin() -> void:
	_saved_deadzone = GameSettings.get_float(SettingKeys.CONTROLS_GAMEPAD_DEADZONE)
	_saved_vibration = GameSettings.get_bool(SettingKeys.CONTROLS_VIBRATION)


func _end() -> void:
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_axis(axis, 0.0)
	GameSettings.set_value(SettingKeys.CONTROLS_GAMEPAD_DEADZONE, _saved_deadzone)
	GameSettings.set_value(SettingKeys.CONTROLS_VIBRATION, _saved_vibration)
	for device: int in InputService.get_connected_gamepads().duplicate():
		_disconnect_pad(device)
	EventBus.game_state_changed.emit(GameState.Id.GAMEPLAY, GameState.Id.MAIN_MENU)
	var key_down := InputEventKey.new()
	key_down.physical_keycode = KEY_W
	key_down.keycode = KEY_W
	key_down.pressed = true
	Input.parse_input_event(key_down)
	var key_up := key_down.duplicate() as InputEventKey
	key_up.pressed = false
	Input.parse_input_event(key_up)


func _spawn_player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(25)
	return player


func test_default_gamepad_button_mapping() -> void:
	_begin()
	_connect_pad()
	# Esta bancada mede associações, não a reação da tela ao B. A suíte
	# completa pode estar no menu inicial, onde o mesmo B fecha o jogo.
	var flow := GameManager as Node
	var had_menu_dispatch := flow.is_processing_unhandled_input()
	flow.set_process_unhandled_input(false)
	var bindings := {
		JOY_BUTTON_A: InputActions.JUMP,
		JOY_BUTTON_X: InputActions.RELOAD,
		JOY_BUTTON_Y: InputActions.WEAPON_GESTURE,
		JOY_BUTTON_DPAD_UP: InputActions.INTERACT,
		JOY_BUTTON_B: InputActions.CROUCH,
		JOY_BUTTON_RIGHT_STICK: InputActions.SPRINT_TOGGLE,
		JOY_BUTTON_START: InputActions.PAUSE,
		JOY_BUTTON_BACK: InputActions.OPTIONS,
	}
	for button: JoyButton in bindings:
		var action: StringName = bindings[button]
		Input.parse_input_event(_button(button))
		await wait_frames(2)
		check(Input.is_action_pressed(action), "botão %d aciona '%s'" % [button, action])
		Input.parse_input_event(_button(button, false))
		await wait_frames(2)
		check(not Input.is_action_pressed(action), "soltar o botão %d solta '%s'" % [button, action])
	flow.set_process_unhandled_input(had_menu_dispatch)
	_end()


func test_buttons_work_from_any_connected_device_id() -> void:
	_begin()
	for device in [0, 1, 3]:
		_connect_pad(device)
		Input.parse_input_event(_button(JOY_BUTTON_A, true, device))
		await wait_frames(2)
		check(Input.is_action_pressed(InputActions.JUMP), "o controle #%d aciona o pulo" % device)
		Input.parse_input_event(_button(JOY_BUTTON_A, false, device))
		await wait_frames(2)
	_end()


func test_triggers_are_analog_and_respect_the_deadzone() -> void:
	_begin()
	_connect_pad()
	GameSettings.set_value(SettingKeys.CONTROLS_GAMEPAD_DEADZONE, 0.5)
	await wait_frames(1)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.3)
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.FIRE), "gatilho direito abaixo da zona morta não dispara")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.95)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE), "gatilho direito a fundo dispara")
	check(Input.get_action_strength(InputActions.FIRE) > 0.5, "a força do gatilho é analógica")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.95)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.AIM), "gatilho esquerdo = mirar")
	check(not Input.is_action_pressed(InputActions.FIRE), "mirar não dispara")
	_end()


func test_deadzone_setting_is_applied_to_analog_actions() -> void:
	_begin()
	for value in [0.1, 0.35, 0.5]:
		GameSettings.set_value(SettingKeys.CONTROLS_GAMEPAD_DEADZONE, value)
		await wait_frames(1)
		for action: StringName in InputActions.ANALOG_ACTIONS:
			check_near(InputMap.action_get_deadzone(action), value, 0.001, "zona morta de '%s' = %.2f" % [action, value])
	check(InputMap.action_get_deadzone(InputActions.JUMP) >= 0.0, "ações digitais continuam existindo")
	_end()


func test_right_stick_controls_the_camera_and_respects_the_deadzone() -> void:
	_begin()
	_connect_pad()
	GameSettings.set_value(SettingKeys.CONTROLS_GAMEPAD_DEADZONE, 0.4)
	await wait_frames(1)
	_axis(JOY_AXIS_RIGHT_X, 0.25)
	await wait_frames(2)
	check_eq(InputService.get_gamepad_look_degrees(1.0 / 60.0), Vector2.ZERO, "deriva do analógico direito (0,25) é ignorada")
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait_frames(2)
	var look := InputService.get_gamepad_look_degrees(1.0)
	check(look.x > 100.0, "analógico direito à direita gira à direita (%.1f °/s)" % look.x)
	check_near(look.y, 0.0, 0.001, "sem componente vertical")
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	_axis(JOY_AXIS_RIGHT_Y, -1.0)
	await wait_frames(2)
	check(InputService.get_gamepad_look_degrees(1.0).y < -100.0, "analógico direito para cima olha para cima (y negativo)")
	_end()


func test_right_stick_turns_and_pitches_the_real_player() -> void:
	_begin()
	_connect_pad()
	var player := await _spawn_player()
	var yaw_start := player.rotation_degrees.y
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait_physics_frames(30)
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	check(absf(player.rotation_degrees.y - yaw_start) > 20.0, "o analógico direito gira o personagem (%.1f°)" % absf(player.rotation_degrees.y - yaw_start))
	var pivot := player.get_camera_rig().get_node("Pivot") as Node3D
	player.get_camera_rig().add_pitch(-1000.0)
	var pitch_start := pivot.rotation_degrees.x
	_axis(JOY_AXIS_RIGHT_Y, -1.0)
	await wait_physics_frames(20)
	_axis(JOY_AXIS_RIGHT_Y, 0.0)
	check(pivot.rotation_degrees.x > pitch_start + 10.0, "analógico direito para cima inclina a câmera para cima")
	_end()


func test_left_stick_moves_the_player_analog_and_sprint_button_speeds_up() -> void:
	_begin()
	_connect_pad()
	var player := await _spawn_player()
	var start := player.global_position
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait_physics_frames(45)
	var full := (player.global_position - start).length()
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait_physics_frames(20)
	check(full > 2.0, "analógico esquerdo para frente anda (%.2f m)" % full)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(15)
	start = player.global_position
	_axis(JOY_AXIS_LEFT_Y, -0.6)
	await wait_physics_frames(45)
	var half := (player.global_position - start).length()
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait_physics_frames(20)
	check(half > 0.5 and half < full, "inclinação parcial anda mais devagar (%.2f < %.2f)" % [half, full])
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(15)
	start = player.global_position
	var perspective := player.get_camera_rig().perspective
	Input.parse_input_event(_button(JOY_BUTTON_RIGHT_STICK))
	await wait_frames(2)
	Input.parse_input_event(_button(JOY_BUTTON_RIGHT_STICK, false))
	await wait_physics_frames(4)
	check_near(player.get_real_velocity().length(), 0.0, 0.03, "R3 não faz correr parado")
	check_eq(player.get_camera_rig().perspective, perspective, "R3 não troca câmera")
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait_physics_frames(45)
	var sprint := (player.global_position - start).length()
	check(sprint > full * 1.2, "R3 solto continua correndo (%.2f vs %.2f)" % [sprint, full])
	var speed := player.get_locomotion().horizontal_speed
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await wait_physics_frames(24)
	check(player.get_locomotion().horizontal_speed < speed * 0.8, "lateral continua na velocidade de caminhada")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	await wait_physics_frames(24)
	check(player.get_locomotion().horizontal_speed < speed * 0.8, "para trás não corre")
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait_physics_frames(24)
	check(player.get_locomotion().horizontal_speed > speed * 0.92, "voltar para frente retoma a corrida")
	Input.parse_input_event(_button(JOY_BUTTON_RIGHT_STICK))
	await wait_frames(2)
	Input.parse_input_event(_button(JOY_BUTTON_RIGHT_STICK, false))
	await wait_physics_frames(23)
	check(player.get_locomotion().horizontal_speed < speed * 0.8, "segundo toque em R3 desativa a corrida")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_end()


func test_a_button_jumps() -> void:
	_begin()
	_connect_pad()
	var player := await _spawn_player()
	var start_y := player.global_position.y
	var peak := start_y
	Input.parse_input_event(_button(JOY_BUTTON_A))
	await wait_physics_frames(3)
	Input.parse_input_event(_button(JOY_BUTTON_A, false))
	for _i in 60:
		peak = maxf(peak, player.global_position.y)
		await wait_physics_frames(1)
	check(peak - start_y > 1.2, "o botão A pula (%.2f m)" % (peak - start_y))
	_end()


func test_right_trigger_fires_once_per_pull_on_the_semi_automatic_weapon() -> void:
	_begin()
	# Testa o modo nativo da arma, não a opção global de disparo contínuo.
	var auto_fire := GameSettings.get_bool(SettingKeys.CONTROLS_AUTO_FIRE)
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, false)
	_connect_pad()
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var size := weapon.definition.magazine_size
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait_physics_frames(90)
	check_eq(weapon.magazine, size - 1, "segurar o gatilho dispara uma vez (semiautomática)")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait_physics_frames(15)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait_physics_frames(3)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait_physics_frames(15)
	check_eq(weapon.magazine, size - 2, "soltar e puxar de novo dispara de novo")
	GameSettings.set_value(SettingKeys.CONTROLS_AUTO_FIRE, auto_fire)
	_end()


func test_left_trigger_aims_and_x_reloads() -> void:
	_begin()
	_connect_pad()
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait_physics_frames(40)
	check(player.is_aiming(), "gatilho esquerdo mira")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait_physics_frames(10)
	check(not player.is_aiming(), "soltar encerra a mira")
	weapon.set_trigger(true)
	await wait_physics_frames(3)
	weapon.set_trigger(false)
	await wait_physics_frames(20)
	check(weapon.magazine < weapon.definition.magazine_size, "gastou munição")
	Input.parse_input_event(_button(JOY_BUTTON_X))
	await wait_physics_frames(3)
	Input.parse_input_event(_button(JOY_BUTTON_X, false))
	await wait_physics_frames(3)
	check(weapon.is_reloading(), "X recarrega")
	_end()


func test_dpad_up_triggers_interact() -> void:
	_begin()
	_connect_pad()
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_UP))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.INTERACT), "D-pad cima aciona 'interact'")
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_UP, false))
	_end()


func test_hot_plug_connect_and_disconnect_without_freezing() -> void:
	_begin()
	var connected_log: Array = []
	var disconnected_log: Array = []
	var on_connect := func(device: int, _name: String) -> void: connected_log.append(device)
	var on_disconnect := func(device: int) -> void: disconnected_log.append(device)
	InputService.gamepad_connected.connect(on_connect)
	InputService.gamepad_disconnected.connect(on_disconnect)
	check(not InputService.has_gamepad(), "começa sem controle")
	_connect_pad(2)
	check(InputService.has_gamepad(), "controle conectado durante o jogo é detectado")
	check_eq(connected_log, [2], "o sinal de conexão foi emitido")
	check_eq(InputService.get_active_gamepad(), 2, "o controle conectado vira o ativo")
	var player := await _spawn_player()
	_axis(JOY_AXIS_LEFT_Y, -1.0, 2)
	Input.parse_input_event(_button(JOY_BUTTON_A, true, 2))
	await wait_physics_frames(10)
	check_eq(InputService.current_scheme, InputService.Scheme.GAMEPAD, "usar o controle seleciona o esquema de controle")
	check(Input.is_action_pressed(InputActions.MOVE_FORWARD), "analógico mantido para frente")
	_disconnect_pad(2)
	await wait_physics_frames(5)
	check(not InputService.has_gamepad(), "controle desconectado deixa de existir")
	check_eq(disconnected_log, [2], "o sinal de desconexão foi emitido")
	check_eq(InputService.get_active_gamepad(), -1, "nenhum controle ativo")
	check(not Input.is_action_pressed(InputActions.MOVE_FORWARD), "desconectar solta o movimento (sem andar sozinho)")
	check(not Input.is_action_pressed(InputActions.JUMP), "desconectar solta o pulo")
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "sem controle volta ao teclado e mouse")
	var before := player.global_position
	await wait_physics_frames(30)
	check((player.global_position - before).length() < 0.5, "o jogador não continua andando depois da desconexão")
	_connect_pad(2)
	check(InputService.has_gamepad(), "reconectar funciona")
	check_eq(connected_log, [2, 2], "o sinal de reconexão foi emitido")
	InputService.gamepad_connected.disconnect(on_connect)
	InputService.gamepad_disconnected.disconnect(on_disconnect)
	_end()


func test_two_controllers_and_active_device_handover() -> void:
	_begin()
	_connect_pad(0)
	_connect_pad(1)
	check_eq(InputService.get_connected_gamepads().size(), 2, "dois controles conectados")
	Input.parse_input_event(_button(JOY_BUTTON_A, true, 1))
	Input.parse_input_event(_button(JOY_BUTTON_A, false, 1))
	await wait_frames(2)
	check_eq(InputService.get_active_gamepad(), 1, "o último controle usado é o ativo")
	_disconnect_pad(1)
	check_eq(InputService.get_active_gamepad(), 0, "ao perder o ativo, o outro assume")
	check(InputService.has_gamepad(), "ainda há um controle")
	_end()


func test_stick_drift_below_threshold_does_not_switch_the_scheme() -> void:
	_begin()
	_connect_pad()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	var key_release := key.duplicate() as InputEventKey
	key_release.pressed = false
	Input.parse_input_event(key_release)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "usando o teclado")
	_axis(JOY_AXIS_RIGHT_X, 0.1)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "deriva mínima do analógico não troca o esquema")
	_axis(JOY_AXIS_RIGHT_X, 0.9)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.GAMEPAD, "movimento claro do analógico troca para controle")
	_end()


func test_device_switching_and_touch_controls_visibility() -> void:
	_begin()
	_connect_pad()
	var changes: Array = []
	var on_changed := func(scheme: int) -> void: changes.append(scheme)
	InputService.scheme_changed.connect(on_changed)
	Input.parse_input_event(_button(JOY_BUTTON_A))
	Input.parse_input_event(_button(JOY_BUTTON_A, false))
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.GAMEPAD, "botão do controle")
	check(not InputService.are_touch_controls_shown(), "com controle os controles virtuais ficam escondidos")
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.device = 0
	touch.pressed = true
	Input.parse_input_event(touch)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "um toque real volta ao esquema de toque (controle conectado não bloqueia o toque)")
	check(not InputService.are_touch_controls_shown(), "tocar não exibe a HUD mobile com o controle conectado")
	_disconnect_pad()
	await wait_frames(2)
	check(InputService.are_touch_controls_shown(), "os controles virtuais voltam ao retirar o último periférico")
	touch.pressed = false
	Input.parse_input_event(touch)
	var mouse := InputEventMouseMotion.new()
	mouse.device = InputEvent.DEVICE_ID_MOUSE
	mouse.relative = Vector2(3.0, 0.0)
	mouse.screen_relative = mouse.relative
	Input.parse_input_event(mouse)
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "mouse físico seleciona teclado e mouse")
	check(not InputService.are_touch_controls_shown(), "controles virtuais escondidos com teclado e mouse")
	check(changes.size() >= 3, "o sinal de troca foi emitido a cada mudança (%d)" % changes.size())
	check(not InputService.get_scheme_label().is_empty(), "há um rótulo do último dispositivo para a interface")
	InputService.scheme_changed.disconnect(on_changed)
	_end()


func test_touch_controls_mode_always_keeps_them_visible_with_a_gamepad() -> void:
	_begin()
	_connect_pad()
	var previous := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, InputService.TOUCH_MODE_ALWAYS)
	Input.parse_input_event(_button(JOY_BUTTON_A))
	Input.parse_input_event(_button(JOY_BUTTON_A, false))
	await wait_frames(2)
	check(InputService.are_touch_controls_shown(), "'sempre mostrar' mantém os controles com o controle conectado")
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, previous)
	_end()


func test_gamepad_does_not_capture_the_cursor() -> void:
	_begin()
	_connect_pad()
	EventBus.game_state_changed.emit(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	Input.parse_input_event(_button(JOY_BUTTON_A))
	Input.parse_input_event(_button(JOY_BUTTON_A, false))
	await wait_frames(2)
	check(not InputService.is_mouse_look_active(), "com controle o mouse não gira a câmera")
	check_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "o cursor não fica capturado")
	_end()


func test_vibration_is_only_used_with_a_gamepad_in_use_and_when_enabled() -> void:
	_begin()
	check(not InputService.can_rumble(), "sem controle não há vibração")
	InputService.rumble(0.5, 0.5, 0.1)
	_connect_pad()
	Input.parse_input_event(_button(JOY_BUTTON_A))
	Input.parse_input_event(_button(JOY_BUTTON_A, false))
	await wait_frames(2)
	check(InputService.can_rumble(), "controle em uso e vibração ligada")
	GameSettings.set_value(SettingKeys.CONTROLS_VIBRATION, false)
	check(not InputService.can_rumble(), "vibração desligada nas opções")
	InputService.rumble(0.5, 0.5, 0.1)
	GameSettings.set_value(SettingKeys.CONTROLS_VIBRATION, true)
	_disconnect_pad()
	check(not InputService.can_rumble(), "desconectar desativa a vibração")
	_end()


func test_gamepad_family_detection_is_safe_without_hardware() -> void:
	_begin()
	check_eq(InputService.get_gamepad_family(), "generic", "sem nome informado a família é genérica")
	_connect_pad()
	check(["xbox", "playstation", "nintendo", "generic"].has(InputService.get_gamepad_family()), "a família é um valor conhecido")
	_end()


func test_menu_navigation_with_the_dpad_and_a_button() -> void:
	_begin()
	_connect_pad()
	var pause_menu := PAUSE_SCENE.instantiate() as Control
	add_node(pause_menu)
	await wait_frames(2)
	Input.parse_input_event(_button(JOY_BUTTON_A))
	Input.parse_input_event(_button(JOY_BUTTON_A, false))
	await wait_frames(2)
	EventBus.game_state_changed.emit(GameState.Id.GAMEPLAY, GameState.Id.PAUSED)
	await wait_frames(2)
	var resume := pause_menu.get_node("%ResumeButton") as Button
	var settings := pause_menu.get_node("%SettingsButton") as Button
	check(resume.has_focus(), "com controle o primeiro botão do menu já vem focado")
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_DOWN))
	await wait_frames(2)
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_DOWN, false))
	await wait_frames(2)
	check(settings.has_focus(), "D-pad para baixo move o foco")
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_UP))
	await wait_frames(2)
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_UP, false))
	await wait_frames(2)
	check(resume.has_focus(), "D-pad para cima volta o foco")
	# O botão A está mapeado para "ui_accept" (confirmar) e o botão focado reage a essa ação.
	check(InputMap.event_is_action(_button(JOY_BUTTON_A), &"ui_accept"), "o botão A confirma nos menus (ui_accept)")
	var activated := [false]
	resume.pressed.connect(func() -> void: activated[0] = true)
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	Input.parse_input_event(accept)
	await wait_frames(3)
	var release := InputEventAction.new()
	release.action = &"ui_accept"
	release.pressed = false
	Input.parse_input_event(release)
	await wait_frames(3)
	check(activated[0], "a confirmação aciona o botão focado")
	EventBus.game_state_changed.emit(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	_end()


func test_losing_the_window_focus_releases_gamepad_actions() -> void:
	_begin()
	_connect_pad()
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.FIRE) and Input.is_action_pressed(InputActions.MOVE_FORWARD), "gatilho e analógico ativos")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not Input.is_action_pressed(InputActions.FIRE), "sem foco o disparo é solto")
	check(not Input.is_action_pressed(InputActions.MOVE_FORWARD), "sem foco o movimento é solto")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_end()
