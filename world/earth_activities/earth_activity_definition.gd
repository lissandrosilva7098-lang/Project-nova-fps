class_name EarthActivityDefinition
extends MissionDefinition
## A missão ocorre no mundo atual. Cada registro tem seu próprio terminal físico.

@export var terminal_anchor: StringName = &""
@export var campaign: bool = false
@export var one_time: bool = false
@export var cache_pickup: bool = false


func validate() -> PackedStringArray:
	var problems := super()
	if terminal_anchor == &"" or not GameDefinition.is_valid_id(String(terminal_anchor)):
		problems.append("atividade terrestre sem âncora válida")
	if description.strip_edges().is_empty():
		problems.append("atividade terrestre sem descrição")
	return problems
