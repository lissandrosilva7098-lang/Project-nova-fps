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
## IMPORTANTE (mouse): no Godot 4.7 o toque na tela vira um clique de mouse
## emulado com `device = DEVICE_ID_EMULATION` (-1), o mesmo valor de
## `InputMap.ALL_DEVICES`. Um mapeamento de mouse com "todos os dispositivos"
## casaria com QUALQUER dedo na tela (o primeiro dedo apoiado viraria
## "botão esquerdo pressionado" e faria a arma atirar sem parar). Por isso os
## botões do mouse são mapeados só para o mouse físico (`DEVICE_ID_MOUSE`).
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
const CROUCH := &"crouch"
## Teclado e toque conservam o comportamento de segurar a corrida.
const SPRINT := &"sprint"
## R3 alterna a corrida; L3 é compatibilidade para controles Android que trocam os cliques.
const SPRINT_TOGGLE := &"sprint_toggle"
## Ação sem eventos, reservada para ignorar entradas legadas com segurança.
const TOGGLE_CAMERA := &"toggle_camera"
const CAMERA_ZOOM_IN := &"camera_zoom_in"
const CAMERA_ZOOM_OUT := &"camera_zoom_out"
const FIRE := &"fire"
const RELOAD := &"reload"
const AIM := &"aim"
const INTERACT := &"interact"
## No controle, as ações do Sabiá compartilham botões físicos de propósito:
## só o contexto do jogador seleciona a ação na hora, sem remapear o combate.
const ROVER_BOARD := &"rover_board"
const ROVER_EXIT := &"rover_exit"
const ROVER_THROTTLE := &"rover_throttle"
const ROVER_BRAKE := &"rover_brake"
## Menu de opções (Select no controle, F1 no teclado).
const OPTIONS := &"options"
const PAUSE := &"pause"
## Habilidades/ações configuráveis (LB/RB; Q/F no teclado). Ainda sem poderes ligados.
const ABILITY_1 := &"ability_1"
const ABILITY_2 := &"ability_2"
const PULSE_GRENADE := &"pulse_grenade"
## Alterna armas pelo teclado/mouse e toque; Y usa um gesto separado.
const WEAPON_SWAP := &"weapon_swap"
const WEAPON_GESTURE := &"weapon_gesture"
## Fase 3: escolhe direto a arma de um espaço (teclas 1 e 2 do teclado).
const WEAPON_SLOT_1 := &"weapon_slot_1"
const WEAPON_SLOT_2 := &"weapon_slot_2"
## Fase 3: corpo a corpo (tecla V; toque: botão "Golpe"). Registrada sem efeito
## até a glaive (onda B); o botão do controle também fica para a onda B.
const MELEE := &"melee"

const ANALOG_DEADZONE := 0.2
## Ações de gameplay: soltas por inteiro quando o dispositivo some ou a janela
## perde o foco, para nenhuma ficar "presa".
const GAMEPLAY_ACTIONS: Array[StringName] = [
	MOVE_FORWARD, MOVE_BACK, MOVE_LEFT, MOVE_RIGHT, LOOK_UP, LOOK_DOWN, LOOK_LEFT, LOOK_RIGHT,
	JUMP, CROUCH, SPRINT, SPRINT_TOGGLE, FIRE, AIM, RELOAD, INTERACT, TOGGLE_CAMERA, ABILITY_1, ABILITY_2, PULSE_GRENADE,
	WEAPON_SWAP, WEAPON_GESTURE, WEAPON_SLOT_1, WEAPON_SLOT_2, MELEE,
	ROVER_BOARD, ROVER_EXIT, ROVER_THROTTLE, ROVER_BRAKE,
]
## Ações analógicas que respeitam a zona morta configurável do controle.
const ANALOG_ACTIONS: Array[StringName] = [
	MOVE_FORWARD, MOVE_BACK, MOVE_LEFT, MOVE_RIGHT, LOOK_UP, LOOK_DOWN, LOOK_LEFT, LOOK_RIGHT, FIRE, AIM,
	ROVER_THROTTLE, ROVER_BRAKE,
]
## Evento de mapeamento válido para qualquer dispositivo.
const _ALL_DEVICES := -1


## Registra as ações e os mapeamentos padrão. Ações que já existirem no
## InputMap são preservadas.
static func register_defaults() -> void:
	# Teclado e mouse aqui; o controle vem da tabela única `GamepadMapping`.
	_bind(MOVE_FORWARD, [_key(KEY_W), _key(KEY_UP)])
	_bind(MOVE_BACK, [_key(KEY_S), _key(KEY_DOWN)])
	_bind(MOVE_LEFT, [_key(KEY_A), _key(KEY_LEFT)])
	_bind(MOVE_RIGHT, [_key(KEY_D), _key(KEY_RIGHT)])
	_bind(LOOK_UP, [])
	_bind(LOOK_DOWN, [])
	_bind(LOOK_LEFT, [])
	_bind(LOOK_RIGHT, [])
	_bind(JUMP, [_key(KEY_SPACE)])
	_bind(CROUCH, [_key(KEY_C)])
	_bind(SPRINT, [_key(KEY_SHIFT)])
	_bind(SPRINT_TOGGLE, [])
	# C continua reservado para agachar. Controle e toque usam o menu Câmera.
	_bind(TOGGLE_CAMERA, [_key(KEY_T)])
	_bind(CAMERA_ZOOM_IN, [_mouse_button(MOUSE_BUTTON_WHEEL_UP)])
	_bind(CAMERA_ZOOM_OUT, [_mouse_button(MOUSE_BUTTON_WHEEL_DOWN)])
	_bind(FIRE, [_mouse_button(MOUSE_BUTTON_LEFT)])
	_bind(AIM, [_mouse_button(MOUSE_BUTTON_RIGHT)])
	_bind(RELOAD, [_key(KEY_R)])
	_bind(INTERACT, [_key(KEY_E)])
	_bind(ROVER_BOARD, [])
	_bind(ROVER_EXIT, [])
	_bind(ROVER_THROTTLE, [])
	_bind(ROVER_BRAKE, [])
	_bind(OPTIONS, [_key(KEY_F1)])
	_bind(PAUSE, [_key(KEY_P)])
	_bind(ABILITY_1, [_key(KEY_Q)])
	_bind(ABILITY_2, [_key(KEY_F)])
	_bind(PULSE_GRENADE, [_key(KEY_G)])
	# A roda também está em `camera_zoom_*` (ações reservadas, sem uso no jogo hoje).
	_bind(WEAPON_SWAP, [_mouse_button(MOUSE_BUTTON_WHEEL_UP), _mouse_button(MOUSE_BUTTON_WHEEL_DOWN)])
	_bind(WEAPON_GESTURE, [])
	_bind(WEAPON_SLOT_1, [_key(KEY_1)])
	_bind(WEAPON_SLOT_2, [_key(KEY_2)])
	_bind(MELEE, [_key(KEY_V)])
	# Menus: o botão A confirma e o B volta em qualquer plataforma (o padrão do motor
	# varia com o sistema, por exemplo nos layouts que trocam confirmar e cancelar).
	for ui_action: StringName in GamepadMapping.UI_BUTTONS:
		for button: JoyButton in GamepadMapping.UI_BUTTONS[ui_action]:
			_ensure_event(ui_action, _joy_button(button))


## Eventos do controle de uma ação, lidos da tabela `GamepadMapping`.
static func gamepad_events_for(action: StringName) -> Array:
	var events: Array = []
	for axis_entry: Array in GamepadMapping.axes_for(action):
		events.append(_joy_axis(axis_entry[0], axis_entry[1]))
	for button: JoyButton in GamepadMapping.buttons_for(action):
		events.append(_joy_button(button))
	return events


static func _bind(action: StringName, events: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, ANALOG_DEADZONE)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
	for event: InputEvent in gamepad_events_for(action):
		InputMap.action_add_event(action, event)


## Garante que uma ação (inclusive as `ui_*` do motor) tenha o evento dado.
static func _ensure_event(action: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


static func _key(physical_keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	event.device = _ALL_DEVICES
	return event


static func _mouse_button(button_index: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	# Só o mouse físico: o toque emulado (`DEVICE_ID_EMULATION`) não pode acionar a ação.
	event.device = InputEvent.DEVICE_ID_MOUSE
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


## Aplica a zona morta (0 a 1) às ações analógicas (movimento, olhar, gatilhos).
static func apply_deadzone(deadzone: float) -> void:
	var clamped := clampf(deadzone, 0.0, 0.9)
	for action: StringName in ANALOG_ACTIONS:
		if InputMap.has_action(action):
			InputMap.action_set_deadzone(action, clamped)
