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

signal scheme_changed(scheme: Scheme)
signal touch_controls_visibility_changed(is_shown: bool)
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
## Teclas de sistema do Android (voltar, volume...) que não indicam que o
## jogador passou a usar o teclado.
const _SYSTEM_KEYS: Array[Key] = [
	KEY_BACK, KEY_HOME, KEY_MENU, KEY_SEARCH, KEY_FORWARD, KEY_UNKNOWN,
	KEY_VOLUMEDOWN, KEY_VOLUMEUP, KEY_VOLUMEMUTE,
]

var current_scheme: Scheme = Scheme.KEYBOARD_MOUSE

var _look_delta_degrees: Vector2 = Vector2.ZERO
var _touch_controls_shown: bool = false
var _is_gameplay_active: bool = false
var _has_window_focus: bool = true
var _connected_gamepads: Array[int] = []
var _active_gamepad: int = -1


func _enter_tree() -> void:
	# Antes de qualquer `_ready`: todo o jogo pode contar com as ações.
	InputActions.register_defaults()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if PlatformInfo.is_mobile() and PlatformInfo.has_touchscreen():
		current_scheme = Scheme.TOUCH
	GameSettings.setting_changed.connect(_on_setting_changed)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for device: int in Input.get_connected_joypads():
		_register_gamepad(device)
	InputActions.apply_deadzone(GameSettings.get_float(SettingKeys.CONTROLS_GAMEPAD_DEADZONE))
	_refresh_touch_controls_visibility()
	_refresh_mouse_capture()
	Log.info(_TAG, "Esquema inicial: %s; controles conectados: %d" % [
		str(Scheme.find_key(current_scheme)), _connected_gamepads.size()])


func _exit_tree() -> void:
	# O cursor nunca pode ficar preso depois que o jogo sai.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_set_window_focus(false)
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_set_window_focus(true)


func _input(event: InputEvent) -> void:
	_detect_scheme(event)
	if event is InputEventMouseMotion and is_mouse_look_active():
		var motion := event as InputEventMouseMotion
		# O toque emulado como mouse nunca gira a câmera: o toque tem a própria área de olhar.
		if motion.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var sensitivity := GameSettings.get_float(SettingKeys.CONTROLS_MOUSE_SENSITIVITY)
		# `screen_relative` não é afetado pelo redimensionamento da janela.
		_look_delta_degrees += motion.screen_relative * MOUSE_DEGREES_PER_PIXEL * sensitivity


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
			detected = Scheme.TOUCH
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


func _compute_touch_controls_shown() -> bool:
	match GameSettings.get_string(SettingKeys.CONTROLS_TOUCH_MODE):
		TOUCH_MODE_ALWAYS:
			return true
		TOUCH_MODE_NEVER:
			return false
	return current_scheme == Scheme.TOUCH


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
		and current_scheme == Scheme.KEYBOARD_MOUSE and not _touch_controls_shown


func _refresh_mouse_capture() -> void:
	var wanted_mode := Input.MOUSE_MODE_CAPTURED if is_mouse_look_active() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted_mode:
		Input.mouse_mode = wanted_mode


func _set_window_focus(has_focus: bool) -> void:
	if _has_window_focus == has_focus:
		return
	_has_window_focus = has_focus
	clear_look_delta()
	if not has_focus:
		release_gameplay_actions()
	_refresh_mouse_capture()


## Solta todas as ações de gameplay (nenhuma pode ficar "presa").
func release_gameplay_actions() -> void:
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
	Log.info(_TAG, "Controle conectado: #%d '%s'" % [device, Input.get_joy_name(device)])
	gamepad_connected.emit(device, Input.get_joy_name(device))


func _unregister_gamepad(device: int) -> void:
	if not _connected_gamepads.has(device):
		return
	_connected_gamepads.erase(device)
	Log.info(_TAG, "Controle desconectado: #%d" % device)
	if device == _active_gamepad:
		_active_gamepad = _connected_gamepads[0] if not _connected_gamepads.is_empty() else -1
		if _active_gamepad < 0:
			release_gameplay_actions()
			if current_scheme == Scheme.GAMEPAD:
				_set_scheme(_get_fallback_scheme())
	gamepad_disconnected.emit(device)


func _get_fallback_scheme() -> Scheme:
	if PlatformInfo.is_mobile() and PlatformInfo.has_touchscreen():
		return Scheme.TOUCH
	return Scheme.KEYBOARD_MOUSE


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		_register_gamepad(device)
	else:
		_unregister_gamepad(device)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.CONTROLS_TOUCH_MODE:
		_refresh_touch_controls_visibility()
		_refresh_mouse_capture()
	elif key == SettingKeys.CONTROLS_GAMEPAD_DEADZONE:
		InputActions.apply_deadzone(GameSettings.get_float(SettingKeys.CONTROLS_GAMEPAD_DEADZONE))


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	_is_gameplay_active = new_state == GameState.Id.GAMEPLAY
	clear_look_delta()
	_refresh_mouse_capture()
