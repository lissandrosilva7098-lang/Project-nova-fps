class_name ProgressionSaveSection
extends SaveSection
## Seção `progression` do save: experiência do jogador.
##
## Formato v1: `{ "total_xp": 1234 }`. O nível é derivado da xp
## (`PlayerProgression.level_for_total_xp`), então não pode ficar incoerente.
## Save antigo sem a seção: nível 1. Valor corrompido (texto, negativo,
## tipo errado): nível 1, sem afetar as outras seções.

const SECTION_ID := &"progression"
const SECTION_VERSION := 1
const KEY_TOTAL_XP := "total_xp"
const _TAG := "ProgressionSave"

var progression: PlayerProgression
## Verdadeiro se o último carregamento precisou descartar o valor salvo.
var last_was_corrupt: bool = false


func _init(target: PlayerProgression) -> void:
	progression = target


func get_section_id() -> StringName:
	return SECTION_ID


func get_section_version() -> int:
	return SECTION_VERSION


func capture_state() -> Dictionary:
	return {KEY_TOTAL_XP: progression.get_total_xp()}


func restore_state(data: Dictionary, version: int) -> void:
	var migrated := migrate(data, version)
	var total_xp := SaveValues.to_int(migrated.get(KEY_TOTAL_XP), -1)
	last_was_corrupt = total_xp < 0
	if last_was_corrupt:
		Log.warn(_TAG, "xp salva inválida (%s); voltando ao nível 1." % str(migrated.get(KEY_TOTAL_XP)))
		progression.reset()
		return
	progression.set_total_xp(total_xp)


func reset_to_defaults() -> void:
	last_was_corrupt = false
	progression.reset()


func get_slot_summary() -> Dictionary:
	return {"level": progression.get_level()}


## Ver `InventorySaveSection.migrate`.
static func migrate(data: Dictionary, from_version: int) -> Dictionary:
	if from_version > SECTION_VERSION:
		Log.warn(_TAG, "Progressão salva por versão mais nova (v%d); lendo o compatível." % from_version)
	return data
