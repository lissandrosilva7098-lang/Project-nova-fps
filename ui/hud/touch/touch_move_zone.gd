class_name TouchMoveZone
extends Control
## Zona de ativação do analógico flutuante (metade esquerda da tela).
##
## Fica atrás dos botões (eles recebem o toque primeiro) e repassa ao
## `VirtualStick` os toques que caem nela, com a posição convertida para as
## coordenadas do analógico. Assim a base nasce onde o polegar encostar, não só
## dentro do círculo desenhado. Só reage a eventos de toque.

var stick: VirtualStick = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if get_meta(&"hud_layout_preview", false):
		return
	if stick == null or not stick.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := (event as InputEventScreenTouch).duplicate() as InputEventScreenTouch
		touch.position = to_stick(touch.position)
		stick._gui_input(touch)
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := (event as InputEventScreenDrag).duplicate() as InputEventScreenDrag
		drag.position = to_stick(drag.position)
		stick._gui_input(drag)
		accept_event()


## Converte uma posição local desta zona para as coordenadas locais do analógico.
func to_stick(local_position: Vector2) -> Vector2:
	return stick.get_global_transform().affine_inverse() * (get_global_transform() * local_position)
