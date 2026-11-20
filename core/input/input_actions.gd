class_name InputActions
extends RefCounted
## Nomes das ações de entrada e seus mapeamentos padrão.
##
## As ações são registradas em código (e não no Project Settings) para que o
## mapeamento seja legível, versionável e fácil de remapear no futuro. Use
## sempre estas constantes em vez de textos soltos.
##
## Dispositivos cobertos aqui: teclado, mouse e gamepad. O toque não usa
## eventos mapeados: os controles na tela (`res://ui/hud/touch/`) acionam
## estas mesmas ações.
##
## Para criar uma ação nova: declare a constante e acrescente uma linha em
## `register_defaults()`.

const MOVE_FORWARD := &"move_forward"
const MOVE_BACK := &"move_back"
const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const LOOK_UP := &"look_up"
const LOOK_DOWN := &"look_down"
const LOOK_LEFT := &"look_left"
const LOOK_RIGHT := &"look_right"
const JUMP := &"jump"
const SPRINT := &"sprint"
const TOGGLE_CAMERA := &"toggle_camera"
const CAMERA_ZOOM_IN := &"camera_zoom_in"
const CAMERA_ZOOM_OUT := &"camera_zoom_out"
const FIRE := &"fire"
const RELOAD := &"reload"
const PAUSE := &"pause"

const ANALOG_DEADZONE := 0.2
## Evento de mapeamento válido para qualquer dispositivo.
const _ALL_DEVICES := -1


## Registra as ações e os mapeamentos padrão. Ações que já existirem no
## InputMap são preservadas.
static func register_defaults() -> void:
	_bind(MOVE_FORWARD, [_key(KEY_W), _key(KEY_UP), _joy_axis(JOY_AXIS_LEFT_Y, -1.0)])
	_bind(MOVE_BACK, [_key(KEY_S), _key(KEY_DOWN), _joy_axis(JOY_AXIS_LEFT_Y, 1.0)])
	_bind(MOVE_LEFT, [_key(KEY_A), _key(KEY_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0)])
	_bind(MOVE_RIGHT, [_key(KEY_D), _key(KEY_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0)])
	_bind(LOOK_UP, [_joy_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_bind(LOOK_DOWN, [_joy_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_bind(LOOK_LEFT, [_joy_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_bind(LOOK_RIGHT, [_joy_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_bind(JUMP, [_key(KEY_SPACE), _joy_button(JOY_BUTTON_A)])
	_bind(SPRINT, [_key(KEY_SHIFT), _joy_button(JOY_BUTTON_LEFT_STICK)])
	_bind(TOGGLE_CAMERA, [_key(KEY_V), _joy_button(JOY_BUTTON_RIGHT_STICK)])
	_bind(CAMERA_ZOOM_IN, [_mouse_button(MOUSE_BUTTON_WHEEL_UP)])
	_bind(CAMERA_ZOOM_OUT, [_mouse_button(MOUSE_BUTTON_WHEEL_DOWN)])
	_bind(FIRE, [_mouse_button(MOUSE_BUTTON_LEFT), _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_bind(RELOAD, [_key(KEY_R), _joy_button(JOY_BUTTON_X)])
	_bind(PAUSE, [_key(KEY_P), _joy_button(JOY_BUTTON_START)])


static func _bind(action: StringName, events: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, ANALOG_DEADZONE)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


static func _key(physical_keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	event.device = _ALL_DEVICES
	return event


static func _mouse_button(button_index: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.device = _ALL_DEVICES
	return event


static func _joy_button(button_index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button_index
	event.device = _ALL_DEVICES
	return event


static func _joy_axis(axis: JoyAxis, axis_value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = axis_value
	event.device = _ALL_DEVICES
	return event
