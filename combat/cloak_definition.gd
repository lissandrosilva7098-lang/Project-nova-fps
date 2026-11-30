class_name CloakDefinition
extends GameDefinition

const CATEGORY := &"ability"

@export var cooldown_seconds := 30.0
@export var duration_seconds := 10.0
@export var slot := 1

func get_category() -> StringName:
	return CATEGORY
