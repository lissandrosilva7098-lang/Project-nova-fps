class_name GravityDefinition
extends GameDefinition
## A habilidade usa o mesmo registro do Véu, com um slot separado.

const CATEGORY := &"ability"

@export var slot := 2
@export var duration_seconds := 4.0
@export var cooldown_seconds := 25.0
@export var pulse_interval := 0.5
@export var pulse_damage := 9.0
@export var radius := 5.6
@export var cast_range := 18.0
@export var repel_speed := 0.0


func get_category() -> StringName:
	return CATEGORY


func validate() -> PackedStringArray:
	var issues: PackedStringArray = super()
	if slot != 2 or duration_seconds <= 0.0 or cooldown_seconds <= 0.0:
		issues.append("Poço Gravitacional deve ter slot 2, duração e recarga positivas")
	if pulse_interval < 0.12 or pulse_damage < 0.0 or radius <= 0.0 or cast_range <= radius:
		issues.append("Os parâmetros de pulso ou alcance gravitacional são inválidos")
	if not ResourceLoader.exists(icon_path):
		issues.append("Ícone do Poço Gravitacional não encontrado")
	return issues
