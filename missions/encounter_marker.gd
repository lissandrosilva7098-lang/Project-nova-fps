class_name EncounterMarker
extends Marker3D
## Ponto de surgimento de inimigos de um encontro de missão.
##
## Fica como filho de um `EncounterSpawner`. `group_id` liga o marcador às ondas
## (`WaveDefinition.marker_group`): várias ondas podem usar o mesmo grupo e o
## spawner reveza entre os marcadores dele.

const GROUP := &"encounter_markers"

@export var group_id: StringName = &""


func _ready() -> void:
	add_to_group(GROUP)
