extends Node3D
## A luz da oficina não deve consumir uma das luzes de cada malha da praça.
const WORKSHOP_LIGHT_LAYER := 1 << 13


func _enter_tree() -> void:
	for instance: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		instance.layers |= WORKSHOP_LIGHT_LAYER
