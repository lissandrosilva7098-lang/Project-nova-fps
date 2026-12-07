extends TestCase
## Testes da Fase 02.2: o que falhou no aparelho e os testes anteriores não pegaram.
##
## Os testes da Fase 02.1 simulavam eventos "bonitos": o motor perfeito. No
## Android o motor tem peculiaridades (pedido de captura ignorado sem aviso,
## clique direito que vira "voltar", eventos de toque emulados misturados com os
## do mouse). Aqui essas peculiaridades são simuladas. Continua sendo SIMULAÇÃO:
## prova a lógica do jogo diante delas, não o comportamento do Android real.

const PLAYER_SCENE := preload("res://player/player.tscn")


## Imita o `DisplayServerAndroid`: ignora pedido igual ao último e ignora a captura
## quando o último contato veio da tela (`tool_ok = false`), sem avisar nem tentar de novo.
class FakeAndroidBackend extends MouseModeBackend:
	var base_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
	var actual_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
	var tool_ok: bool = false
	var requests: int = 0

	func get_mode() -> Input.MouseMode:
		return actual_mode

	func set_mode(mode: Input.MouseMode) -> void:
		requests += 1
		if mode == base_mode:
			return
		base_mode = mode
		if tool_ok and actual_mode != mode:
			actual_mode = mode


var _backend: FakeAndroidBackend = null


func _begin_capture_test() -> void:
	_backend = FakeAndroidBackend.new()
	InputService.set_mouse_backend(_backend)


func _end_capture_test() -> void:
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	InputService.set_mouse_backend(null)
	InputService.release_gameplay_actions()
	_backend = null


func _set_state(new_state: GameState.Id, previous_state: GameState.Id = GameState.Id.MAIN_MENU) -> void:
	EventBus.game_state_changed.emit(previous_state, new_state)


func _mouse_motion(relative: Vector2, position: Vector2 = Vector2(300.0, 300.0), mask: int = 0, device: int = InputEvent.DEVICE_ID_MOUSE) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.device = device
	event.position = position
	event.relative = relative
	event.screen_relative = relative
	event.button_mask = mask as MouseButtonMask
	return event


func _mouse_button(index: MouseButton, pressed: bool, device: int = InputEvent.DEVICE_ID_MOUSE) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	event.position = Vector2(300.0, 300.0)
	return event


func _use_mouse() -> void:
	Input.parse_input_event(_mouse_motion(Vector2(1.0, 0.0)))


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _spawn_player() -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	await wait_physics_frames(25)
	return player


# --- Captura do cursor ----------------------------------------------------------

func test_capture_is_retried_when_android_silently_ignores_the_first_request() -> void:
	_begin_capture_test()
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	check(InputService.get_capture_info()["wanted"], "no gameplay com mouse o jogo quer o cursor capturado")
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_VISIBLE, "o Android ignorou o primeiro pedido (último toque veio da tela)")
	var attempts_before: int = InputService.get_capture_info()["attempts"]
	_backend.tool_ok = true
	await wait_physics_frames(45)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_CAPTURED, "a nova tentativa, depois do mouse voltar a ser a última origem, captura")
	check(int(InputService.get_capture_info()["attempts"]) > attempts_before, "houve nova tentativa")
	check(InputService.get_capture_info()["confirmed"], "o diagnóstico mostra a captura confirmada")
	_end_capture_test()


func test_a_plain_repeat_request_would_never_recover_but_ours_does() -> void:
	# O comportamento do motor: repetir o mesmo pedido não faz nada. Prova que o teste é sério.
	var android := FakeAndroidBackend.new()
	android.set_mode(Input.MOUSE_MODE_CAPTURED)
	android.tool_ok = true
	android.set_mode(Input.MOUSE_MODE_CAPTURED)
	check_eq(android.actual_mode, Input.MOUSE_MODE_VISIBLE, "repetir CAPTURED sem passar por VISIBLE não recupera")
	android.set_mode(Input.MOUSE_MODE_VISIBLE)
	android.set_mode(Input.MOUSE_MODE_CAPTURED)
	check_eq(android.actual_mode, Input.MOUSE_MODE_CAPTURED, "passar por VISIBLE antes recupera")


func test_mouse_movement_triggers_an_early_capture_attempt() -> void:
	_begin_capture_test()
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	_backend.tool_ok = true
	await wait_physics_frames(12)
	Input.parse_input_event(_mouse_motion(Vector2(4.0, 0.0), Vector2(310.0, 300.0)))
	await wait_frames(2)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_CAPTURED, "o primeiro movimento real do mouse tenta capturar sem esperar o relógio")
	_end_capture_test()


func test_capture_is_never_cycled_while_a_mouse_button_is_held() -> void:
	_begin_capture_test()
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	await wait_frames(2)
	check_eq(InputService.get_mouse_buttons_down(), [MOUSE_BUTTON_RIGHT], "o botão direito está sendo rastreado")
	var attempts: int = InputService.get_capture_info()["attempts"]
	await wait_physics_frames(60)
	check_eq(int(InputService.get_capture_info()["attempts"]), attempts, "com o botão do mouse pressionado não se solta a captura (o motor soltaria o botão)")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	await wait_frames(2)
	check(InputService.get_mouse_buttons_down().is_empty(), "soltar limpa o rastreio")
	_end_capture_test()


func test_pause_menus_and_focus_loss_release_the_cursor_and_return_recaptures() -> void:
	_begin_capture_test()
	_backend.tool_ok = true
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_CAPTURED, "capturado no gameplay")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_VISIBLE, "pausa libera o cursor")
	_set_state(GameState.Id.GAMEPLAY, GameState.Id.PAUSED)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_CAPTURED, "voltar ao jogo captura de novo")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_VISIBLE, "perder o foco libera o cursor")
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_CAPTURED, "recuperar o foco captura de novo")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_VISIBLE, "no menu o cursor está livre")
	_end_capture_test()


func test_capture_is_reasserted_when_the_engine_says_captured_but_the_position_keeps_moving() -> void:
	_begin_capture_test()
	_backend.tool_ok = true
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_physics_frames(70)
	check_eq(_backend.actual_mode, Input.MOUSE_MODE_CAPTURED, "o motor diz capturado")
	var before: int = InputService.get_capture_info()["attempts"]
	# Um evento por quadro: o motor junta os movimentos de mouse recebidos no mesmo quadro.
	for index in 9:
		Input.parse_input_event(_mouse_motion(Vector2(5.0, 0.0), Vector2(300.0 + 8.0 * index, 300.0)))
		await wait_frames(1)
	await wait_frames(1)
	check(int(InputService.get_capture_info()["attempts"]) > before, "posição andando com a captura 'ativa' = captura falsa; pede de novo")
	check(int(InputService.get_capture_info()["reasserts"]) >= 1, "contado como reafirmação")
	# Com captura de verdade (posição parada) nada é refeito.
	var steady: int = InputService.get_capture_info()["attempts"]
	await wait_physics_frames(70)
	for _index in 10:
		Input.parse_input_event(_mouse_motion(Vector2(5.0, 0.0), Vector2(300.0, 300.0)))
		await wait_frames(1)
	await wait_frames(1)
	check_eq(int(InputService.get_capture_info()["attempts"]), steady, "posição parada (captura real) não dispara reafirmação")
	_end_capture_test()


# --- "Voltar" do Android gerado pelo clique direito -------------------------------

func test_android_back_caused_by_the_right_click_is_ignored_while_playing_with_mouse() -> void:
	await wait_physics_frames(50)
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	check(not InputService.should_ignore_back_request(), "sem clique recente, voltar vale (o botão do celular continua funcionando)")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	await wait_frames(2)
	var ignored_before := InputService.get_ignored_back_requests()
	check(InputService.should_ignore_back_request(), "com o botão direito pressionado, o voltar sintetizado é ignorado")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	await wait_frames(2)
	check(InputService.should_ignore_back_request(), "logo depois de soltar também (a tecla voltar chega junto)")
	check_eq(InputService.get_ignored_back_requests(), ignored_before + 2, "os pedidos ignorados são contados")
	await wait_physics_frames(60)
	check(not InputService.should_ignore_back_request(), "passado o intervalo, voltar volta a valer")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)


func test_android_back_is_never_ignored_for_touch_players_or_outside_gameplay() -> void:
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	await wait_frames(2)
	check(not InputService.should_ignore_back_request(), "fora do gameplay o voltar vale")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	_set_state(GameState.Id.GAMEPLAY)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.device = 0
	touch.pressed = true
	Input.parse_input_event(touch)
	await wait_frames(2)
	touch.pressed = false
	Input.parse_input_event(touch.duplicate())
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "esquema de toque")
	check(not InputService.should_ignore_back_request(), "no toque o gesto de voltar continua pausando")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	_use_mouse()


# --- Mira e câmera independentes ---------------------------------------------------

func test_aim_with_the_mouse_survives_continuous_camera_movement_and_every_android_quirk() -> void:
	var player := await _spawn_player()
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, "hold")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	check(player.is_aiming(), "segurar o botão direito ativa a mira")
	var yaw_start := player.rotation_degrees.y
	var always_aiming := true
	for index in 40:
		# Máscaras do Android: 0 vira "esquerdo" no motor, ou o direito, ou os dois.
		var mask: int = [0, MOUSE_BUTTON_MASK_LEFT, MOUSE_BUTTON_MASK_RIGHT, MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT][index % 4]
		Input.parse_input_event(_mouse_motion(Vector2(6.0, -2.0), Vector2(300.0 + index, 300.0), mask))
		# Ruído de toque emulado que o motor produz a partir do mouse (dispositivo -1).
		var fake_touch := InputEventScreenDrag.new()
		fake_touch.device = InputEvent.DEVICE_ID_EMULATION
		fake_touch.position = Vector2(300.0, 300.0)
		fake_touch.relative = Vector2(6.0, -2.0)
		Input.parse_input_event(fake_touch)
		Input.parse_input_event(_mouse_motion(Vector2(6.0, 0.0), Vector2(300.0, 300.0), MOUSE_BUTTON_MASK_LEFT, InputEvent.DEVICE_ID_EMULATION))
		Input.flush_buffered_events()
		await wait_physics_frames(1)
		always_aiming = always_aiming and player.is_aiming()
	check(always_aiming, "a mira permaneceu ativa durante o movimento inteiro do mouse")
	check(absf(player.rotation_degrees.y - yaw_start) > 5.0, "e a câmera girou (%.1f°) enquanto mirava" % absf(player.rotation_degrees.y - yaw_start))
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "o ruído emulado não trocou o esquema")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	check(not player.is_aiming(), "soltar o botão direito encerra a mira")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)


func test_aiming_slows_the_camera_but_never_cancels_it() -> void:
	var player := await _spawn_player()
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	GameSettings.set_value(SettingKeys.CONTROLS_MOUSE_SENSITIVITY, 1.0)
	InputService.clear_look_delta()
	var yaw := player.rotation_degrees.y
	Input.parse_input_event(_mouse_motion(Vector2(100.0, 0.0)))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	var free_turn := absf(player.rotation_degrees.y - yaw)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	yaw = player.rotation_degrees.y
	Input.parse_input_event(_mouse_motion(Vector2(100.0, 0.0)))
	Input.flush_buffered_events()
	await wait_physics_frames(3)
	var aimed_turn := absf(player.rotation_degrees.y - yaw)
	check(player.is_aiming(), "continua mirando")
	check_near(aimed_turn, free_turn * Player.AIM_SENSITIVITY_FACTOR, 0.3, "mirando, a câmera gira mais devagar (%.2f vs %.2f)" % [aimed_turn, free_turn])
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	Input.flush_buffered_events()
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)


func test_toggle_aim_mode_is_immune_to_a_spurious_release() -> void:
	var player := await _spawn_player()
	_use_mouse()
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(2)
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, "toggle")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	await wait_physics_frames(2)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	await wait_physics_frames(3)
	check(player.is_aiming(), "um clique liga a mira e ela continua depois de soltar")
	for _i in 20:
		Input.parse_input_event(_mouse_motion(Vector2(5.0, 1.0)))
		await wait_physics_frames(1)
	check(player.is_aiming(), "mexer a câmera não desliga")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	await wait_physics_frames(2)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	await wait_physics_frames(3)
	check(not player.is_aiming(), "o segundo clique desliga")
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, "hold")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)


func test_gamepad_left_trigger_aim_survives_right_stick_movement() -> void:
	var player := await _spawn_player()
	Input.joy_connection_changed.emit(0, true)
	GameSettings.set_value(SettingKeys.CONTROLS_AIM_MODE, "hold")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait_physics_frames(3)
	check(player.is_aiming(), "LT ativa a mira")
	var yaw := player.rotation_degrees.y
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	var always := true
	for index in 30:
		_axis(JOY_AXIS_RIGHT_Y, sin(float(index) * 0.5))
		await wait_physics_frames(1)
		always = always and player.is_aiming()
	check(always, "a mira ficou ativa o tempo todo com o analógico direito em movimento")
	check(absf(player.rotation_degrees.y - yaw) > 5.0, "e a câmera girou")
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	_axis(JOY_AXIS_RIGHT_Y, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait_physics_frames(3)
	check(not player.is_aiming(), "soltar LT encerra a mira")
	Input.joy_connection_changed.emit(0, false)


# --- Mapeamento de controle -----------------------------------------------------------

func test_android_mapping_strings_are_complete_and_distinct_per_layout() -> void:
	var seen: Dictionary = {}
	for layout in GamepadMapping.LAYOUTS:
		var text := GamepadMapping.build("abcdef0123456789", "Machenike G5 Pro", layout)
		var parts := Array(text.split(","))
		check_eq(parts[0], "abcdef0123456789", "%s: guid" % layout)
		check_eq(parts[1], "Machenike G5 Pro", "%s: nome" % layout)
		check(text.ends_with("platform:Android"), "%s: plataforma" % layout)
		for token in ["a:b0", "b:b1", "x:b2", "y:b3", "start:b6", "back:b4", "leftstick:b7", "rightstick:b8",
				"leftshoulder:b9", "rightshoulder:b10", "dpup:b11", "dpdown:b12", "dpleft:b13", "dpright:b14",
				"lefttrigger:b15", "righttrigger:b16", "leftx:a0", "lefty:a1"]:
			check(parts.has(token), "%s: tem '%s'" % [layout, token])
		for output in ["rightx", "righty", "lefttrigger", "righttrigger"]:
			var axis_bindings: Array = parts.filter(func(part: String) -> bool: return part.begins_with(output + ":a"))
			check_eq(axis_bindings.size(), 1, "%s: '%s' tem exatamente um eixo" % [layout, output])
		var axes: Array = parts.filter(func(part: String) -> bool: return part.contains(":a"))
		var used := {}
		for binding: String in axes:
			var axis_index := binding.split(":")[1]
			check(not used.has(axis_index), "%s: o eixo %s não é usado duas vezes" % [layout, axis_index])
			used[axis_index] = true
		seen[text] = true
	check_eq(seen.size(), GamepadMapping.LAYOUTS.size(), "cada layout gera um mapeamento diferente")
	check(GamepadMapping.build("g", "Nome, com vírgula", GamepadMapping.LAYOUT_AUTO).split(",")[1] == "Nome  com vírgula", "vírgulas no nome não quebram o formato")


func test_mapping_is_only_applied_on_android_unless_forced() -> void:
	if OS.get_name() != "Android":
		check(not GamepadMapping.apply_to_device(0, GamepadMapping.LAYOUT_AUTO), "fora do Android não mexe no mapeamento")
	check_eq(GamepadMapping.describe("não existe"), GamepadMapping.describe(GamepadMapping.LAYOUT_AUTO), "layout desconhecido cai no automático")


func test_rb_throws_grenade_and_lb_remains_a_safety_net_for_aim() -> void:
	var press := InputEventJoypadButton.new()
	press.device = 0
	press.button_index = JOY_BUTTON_RIGHT_SHOULDER
	press.pressed = true
	Input.parse_input_event(press)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.PULSE_GRENADE), "RB aciona a granada")
	check(not Input.is_action_pressed(InputActions.FIRE), "RB não atira")
	var release := press.duplicate() as InputEventJoypadButton
	release.pressed = false
	Input.parse_input_event(release)
	var press_left := InputEventJoypadButton.new()
	press_left.device = 0
	press_left.button_index = JOY_BUTTON_LEFT_SHOULDER
	press_left.pressed = true
	Input.parse_input_event(press_left)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.AIM), "LB também mira")
	var release_left := press_left.duplicate() as InputEventJoypadButton
	release_left.pressed = false
	Input.parse_input_event(release_left)
	await wait_frames(2)


# --- Diagnóstico de entrada ----------------------------------------------------------

func test_diagnostics_record_raw_events_and_can_be_turned_off() -> void:
	var diagnostics := InputDiagnostics
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, true)
	await wait_frames(2)
	check(diagnostics.visible, "ligado, o painel aparece")
	var button := InputEventJoypadButton.new()
	button.device = 3
	button.button_index = JOY_BUTTON_X
	button.pressed = true
	Input.parse_input_event(button)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_BACK
	key.keycode = KEY_BACK
	key.pressed = true
	Input.parse_input_event(key)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	var touch := InputEventScreenTouch.new()
	touch.index = 2
	touch.device = 0
	touch.pressed = true
	Input.parse_input_event(touch)
	await wait_frames(3)
	var log_text := "\n".join(diagnostics.get_events())
	check(log_text.contains("Controle id 3 botão 2 (X) PRESSIONADO"), "registra o botão do controle com id e nome")
	check(log_text.contains("Tecla"), "registra a tecla (inclusive 'voltar')")
	check(log_text.contains("Mouse botão 2 pressionado dispositivo 32"), "registra o botão do mouse com o dispositivo")
	check(log_text.contains("Toque id 2 ENCOSTOU dispositivo 0"), "registra o toque")
	var text: String = diagnostics.build_text()
	for expected in ["DIAGNÓSTICO DE ENTRADA", "Esquema:", "Cursor:", "Controles detectados pelo Godot", "Ações:", "Últimos eventos brutos"]:
		check(text.contains(expected), "o painel mostra '%s'" % expected)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	var button_release := button.duplicate() as InputEventJoypadButton
	button_release.pressed = false
	Input.parse_input_event(button_release)
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, false)
	await wait_frames(2)
	check(not diagnostics.visible, "desligado, o painel some")
	check(diagnostics.get_events().is_empty(), "e esquece os eventos (não acumula nada)")
	check(not diagnostics.is_processing(), "e não processa mais nada")
	InputService.release_gameplay_actions()
	Input.joy_connection_changed.emit(3, false)


func test_diagnostics_throttle_analog_noise_but_keep_real_movement() -> void:
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, true)
	await wait_frames(2)
	InputDiagnostics.get_events().clear()
	for value in [0.0, 0.02, 0.04, 0.03, 0.9, 0.92, 0.0]:
		_axis(JOY_AXIS_RIGHT_X, value)
	await wait_frames(2)
	var axis_lines: Array = InputDiagnostics.get_events().filter(func(line: String) -> bool: return line.contains("eixo 2"))
	check(axis_lines.size() <= 3, "ruído do analógico não enche o registro (%d linhas)" % axis_lines.size())
	check(axis_lines.size() >= 2, "mas o movimento real e o retorno a zero aparecem")
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, false)


func test_diagnostics_report_is_complete_and_saved() -> void:
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, true)
	await wait_frames(2)
	var report: String = InputDiagnostics.build_report()
	for expected in ["Projeto NOVA — relatório de entrada", "Aparelho:", "Godot:", "Layout do controle:", "Modo de mira:"]:
		check(report.contains(expected), "o relatório tem '%s'" % expected)
	InputDiagnostics.copy_report()
	check(FileAccess.file_exists(InputDiagnostics.REPORT_PATH), "o relatório foi salvo em user://")
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, false)


func test_f9_toggles_the_diagnostics() -> void:
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, false)
	var f9 := InputEventKey.new()
	f9.physical_keycode = KEY_F9
	f9.keycode = KEY_F9
	f9.pressed = true
	Input.parse_input_event(f9)
	await wait_frames(2)
	check(GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS), "F9 liga")
	var f9_again := f9.duplicate() as InputEventKey
	Input.parse_input_event(f9_again)
	await wait_frames(2)
	check(not GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS), "F9 desliga")
	var release := f9.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func test_describe_event_covers_every_device_family() -> void:
	var motion := InputEventJoypadMotion.new()
	motion.device = 1
	motion.axis = JOY_AXIS_TRIGGER_RIGHT
	motion.axis_value = 0.75
	check_eq(InputDiagnostics.describe_event(motion), "Controle id 1 eixo 5 (RT) +0.75", "eixo")
	check(InputDiagnostics.describe_event(InputEventAction.new()).is_empty(), "eventos que não interessam são ignorados")


# --- Os três métodos de entrada convivem ------------------------------------------------

func test_touch_keyboard_mouse_and_gamepad_can_alternate_without_losing_any() -> void:
	var player := await _spawn_player()
	_set_state(GameState.Id.GAMEPLAY)
	# Teclado e mouse.
	_use_mouse()
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "teclado e mouse")
	check(not InputService.are_touch_controls_shown(), "sem controles virtuais")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_LEFT, true))
	await wait_physics_frames(3)
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_LEFT, false))
	await wait_physics_frames(14)
	check_eq(player.get_weapon().magazine, player.get_weapon().definition.magazine_size - 1, "o mouse atira")
	# Controle.
	var pad := InputEventJoypadButton.new()
	pad.device = 0
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	Input.parse_input_event(pad)
	await wait_frames(2)
	var pad_up := pad.duplicate() as InputEventJoypadButton
	pad_up.pressed = false
	Input.parse_input_event(pad_up)
	check_eq(InputService.current_scheme, InputService.Scheme.GAMEPAD, "controle")
	check(not InputService.is_mouse_look_active(), "com controle, o mouse não gira a câmera")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait_physics_frames(3)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait_physics_frames(14)
	check_eq(player.get_weapon().magazine, player.get_weapon().definition.magazine_size - 2, "o gatilho do controle atira")
	# Toque.
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.device = 0
	touch.pressed = true
	Input.parse_input_event(touch)
	await wait_frames(2)
	var touch_up := touch.duplicate() as InputEventScreenTouch
	touch_up.pressed = false
	Input.parse_input_event(touch_up)
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "toque")
	check(not InputService.are_touch_controls_shown(), "toque com o controle conectado não repõe a HUD mobile")
	Input.joy_connection_changed.emit(0, false)
	await wait_frames(2)
	check(InputService.are_touch_controls_shown(), "sem o controle, o toque pode voltar a usar a HUD mobile")
	# De volta ao mouse.
	_use_mouse()
	await wait_frames(2)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "de volta ao teclado e mouse")
	check(not InputService.are_touch_controls_shown(), "controles virtuais escondidos de novo")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	Input.joy_connection_changed.emit(0, false)
