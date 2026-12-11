extends Node3D

const PALETTE := preload("res://characters/r217_showcase_materials.gd")
func _ready() -> void:
	PALETTE.apply_to(self)
