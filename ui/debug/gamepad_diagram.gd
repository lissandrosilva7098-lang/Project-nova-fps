class_name GamepadDiagram
extends Control
## Desenho do controle em tempo real (diagnóstico de entrada, Fase 02.3).
##
## Cada botão e eixo acende quando o Godot ENTREGA o evento ao jogo, com a ação
## esperada escrita ao lado ("A pular", "RT atirar"...). Embaixo, a lista das
## ações do jogo marca as que estão ativas naquele instante. Assim dá para ver,
## no aparelho, em que camada o controle para de funcionar:
## - nada acende: o evento não chegou ao Godot (Android, foco ou app de mapeamento);
## - acende o botão errado: mapeamento (Opções → Controles → Layout do controle);
## - acende o certo mas a ação não marca: lógica do jogo.
##
## O estado vem dos eventos recebidos (`feed_event`), não de consultas ao motor,
## para mostrar exatamente o que chegou.

const AXIS_ACTIVE := 0.35
const COLOR_BODY := Color(0.09, 0.11, 0.16, 0.94)
const COLOR_EDGE := Color(0.35, 0.42, 0.55)
const COLOR_IDLE := Color(0.22, 0.26, 0.34)
const COLOR_ON := Color(0.25, 0.95, 0.75)
const COLOR_TEXT := Color(0.92, 0.95, 1.0)
const COLOR_DIM := Color(0.6, 0.66, 0.76)

## Mapeamento esperado do Projeto NOVA (tabela única em `GamepadMapping`).
const BUTTON_LABELS := {
	JOY_BUTTON_A: ["A", "pular / confirmar"],
	JOY_BUTTON_B: ["B", "agachar / voltar (menu)"],
	JOY_BUTTON_X: ["X", "recarregar"],
	JOY_BUTTON_Y: ["Y", "trocar / segure: katana"],
	JOY_BUTTON_BACK: ["Select", "opções"],
	JOY_BUTTON_GUIDE: ["Guide", "—"],
	JOY_BUTTON_START: ["Start", "pausa"],
	JOY_BUTTON_LEFT_STICK: ["L3", "corrida (alternativo)"],
	JOY_BUTTON_RIGHT_STICK: ["R3", "alternar corrida"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "hab. 1 (+mirar)"],
	JOY_BUTTON_RIGHT_SHOULDER: ["RB", "granada · toque / gravidade · 2 s"],
	JOY_BUTTON_DPAD_UP: ["↑", "interagir / menus"],
	JOY_BUTTON_DPAD_DOWN: ["↓", "hab. 2 / menus"],
	JOY_BUTTON_DPAD_LEFT: ["←", "menus"],
	JOY_BUTTON_DPAD_RIGHT: ["→", "golpe / menus"],
}
const ACTION_ROWS := [
	[&"move_forward", "LS ↑ mover"], [&"move_back", "LS ↓"], [&"move_left", "LS ←"], [&"move_right", "LS →"],
	[&"look_up", "RS câmera ↑"], [&"look_down", "RS ↓"], [&"look_left", "RS ←"], [&"look_right", "RS →"],
	[&"jump", "A pular"], [&"reload", "X recarregar"], [&"interact", "D-pad ↑ interagir"], [&"melee", "D-pad → golpe"], [&"fire", "RT atirar"],
	[&"aim", "LT mirar"], [&"sprint_toggle", "R3 corrida"], [&"crouch", "B agachar"], [&"pause", "Start pausa"],
	[&"options", "Select opções"], [&"ability_1", "LB habilidade 1"], [&"pulse_grenade", "RB toque granada, 2 s gravidade"],
	[&"weapon_gesture", "Y alternar / segurar katana"],
	[&"ui_accept", "A confirmar"], [&"ui_cancel", "B voltar"],
	[&"ui_up", "D-pad ↑"], [&"ui_down", "D-pad ↓"], [&"ui_left", "D-pad ←"], [&"ui_right", "D-pad →"],
]

var _buttons: Dictionary = {}
var _axes: Dictionary = {}
var _device: int = -1
var _joypad_events: int = 0
var _font: Font = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560.0, 500.0)
	_font = ThemeDB.fallback_font


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Registra um evento de controle recebido pelo jogo.
func feed_event(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		_buttons[button.button_index] = button.pressed
		_device = button.device
		_joypad_events += 1
	elif event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		_axes[motion.axis] = motion.axis_value
		_device = motion.device
		_joypad_events += 1


func reset() -> void:
	_buttons.clear()
	_axes.clear()
	_device = -1
	_joypad_events = 0


func is_button_lit(button: JoyButton) -> bool:
	return bool(_buttons.get(button, false))


func get_axis_value(axis: JoyAxis) -> float:
	return float(_axes.get(axis, 0.0))


func get_joypad_event_count() -> int:
	return _joypad_events


func get_last_device() -> int:
	return _device


## Ações do jogo ativas agora (nomes das linhas de `ACTION_ROWS`).
func get_active_action_labels() -> PackedStringArray:
	var active := PackedStringArray()
	for row: Array in ACTION_ROWS:
		if InputMap.has_action(row[0]) and Input.is_action_pressed(row[0]):
			active.append(String(row[1]))
	return active


func _draw() -> void:
	if _font == null:
		_font = ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BODY, true)
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_EDGE, false, 2.0)
	_text(Vector2(14, 22), "TESTE DO CONTROLE (tempo real) — eventos recebidos: %d%s" % [
		_joypad_events, "  id %d" % _device if _device >= 0 else ""], 15, COLOR_TEXT)
	# Gatilhos e ombros.
	_trigger(Rect2(20, 36, 120, 16), "LT mirar", JOY_AXIS_TRIGGER_LEFT)
	_trigger(Rect2(420, 36, 120, 16), "RT atirar", JOY_AXIS_TRIGGER_RIGHT)
	_pill(Rect2(20, 58, 120, 22), JOY_BUTTON_LEFT_SHOULDER)
	_pill(Rect2(420, 58, 120, 22), JOY_BUTTON_RIGHT_SHOULDER)
	# Analógicos.
	_stick(Vector2(95, 140), JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_BUTTON_LEFT_STICK, "LS mover · L3 corrida (alt.)")
	_stick(Vector2(370, 240), JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_BUTTON_RIGHT_STICK, "RS mira · R3 corrida")
	# D-pad.
	var dpad := Vector2(210, 255)
	_round(dpad + Vector2(0, -26), 13, JOY_BUTTON_DPAD_UP)
	_round(dpad + Vector2(0, 26), 13, JOY_BUTTON_DPAD_DOWN)
	_round(dpad + Vector2(-26, 0), 13, JOY_BUTTON_DPAD_LEFT)
	_round(dpad + Vector2(26, 0), 13, JOY_BUTTON_DPAD_RIGHT)
	_text(dpad + Vector2(-38, 56), "D-pad menus", 12, COLOR_DIM)
	# Botões de face.
	var face := Vector2(470, 140)
	_round(face + Vector2(0, 30), 16, JOY_BUTTON_A)
	_round(face + Vector2(30, 0), 16, JOY_BUTTON_B)
	_round(face + Vector2(-30, 0), 16, JOY_BUTTON_X)
	_round(face + Vector2(0, -30), 16, JOY_BUTTON_Y)
	_text(face + Vector2(-62, 66), "A pular · B voltar", 11, COLOR_DIM)
	_text(face + Vector2(-62, 80), "X recarregar · Y arma", 11, COLOR_DIM)
	# Centro.
	_pill(Rect2(215, 100, 62, 22), JOY_BUTTON_BACK)
	_pill(Rect2(285, 100, 62, 22), JOY_BUTTON_START)
	_round(Vector2(281, 140), 11, JOY_BUTTON_GUIDE)
	# Ações do jogo.
	var top := 335.0
	_text(Vector2(14, top), "Ações do jogo (verde = ativa agora):", 13, COLOR_TEXT)
	var column := 0
	var row_index := 0
	for row: Array in ACTION_ROWS:
		var active: bool = InputMap.has_action(row[0]) and Input.is_action_pressed(row[0])
		var position := Vector2(14 + column * 182, top + 20 + row_index * 18)
		_text(position, ("● " if active else "○ ") + String(row[1]), 12, COLOR_ON if active else COLOR_DIM)
		row_index += 1
		if row_index >= 9:
			row_index = 0
			column += 1


func _text(position: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(_font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _label_of(button: int) -> String:
	return String(BUTTON_LABELS.get(button, ["b%d" % button, ""])[0])


func _round(center: Vector2, radius: float, button: JoyButton, caption: String = "") -> void:
	var lit := is_button_lit(button)
	draw_circle(center, radius, COLOR_ON if lit else COLOR_IDLE)
	draw_arc(center, radius, 0.0, TAU, 24, COLOR_EDGE, 1.5)
	var label := _label_of(button)
	_text(center + Vector2(-radius * 0.45 * label.length(), 5), label, 13, Color.BLACK if lit else COLOR_TEXT)
	if not caption.is_empty():
		_text(center + Vector2(radius + 3, 4), caption, 11, COLOR_DIM)


func _pill(rect: Rect2, button: JoyButton) -> void:
	var lit := is_button_lit(button)
	draw_rect(rect, COLOR_ON if lit else COLOR_IDLE, true)
	draw_rect(rect, COLOR_EDGE, false, 1.5)
	var entry: Array = BUTTON_LABELS.get(button, ["b%d" % button, ""])
	var text := "%s %s" % [entry[0], entry[1]] if rect.size.x > 100.0 else String(entry[0])
	_text(rect.position + Vector2(6, 16), text, 12, Color.BLACK if lit else COLOR_TEXT)


func _trigger(rect: Rect2, caption: String, axis: JoyAxis) -> void:
	var value := clampf(get_axis_value(axis), 0.0, 1.0)
	draw_rect(rect, COLOR_IDLE, true)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * value, rect.size.y)), COLOR_ON, true)
	draw_rect(rect, COLOR_EDGE, false, 1.5)
	_text(rect.position + Vector2(4, 13), "%s %.2f" % [caption, value], 11, COLOR_TEXT if value < 0.5 else Color.BLACK)


func _stick(center: Vector2, axis_x: JoyAxis, axis_y: JoyAxis, button: JoyButton, caption: String) -> void:
	var radius := 42.0
	var value := Vector2(get_axis_value(axis_x), get_axis_value(axis_y))
	var lit := is_button_lit(button)
	draw_circle(center, radius, COLOR_ON.darkened(0.55) if lit else COLOR_IDLE)
	draw_arc(center, radius, 0.0, TAU, 32, COLOR_EDGE, 1.5)
	draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), COLOR_EDGE.darkened(0.3), 1.0)
	draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), COLOR_EDGE.darkened(0.3), 1.0)
	var moving := value.length() >= AXIS_ACTIVE
	draw_circle(center + value.limit_length(1.0) * (radius - 10.0), 10.0, COLOR_ON if moving or lit else COLOR_TEXT)
	_text(center + Vector2(-radius, radius + 16), "%s (%+.2f, %+.2f)" % [caption, value.x, value.y], 11, COLOR_DIM)
