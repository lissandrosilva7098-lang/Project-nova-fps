extends Node
## Autoload `InputService` — camada de abstração de entrada.
##
## Responsabilidades:
## - registrar as ações padrão (`InputActions`);
## - detectar o esquema de controle em uso (toque, teclado/mouse, gamepad);
## - decidir se os controles na tela devem aparecer;
## - acumular o movimento de "olhar" vindo de mouse e toque em uma unidade
##   única (graus), para que câmera e jogador não dependam do dispositivo;
## - capturar o mouse durante o gameplay no desktop.
##
## O gameplay lê movimento e botões pelas ações do `Input`; apenas o "olhar"
## passa por aqui, porque mouse e toque não são eixos de ação.

signal scheme_changed(scheme: Scheme)
signal touch_controls_visibility_changed(is_shown: bool)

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

var current_scheme: Scheme = Scheme.KEYBOARD_MOUSE

var _look_delta_degrees: Vector2 = Vector2.ZERO
var _touch_controls_shown: bool = false
var _is_gameplay_active: bool = false


func _enter_tree() -> void:
	# Antes de qualquer `_ready`: todo o jogo pode contar com as ações.
	InputActions.register_defaults()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if PlatformInfo.is_mobile() and PlatformInfo.has_touchscreen():
		current_scheme = Scheme.TOUCH
	GameSettings.setting_changed.connect(_on_setting_changed)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	_refresh_touch_controls_visibility()
	_refresh_mouse_capture()
	Log.info(_TAG, "Esquema inicial: %s" % str(Scheme.find_key(current_scheme)))


func _input(event: InputEvent) -> void:
	_detect_scheme(event)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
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
		# No celular, teclas de sistema (volume, voltar) chegam como teclado
		# e não devem esconder os controles na tela.
		if not PlatformInfo.is_mobile():
			detected = Scheme.KEYBOARD_MOUSE
	elif event is InputEventJoypadButton:
		detected = Scheme.GAMEPAD
	elif event is InputEventJoypadMotion:
		var joypad_motion := event as InputEventJoypadMotion
		if absf(joypad_motion.axis_value) > _JOYPAD_AXIS_THRESHOLD:
			detected = Scheme.GAMEPAD
	if detected != current_scheme:
		current_scheme = detected
		Log.debug(_TAG, "Esquema de controle: %s" % str(Scheme.find_key(current_scheme)))
		scheme_changed.emit(current_scheme)
		_refresh_touch_controls_visibility()
		_refresh_mouse_capture()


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


## No desktop, captura o mouse enquanto o jogador controla o personagem com
## teclado e mouse. Em celulares o mouse nunca é capturado.
func _refresh_mouse_capture() -> void:
	if PlatformInfo.is_mobile():
		return
	var uses_keyboard_and_mouse := current_scheme == Scheme.KEYBOARD_MOUSE
	var should_capture := _is_gameplay_active and uses_keyboard_and_mouse and not _touch_controls_shown
	if should_capture:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.CONTROLS_TOUCH_MODE:
		_refresh_touch_controls_visibility()
		_refresh_mouse_capture()


func _on_game_state_changed(_previous_state: int, new_state: int) -> void:
	_is_gameplay_active = new_state == GameState.Id.GAMEPLAY
	clear_look_delta()
	_refresh_mouse_capture()
