class_name HubMarker
extends Marker3D
## Ponto de referência com marcador flutuante no HUD do lobby (nome, função e
## distância), como a torre e a plataforma de pouso. NPCs usam o mesmo contrato
## (grupo `hub_marker` + os métodos abaixo), então a interface não conhece o tipo.

const GROUP := &"hub_marker"

@export var label: String = ""
@export var role: String = ""
## Acima desta distância (m) o marcador não aparece.
@export var max_distance: float = 80.0
@export var marker_color: Color = Color(0.62, 0.8, 1.0)


func _ready() -> void:
	add_to_group(GROUP)


func get_marker_label() -> String:
	return label


func get_marker_role() -> String:
	return role


func get_marker_position() -> Vector3:
	return global_position


func get_marker_max_distance() -> float:
	return max_distance


func get_marker_color() -> Color:
	return marker_color


## Marcadores de lugar não são interativos.
func is_marker_interactive() -> bool:
	return false
