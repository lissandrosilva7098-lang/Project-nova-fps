class_name TouchLookArea
extends Control
## Área da tela em que arrastar o dedo gira a câmera.
##
## Converte o arrasto em graus pelo `InputService`, que aplica a sensibilidade
## configurada. Só reage a eventos de toque.

var _touch_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP



func _gui_input(event: InputEvent) -> void:
	if get_meta(&"hud_layout_preview", false):
		return
	if PlatformInfo.is_mobile() and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_touch_index = -1
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			InputService.add_touch_look_drag(drag.screen_relative)
			accept_event()


func release() -> void:
	_touch_index = -1
