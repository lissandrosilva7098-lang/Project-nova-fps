class_name VirtualStick
extends Control
## Analógico virtual de movimento.
##
## Envia as ações de movimento (`InputActions.MOVE_*`) como eventos de ação
## com intensidade proporcional, de modo que o jogo trata o toque exatamente
## como teclado ou controle. Só reage a eventos de toque. As posições dos
## eventos já chegam em coordenadas locais do controle.

## Raio do movimento do botão central, em pixels do viewport lógico.
@export var radius: float = 90.0
@export_range(0.0, 0.5, 0.01) var dead_zone: float = 0.12

var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _value: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(radius * 2.4, radius * 2.4)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_origin = touch.position
			_update_value(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			release()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_value(drag.position)
			accept_event()


## Solta o analógico e zera as ações de movimento.
func release() -> void:
	_touch_index = -1
	_value = Vector2.ZERO
	_send_actions()
	queue_redraw()


func _exit_tree() -> void:
	if _value != Vector2.ZERO:
		release()


func _update_value(local_position: Vector2) -> void:
	var offset := (local_position - _origin) / radius
	if offset.length() > 1.0:
		offset = offset.normalized()
	if offset.length() < dead_zone:
		offset = Vector2.ZERO
	_value = offset
	_send_actions()
	queue_redraw()


func _send_actions() -> void:
	_send_action(InputActions.MOVE_LEFT, maxf(-_value.x, 0.0))
	_send_action(InputActions.MOVE_RIGHT, maxf(_value.x, 0.0))
	_send_action(InputActions.MOVE_FORWARD, maxf(-_value.y, 0.0))
	_send_action(InputActions.MOVE_BACK, maxf(_value.y, 0.0))


static func _send_action(action: StringName, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = strength > 0.0
	event.strength = strength
	Input.parse_input_event(event)


func _draw() -> void:
	var accent := Color(0.208, 0.839, 1.0)
	var center := _origin if _touch_index != -1 else size * 0.5
	draw_circle(center, radius, Color(accent, 0.10))
	draw_arc(center, radius, 0.0, TAU, 48, Color(accent, 0.45), 2.0, true)
	draw_circle(center + _value * radius, radius * 0.38, Color(accent, 0.55 if _touch_index != -1 else 0.3))
