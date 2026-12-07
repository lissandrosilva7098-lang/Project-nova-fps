extends TestCase
## Fase 02.4: ponte Android do mouse (captura REAL, foco, perda de captura, ícone
## nulo, relativo bruto), tabela única do controle, teclas de controle do Android,
## eixos alternativos dos gatilhos, D-pad, conexão e diagnóstico.
##
## Tudo aqui é SIMULAÇÃO: uma ponte falsa faz o papel do Android (concede, nega ou
## solta a captura; entrega teclas como o Android entrega). Prova a LÓGICA do jogo,
## não que o RedMagic, o monitor externo, o mouse ou o G5 Pro se comportam assim.


## Faz o papel do `DisplayServerAndroid`: guarda o modo pedido. Soltar a captura no
## motor (`VISIBLE`) faz o "sistema" soltar a captura da ponte, como no Android.
class LinkedBackend extends MouseModeBackend:
	var mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
	var history: Array[int] = []
	var bridge: FakeBridge = null

	func get_mode() -> Input.MouseMode:
		return mode

	func set_mode(new_mode: Input.MouseMode) -> void:
		history.append(int(new_mode))
		mode = new_mode
		if bridge != null and new_mode != Input.MOUSE_MODE_CAPTURED:
			bridge.system_capture = false

	func _apply_cursor_hidden(_hidden: bool) -> void:
		pass


## Faz o papel da view do Godot no Android (`hasPointerCapture`, foco, ícone).
class FakeBridge extends AndroidInputBridge:
	## O "sistema" concede a captura quando pedida com a janela em foco.
	var system_grants: bool = true
	var system_capture: bool = false
	var window_focus: bool = true
	var native_requests: int = 0
	var icons: Array[int] = []
	var listeners_ok: bool = true
	var external_pointer_window := false

	func _native_external_pointer_window() -> bool:
		return external_pointer_window

	func _native_available() -> bool:
		return true

	func _native_has_capture() -> bool:
		return system_capture

	func _native_window_focus() -> bool:
		return window_focus

	func _native_view_focused() -> bool:
		return window_focus

	func _native_request_capture() -> void:
		native_requests += 1
		if system_grants and window_focus:
			system_capture = true

	func _native_set_pointer_icon(pointer_type: int) -> void:
		icons.append(pointer_type)

	func _native_set_listeners(_enabled: bool) -> bool:
		return listeners_ok


class FakePointerMotion extends RefCounted:
	var source := AndroidInputDevices.SOURCE_MOUSE
	var tool := AndroidInputBridge.TOOL_TYPE_MOUSE
	var device := 4
	var action := AndroidInputBridge.MOTION_ACTION_HOVER_MOVE
	var point := Vector2.ZERO
	var relative := Vector2.ZERO

	func getSource() -> int:
		return source

	func getActionMasked() -> int:
		return action

	func getToolType(_index: int) -> int:
		return tool

	func getDeviceId() -> int:
		return device

	func getX() -> float:
		return point.x

	func getY() -> float:
		return point.y

	func getAxisValue(axis: int) -> float:
		return relative.x if axis == AndroidInputBridge.AXIS_RELATIVE_X else relative.y


var _backend: LinkedBackend = null
var _bridge: FakeBridge = null


func _begin(grants: bool = true) -> void:
	_backend = LinkedBackend.new()
	_bridge = FakeBridge.new()
	_bridge.system_grants = grants
	_backend.bridge = _bridge
	InputService.set_mouse_backend(_backend)
	InputService.set_android_bridge(_bridge)


func _end() -> void:
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	InputService.set_android_raw_listeners(false)
	InputService.set_android_bridge(null)
	InputService.set_mouse_backend(null)
	InputService.release_gameplay_actions()
	InputService.clear_look_delta()
	_backend = null
	_bridge = null


func _set_state(new_state: GameState.Id, previous_state: GameState.Id = GameState.Id.MAIN_MENU) -> void:
	EventBus.game_state_changed.emit(previous_state, new_state)


func _seconds(duration: float) -> void:
	await tree.create_timer(duration).timeout


func _motion(relative: Vector2, position: Vector2 = Vector2(400.0, 300.0), mask: int = 0) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.position = position
	event.relative = relative
	event.screen_relative = relative
	event.button_mask = mask as MouseButtonMask
	return event


func _mouse_button(index: MouseButton, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.button_index = index
	event.pressed = pressed
	event.position = Vector2(400.0, 300.0)
	return event


func _enter_mouse_gameplay() -> void:
	Input.parse_input_event(_motion(Vector2(1.0, 0.0)))
	_set_state(GameState.Id.GAMEPLAY)
	await _seconds(0.5)


func _degrees_per_pixel() -> float:
	return InputService.MOUSE_DEGREES_PER_PIXEL * GameSettings.get_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY)


# --- Mouse: menus ↔ gameplay ↔ pausa ------------------------------------------------

func test_menu_gameplay_pause_cycle_hides_and_restores_cursor_and_real_capture() -> void:
	_begin()
	await _enter_mouse_gameplay()
	var info := InputService.get_capture_info()
	check(info["wanted"], "no gameplay com mouse o jogo quer a captura")
	check(_bridge.has_pointer_capture(), "a ponte pediu e o 'sistema' concedeu a captura real")
	check(info["confirmed"], "'confirmada' vem do estado REAL da view no Android")
	check(_backend.is_cursor_hidden() and _bridge.is_pointer_hidden(), "cursor escondido pelos dois caminhos (transparente e TYPE_NULL)")
	check_eq(_bridge.icons.back(), AndroidInputBridge.POINTER_TYPE_NULL, "ícone nulo do sistema aplicado na view")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	await _seconds(0.3)
	check(not _backend.is_cursor_hidden() and not _bridge.is_pointer_hidden(), "na pausa o cursor normal volta")
	check_eq(_bridge.icons.back(), AndroidInputBridge.POINTER_TYPE_ARROW, "a seta do sistema volta na view")
	check_eq(_backend.mode, Input.MOUSE_MODE_VISIBLE, "na pausa o motor solta a captura")
	check(not _bridge.has_pointer_capture(), "e o Android também (simulado)")
	check_eq(InputService.get_capture_info()["losses_in_gameplay"], 0, "soltar de propósito não conta como perda")
	_set_state(GameState.Id.GAMEPLAY, GameState.Id.PAUSED)
	await _seconds(0.5)
	check(_bridge.has_pointer_capture(), "voltar ao jogo recaptura")
	check(_bridge.is_pointer_hidden(), "e esconde o cursor de novo")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	await _seconds(0.2)
	check(not _bridge.is_pointer_hidden() and not _backend.is_cursor_hidden(), "no menu principal o cursor aparece")
	check(not InputService.get_capture_info()["wanted"], "e o jogo não quer captura nos menus")
	_end()


# --- Mouse: foco ------------------------------------------------------------------

func test_focus_loss_releases_and_focus_return_restores_the_capture() -> void:
	_begin()
	await _enter_mouse_gameplay()
	check(_bridge.has_pointer_capture(), "capturado antes da perda de foco")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_LEFT, true))
	await wait_frames(2)
	# O Android tira o foco da janela (outra janela/monitor) e solta a captura.
	_bridge.window_focus = false
	_bridge.system_capture = false
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _seconds(0.3)
	check(not InputService.get_capture_info()["wanted"], "sem foco o jogo não quer captura")
	check(not _bridge.is_pointer_hidden() and not _backend.is_cursor_hidden(), "sem foco o cursor é solto e visível")
	check(not Input.is_action_pressed(InputActions.FIRE), "e nenhuma ação fica presa")
	var requests_without_focus := _bridge.native_requests
	await _seconds(0.6)
	check_eq(_bridge.native_requests, requests_without_focus, "sem foco não fica pedindo captura")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_LEFT, false))
	_bridge.window_focus = true
	InputService.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _seconds(0.5)
	check(_bridge.native_requests > requests_without_focus, "o foco voltou: pede a captura de novo")
	check(_bridge.has_pointer_capture(), "a captura real é restaurada")
	check(_bridge.is_pointer_hidden(), "e o cursor volta a sumir")
	_end()


# --- Mouse: captura negada e perdida ------------------------------------------------

func test_capture_denied_by_the_system_keeps_retrying_without_toggling_the_engine() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	var history_size := _backend.history.size()
	var first := _bridge.native_requests
	check(first >= 1, "pediu a captura à view")
	await _seconds(1.3)
	var later := _bridge.native_requests
	check(later > first, "o sistema negou: a ponte pede de novo")
	check(later <= first + 6, "mas com intervalo (não a cada quadro): %d pedidos" % (later - first))
	check(not InputService.get_capture_info()["confirmed"], "o diagnóstico mostra a captura NÃO confirmada")
	check(InputService.get_capture_info()["engine_mode_captured"], "mesmo com o motor dizendo 'capturado' (o motor só guarda o pedido)")
	check_eq(_backend.history.size(), history_size, "nenhuma troca VISIBLE→CAPTURED (que soltaria os botões do mouse)")
	check(_backend.is_cursor_hidden() and _bridge.is_pointer_hidden(), "sem captura, o cursor continua invisível")
	var text: String = InputDiagnostics.build_text()
	check(text.contains("hasPointerCapture=NÃO"), "o F9 mostra o estado real da ponte")
	_end()


func test_capture_lost_mid_game_is_detected_and_requested_again() -> void:
	_begin()
	await _enter_mouse_gameplay()
	check(_bridge.has_pointer_capture(), "capturado")
	var history_size := _backend.history.size()
	_bridge.system_capture = false # o Android soltou (monitor/janela mudou o foco) sem avisar
	await _seconds(0.8)
	var info := InputService.get_capture_info()
	check_eq(info["losses_in_gameplay"], 1, "a perda foi detectada pelo estado real da view")
	check(_bridge.has_pointer_capture(), "e a captura foi pedida e restaurada")
	check_eq(_backend.history.size(), history_size, "sem soltar o modo do motor")
	check(InputDiagnostics.build_text().contains("perdas detectadas=1"), "o F9 conta as perdas")
	_end()


func test_right_click_aim_while_moving_survives_a_capture_loss() -> void:
	_begin()
	await _enter_mouse_gameplay()
	InputService.clear_look_delta()
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, true))
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.AIM), "botão direito mira")
	var requests := _bridge.native_requests
	for index in 30:
		if index == 10:
			_bridge.system_capture = false
		Input.parse_input_event(_motion(Vector2(6.0, 1.0), Vector2(400.0, 300.0), MOUSE_BUTTON_MASK_RIGHT))
		await wait_frames(1)
	await _seconds(0.5)
	check(Input.is_action_pressed(InputActions.AIM), "a mira continua durante o movimento e a perda de captura")
	check_eq(_bridge.native_requests, requests, "com o botão pressionado a captura não é mexida")
	check(InputService.consume_look_delta().x > 0.0, "a câmera girou enquanto mirava")
	Input.parse_input_event(_mouse_button(MOUSE_BUTTON_RIGHT, false))
	await _seconds(0.6)
	check(not Input.is_action_pressed(InputActions.AIM), "soltar encerra a mira")
	check(_bridge.has_pointer_capture(), "solto o botão, a captura é recuperada")
	_end()


func test_no_visible_cursor_anywhere_in_mouse_gameplay() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	var shown_icons := 0
	for index in 20:
		Input.parse_input_event(_motion(Vector2(8.0, 0.0), Vector2(400.0 + index * 8.0, 300.0)))
		if index == 8:
			_bridge.system_grants = true
		if index == 14:
			_bridge.system_capture = false
		await wait_frames(1)
		if not _backend.is_cursor_hidden() or not _bridge.is_pointer_hidden():
			shown_icons += 1
	await _seconds(0.3)
	check_eq(shown_icons, 0, "o cursor nunca fica visível no gameplay (negada, concedida e perdida)")
	check(not _bridge.icons.has(AndroidInputBridge.POINTER_TYPE_ARROW), "a seta nunca foi aplicada durante o gameplay")
	_end()


# --- Mouse: fonte dos eventos, borda e relativo bruto -------------------------------

func test_motion_source_and_edge_stalls_are_counted() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	# O motor converte as posições da JANELA para o viewport (escala do modo de esticar).
	var to_window := tree.root.get_final_transform()
	var visible := tree.root.get_visible_rect().size
	var window := to_window.basis_xform(visible)
	var middle := window * 0.5
	var before := InputService.get_capture_info()
	# Sem captura: posições absolutas andando até a borda esquerda. Um evento por
	# quadro: o motor junta movimentos do mesmo quadro (como no aparelho).
	for fraction in [0.4, 0.2, 0.0]:
		Input.parse_input_event(_motion(Vector2(-5.0, 0.0), Vector2(window.x * fraction, middle.y)))
		await wait_frames(2)
	Input.parse_input_event(_motion(Vector2(20.0, 0.0), middle))
	await wait_frames(2)
	Input.parse_input_event(_motion(Vector2(-20.0, 0.0), Vector2(0.0, middle.y)))
	await wait_frames(2)
	var after := InputService.get_capture_info()
	check(int(after["absolute_events"]) > int(before["absolute_events"]), "movimentos absolutos contados")
	check_eq(int(after["edge_stalls"]) - int(before["edge_stalls"]), 2, "duas chegadas à borda contadas (não uma por evento)")
	check_eq(after["last_source"], "absoluto", "fonte do último movimento: absoluto")
	# Com captura: posição parada, só o relativo muda.
	for index in 3:
		Input.parse_input_event(_motion(Vector2(4.0, 0.0), middle))
		await wait_frames(2)
	check(int(InputService.get_capture_info()["relative_events"]) > int(after["relative_events"]), "movimentos relativos contados")
	check(InputDiagnostics.build_text().contains("travou na borda="), "o F9 mostra as travadas na borda")
	_end()


func test_raw_android_relative_keeps_rotating_at_the_edge_without_double_counting() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	check(InputService.set_android_raw_listeners(true), "escuta bruta ligada (ponte falsa)")
	InputService.clear_look_delta()
	# Ponteiro preso na borda: o motor entrega relativo zero, o Android continua mandando AXIS_RELATIVE_X.
	for index in 10:
		_bridge.push_raw_relative(Vector2(-10.0, 0.0))
		Input.parse_input_event(_motion(Vector2.ZERO, Vector2(0.0, 300.0)))
		await wait_frames(1)
	await wait_frames(2)
	var look := InputService.consume_look_delta()
	check_near(look.x, -100.0 * _degrees_per_pixel(), 0.01, "o giro continua pela borda usando o relativo bruto")
	# Longe da borda: o mesmo movimento chega pelos dois caminhos e só conta uma vez.
	_bridge.push_raw_relative(Vector2(5.0, 0.0))
	Input.parse_input_event(_motion(Vector2(5.0, 0.0), Vector2(300.0, 300.0)))
	await wait_frames(3)
	check_near(InputService.consume_look_delta().x, 5.0 * _degrees_per_pixel(), 0.01, "sem contagem dupla")
	check(InputService.get_capture_info()["raw_relative_used"] > 0, "o diagnóstico mostra o relativo bruto em uso")
	_bridge.system_grants = true
	_bridge.system_capture = true
	await _seconds(0.3)
	_bridge.push_raw_relative(Vector2(50.0, 0.0))
	Input.parse_input_event(_motion(Vector2(3.0, 0.0), Vector2(640.0, 360.0)))
	await wait_frames(1)
	Input.parse_input_event(_motion(Vector2(3.0, 0.0), Vector2(640.0, 360.0)))
	await wait_frames(3)
	check_near(InputService.consume_look_delta().x, 6.0 * _degrees_per_pixel(), 0.01, "com captura real, vale o relativo do motor")
	_end()


func test_peripheral_mouse_aims_even_with_touch_hud_always_visible() -> void:
	var previous := GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE)
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, "always")
	_begin(false)
	await _enter_mouse_gameplay()
	check(InputService.are_touch_controls_shown(), "HUD de toque continua visível")
	check(InputService.is_mouse_look_active(), "HUD visível não bloqueia mouse físico")
	InputService.clear_look_delta()
	var event := _motion(Vector2(0, -8))
	event.screen_relative = Vector2.ZERO
	Input.parse_input_event(event)
	await wait_frames(2)
	check_near(InputService.consume_look_delta().y, -8.0 * _degrees_per_pixel(), 0.01,
		"relativo do motor continua utilizável sem screen_relative")
	InputService.clear_look_delta()
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = Vector2(240.0, 240.0)
	Input.parse_input_event(touch)
	await wait_frames(1)
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "toque ainda assume o modo")
	touch.pressed = false
	Input.parse_input_event(touch)
	check(_bridge.are_raw_listeners_enabled(), "ouvintes Android ativos sem usar F9")
	_bridge.push_raw_relative(Vector2(4, 6))
	await wait_frames(3)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "amostra nativa seleciona o mouse")
	var native := InputService.consume_look_delta()
	check_near(native.x, 4.0 * _degrees_per_pixel(), 0.01, "amostra nativa gira horizontalmente sem evento Godot")
	check_near(native.y, 6.0 * _degrees_per_pixel(), 0.01, "amostra nativa gira verticalmente sem evento Godot")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	_bridge.push_raw_relative(Vector2(18, 8))
	await wait_frames(2)
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "pausa não aceita movimento nativo")
	_end()
	GameSettings.set_value(SettingKeys.CONTROLS_TOUCH_MODE, previous)


func test_captured_native_mouse_motion_is_not_counted_twice() -> void:
	_begin(true)
	await _enter_mouse_gameplay()
	check(_bridge.has_pointer_capture(), "sistema concedeu captura")
	InputService.clear_look_delta()
	_bridge.push_raw_relative(Vector2(7.0, -4.0), true)
	Input.parse_input_event(_motion(Vector2(7.0, -4.0), Vector2(640.0, 360.0)))
	await wait_frames(3)
	var look := InputService.consume_look_delta()
	check_near(look.x, 7.0 * _degrees_per_pixel(), 0.01, "delta X capturado processado exatamente uma vez")
	check_near(look.y, -4.0 * _degrees_per_pixel(), 0.01, "delta Y capturado processado exatamente uma vez")
	_end()


func test_android_absolute_hover_turns_without_drag_or_pointer_capture() -> void:
	_begin(false)
	_set_state(GameState.Id.GAMEPLAY)
	await _seconds(0.25)
	check(not _bridge.has_pointer_capture(), "Android de teste nega captura real")
	InputService.clear_look_delta()
	var hover := FakePointerMotion.new()
	hover.action = AndroidInputBridge.MOTION_ACTION_HOVER_ENTER
	hover.point = Vector2(230.0, 180.0)
	_bridge._on_hover_motion(null, hover)
	hover.action = AndroidInputBridge.MOTION_ACTION_HOVER_MOVE
	hover.point += Vector2(18.0, -11.0)
	_bridge._on_hover_motion(null, hover)
	# Alguns hosts também entregam o mesmo pacote pelo motor.
	Input.parse_input_event(_motion(Vector2(18.0, -11.0), hover.point))
	await wait_frames(3)
	var look := InputService.consume_look_delta()
	check_near(look.x, 18.0 * _degrees_per_pixel(), 0.01, "hover sem botão gira uma vez em X")
	check_near(look.y, -11.0 * _degrees_per_pixel(), 0.01, "hover sem botão gira uma vez em Y")
	check_eq(str(_bridge.get_info()["pointer_route"]), "hover absoluto", "rota fica visível no diagnóstico")
	_end()


func test_android_hover_prefers_relative_axes_and_resets_when_pointer_reenters() -> void:
	_begin(false)
	_set_state(GameState.Id.GAMEPLAY)
	await _seconds(0.25)
	InputService.clear_look_delta()
	var hover := FakePointerMotion.new()
	hover.point = Vector2(800.0, 600.0)
	hover.relative = Vector2(-7.0, 9.0)
	_bridge._on_hover_motion(null, hover)
	await wait_frames(2)
	var native := InputService.consume_look_delta()
	check_near(native.x, -7.0 * _degrees_per_pixel(), 0.01, "eixo relativo vale com ponteiro parado na borda")
	check_near(native.y, 9.0 * _degrees_per_pixel(), 0.01, "eixo relativo Y preservado")
	hover.action = AndroidInputBridge.MOTION_ACTION_HOVER_EXIT
	_bridge._on_hover_motion(null, hover)
	hover.action = AndroidInputBridge.MOTION_ACTION_HOVER_MOVE
	hover.point = Vector2(515.0, 480.0)
	hover.relative = Vector2.ZERO
	_bridge._on_hover_motion(null, hover)
	await wait_frames(2)
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "reentrada não salta nem roda a visão")
	hover.source = 0x00001002 # SOURCE_TOUCHSCREEN
	hover.tool = AndroidInputBridge.TOOL_TYPE_FINGER
	hover.relative = Vector2(17.0, 9.0)
	_bridge._on_hover_motion(null, hover)
	await wait_frames(2)
	check_eq(InputService.consume_look_delta(), Vector2.ZERO, "dedo real não vira mouse")
	_end()


func test_android_desktop_mouse_and_touchpad_sources_are_distinguished() -> void:
	check(AndroidInputBridge.is_mouse_pointer_source(AndroidInputBridge.SOURCE_TOUCHPAD), "touchpad desktop aceita hover")
	check(AndroidInputBridge.is_mouse_pointer_source(AndroidInputBridge.SOURCE_MOUSE_RELATIVE), "mouse capturado aceita posição relativa")
	check(not AndroidInputBridge.is_mouse_pointer_source(0x00001002, AndroidInputBridge.TOOL_TYPE_FINGER),
		"touchscreen não vira mouse sem fonte física")


func test_desktop_keeps_the_engine_capture_without_bridge() -> void:
	var backend := LinkedBackend.new()
	InputService.set_mouse_backend(backend)
	InputService.set_android_bridge(null)
	check(not InputService.get_android_bridge().is_available() or OS.get_name() == "Android", "fora do Android a ponte real fica desligada")
	Input.parse_input_event(_motion(Vector2(1.0, 0.0)))
	_set_state(GameState.Id.GAMEPLAY)
	await wait_frames(3)
	check_eq(backend.mode, Input.MOUSE_MODE_CAPTURED, "no desktop o modo CAPTURADO continua sendo usado")
	check(InputService.get_capture_info()["confirmed"], "e confirmado pelo motor, como antes")
	_set_state(GameState.Id.MAIN_MENU, GameState.Id.GAMEPLAY)
	await wait_frames(1)
	check_eq(backend.mode, Input.MOUSE_MODE_VISIBLE, "menu solta")
	InputService.set_mouse_backend(null)


# --- Controle: tabela única → ações ---------------------------------------------------

func _button(index: JoyButton, pressed: bool = true, device: int = 0) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	return event


func _axis_event(axis: JoyAxis, value: float, device: int = 0) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	return event


func test_required_mapping_every_button_and_axis_to_the_right_action() -> void:
	var buttons := {
		JOY_BUTTON_A: [InputActions.JUMP, &"ui_accept"], JOY_BUTTON_X: [InputActions.RELOAD],
		JOY_BUTTON_Y: [InputActions.WEAPON_GESTURE], JOY_BUTTON_B: [InputActions.CROUCH, &"ui_cancel"],
		JOY_BUTTON_LEFT_SHOULDER: [InputActions.ABILITY_1], JOY_BUTTON_RIGHT_SHOULDER: [InputActions.PULSE_GRENADE],
		JOY_BUTTON_RIGHT_STICK: [InputActions.SPRINT_TOGGLE], JOY_BUTTON_LEFT_STICK: [InputActions.SPRINT_TOGGLE],
		JOY_BUTTON_START: [InputActions.PAUSE], JOY_BUTTON_BACK: [InputActions.OPTIONS],
		JOY_BUTTON_DPAD_UP: [InputActions.INTERACT, &"ui_up"], JOY_BUTTON_DPAD_DOWN: [InputActions.ABILITY_2, &"ui_down"],
		JOY_BUTTON_DPAD_LEFT: [&"ui_left"], JOY_BUTTON_DPAD_RIGHT: [InputActions.MELEE, &"ui_right"],
	}
	for button: JoyButton in buttons:
		for action: StringName in buttons[button]:
			check(InputMap.event_is_action(_button(button, true, 2), action, true), "botão %d → '%s'" % [button, action])
	var axes := [
		[JOY_AXIS_LEFT_Y, -1.0, InputActions.MOVE_FORWARD], [JOY_AXIS_LEFT_Y, 1.0, InputActions.MOVE_BACK],
		[JOY_AXIS_LEFT_X, -1.0, InputActions.MOVE_LEFT], [JOY_AXIS_LEFT_X, 1.0, InputActions.MOVE_RIGHT],
		[JOY_AXIS_RIGHT_Y, -1.0, InputActions.LOOK_UP], [JOY_AXIS_RIGHT_Y, 1.0, InputActions.LOOK_DOWN],
		[JOY_AXIS_RIGHT_X, -1.0, InputActions.LOOK_LEFT], [JOY_AXIS_RIGHT_X, 1.0, InputActions.LOOK_RIGHT],
		[JOY_AXIS_TRIGGER_RIGHT, 1.0, InputActions.FIRE], [JOY_AXIS_TRIGGER_LEFT, 1.0, InputActions.AIM],
	]
	for entry: Array in axes:
		check(InputMap.event_is_action(_axis_event(entry[0], entry[1], 2), entry[2]), "eixo %d (%+.0f) → '%s'" % [entry[0], entry[1], entry[2]])
	# A tabela é a única fonte: cada entrada dela está no InputMap.
	for action: StringName in GamepadMapping.ACTION_BUTTONS:
		for button: JoyButton in GamepadMapping.ACTION_BUTTONS[action]:
			check(InputMap.event_is_action(_button(button), action, true), "tabela: '%s' no botão %d" % [action, button])
	check(InputActions.GAMEPLAY_ACTIONS.has(InputActions.ABILITY_1) and InputActions.GAMEPLAY_ACTIONS.has(InputActions.ABILITY_2),
		"habilidades são soltas junto com as outras ações (nada fica preso)")


func test_pressing_buttons_and_triggers_activates_actions_end_to_end() -> void:
	for pair: Array in [[JOY_BUTTON_A, InputActions.JUMP], [JOY_BUTTON_X, InputActions.RELOAD],
			[JOY_BUTTON_LEFT_SHOULDER, InputActions.ABILITY_1], [JOY_BUTTON_RIGHT_SHOULDER, InputActions.PULSE_GRENADE],
			[JOY_BUTTON_RIGHT_STICK, InputActions.SPRINT_TOGGLE]]:
		Input.parse_input_event(_button(pair[0]))
		await wait_frames(1)
		check(Input.is_action_pressed(pair[1]), "apertar o botão %d ativa '%s'" % [pair[0], pair[1]])
		Input.parse_input_event(_button(pair[0], false))
		await wait_frames(1)
		check(not Input.is_action_pressed(pair[1]), "soltar desativa '%s'" % pair[1])
	Input.parse_input_event(_axis_event(JOY_AXIS_TRIGGER_RIGHT, 0.9))
	Input.parse_input_event(_axis_event(JOY_AXIS_TRIGGER_LEFT, 0.8))
	await wait_frames(1)
	check(Input.is_action_pressed(InputActions.FIRE) and Input.is_action_pressed(InputActions.AIM), "RT atira e LT mira")
	Input.parse_input_event(_axis_event(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	Input.parse_input_event(_axis_event(JOY_AXIS_TRIGGER_LEFT, 0.0))
	await wait_frames(1)
	InputService.release_gameplay_actions()
	Input.joy_connection_changed.emit(0, false)
	await wait_frames(1)


# --- Controle: teclas do Android ------------------------------------------------------

func test_android_controller_keys_that_the_engine_drops_become_actions() -> void:
	var keyboard := AndroidInputDevices.SOURCE_KEYBOARD
	var gamepad := AndroidInputDevices.SOURCE_GAMEPAD | AndroidInputDevices.SOURCE_KEYBOARD
	var down := AndroidInputBridge.KEY_ACTION_DOWN
	check_eq(GamepadMapping.godot_key_fate(gamepad, 7, [7]), "joypad", "controle registrado: o motor entrega como botão")
	check_eq(GamepadMapping.godot_key_fate(gamepad, -1, [7]), "descartada", "fonte de jogo de dispositivo não registrado: descartada em silêncio")
	check_eq(GamepadMapping.godot_key_fate(keyboard, 5, [7]), "tecla", "fonte de teclado: vira tecla (KEY_UNKNOWN)")
	check_eq(GamepadMapping.godot_key_fate(keyboard | AndroidInputDevices.SOURCE_DPAD, 5, [5]), "tecla", "teclado+DPAD puro é teclado, como no motor")
	check(GamepadMapping.bridge_event_for_android_key(96, gamepad, 7, down, 0, [7]) == null, "o que o motor já trata não é duplicado")
	var from_keyboard := GamepadMapping.bridge_event_for_android_key(96, keyboard, 5, down, 0, [7])
	check(from_keyboard is InputEventJoypadButton and (from_keyboard as InputEventJoypadButton).button_index == JOY_BUTTON_A,
		"KEYCODE_BUTTON_A vindo como teclado vira botão A")
	check(InputMap.event_is_action(from_keyboard, InputActions.JUMP), "e pula")
	var dropped := GamepadMapping.bridge_event_for_android_key(108, gamepad, -1, down, 0, [7])
	check(dropped is InputEventJoypadButton and InputMap.event_is_action(dropped, InputActions.PAUSE), "Start de dispositivo não registrado vira pausa")
	var dpad_dropped := GamepadMapping.bridge_event_for_android_key(19, gamepad, -1, down, 0, [7])
	check(dpad_dropped != null and InputMap.event_is_action(dpad_dropped, &"ui_up"), "D-pad descartado pelo motor navega no menu")
	check(GamepadMapping.bridge_event_for_android_key(19, keyboard, 5, down, 0, []) == null, "D-pad como teclado já é seta (não duplica)")
	var trigger := GamepadMapping.bridge_event_for_android_key(105, keyboard, 5, down, 0, [])
	check(trigger is InputEventJoypadMotion and InputMap.event_is_action(trigger, InputActions.FIRE), "R2 digital como tecla vira gatilho direito (atira)")
	check(GamepadMapping.bridge_event_for_android_key(96, keyboard, 5, down, 2, []) == null, "repetição de tecla é ignorada")
	check(GamepadMapping.bridge_event_for_android_key(62, keyboard, 5, down, 0, []) == null, "tecla comum de teclado não vira controle")
	# Caminho completo: a ponte (falsa) entrega as teclas, o InputService converte.
	var bridge := FakeBridge.new()
	InputService.set_android_bridge(bridge)
	InputService.set_android_registered_ids([7])
	check(InputService.set_android_raw_listeners(true), "escuta bruta ligada")
	bridge.push_raw_key(99, keyboard, 5, down, 0)
	await wait_frames(2)
	check(Input.is_action_pressed(InputActions.RELOAD), "KEYCODE_BUTTON_X recebido pela escuta bruta recarrega")
	bridge.push_raw_key(99, keyboard, 5, AndroidInputBridge.KEY_ACTION_UP, 0)
	await wait_frames(2)
	check(not Input.is_action_pressed(InputActions.RELOAD), "e solta")
	check(int(InputService.get_capture_info()["bridge_joypad_events"]) >= 2, "o diagnóstico conta os eventos criados pela ponte")
	check(bridge.get_raw_log()[0].contains("BUTTON_X"), "o registro bruto mostra o código do Android")
	InputService.set_android_raw_listeners(false)
	InputService.set_android_bridge(null)
	InputService.release_gameplay_actions()
	Input.joy_connection_changed.emit(GamepadMapping.BRIDGE_DEVICE, false)
	await wait_frames(1)


func test_dpad_as_keys_still_moves_and_navigates() -> void:
	var up := InputEventKey.new()
	up.physical_keycode = KEY_UP
	up.keycode = KEY_UP
	up.pressed = true
	check(InputMap.event_is_action(up, InputActions.MOVE_FORWARD), "D-pad que chega como seta move")
	check(InputMap.event_is_action(up, &"ui_up"), "e navega nos menus")


# --- Controle: eixos alternativos e HAT ------------------------------------------------

func test_triggers_on_alternative_android_axes_are_mapped_automatically() -> void:
	var standard := PackedInt32Array([0, 1, 11, 14, 17, 18, 22, 23])
	check_eq(GamepadMapping.axes_from_android(standard), "leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a4,righttrigger:a5",
		"padrão Xbox/Android: igual ao mapeamento padrão")
	var gas_brake := PackedInt32Array([0, 1, 11, 14, 22, 23])
	check_eq(GamepadMapping.axes_from_android(gas_brake), "leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a5,righttrigger:a4",
		"gatilhos em BRAKE/GAS: o padrão os trocaria; o automático acerta")
	var dinput := PackedInt32Array([0, 1, 11, 12, 13, 14])
	check_eq(GamepadMapping.axes_from_android(dinput), "leftx:a0,lefty:a1,rightx:a2,righty:a5,lefttrigger:a3,righttrigger:a4",
		"DInput estilo PlayStation (gatilhos em RX/RY)")
	var with_hat := PackedInt32Array([16, 15, 0, 1, 11, 14, 17, 18])
	check_eq(GamepadMapping.axes_from_android(with_hat), GamepadMapping.axes_from_android(standard), "o HAT fica fora da numeração, como no motor")
	check(GamepadMapping.axes_from_android(PackedInt32Array([17, 18])).is_empty(), "sem analógicos não inventa mapeamento")
	var no_triggers := GamepadMapping.axes_from_android(PackedInt32Array([0, 1, 11, 14]))
	check(no_triggers.contains("righty:a3") and not no_triggers.contains("trigger"), "sem gatilho analógico usa os digitais (b15/b16)")
	var mapping := GamepadMapping.build_from_android_axes("abc", "Machenike G5 Pro", gas_brake)
	check(mapping.begins_with("abc,Machenike G5 Pro,") and mapping.ends_with("platform:Android"), "mapeamento SDL completo")
	check(mapping.contains("lefttrigger:b15") and mapping.contains("righttrigger:b16"), "gatilhos digitais aproveitados")


func test_dpad_by_hat_and_by_buttons() -> void:
	var mapping := GamepadMapping.build("g", "x", GamepadMapping.LAYOUT_AUTO)
	for part in ["dpup:h0.1", "dpright:h0.2", "dpdown:h0.4", "dpleft:h0.8", "dpup:b11", "dpdown:b12", "dpleft:b13", "dpright:b14"]:
		check(mapping.contains(part), "D-pad no mapeamento: %s" % part)
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_DOWN))
	await wait_frames(1)
	check(Input.is_action_pressed(&"ui_down"), "D-pad (HAT convertido pelo motor em botão) navega")
	Input.parse_input_event(_button(JOY_BUTTON_DPAD_DOWN, false))
	await wait_frames(1)
	Input.joy_connection_changed.emit(0, false)
	await wait_frames(1)


# --- Controle: conexão -------------------------------------------------------------

func test_connection_and_disconnection_are_reflected() -> void:
	var connected: Array = []
	var disconnected: Array = []
	var on_connect := func(device: int, _name: String) -> void: connected.append(device)
	var on_disconnect := func(device: int) -> void: disconnected.append(device)
	InputService.gamepad_connected.connect(on_connect)
	InputService.gamepad_disconnected.connect(on_disconnect)
	Input.joy_connection_changed.emit(6, true)
	await wait_frames(1)
	check(connected.has(6), "conexão detectada (USB ou Bluetooth chegam pelo mesmo sinal)")
	check(InputService.get_connected_gamepads().has(6), "o controle entra na lista")
	Input.parse_input_event(_button(JOY_BUTTON_A, true, 6))
	await wait_frames(1)
	Input.joy_connection_changed.emit(6, false)
	await wait_frames(1)
	check(disconnected.has(6), "desconexão detectada")
	check(not InputService.get_connected_gamepads().has(6), "o controle sai da lista")
	check(GamepadMapping.get_applied_mapping(6).is_empty(), "o mapeamento instalado é esquecido")
	InputService.gamepad_connected.disconnect(on_connect)
	InputService.gamepad_disconnected.disconnect(on_disconnect)
	Input.parse_input_event(_button(JOY_BUTTON_A, false, 6))
	InputService.release_gameplay_actions()


# --- Diagnóstico ------------------------------------------------------------------

func test_diagnostics_shows_bridge_state_and_records_raw_events() -> void:
	var before := GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS)
	var bridge := FakeBridge.new()
	InputService.set_android_bridge(bridge)
	InputService.set_android_raw_listeners(true)
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, true)
	await wait_frames(2)
	InputDiagnostics.get_events().clear()
	Input.parse_input_event(_button(JOY_BUTTON_Y, true, 4))
	Input.parse_input_event(_axis_event(JOY_AXIS_TRIGGER_LEFT, 0.7, 4))
	var key := InputEventKey.new()
	key.physical_keycode = KEY_UNKNOWN
	key.pressed = true
	Input.parse_input_event(key)
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.pressed = true
	Input.parse_input_event(touch)
	bridge.push_raw_log("Android eixos disp=9 17=+0.80")
	await wait_frames(3)
	var log_text := "\n".join(InputDiagnostics.get_events())
	check(log_text.contains("botão 3 (Y) PRESSIONADO"), "botão bruto registrado")
	check(log_text.contains("eixo 4 (LT)"), "eixo bruto registrado")
	check(log_text.contains("Tecla"), "tecla registrada")
	check(log_text.contains("Toque id 1"), "toque registrado")
	var text: String = InputDiagnostics.build_text()
	for expected in ["Ponte Android (", "hasPointerCapture=", "janela com foco=", "view com foco=", "perdas detectadas=",
			"fonte dos movimentos", "travou na borda=", "Android bruto", "17=+0.80", "mapeamento conhecido pelo motor"]:
		if expected == "mapeamento conhecido pelo motor" and Input.get_connected_joypads().is_empty():
			continue
		check(text.contains(expected), "o painel mostra '%s'" % expected)
	var verdict: String = load("res://ui/debug/input_diagnostics.gd").layer_verdict(true, 1, 1, 0, 0, 0, true, 4)
	check(verdict.begins_with("camada 2") and verdict.contains("descarta"), "veredito: o Android entrega mas o motor descarta")
	Input.parse_input_event(_button(JOY_BUTTON_Y, false, 4))
	Input.parse_input_event(_axis_event(JOY_AXIS_TRIGGER_LEFT, 0.0, 4))
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, before)
	InputService.set_android_raw_listeners(false)
	InputService.set_android_bridge(null)
	InputService.release_gameplay_actions()
	Input.joy_connection_changed.emit(4, false)
	await wait_frames(1)


func test_diagnostics_opens_with_select_and_start_held_on_the_gamepad() -> void:
	var before := GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS)
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, false)
	Input.parse_input_event(_button(JOY_BUTTON_BACK))
	Input.parse_input_event(_button(JOY_BUTTON_START))
	await _seconds(InputDiagnostics.COMBO_HOLD_SECONDS + 0.3)
	check(GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS), "Select + Start segurados abrem o diagnóstico")
	var focused := tree.root.gui_get_focus_owner()
	check(focused is Button, "o foco vai para um botão do painel (D-pad + A funcionam)")
	Input.parse_input_event(_button(JOY_BUTTON_BACK, false))
	Input.parse_input_event(_button(JOY_BUTTON_START, false))
	await wait_frames(1)
	Input.parse_input_event(_button(JOY_BUTTON_BACK))
	await wait_frames(1)
	Input.parse_input_event(_button(JOY_BUTTON_BACK, false))
	await _seconds(InputDiagnostics.COMBO_HOLD_SECONDS + 0.2)
	check(GameSettings.get_bool(SettingKeys.DEBUG_INPUT_DIAGNOSTICS), "só Select não fecha (precisa dos dois juntos)")
	GameSettings.set_value(SettingKeys.DEBUG_INPUT_DIAGNOSTICS, before)
	if focused is Control:
		(focused as Control).release_focus()
	InputService.release_gameplay_actions()
	Input.joy_connection_changed.emit(0, false)
	await wait_frames(1)


class BatchedRelativePointer extends FakePointerMotion:
	var steps: Array[Vector2] = []

	func getHistorySize() -> int:
		return steps.size()

	func getHistoricalAxisValue(axis: int, index: int) -> float:
		return steps[index].x if axis == AndroidInputBridge.AXIS_RELATIVE_X else steps[index].y


func test_deskpad_focus_acquires_game_view_without_first_click_and_respects_retake_by_touch() -> void:
	_begin()
	_bridge.external_pointer_window = true
	_bridge.window_focus = false
	InputService.call(&"_set_scheme", InputService.Scheme.TOUCH)
	_set_state(GameState.Id.GAMEPLAY)
	await _seconds(0.26)
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "não captura janela externa sem foco")
	check_eq(_bridge.native_requests, 0, "nenhum pedido na janela externa fora de foco")
	_bridge.window_focus = true
	await _seconds(0.31)
	check_eq(InputService.current_scheme, InputService.Scheme.KEYBOARD_MOUSE, "DeskPad inicia como mouse antes de clicar")
	check(await wait_until(func() -> bool: return _bridge.native_requests > 0 and _bridge.has_pointer_capture(), 32),
		"a View pede e confirma a ponte sem aguardar um botão")
	check_eq(_bridge.icons.back(), AndroidInputBridge.POINTER_TYPE_NULL, "o ícone nativo também fica oculto")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.device = 0
	InputService._input(touch)
	await _seconds(0.29)
	check_eq(InputService.current_scheme, InputService.Scheme.TOUCH, "um toque real retoma o modo sem ser desfeito pelo monitor")
	check_eq(_backend.get_mode(), Input.MOUSE_MODE_VISIBLE, "modo de toque não captura ponteiro")
	_set_state(GameState.Id.PAUSED, GameState.Id.GAMEPLAY)
	check_eq(_bridge.icons.back(), AndroidInputBridge.POINTER_TYPE_ARROW, "cursor normal na pausa")
	_end()


func test_deskpad_stationary_raw_hover_does_not_block_valid_engine_motion() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	var hover := FakePointerMotion.new()
	hover.point = Vector2(450, 288)
	_bridge._on_hover_motion(null, hover)
	_bridge._on_hover_motion(null, hover)
	InputService.clear_look_delta()
	InputService._input(_motion(Vector2(-17, 5), hover.point))
	await wait_frames(2)
	var look := InputService.consume_look_delta()
	check_near(look.x, -17 * _degrees_per_pixel(), 0.01, "hover estacionário não perde o X relativo entregue")
	check_near(look.y, 5 * _degrees_per_pixel(), 0.01, "hover estacionário não perde o Y relativo entregue")
	_end()


func test_deskpad_batched_native_motion_keeps_every_relative_sample() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	InputService.clear_look_delta()
	var hover := BatchedRelativePointer.new()
	hover.source = AndroidInputBridge.SOURCE_TOUCHPAD
	hover.tool = AndroidInputBridge.TOOL_TYPE_FINGER
	hover.relative = Vector2(3, -2)
	hover.steps = [Vector2(4, 1), Vector2(9, -7)]
	_bridge._on_hover_motion(null, hover)
	await wait_frames(2)
	var look := InputService.consume_look_delta()
	check_near(look.x, 16 * _degrees_per_pixel(), 0.01, "histórico soma as três amostras relativas X")
	check_near(look.y, -8 * _degrees_per_pixel(), 0.01, "histórico soma as três amostras relativas Y")
	_end()


func test_deskpad_recent_native_motion_does_not_mask_next_distinct_engine_packet() -> void:
	_begin(false)
	await _enter_mouse_gameplay()
	InputService.clear_look_delta()
	_bridge.push_raw_relative(Vector2(4, -8))
	InputService._apply_raw_relative()
	InputService._input(_motion(Vector2(4, -8))) # duplicata atrasada do mesmo pacote
	InputService._input(_motion(Vector2(13, 17))) # pacote seguinte, sem espelho da bridge
	var look := InputService.consume_look_delta()
	check_near(look.x, 17 * _degrees_per_pixel(), 0.01, "duplicata removida sem suprimir movimento posterior")
	check_near(look.y, 9 * _degrees_per_pixel(), 0.01, "não há intervalo de câmera travada")
	_end()
