class_name SpawnPoint
extends Marker3D
## Ponto de surgimento do jogador dentro de um mundo.
##
## O `spawn_id` é o que o save e as trocas de cena usam para escolher onde
## o jogador aparece. Um mundo precisa de pelo menos um ponto com
## `is_default = true`.

@export var spawn_id: StringName = &"default"
@export var is_default: bool = false


func _ready() -> void:
	add_to_group(&"spawn_points")
