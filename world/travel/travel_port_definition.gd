class_name TravelPortDefinition
extends GameDefinition
## One real, registered world and the spawn reached from its flight pad.
const CATEGORY := &"travel_port"

@export var scene_id: StringName
@export var spawn_id: StringName
@export var region: String
@export var map_point := Vector2(0.5, 0.5)
@export var tint := Color("#61cee3")
@export var surface_tint := Color("#173b42")

func get_category() -> StringName:
	return CATEGORY

func validate() -> PackedStringArray:
	var problems := super()
	if scene_id.is_empty() or spawn_id.is_empty():
		problems.append("Destino sem cena ou ponto de pouso.")
	return problems
