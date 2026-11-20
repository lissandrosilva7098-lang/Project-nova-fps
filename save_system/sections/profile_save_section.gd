class_name ProfileSaveSection
extends SaveSection
## Seção de save com os dados básicos do perfil do jogador.
##
## É a primeira seção real do jogo e serve de modelo para as próximas
## (inventário, progressão, missões).

const SECTION_ID := &"profile"
const SECTION_VERSION := 1
const DEFAULT_PROFILE_NAME := "Jogador"

var profile_name: String = DEFAULT_PROFILE_NAME
## Momento de criação do perfil (Unix, segundos).
var created_at_unix: int = 0
## Tempo total em gameplay, em segundos.
var playtime_seconds: float = 0.0
## Último mundo visitado: é para onde "Continuar" leva o jogador.
var current_scene_id: StringName = SceneIds.DEFAULT_WORLD
## Ponto de surgimento dentro do mundo (vazio = padrão da cena).
var spawn_point_id: StringName = &""


func get_section_id() -> StringName:
	return SECTION_ID


func get_section_version() -> int:
	return SECTION_VERSION


func capture_state() -> Dictionary:
	return {
		"profile_name": profile_name,
		"created_at_unix": created_at_unix,
		"playtime_seconds": snappedf(playtime_seconds, 0.01),
		"current_scene_id": String(current_scene_id),
		"spawn_point_id": String(spawn_point_id),
	}


func restore_state(data: Dictionary, _version: int) -> void:
	profile_name = str(data.get("profile_name", DEFAULT_PROFILE_NAME))
	created_at_unix = int(data.get("created_at_unix", 0))
	playtime_seconds = float(data.get("playtime_seconds", 0.0))
	current_scene_id = StringName(str(data.get("current_scene_id", SceneIds.DEFAULT_WORLD)))
	spawn_point_id = StringName(str(data.get("spawn_point_id", "")))


func reset_to_defaults() -> void:
	profile_name = DEFAULT_PROFILE_NAME
	created_at_unix = int(Time.get_unix_time_from_system())
	playtime_seconds = 0.0
	current_scene_id = SceneIds.DEFAULT_WORLD
	spawn_point_id = &""


func get_slot_summary() -> Dictionary:
	return {
		"profile_name": profile_name,
		"playtime_seconds": int(playtime_seconds),
		"scene_id": String(current_scene_id),
	}
