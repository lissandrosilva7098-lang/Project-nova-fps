extends Node
## Autoload `InputService` — camada de abstração de entrada.
##
## Responsabilidades:
## - registrar as ações padrão (`InputActions`);
## - detectar o esquema de controle em uso (toque, teclado/mouse, controle),
##   a cada evento, para a interface mostrar o que faz sentido;
## - decidir se os controles na tela devem aparecer;
## - acumular o movimento de "olhar" vindo de mouse e toque em uma unidade
##   única (graus), para que câmera e jogador não dependam do dispositivo;
## - capturar o mouse durante o gameplay quando se joga com teclado e mouse
##   (desktop e Android), e soltá-lo ao pausar, abrir menus ou perder o foco;
## - acompanhar controles físicos (conexão, desconexão, zona morta, vibração).
##
## O gameplay lê movimento e botões pelas ações do `Input`; apenas o "olhar"
## passa por aqui, porque mouse e toque não são eixos de ação.
##
## Fase 02.4 (Android): a captura do mouse é conferida pelo estado REAL da view
## (`AndroidInputBridge`: `hasPointerCapture`), pedida de novo na thread de
## interface quando falta (sem soltar a captura nem derrubar botões), e o ícone
## nulo do sistema esconde o ponteiro no gameplay. Também conta a fonte dos
## movimentos (relativo × absoluto) e quantas vezes a borda da tela travou o giro.

signal scheme_changed(scheme: Scheme)
signal touch_controls_visibility_changed(is_shown: bool)
signal touch_quick_nav_visibility_changed(is_shown: bool)
## Um controle físico foi detectado (conectado agora ou já presente ao abrir o jogo).
signal gamepad_connected(device: int, device_name: String)
signal gamepad_disconnected(device: int)

enum Scheme { KEYBOARD_MOUSE, GAMEPAD, TOUCH }

## Valores de `SettingKeys.CONTROLS_TOUCH_MODE`.
const TOUCH_MODE_AUTO := "auto"
const TOUCH_MODE_ALWAYS := "always"
const TOUCH_MODE_NEVER := "never"

## Conversão de entrada bruta em graus de rotação, com sensibilidade 1.0.
## Toque: pixels do viewport lógico (base 1280x720), independente de resolução.
const TOUCH_DEGREES_PER_PIXEL := 0.16
const MOUSE_DEGREES_PER_PIXEL := 0.08
const GAMEPAD_DEGREES_PER_SECOND := 170.0

const _JOYPAD_AXIS_THRESHOLD := 0.5
const _TAG := "InputService"
## Intervalo entre tentativas de capturar o cursor enquanto o motor ainda não confirmou.
const CAPTURE_RETRY_SECONDS := 0.4
## Depois de um clique direito (que o Android transforma também em "voltar"), um
## pedido de voltar nesse intervalo é ignorado durante o jogo com mouse.
const BACK_AFTER_MOUSE_BUTTON_MSEC := 700
const BACK_AFTER_GAMEPAD_CROUCH_MSEC := 220
## Teclas de sistema do Android (voltar, volume...) que não indicam que o
## jogador passou a usar o teclado.
const _SYSTEM_KEYS: Array[Key] = [
	KEY_BACK, KEY_HOME, KEY_MENU, KEY_SEARCH, KEY_FORWARD, KEY_UNKNOWN,
	KEY_VOLUMEDOWN, KEY_VOLUMEUP, KEY_VOLUMEMUTE,
]

var current_scheme: Scheme = Scheme.KEYBOARD_MOUSE

var _look_delta_degrees: Vector2 = Vector2.ZERO
var _touch_controls_shown: bool = false
# Não confundir os atalhos laterais do Órion com analógico/tiro e outros controles.
const QUICK_NAV_DEVICE_POLL_SECONDS := 1.0
var _quick_nav_poll_seconds := 0.0
var _quick_nav_native_device := false
var _quick_nav_valid_press := false
var _touch_quick_nav_shown := true
var _is_gameplay_active: bool = false
var _has_window_focus: bool = true
var _connected_gamepads: Array[int] = []
var _active_gamepad: int = -1

# --- Captura do cursor (diagnóstico incluído) ---
var _mouse_backend: MouseModeBackend = MouseModeBackend.new()
var _capture_wanted: bool = false
var _capture_attempts: int = 0
var _capture_timer: float = 0.0
var _capture_last_attempt_msec: int = -100000
# --- Botões do mouse físico ---
var _mouse_buttons_down: Dictionary = {}
var _last_mouse_button_msec: int = -100000
var _ignored_back_requests: int = 0
# --- Verificação de que a captura é real ---
const _REASSERT_STREAK := 6
const _REASSERT_MIN_MSEC := 1000
const _REASSERT_MAX_PER_EPISODE := 5
## Esgotadas as reafirmações rápidas, continua tentando, mais devagar.
const _REASSERT_SLOW_MSEC := 3000
var _last_motion_position: Vector2 = Vector2(-1.0, -1.0)
var _absolute_motion_streak: int = 0
var _reasserts: int = 0
# --- Ponte Android (Fase 02.4) ---
## Leitura do estado real da view do Godot.
const BRIDGE_POLL_SECONDS := 0.2
## Pedidos de captura pela ponte: rápidos no começo de cada episódio, depois mais espaçados.
const BRIDGE_RETRY_FAST_MSEC := 400
const BRIDGE_RETRY_SLOW_MSEC := 1500
const BRIDGE_FAST_RETRIES := 10
## Depois de uma perda de captura detectada, espera um pouco antes de pedir de novo.
const BRIDGE_AFTER_LOSS_MSEC := 150
const DESKTOP_POINTER_BOOTSTRAP_MSEC := 2500
## Distância (px) da borda da tela que conta como "encostado na borda".
const EDGE_MARGIN_PIXELS := 2.0
## Dispositivos do Android: relidos de tempos em tempos com a escuta bruta ligada.
const ANDROID_DEVICES_REFRESH_MSEC := 2000
var _android_bridge: AndroidInputBridge = AndroidInputBridge.new()
var _android_raw_debug_requested := false
var _android_mouse_touch_emulation := false
var _bridge_poll_timer: float = 0.0
var _bridge_next_request_msec: int = 0
var _bridge_episode_requests: int = 0
var _bridge_seen_losses: int = 0
var _capture_losses_in_gameplay: int = 0
var _relative_motion_events: int = 0
var _absolute_motion_events: int = 0
var _last_motion_source: String = "-"
var _edge_stalls: int = 0
var _at_edge: bool = false
var _raw_relative_used: int = 0
var _desktop_pointer_election_until := -1
var _native_matched_before_consume := false
var _native_shadow_packet := Vector2.ZERO
var _native_shadow_until := -1
var _bridge_joypad_events: int = 0
var _android_registered_ids: Array = []
var _android_devices_msec: int = -100000
var _classify_last_position: Vector2 = Vector2(-1.0, -1.0)
var _last_motion_was_relative: bool = false


func _enter_tree() -> void:
	# Antes de qualquer `_ready`: todo o jogo pode contar com as ações.
	InputActions.register_defaults()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() == "Android":
		_android_mouse_touch_emulation = Input.emulate_touch_from_mouse
	if PlatformInfo.is_mobile() and PlatformInfo.has_touchscreen():
		current_scheme = Scheme.TOUCH
	GameSettings.setting_changed.connect(_on_setting_changed)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for device: int in Input.get_connected_joypads():
		_register_gamepad(device)
	InputActions.apply_deadzone(GameSettings.get_float(SettingKeys.CONTROLS_GAMEPAD_DEADZONE))
	if OS.get_name() == "Android":
		_poll_quick_nav_devices()
	_refresh_touch_controls_visibility()
	_refresh_mouse_capture()
	if _android_bridge.is_available():
		Log.info(_TAG, "Ponte Android ativa (view %s)" % str(_android_bridge.get_info()["view_class"]))
	Log.info(_TAG, "Esquema inicial: %s; controles conectados: %d" % [
		str(Scheme.find_key(current_scheme)), _connected_gamepads.size()])


func _exit_tree() -> void:
	# O cursor nunca pode ficar preso (nem invisível) depois que o jogo sai.
	_mouse_backend.set_cursor_hidden(false)
	_android_bridge.set_pointer_hidden(false)
	_android_bridge.set_raw_listeners_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if OS.get_name() == "Android":
		Input.emulate_touch_from_mouse = _android_mouse_touch_emulation


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_set_window_focus(false)
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_set_window_focus(true)


func _process(delta: float) -> void:
	# O Android pode ignorar o pedido de captura (por exemplo, se o último toque veio
	# da tela) e não avisa: enquanto o jogo quer o cursor capturado e o motor não
	# confirma, tenta de novo.
	if _capture_wanted and _mouse_backend.get_mode() != Input.MOUSE_MODE_CAPTURED:
		_capture_timer += delta
		if _capture_timer >= CAPTURE_RETRY_SECONDS:
			_capture_timer = 0.0
			_attempt_capture()
	else:
		_capture_timer = 0.0
	_update_android_bridge(delta)
	if OS.get_name() == "Android" and _has_window_focus:
		_quick_nav_poll_seconds -= delta
		if _quick_nav_poll_seconds <= 0.0:
			_poll_quick_nav_devices()


func _input(event: InputEvent) -> void:
	_detect_scheme(event)
	if OS.get_name() == "Android":
		_note_quick_nav_input(event)
	_track_mouse_buttons(event)
	_classify_motion(event)
	_verify_capture(event)
	if event is InputEventMouseMotion and is_mouse_look_active():
		var motion := event as InputEventMouseMotion
		# O toque emulado como mouse nunca gira a câmera: o toque tem a própria área de olhar.
		if motion.device == InputEvent.DEVICE_ID_EMULATION:
			return
		# `screen_relative` não é afetado pelo redimensionamento da janela.
		var pixels := motion.screen_relative
		if pixels.is_zero_approx():
			# Quando o callback só fornece o relativo lógico, desfaça a escala
			# do viewport para não multiplicar a sensibilidade em janelas pequenas.
			pixels = get_viewport().get_final_transform().basis_xform(motion.relative)
		if _duplicates_native_mouse(pixels):
			return
		var sensitivity := GameSettings.get_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY)
		_look_delta_degrees += pixels * MOUSE_DEGREES_PER_PIXEL * sensitivity


# --- Olhar -----------------------------------------------------------------

## Soma um arrasto de toque (em pixels do viewport) ao movimento de olhar.
func add_touch_look_drag(relative_pixels: Vector2) -> void:
	var sensitivity := GameSettings.get_float(SettingKeys.CONTROLS_TOUCH_SENSITIVITY)
	_look_delta_degrees += relative_pixels * TOUCH_DEGREES_PER_PIXEL * sensitivity


## Rotação pedida pelo analógico direito neste quadro, em graus.
func get_gamepad_look_degrees(delta: float) -> Vector2:
	var stick := Input.get_vector(
		InputActions.LOOK_LEFT, InputActions.LOOK_RIGHT,
		InputActions.LOOK_UP, InputActions.LOOK_DOWN)
	if stick.is_zero_approx():
		return Vector2.ZERO
	var sensitivity := GameSettings.get_float(SettingKeys.CONTROLS_GAMEPAD_SENSITIVITY)
	return stick * GAMEPAD_DEGREES_PER_SECOND * sensitivity * delta


## Devolve e zera o olhar acumulado de mouse/toque, em graus.
## x positivo = direita; y positivo = para baixo.
func consume_look_delta() -> Vector2:
	var result := _look_delta_degrees
	_look_delta_degrees = Vector2.ZERO
	return result


func clear_look_delta() -> void:
	_look_delta_degrees = Vector2.ZERO


# --- Esquema de controle ---------------------------------------------------

func are_touch_controls_shown() -> bool:
	return _touch_controls_shown


## Nome do último dispositivo usado, para indicadores da interface.
func get_scheme_label() -> String:
	match current_scheme:
		Scheme.TOUCH:
			return "Toque"
		Scheme.GAMEPAD:
			return "Controle"
	return "Teclado e mouse"


func _set_scheme(new_scheme: Scheme) -> void:
	if new_scheme == current_scheme:
		return
	current_scheme = new_scheme
	Log.debug(_TAG, "Esquema de controle: %s" % str(Scheme.find_key(current_scheme)))
	scheme_changed.emit(current_scheme)
	_refresh_touch_controls_visibility()
	_refresh_mouse_capture()


func _detect_scheme(event: InputEvent) -> void:
	var detected := current_scheme
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		# Toque emulado pelo mouse (teste no desktop) não troca o esquema.
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			# Um dedo solto ainda pode estar na fila quando o mouse nativo
			# já retomou o controle. Só um novo toque/arrasto muda o modo.
			if event is InputEventScreenDrag or (event as InputEventScreenTouch).pressed:
				detected = Scheme.TOUCH
				_desktop_pointer_election_until = -1
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		# Mouse emulado pelo toque (padrão do Godot no celular) não conta.
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			detected = Scheme.KEYBOARD_MOUSE
	elif event is InputEventKey:
		if _is_real_keyboard_key(event as InputEventKey):
			detected = Scheme.KEYBOARD_MOUSE
	elif event is InputEventJoypadButton:
		detected = Scheme.GAMEPAD
		_note_active_gamepad(event.device)
	elif event is InputEventJoypadMotion:
		var joypad_motion := event as InputEventJoypadMotion
		if absf(joypad_motion.axis_value) > _JOYPAD_AXIS_THRESHOLD:
			detected = Scheme.GAMEPAD
			_note_active_gamepad(event.device)
	_set_scheme(detected)


## No celular, teclas de sistema (voltar, volume) chegam como teclado e não
## devem esconder os controles na tela; um teclado físico (Bluetooth/USB, ou o
## modo desktop do Android) deve ser reconhecido.
func _is_real_keyboard_key(key: InputEventKey) -> bool:
	if key.device == InputEvent.DEVICE_ID_EMULATION or not key.pressed:
		return false
	if not PlatformInfo.is_mobile():
		return true
	return not (_SYSTEM_KEYS.has(key.keycode) or _SYSTEM_KEYS.has(key.physical_keycode))


## Atalhos laterais somente, independentes da preferência de controles de combate.
## Em plataformas não Android, mantém o comportamento existente da barra.
func are_touch_quick_nav_shortcuts_shown() -> bool:
	return _touch_quick_nav_shown


func _poll_quick_nav_devices() -> void:
	_quick_nav_poll_seconds = QUICK_NAV_DEVICE_POLL_SECONDS
	_update_quick_nav_presence(AndroidInputDevices.has_keyboard_or_gamepad() or not Input.get_connected_joypads().is_empty())


func _update_quick_nav_presence(has_physical_device: bool) -> void:
	if _quick_nav_native_device and not has_physical_device:
		_quick_nav_valid_press = false
	var changed := _quick_nav_native_device != has_physical_device
	_quick_nav_native_device = has_physical_device
	_refresh_quick_nav_visibility()
	if changed:
		_refresh_touch_controls_visibility()


func _note_quick_nav_input(event: InputEvent) -> void:
	# Alguns modos desktop (ex.: DeskPad) só ficam evidentes quando chega a tecla.
	# Mouse sintetizado pela tela, IME e botões de sistema não escondem a barra.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.echo and key.physical_keycode != KEY_NONE and key.physical_keycode not in _SYSTEM_KEYS \
				and key.pressed and key.keycode not in _SYSTEM_KEYS:
			_quick_nav_valid_press = true
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		_quick_nav_valid_press = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > _JOYPAD_AXIS_THRESHOLD:
		_quick_nav_valid_press = true
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_quick_nav_valid_press = false
	_refresh_quick_nav_visibility()


func _refresh_quick_nav_visibility() -> void:
	var shown := not (_quick_nav_native_device or _quick_nav_valid_press)
	if shown != _touch_quick_nav_shown:
		_touch_quick_nav_shown = shown
		touch_quick_nav_visibility_changed.emit(shown)


func _compute_touch_controls_shown() -> bool:
	match GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE):
		TOUCH_MODE_ALWAYS:
			return true
		TOUCH_MODE_NEVER:
			return false
	# Com periférico presente, tocar num menu não repõe a interface de
	# combate de celular. "Sempre" ainda é uma sobreposição explícita.
	return current_scheme == Scheme.TOUCH and not has_gamepad() and not _quick_nav_native_device


func _refresh_touch_controls_visibility() -> void:
	var should_show := _compute_touch_controls_shown()
	if should_show == _touch_controls_shown:
		return
	_touch_controls_shown = should_show
	touch_controls_visibility_changed.emit(should_show)


# --- Mouse -----------------------------------------------------------------

## Verdadeiro quando o jogador está no controle com teclado e mouse: o mouse
## gira a câmera e o cursor fica capturado. Vale no desktop e no Android
## (captura de ponteiro, usada com mouse físico no modo desktop).
func is_mouse_look_active() -> bool:
	return _is_gameplay_active and _has_window_focus \
		and current_scheme == Scheme.KEYBOARD_MOUSE


func _refresh_mouse_capture() -> void:
	_sync_android_raw_listeners()
	var was_wanted := _capture_wanted
	_capture_wanted = is_mouse_look_active()
	if _capture_wanted:
		_desktop_pointer_election_until = -1
	if _capture_wanted and not was_wanted:
		_reasserts = 0
		_absolute_motion_streak = 0
	# Ícone transparente durante o gameplay com mouse, mesmo se a captura falhar.
	_mouse_backend.set_cursor_hidden(_capture_wanted)
	_android_bridge.set_pointer_hidden(_capture_wanted)
	if not _capture_wanted:
		_capture_timer = 0.0
		if _mouse_backend.get_mode() != Input.MOUSE_MODE_VISIBLE:
			_mouse_backend.set_mode(Input.MOUSE_MODE_VISIBLE)
		return
	if not was_wanted:
		_bridge_episode_requests = 0
		_bridge_next_request_msec = 0
	if _mouse_backend.get_mode() != Input.MOUSE_MODE_CAPTURED:
		_attempt_capture()
	elif _android_bridge.is_available():
		_bridge_next_request_msec = 0


## No Android a View pode pedir de novo sem trocar para visível. Sem ponte,
## alternar o modo do motor ainda é o recurso de último caso; nunca faça isto
## com um botão do mouse pressionado.
func _attempt_capture() -> void:
	if not _mouse_buttons_down.is_empty():
		return
	if _android_bridge.is_available():
		# Nunca pisque a seta com VISIBLE para convencer o motor no Android:
		# a View pede a captura diretamente, útil se o último evento era um dedo.
		if _mouse_backend.get_mode() != Input.MOUSE_MODE_CAPTURED:
			_mouse_backend.set_mode(Input.MOUSE_MODE_CAPTURED)
		_request_capture_via_bridge()
		return
	_capture_attempts += 1
	_capture_last_attempt_msec = Time.get_ticks_msec()
	_mouse_backend.set_mode(Input.MOUSE_MODE_VISIBLE)
	_mouse_backend.set_mode(Input.MOUSE_MODE_CAPTURED)


## Pedido de captura de novo, quando há indício de que ela não foi concedida. Com a
## ponte Android, pede direto à view (sem soltar a captura); sem ela, alterna o modo.
func _reassert_capture() -> void:
	if _android_bridge.is_available():
		_request_capture_via_bridge()
	else:
		_attempt_capture()


func _request_capture_via_bridge() -> void:
	if not _mouse_buttons_down.is_empty():
		return
	_capture_attempts += 1
	_capture_last_attempt_msec = Time.get_ticks_msec()
	_bridge_episode_requests += 1
	var wait := BRIDGE_RETRY_FAST_MSEC if _bridge_episode_requests < BRIDGE_FAST_RETRIES else BRIDGE_RETRY_SLOW_MSEC
	_bridge_next_request_msec = Time.get_ticks_msec() + wait
	_android_bridge.request_capture()


## Ponte Android: lê o estado real, detecta perda de captura e pede de novo.
func _update_android_bridge(delta: float) -> void:
	if not _android_bridge.is_available():
		return
	_bridge_poll_timer += delta
	if _bridge_poll_timer >= BRIDGE_POLL_SECONDS:
		_bridge_poll_timer = 0.0
		_sync_android_raw_listeners()
		_android_bridge.refresh()
		_maybe_elect_external_pointer()
		var losses := _android_bridge.get_capture_losses()
		if losses != _bridge_seen_losses:
			_bridge_seen_losses = losses
			if _capture_wanted:
				# O Android soltou a captura (foco/monitor mudou) e não avisa o motor: pedir de novo.
				_capture_losses_in_gameplay += 1
				_bridge_episode_requests = 0
				_bridge_next_request_msec = Time.get_ticks_msec() + BRIDGE_AFTER_LOSS_MSEC
				Log.info(_TAG, "Captura do mouse perdida (Android); pedindo de novo.")
	if _capture_wanted and not _android_bridge.has_pointer_capture() \
			and _mouse_backend.get_mode() == Input.MOUSE_MODE_CAPTURED \
			and Time.get_ticks_msec() >= _bridge_next_request_msec:
		_request_capture_via_bridge()
	_apply_raw_relative()
	_process_raw_android_keys()


func _maybe_elect_external_pointer() -> void:
	if _desktop_pointer_election_until < Time.get_ticks_msec() or not _is_gameplay_active \
			or not _has_window_focus or current_scheme != Scheme.TOUCH:
		return
	if _android_bridge.external_pointer_window_ready():
		# Alguns modos desktop não encaminham o primeiro hover até a View
		# já estar em foco/captura. Eleja uma vez, sem exigir botão apertado.
		_desktop_pointer_election_until = -1
		_set_scheme(Scheme.KEYBOARD_MOUSE)


func _duplicates_native_mouse(pixels: Vector2) -> bool:
	if pixels.is_zero_approx() or not _android_bridge.are_raw_listeners_enabled():
		return false
	var pending := _android_bridge.peek_raw_relative(_android_bridge.has_pointer_capture())
	if _same_mouse_packet(pixels, pending):
		_native_matched_before_consume = true
		return true
	# Uma amostra nativa pode ter sido drenada um frame antes da fila do
	# motor. Uma cópia aproximada por amostra, nunca silêncio de 110 ms.
	if Time.get_ticks_msec() <= _native_shadow_until and _same_mouse_packet(pixels, _native_shadow_packet):
		_native_shadow_until = -1
		return true
	return false


static func _same_mouse_packet(first: Vector2, second: Vector2) -> bool:
	if first.is_zero_approx() or second.is_zero_approx():
		return false
	var slack := maxf(1.0, minf(first.length(), second.length()) * 0.30)
	return first.dot(second) > 0.0 and first.distance_squared_to(second) <= slack * slack


## Relativo bruto do Android (AXIS_RELATIVE_X/Y): continua mesmo com o ponteiro na borda.
func _apply_raw_relative() -> void:
	var captured := _android_bridge.has_pointer_capture()
	if not captured and not _android_bridge.peek_raw_relative(true).is_zero_approx():
		# A entrega de um movimento capturado pode anteceder a sondagem
		# periódica. Atualize agora para não perder o primeiro giro.
		_android_bridge.refresh()
		captured = _android_bridge.has_pointer_capture()
	var fresh := _android_bridge.is_raw_relative_active(captured)
	var raw := _android_bridge.consume_raw_relative(captured)
	var already_matched := _native_matched_before_consume
	_native_matched_before_consume = false
	if raw.is_zero_approx() or not (_is_gameplay_active and _has_window_focus) or not fresh:
		return
	# Mesmo sem evento equivalente do Godot, o pacote nativo gira a câmera.
	_set_scheme(Scheme.KEYBOARD_MOUSE)
	_raw_relative_used += 1
	if not already_matched:
		_native_shadow_packet = raw
		_native_shadow_until = Time.get_ticks_msec() + AndroidInputBridge.POINTER_DEDUP_MSEC
	var sensitivity := GameSettings.get_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY)
	_look_delta_degrees += raw * MOUSE_DEGREES_PER_PIXEL * sensitivity


## Teclas de controle que o Android entregou mas o motor descartou (dispositivo não
## registrado) ou transformou em tecla desconhecida: viram eventos de controle.
func _process_raw_android_keys() -> void:
	if not _android_bridge.are_raw_listeners_enabled():
		return
	var keys := _android_bridge.drain_raw_keys()
	if keys.is_empty():
		return
	_refresh_android_registered_ids()
	for entry: Array in keys:
		var event := GamepadMapping.bridge_event_for_android_key(int(entry[0]), int(entry[1]), int(entry[2]),
			int(entry[3]), int(entry[4]), _android_registered_ids)
		if event != null:
			_bridge_joypad_events += 1
			Input.parse_input_event(event)


func _refresh_android_registered_ids() -> void:
	var now := Time.get_ticks_msec()
	if now - _android_devices_msec < ANDROID_DEVICES_REFRESH_MSEC or not AndroidInputDevices.is_available():
		return
	_android_devices_msec = now
	_android_registered_ids.clear()
	for info: Dictionary in AndroidInputDevices.list_devices():
		if AndroidInputDevices.godot_would_register(info):
			_android_registered_ids.append(int(info.get("id", -1)))


## Ids (do Android) dos dispositivos que o motor registrou como controle (testes/diagnóstico).
func set_android_registered_ids(ids: Array) -> void:
	_android_registered_ids = ids.duplicate()
	_android_devices_msec = Time.get_ticks_msec()


## Troca a ponte Android (testes). `null` volta à ponte real.
func set_android_bridge(bridge: AndroidInputBridge) -> void:
	if _android_bridge != null:
		_android_bridge.set_pointer_hidden(false)
		_android_bridge.set_raw_listeners_enabled(false)
	_android_bridge = bridge if bridge != null else AndroidInputBridge.new()
	_bridge_seen_losses = _android_bridge.get_capture_losses()
	_capture_losses_in_gameplay = 0
	_bridge_next_request_msec = 0
	_bridge_episode_requests = 0
	_refresh_mouse_capture()


func get_android_bridge() -> AndroidInputBridge:
	return _android_bridge


## F9 pode pedir captura de diagnóstico também fora da partida.
func set_android_raw_listeners(enabled: bool) -> bool:
	_android_raw_debug_requested = enabled
	return _sync_android_raw_listeners()


func _sync_android_raw_listeners() -> bool:
	return _android_bridge.set_raw_listeners_enabled(_android_raw_debug_requested or (_is_gameplay_active and _has_window_focus))


## Troca a ponte do modo do mouse (testes).
func set_mouse_backend(backend: MouseModeBackend) -> void:
	if _mouse_backend != null:
		_mouse_backend.set_cursor_hidden(false)
	_mouse_backend = backend if backend != null else MouseModeBackend.new()
	_refresh_mouse_capture()


## Estado da captura para o diagnóstico: quer capturar, o motor confirma, tentativas.
## No Android, "confirmed" é o estado REAL da view (`hasPointerCapture`), não o modo
## que o motor guarda (que só diz o que foi pedido).
func get_capture_info() -> Dictionary:
	var engine_captured := _mouse_backend.get_mode() == Input.MOUSE_MODE_CAPTURED
	var bridge := _android_bridge.is_available()
	return {
		"wanted": _capture_wanted,
		"confirmed": _android_bridge.has_pointer_capture() if bridge else engine_captured,
		"engine_mode_captured": engine_captured,
		"mode": int(_mouse_backend.get_mode()),
		"attempts": _capture_attempts,
		"reasserts": _reasserts,
		"cursor_hidden": _mouse_backend.is_cursor_hidden(),
		"bridge": _android_bridge.get_info(),
		"losses_in_gameplay": _capture_losses_in_gameplay,
		"relative_events": _relative_motion_events,
		"absolute_events": _absolute_motion_events,
		"last_source": _last_motion_source,
		"edge_stalls": _edge_stalls,
		"raw_relative_used": _raw_relative_used,
		"bridge_joypad_events": _bridge_joypad_events,
	}


## Com captura, o motor mantém a posição do evento parada e só o relativo muda.
func _looks_relative(motion: InputEventMouseMotion) -> bool:
	return motion.position == _classify_last_position and not motion.relative.is_zero_approx()


## Conta a fonte dos movimentos do mouse físico (relativo = capturado; absoluto =
## sem captura) e quantas vezes o ponteiro encostou na borda durante o gameplay.
func _classify_motion(event: InputEvent) -> void:
	if not event is InputEventMouseMotion or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var motion := event as InputEventMouseMotion
	if motion.relative.is_zero_approx():
		_classify_last_position = motion.position
		return
	_last_motion_was_relative = _looks_relative(motion)
	_classify_last_position = motion.position
	if _last_motion_was_relative:
		_relative_motion_events += 1
		_last_motion_source = "relativo"
		_at_edge = false
		return
	_absolute_motion_events += 1
	_last_motion_source = "absoluto"
	if not _capture_wanted:
		_at_edge = false
		return
	var rect := get_viewport().get_visible_rect() if is_inside_tree() else Rect2()
	var at_edge := rect.size.x > 0.0 and (motion.position.x <= rect.position.x + EDGE_MARGIN_PIXELS \
		or motion.position.y <= rect.position.y + EDGE_MARGIN_PIXELS \
		or motion.position.x >= rect.end.x - 1.0 - EDGE_MARGIN_PIXELS \
		or motion.position.y >= rect.end.y - 1.0 - EDGE_MARGIN_PIXELS)
	if at_edge and not _at_edge:
		_edge_stalls += 1
	_at_edge = at_edge


## Com o cursor realmente capturado, a posição dos eventos de mouse fica parada e só o
## movimento relativo muda. Se o motor diz "capturado" mas a posição continua
## andando, o Android não concedeu a captura: pede de novo (poucas vezes).
func _verify_capture(event: InputEvent) -> void:
	if not event is InputEventMouseMotion or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var motion := event as InputEventMouseMotion
	if not _capture_wanted:
		_absolute_motion_streak = 0
		_last_motion_position = motion.position
		return
	if _mouse_backend.get_mode() != Input.MOUSE_MODE_CAPTURED:
		# Ainda não capturado: um movimento real do mouse é boa hora de tentar de novo.
		if Time.get_ticks_msec() - _capture_last_attempt_msec > 150:
			_attempt_capture()
		return
	# Com a ponte Android o estado real já é conhecido: sem captura real, pedir de novo
	# no primeiro movimento (sem esperar o relógio) é o que a ponte faz em `_process`.
	if _android_bridge.is_available():
		if not _android_bridge.has_pointer_capture() and Time.get_ticks_msec() >= _bridge_next_request_msec:
			_request_capture_via_bridge()
		_last_motion_position = motion.position
		return
	if motion.position != _last_motion_position and not motion.relative.is_zero_approx():
		_absolute_motion_streak += 1
	else:
		_absolute_motion_streak = 0
	_last_motion_position = motion.position
	var wait_msec := _REASSERT_MIN_MSEC if _reasserts < _REASSERT_MAX_PER_EPISODE else _REASSERT_SLOW_MSEC
	if _absolute_motion_streak >= _REASSERT_STREAK \
			and Time.get_ticks_msec() - _capture_last_attempt_msec > wait_msec:
		_absolute_motion_streak = 0
		_reasserts += 1
		_reassert_capture()


func _track_mouse_buttons(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var button := event as InputEventMouseButton
	# A roda do mouse chega como "botão" com pressionar e soltar no mesmo instante.
	if button.button_index >= MOUSE_BUTTON_WHEEL_UP and button.button_index <= MOUSE_BUTTON_WHEEL_RIGHT:
		return
	_last_mouse_button_msec = Time.get_ticks_msec()
	if button.pressed:
		_mouse_buttons_down[button.button_index] = true
	else:
		_mouse_buttons_down.erase(button.button_index)


## Verdadeiro se o pedido de "voltar" do Android deve ser ignorado agora. No Android,
## o clique direito do mouse também gera a tecla "voltar"; jogando com teclado e
## mouse isso não pode pausar o jogo (a pausa é Esc ou P).
var _last_gamepad_crouch_msec := -100000


func note_gamepad_crouch() -> void:
	_last_gamepad_crouch_msec = Time.get_ticks_msec()


func should_ignore_back_request() -> bool:
	# Alguns controles Android entregam B e notificam "voltar" também.
	# O clique físico já foi usado para agachar, não para abrir a pausa.
	if _is_gameplay_active and Time.get_ticks_msec() - _last_gamepad_crouch_msec <= BACK_AFTER_GAMEPAD_CROUCH_MSEC:
		_ignored_back_requests += 1
		return true
	if current_scheme != Scheme.KEYBOARD_MOUSE or not _is_gameplay_active:
		return false
	var recent := Time.get_ticks_msec() - _last_mouse_button_msec <= BACK_AFTER_MOUSE_BUTTON_MSEC
	if recent or not _mouse_buttons_down.is_empty():
		_ignored_back_requests += 1
		return true
	return false


func get_ignored_back_requests() -> int:
	return _ignored_back_requests


## Botões do mouse físico pressionados agora (índices de `MouseButton`).
func get_mouse_buttons_down() -> Array:
	return _mouse_buttons_down.keys()


func _set_window_focus(has_focus: bool) -> void:
	if _has_window_focus == has_focus:
		return
	_has_window_focus = has_focus
	_android_bridge.clear_pointer_motion()
	_native_shadow_until = -1
	_native_matched_before_consume = false
	clear_look_delta()
	if not has_focus:
		release_gameplay_actions()
	else:
		# Voltou o foco: o Android só concede a captura à janela com foco — pedir já.
		_bridge_episode_requests = 0
		_bridge_next_request_msec = 0
	_refresh_mouse_capture()


## Solta todas as ações de gameplay (nenhuma pode ficar "presa").
func release_gameplay_actions() -> void:
	_mouse_buttons_down.clear()
	for action: StringName in InputActions.GAMEPLAY_ACTIONS:
		Input.action_release(action)


# --- Controles físicos -----------------------------------------------------

func get_connected_gamepads() -> Array[int]:
	return _connected_gamepads


func has_gamepad() -> bool:
	return not _connected_gamepads.is_empty()


## Id do controle em uso (-1 se não houver).
func get_active_gamepad() -> int:
	return _active_gamepad


func get_active_gamepad_name() -> String:
	if _active_gamepad < 0:
		return ""
	return Input.get_joy_name(_active_gamepad)


## "xbox", "playstation", "nintendo" ou "generic", pelo nome informado pelo
## sistema. Só serve para escolher ícones e rótulos; o mapeamento é o mesmo.
func get_gamepad_family() -> String:
	var joy_name := get_active_gamepad_name().to_lower()
	if joy_name.contains("xbox") or joy_name.contains("xinput"):
		return "xbox"
	if joy_name.contains("playstation") or joy_name.contains("dualsense") or joy_name.contains("dualshock") or joy_name.contains("ps4") or joy_name.contains("ps5"):
		return "playstation"
	if joy_name.contains("nintendo") or joy_name.contains("switch") or joy_name.contains("pro controller"):
		return "nintendo"
	return "generic"


## Verdadeiro se há um controle conectado, em uso, e a vibração está ligada.
func can_rumble() -> bool:
	return current_scheme == Scheme.GAMEPAD and _active_gamepad >= 0 \
		and _connected_gamepads.has(_active_gamepad) \
		and GameSettings.get_bool(SettingKeys.CONTROLS_VIBRATION)


## Vibra o controle ativo. Sem controle em uso ou com a vibração desligada, não faz nada.
func rumble(weak_magnitude: float, strong_magnitude: float, duration_seconds: float) -> void:
	if not can_rumble():
		return
	Input.start_joy_vibration(_active_gamepad, weak_magnitude, strong_magnitude, duration_seconds)


## Vibração curta de retorno ao jogador: no controle (se em uso) ou no celular
## (se o toque está em uso). Respeita a opção "Vibração" e nunca falha.
func haptic(weak_magnitude: float, strong_magnitude: float, duration_seconds: float) -> void:
	if not GameSettings.get_bool(SettingKeys.CONTROLS_VIBRATION):
		return
	if can_rumble():
		Input.start_joy_vibration(_active_gamepad, weak_magnitude, strong_magnitude, duration_seconds)
	elif current_scheme == Scheme.TOUCH and PlatformInfo.is_mobile():
		Input.vibrate_handheld(int(duration_seconds * 1000.0), clampf(maxf(weak_magnitude, strong_magnitude), 0.0, 1.0))


func _note_active_gamepad(device: int) -> void:
	if device < 0:
		return
	if not _connected_gamepads.has(device):
		_register_gamepad(device)
	_active_gamepad = device


func _register_gamepad(device: int) -> void:
	if device < 0 or _connected_gamepads.has(device):
		return
	_connected_gamepads.append(device)
	if _active_gamepad < 0:
		_active_gamepad = device
	Log.info(_TAG, "Controle conectado: #%d '%s' (conhecido: %s, guid %s)" % [
		device, Input.get_joy_name(device), str(Input.is_joy_known(device)), Input.get_joy_guid(device)])
	GamepadMapping.apply_to_device(device, GameSettings.get_string(SettingKeys.CONTROLS_GAMEPAD_LAYOUT), false,
		_android_axes_for(device))
	_refresh_touch_controls_visibility()
	gamepad_connected.emit(device, Input.get_joy_name(device))


func _unregister_gamepad(device: int) -> void:
	if not _connected_gamepads.has(device):
		return
	_connected_gamepads.erase(device)
	GamepadMapping.forget_device(device)
	Log.info(_TAG, "Controle desconectado: #%d" % device)
	if device == _active_gamepad:
		_active_gamepad = _connected_gamepads[0] if not _connected_gamepads.is_empty() else -1
		if _active_gamepad < 0:
			release_gameplay_actions()
			if current_scheme == Scheme.GAMEPAD:
				_set_scheme(_get_fallback_scheme())
	_refresh_touch_controls_visibility()
	gamepad_disconnected.emit(device)


## Eixos (ids do Android) do controle, achados pelo nome na lista do próprio Android.
## Vazio fora do Android ou se o nome não bater.
func _android_axes_for(device: int) -> PackedInt32Array:
	if not AndroidInputDevices.is_available():
		return PackedInt32Array()
	var joy_name := Input.get_joy_name(device)
	for info: Dictionary in AndroidInputDevices.list_devices():
		if String(info.get("name", "")) == joy_name and AndroidInputDevices.godot_would_register(info):
			return info.get("joystick_axes", PackedInt32Array())
	return PackedInt32Array()


func _get_fallback_scheme() -> Scheme:
	if PlatformInfo.is_mobile() and PlatformInfo.has_touchscreen():
		return Scheme.TOUCH
	return Scheme.KEYBOARD_MOUSE


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		_register_gamepad(device)
	else:
		_unregister_gamepad(device)
	if OS.get_name() == "Android":
		_poll_quick_nav_devices()


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == SettingKeys.CONTROLS_TOUCH_MODE:
		_refresh_touch_controls_visibility()
		_refresh_mouse_capture()
	elif key == SettingKeys.CONTROLS_GAMEPAD_LAYOUT:
		for device: int in _connected_gamepads:
			GamepadMapping.apply_to_device(device, str(value), true, _android_axes_for(device))
	elif key == SettingKeys.CONTROLS_GAMEPAD_DEADZONE:
		InputActions.apply_deadzone(GameSettings.get_float(SettingKeys.CONTROLS_GAMEPAD_DEADZONE))


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	var was_active := _is_gameplay_active
	_is_gameplay_active = new_state == GameState.Id.GAMEPLAY
	_android_bridge.clear_pointer_motion()
	_native_shadow_until = -1
	_native_matched_before_consume = false
	_desktop_pointer_election_until = -1
	if _is_gameplay_active and not was_active and current_scheme == Scheme.TOUCH:
		_desktop_pointer_election_until = Time.get_ticks_msec() + DESKTOP_POINTER_BOOTSTRAP_MSEC
		_bridge_poll_timer = BRIDGE_POLL_SECONDS
	if OS.get_name() == "Android":
		# Mouse físico não vira também um toque quando o botão fica abaixado.
		# Mantém a opção anterior fora da partida e mantém o toque real sempre.
		Input.emulate_touch_from_mouse = _android_mouse_touch_emulation and not _is_gameplay_active
	clear_look_delta()
	_refresh_mouse_capture()
