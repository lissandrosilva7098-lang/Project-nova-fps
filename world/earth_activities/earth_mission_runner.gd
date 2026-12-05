class_name EarthMissionRunner
extends MissionRunner
## Uma morte fora do encontro local não conta para a patrulha terrestre.

func _on_enemy_defeated(_enemy_id: StringName, _position: Vector3, _is_boss: bool) -> void:
	pass


func _on_enemy_killed(_enemy_id: StringName) -> void:
	pass


func _on_encounter_enemy_defeated(enemy: Node, run_id: StringName, wave: WaveDefinition) -> void:
	if run_id != get_run_id() or not is_running():
		return
	if get_current_objective() != null and get_current_objective().type == ObjectiveDefinition.Type.KILL_COUNT:
		var actor := enemy as Enemy
		if actor != null:
			_register_kill(actor.enemy_id, false)
	else:
		super(enemy, run_id, wave)
