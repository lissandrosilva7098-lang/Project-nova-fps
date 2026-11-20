class_name TouchButton
extends Control
## Botão virtual que aciona uma ação de entrada enquanto está pressionado.
##
## Usa as mesmas ações do teclado e do controle (`InputActions`). Só reage a
## eventos de toque.

@export var action: StringName = InputActions.JUMP
@export var label_text: String = ""
@export var button_radius: float = 44.0

## O texto ocupa no máximo esta fração do diâmetro do botão.
const LABEL_MAX_WIDTH_FRACTION := 0.84
const LABEL_MIN_FONT_SIZE := 12
const LABEL_MAX_FONT_SIZE := 22

var _touch_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2.ONE * button_radius * 2.0


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	if touch.pressed and _touch_index == -1:
		_touch_index = touch.index
		_send(true)
		accept_event()
	elif not touch.pressed and touch.index == _touch_index:
		release()
		accept_event()


## Solta o botão (se estiver pressionado).
func release() -> void:
	if _touch_index == -1:
		return
	_touch_index = -1
	_send(false)


func _exit_tree() -> void:
	release()


func _send(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)
	queue_redraw()


func _draw() -> void:
	var accent := Color(0.208, 0.839, 1.0)
	var center := size * 0.5
	var is_down := _touch_index != -1
	draw_circle(center, button_radius, Color(accent, 0.40 if is_down else 0.14))
	draw_arc(center, button_radius, 0.0, TAU, 40, Color(accent, 0.7), 2.0, true)
	if label_text.is_empty():
		return
	var font := get_theme_default_font()
	var font_size := get_label_font_size()
	var text_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := center + Vector2(-text_size.x * 0.5, text_size.y * 0.3)
	draw_string(font, baseline, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


## Maior tamanho de fonte (entre o mínimo e o máximo) em que o rótulo cabe no círculo.
func get_label_font_size() -> int:
	var font := get_theme_default_font()
	var max_width := button_radius * 2.0 * LABEL_MAX_WIDTH_FRACTION
	var font_size := mini(get_theme_default_font_size(), LABEL_MAX_FONT_SIZE)
	while font_size > LABEL_MIN_FONT_SIZE \
			and font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width:
		font_size -= 1
	return font_size
