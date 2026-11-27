class_name MissionDefinition
extends GameDefinition
## Definição de uma missão (assalto, patrulha, encontro) orientada a dados.
##
## Uma missão nova é um `.tres` em `res://resources/definitions/missions/` com a
## lista ORDENADA de `ObjectiveDefinition`s (cada um com as suas ondas). A cena
## da missão (`scene_id`, uma `SceneDefinition` de tipo MISSION) contém um
## `MissionRunner` com o mesmo `id`, os gatilhos, dispositivos, marcadores e
## sinalizações que os objetivos citam. Ver `docs/ESPECIFICACOES/missoes.md`.
##
## Recompensas: `get_rewards()` devolve `{"xp": int, "items": Array[StringName]}`,
## o formato do sinal `EventBus.mission_completed` (contrato da Fase 3).

const CATEGORY := &"mission"

## `SceneDefinition` que carrega a missão (o menu/hub chama `SceneManager.change_scene(scene_id)`).
@export var scene_id: StringName = &""
## Para onde o painel de resultado leva o jogador ao terminar (vazio = menu principal).
@export var return_scene_id: StringName = &""
@export_range(1, 100, 1) var recommended_level: int = 1
## Objetivos, em ordem.
@export var objectives: Array[ObjectiveDefinition] = []
@export_range(0, 1000000, 1) var reward_xp: int = 0
## Ids de `ItemDefinition` entregues ao concluir.
@export var reward_items: Array[StringName] = []
## Limite de inimigos vivos ao mesmo tempo (custo no celular).
@export_range(1, 24, 1) var max_alive_enemies: int = 6
## Pausa entre um objetivo concluído e o próximo (ritmo e leitura do HUD).
@export_range(0.0, 10.0, 0.1) var objective_transition_seconds: float = 2.0


func get_category() -> StringName:
	return CATEGORY


func get_objective_count() -> int:
	return objectives.size()


func get_objective(index: int) -> ObjectiveDefinition:
	if index < 0 or index >= objectives.size():
		return null
	return objectives[index]


## Recompensas no formato do contrato: `{"xp": int, "items": Array[StringName]}`.
func get_rewards() -> Dictionary:
	var items: Array[StringName] = reward_items.duplicate()
	return {"xp": reward_xp, "items": items}


## Todos os ids de inimigo que as ondas citam (ligadas ou não).
func get_referenced_enemy_ids(enabled_only: bool = false) -> Array[StringName]:
	var result: Array[StringName] = []
	for objective: ObjectiveDefinition in objectives:
		if objective == null:
			continue
		for wave: WaveDefinition in objective.waves:
			if wave == null or (enabled_only and not wave.enabled):
				continue
			if not result.has(wave.enemy_id):
				result.append(wave.enemy_id)
	return result


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if display_name.strip_edges().is_empty():
		problems.append("missão sem nome")
	if scene_id == &"":
		problems.append("missão sem scene_id")
	elif not GameDefinition.is_valid_id(String(scene_id)):
		problems.append("scene_id inválido '%s'" % scene_id)
	if objectives.is_empty():
		problems.append("missão sem objetivos")
	for index in objectives.size():
		var objective := objectives[index]
		if objective == null:
			problems.append("objetivo %d vazio" % index)
			continue
		for problem: String in objective.validate():
			problems.append("objetivo %d: %s" % [index, problem])
	for item_id: StringName in reward_items:
		if not GameDefinition.is_valid_id(String(item_id)):
			problems.append("item de recompensa inválido '%s'" % item_id)
	return problems
