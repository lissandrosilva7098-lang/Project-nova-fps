class_name ActivityLaunch
extends RefCounted
## Seleção remota de uma operação, usando as definições e os registros já
## usados pelos terminais físicos. Não cria progresso/recompensa no menu.
const MISSION_PARAM := &"activity_mission"
const INSERTION := &"activity_insertion"
const EARTH := &"earth_frontier"
const COLLECTOR := &"varzea_collector"
const AURORA := &"estacao_aurora"
const COLD_LINES := &"aurora_cold_lines"
const REACTOR_RECOVERY := &"aurora_reactor_recovery"
const COLLECTOR_CALIBRATION := &"collector_calibration"
const COBALTO_ECHO := &"earth_cobalto_echo"
const AURORA_RECORD := &"aurora_sector_recovery"


static func selected_id() -> StringName:
	return StringName(SceneManager.get_scene_param(MISSION_PARAM, &""))


static func supports(mission: MissionDefinition) -> bool:
	if mission == null:
		return false
	var scene := DataRegistry.get_definition(SceneDefinition.CATEGORY, mission.scene_id) as SceneDefinition
	if scene == null:
		return false
	if mission is EarthActivityDefinition:
		return scene.id == EARTH and not (mission as EarthActivityDefinition).cache_pickup
	return scene.kind == SceneDefinition.Kind.MISSION or mission.id in [COLLECTOR_CALIBRATION, COLD_LINES, REACTOR_RECOVERY]


static func block_reason(mission: MissionDefinition) -> String:
	if not supports(mission):
		return "Esta operação não está disponível no painel."
	var saved_claims: Variant = SaveManager.get_section_snapshot(EarthActivitySave.SECTION_ID).get("claimed", [])
	var claimed: Array = saved_claims if saved_claims is Array else []
	if mission is EarthActivityDefinition and (mission as EarthActivityDefinition).one_time and String(mission.id) in claimed:
		return "Esta missão já foi concluída neste perfil."
	if mission.id == COLLECTOR_CALIBRATION:
		if SaveManager.get_section_snapshot(COLLECTOR_CALIBRATION).get("claimed", false):
			return "Esta missão já foi concluída neste perfil."
		if String(COBALTO_ECHO) not in claimed:
			return "Conclua Eco da Várzea para liberar o Coletor."
	if mission.scene_id == AURORA:
		var progress := SaveManager.get_section_snapshot(AURORA_RECORD)
		if mission.id == COLD_LINES:
			if progress.get("diagnostic_claimed", false):
				return "Esta missão já foi concluída neste perfil."
			if not progress.get("claimed", false):
				return "Conclua Pulso de Reserva para liberar Linhas Frias."
		elif progress.get("claimed", false):
			return "Esta missão já foi concluída neste perfil."
	return ""


static func params_for(mission: MissionDefinition) -> Dictionary:
	if mission == null:
		return {}
	var result := {MISSION_PARAM: mission.id}
	if mission.scene_id in [EARTH, AURORA, COLLECTOR]:
		result[&"spawn_id"] = INSERTION
	return result
