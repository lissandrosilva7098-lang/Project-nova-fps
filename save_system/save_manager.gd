extends Node
## Autoload `SaveManager` — salvamento local por slots.
##
## Totalmente offline: os arquivos ficam em `user://saves/` (armazenamento
## privado do aplicativo no Android). Configurações do jogo NÃO ficam aqui;
## pertencem ao `GameSettings` (`user://settings.cfg`).
##
## O conteúdo do save é formado por seções (`SaveSection`) registradas pelos
## sistemas donos dos dados. Para persistir algo novo, crie uma seção e chame
## `register_section()`: o `SaveManager` não precisa ser alterado.
##
## Compatibilidade entre versões do jogo:
## - seções presentes no arquivo mas ainda não registradas são preservadas e
##   regravadas intactas;
## - uma seção registrada depois que o slot foi carregado é restaurada na hora;
## - o formato global é versionado (`SaveMigrations`) e cada seção tem a sua
##   própria versão.

signal slot_saved(slot: int, success: bool)
signal slot_loaded(slot: int, success: bool)
signal slot_deleted(slot: int)

const SAVE_DIRECTORY := "user://saves"
const SLOT_COUNT := 3
const _NO_SLOT := -1
const _TAG := "SaveManager"

## id da seção (StringName) -> SaveSection
var _sections: Dictionary = {}
var _active_slot: int = _NO_SLOT
## Dados brutos do slot ativo: id da seção (String) -> { "version", "data" }.
var _raw_sections: Dictionary = {}


# --- Seções ----------------------------------------------------------------

func register_section(section: SaveSection) -> void:
	var section_id := section.get_section_id()
	if section_id == &"":
		Log.error(_TAG, "Seção de save sem id; registro ignorado.")
		return
	if _sections.has(section_id):
		Log.warn(_TAG, "Seção '%s' registrada novamente; substituindo." % section_id)
	_sections[section_id] = section
	# Slot já carregado: entrega os dados imediatamente à seção recém-chegada.
	var raw_key := String(section_id)
	if _active_slot != _NO_SLOT and _raw_sections.has(raw_key):
		_restore_section(section, _raw_sections[raw_key])


func unregister_section(section_id: StringName) -> void:
	_sections.erase(section_id)


# --- Consulta --------------------------------------------------------------

func is_valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


func get_slot_path(slot: int) -> String:
	return "%s/slot_%d.sav" % [SAVE_DIRECTORY, slot]


## Verdadeiro se existe um save (ou o seu backup) no slot.
func has_slot(slot: int) -> bool:
	if not is_valid_slot(slot):
		return false
	var path := get_slot_path(slot)
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + SaveFileIO.BACKUP_SUFFIX)


## Slot em uso, ou -1 se nenhum jogo foi iniciado/carregado.
func get_active_slot() -> int:
	return _active_slot


## Consulta sem registrar outra seção nem substituir a instância do mundo.
func get_section_snapshot(section_id: StringName) -> Dictionary:
	var live := _sections.get(section_id) as SaveSection
	if live != null:
		return live.capture_state().duplicate(true)
	var entry: Variant = _raw_sections.get(String(section_id), {})
	var stored: Variant = entry.get("data", {}) if entry is Dictionary else {}
	return stored.duplicate(true) if stored is Dictionary else {}


## Cabeçalho do slot (data, versão, resumo) sem carregar o save inteiro.
func get_slot_header(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	return SaveFileIO.read_header(get_slot_path(slot))


## Situação de todos os slots, para telas de seleção.
func list_slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in range(1, SLOT_COUNT + 1):
		result.append({
			"slot": slot,
			"exists": has_slot(slot),
			"header": get_slot_header(slot),
		})
	return result


# --- Operações -------------------------------------------------------------

## Inicia um jogo novo no slot: zera todas as seções e grava.
func create_new_slot(slot: int) -> bool:
	if not is_valid_slot(slot):
		Log.error(_TAG, "Slot inválido: %d" % slot)
		return false
	for section: SaveSection in _sections.values():
		section.reset_to_defaults()
	_raw_sections = {}
	_active_slot = slot
	return save_slot(slot)


func save_active_slot() -> bool:
	if _active_slot == _NO_SLOT:
		Log.warn(_TAG, "Nenhum slot ativo para salvar.")
		return false
	return save_slot(_active_slot)


func save_slot(slot: int) -> bool:
	if not is_valid_slot(slot):
		Log.error(_TAG, "Slot inválido: %d" % slot)
		return false
	# Parte dos dados brutos para preservar seções que esta versão do jogo
	# não conhece.
	var sections_data: Dictionary = _raw_sections.duplicate(true)
	var summary: Dictionary = {}
	for section: SaveSection in _sections.values():
		sections_data[String(section.get_section_id())] = {
			"version": section.get_section_version(),
			"data": section.capture_state(),
		}
		summary.merge(section.get_slot_summary(), true)
	var header := {
		"format_version": SaveMigrations.CURRENT_FORMAT_VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"summary": summary,
	}
	var write_error := SaveFileIO.write_atomic(get_slot_path(slot), header, {"sections": sections_data})
	var success := write_error == OK
	if success:
		_raw_sections = sections_data
		Log.debug(_TAG, "Slot %d salvo." % slot)
	else:
		Log.error(_TAG, "Falha ao salvar o slot %d: %s" % [slot, error_string(write_error)])
	slot_saved.emit(slot, success)
	return success


func load_slot(slot: int) -> bool:
	if not is_valid_slot(slot):
		Log.error(_TAG, "Slot inválido: %d" % slot)
		return false
	var loaded := _read_with_fallback(get_slot_path(slot))
	if not bool(loaded.get("ok", false)):
		Log.error(_TAG, "Falha ao carregar o slot %d: %s" % [slot, str(loaded.get("error", "?"))])
		slot_loaded.emit(slot, false)
		return false
	var header: Dictionary = loaded["header"]
	var body: Dictionary = loaded["body"]
	var migration := SaveMigrations.migrate(body, int(header.get("format_version", 0)))
	if not bool(migration.get("ok", false)):
		Log.error(_TAG, "Slot %d incompatível: %s" % [slot, str(migration.get("error", "?"))])
		slot_loaded.emit(slot, false)
		return false
	var migrated_body: Dictionary = migration["body"]
	var sections_data: Variant = migrated_body.get("sections", {})
	if sections_data is Dictionary:
		_raw_sections = sections_data
	else:
		_raw_sections = {}
	_active_slot = slot
	for section: SaveSection in _sections.values():
		var raw_key := String(section.get_section_id())
		if _raw_sections.has(raw_key):
			_restore_section(section, _raw_sections[raw_key])
		else:
			section.reset_to_defaults()
	Log.info(_TAG, "Slot %d carregado." % slot)
	slot_loaded.emit(slot, true)
	return true


func delete_slot(slot: int) -> bool:
	if not is_valid_slot(slot):
		return false
	var path := get_slot_path(slot)
	for file_path: String in [path, path + SaveFileIO.BACKUP_SUFFIX, path + SaveFileIO.TEMP_SUFFIX]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	if _active_slot == slot:
		_active_slot = _NO_SLOT
		_raw_sections = {}
	slot_deleted.emit(slot)
	return true


# --- Interno ---------------------------------------------------------------

## Tenta o arquivo principal; se estiver ausente ou corrompido, usa o backup.
func _read_with_fallback(path: String) -> Dictionary:
	var primary := SaveFileIO.read(path)
	if bool(primary.get("ok", false)):
		return primary
	var backup := SaveFileIO.read(path + SaveFileIO.BACKUP_SUFFIX)
	if bool(backup.get("ok", false)):
		Log.warn(_TAG, "Save principal inválido (%s); usando o backup." % str(primary.get("error", "?")))
		return backup
	return primary


func _restore_section(section: SaveSection, raw_entry: Variant) -> void:
	if not (raw_entry is Dictionary):
		section.reset_to_defaults()
		return
	var entry: Dictionary = raw_entry
	var data: Variant = entry.get("data", {})
	if not (data is Dictionary):
		section.reset_to_defaults()
		return
	var data_dictionary: Dictionary = data
	section.restore_state(data_dictionary, int(entry.get("version", 1)))
