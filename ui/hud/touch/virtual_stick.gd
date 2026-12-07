class_name VirtualStick
extends Control
## Analógico virtual de movimento.
##
## Envia as ações de movimento (`InputActions.MOVE_*`) como eventos de ação
## com intensidade proporcional, de modo que o jogo trata o toque exatamente
## como teclado ou controle. Só reage a eventos de toque. As posições dos
## eventos já chegam em coordenadas locais do controle.
##
## Flutuante (Fase 3): a base nasce onde o dedo encosta. Além do próprio retângulo,
## uma `TouchMoveZone` (metade esquerda da tela) repassa os toques para cá com a
## posição convertida para as coordenadas deste controle; a base é desenhada no
## ponto do toque (mesmo fora do retângulo) e volta ao repouso ao soltar.

## Raio do movimento do botão central, em pixels do viewport lógico.
@export var radius: float = 90.0
@export_range(0.0, 0.5, 0.01) var dead_zone: float = 0.12
## Empurrar o analógico para frente até esta fração do raio aciona a corrida
## (0 desliga). Evita precisar de um terceiro dedo para correr.
@export_range(0.0, 1.0, 0.01) var sprint_threshold: float = 0.0
## Quanto do eixo "frente" é exigido para a corrida automática.
const _SPRINT_FORWARD_MINIMUM := 0.4

var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _value: Vector2 = Vector2.ZERO
var _is_auto_sprinting: bool = false
var _sprint_locked: bool = false
var _graphic_visible := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(radius * 2.4, radius * 2.4)


func _gui_input(event: InputEvent) -> void:
	if get_meta(&"hud_layout_preview", false):
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_sprint_locked = false
			_update_auto_sprint(false)
			_touch_index = touch.index
			_origin = touch.position
			_update_value(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			if _sprint_locked:
				_touch_index = -1
				_value = Vector2.UP
				_send_actions()
				queue_redraw()
			else:
				release()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_value(drag.position)
			accept_event()


## Solta o analógico e zera as ações de movimento.
func release() -> void:
	if _touch_index < 0 and _value.is_zero_approx() and not _is_auto_sprinting:
		return
	_touch_index = -1
	_sprint_locked = false
	_value = Vector2.ZERO
	_send_actions()
	_update_auto_sprint(false)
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
	if -(local_position - _origin).y >= radius * 1.15 and absf(offset.x) < 0.65:
		_sprint_locked = true
	elif -offset.y < _SPRINT_FORWARD_MINIMUM:
		_sprint_locked = false
	_update_auto_sprint(_sprint_locked)
	queue_redraw()


func _send_actions() -> void:
	_send_action(InputActions.MOVE_LEFT, maxf(-_value.x, 0.0))
	_send_action(InputActions.MOVE_RIGHT, maxf(_value.x, 0.0))
	_send_action(InputActions.MOVE_FORWARD, maxf(-_value.y, 0.0))
	_send_action(InputActions.MOVE_BACK, maxf(_value.y, 0.0))


func _update_auto_sprint(should_sprint: bool) -> void:
	if should_sprint == _is_auto_sprinting:
		return
	_is_auto_sprinting = should_sprint
	_send_action(InputActions.SPRINT, 1.0 if should_sprint else 0.0)


## Posição e valor atuais, para testes e para a personalização futura.
func get_value() -> Vector2:
	return _value


static func _send_action(action: StringName, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = strength > 0.0
	event.strength = strength
	Input.parse_input_event(event)


## Centro atual da base (onde o dedo encostou, ou o repouso), em coordenadas locais.
func get_origin() -> Vector2:
	return _origin if _touch_index != -1 else size * 0.5


func is_active() -> bool:
	return _touch_index != -1


## Oculta somente a arte (a área de toque e todos os eixos ficam ativos).
func set_graphic_visible(shown: bool) -> void:
	if _graphic_visible != shown:
		_graphic_visible = shown
		queue_redraw()


func is_graphic_visible() -> bool:
	return _graphic_visible


const STICK_ALLOY := preload("res://assets/ui/mobile/button_smoked_alloy.svg")


func _draw() -> void:
	if not _graphic_visible:
		return
	var accent := Color(0.58, 0.76, 0.97)
	var active := _touch_index != -1
	var center := get_origin()
	draw_texture_rect(STICK_ALLOY, Rect2(center-Vector2.ONE*radius, Vector2.ONE*radius*2.0),
		false, Color(1, 1, 1, 0.66 if active else 0.48))
	draw_arc(center, radius, 0.0, TAU, 48, Color(accent, 0.6 if active else 0.38), 2.0, true)
	# Marcas nas quatro direções e o anel da corrida automática.
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + direction * (radius - 10.0), center + direction * (radius - 3.0), Color(accent, 0.5), 2.0, true)
	if sprint_threshold > 0.0:
		var sprinting := _is_auto_sprinting
		draw_arc(center, radius * sprint_threshold, deg_to_rad(-140.0), deg_to_rad(-40.0), 16,
			Color(accent, 0.75 if sprinting else 0.22), 3.0 if sprinting else 1.5, true)
	if _sprint_locked or (active and _value.y < -_SPRINT_FORWARD_MINIMUM):
		var label := "CORRENDO · TOQUE PARA PARAR" if _sprint_locked else "↑ TRAVAR CORRIDA"
		var font := get_theme_default_font()
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, center + Vector2(-width * 0.5, -radius - 12.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	var knob := center + _value * radius
	draw_circle(knob, radius * 0.4, Color(0.02, 0.04, 0.08, 0.80))
	draw_circle(knob, radius * 0.36, Color(accent, 0.5 if active else 0.24))
	draw_arc(knob, radius * 0.4, 0.0, TAU, 32, Color(accent, 0.85 if active else 0.45), 2.0, true)
