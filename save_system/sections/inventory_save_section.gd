class_name InventorySaveSection
extends SaveSection
## Seção `inventory` do save: os itens do jogador (ids e quantidades).
##
## Formato v1: `{ "items": [{ "id": "vigil_helmet", "amount": 1 }, ...] }`.
## - Save antigo sem a seção: o `SaveManager` chama `reset_to_defaults()`
##   (kit inicial).
## - Seção corrompida (sem lista de itens): kit inicial; entradas malformadas
##   são descartadas uma a uma e as boas ficam. As outras seções não são
##   afetadas.
## - Ids desconhecidos são preservados (ver `Inventory`).

const SECTION_ID := &"inventory"
const SECTION_VERSION := 1
const KEY_ITEMS := "items"
const _TAG := "InventorySave"

var inventory: Inventory
## Entradas descartadas no último carregamento (0 = save íntegro).
var last_discarded: int = 0
var _apply_defaults: Callable


## `apply_defaults` substitui o padrão (inventário vazio): deve esvaziar e
## preencher o kit inicial.
func _init(target: Inventory, apply_defaults: Callable = Callable()) -> void:
	inventory = target
	_apply_defaults = apply_defaults


func get_section_id() -> StringName:
	return SECTION_ID


func get_section_version() -> int:
	return SECTION_VERSION


func capture_state() -> Dictionary:
	return {KEY_ITEMS: inventory.to_save_data()}


func restore_state(data: Dictionary, version: int) -> void:
	var migrated := migrate(data, version)
	var items: Variant = migrated.get(KEY_ITEMS)
	if not (items is Array):
		Log.warn(_TAG, "Seção de inventário sem lista de itens; usando o kit inicial.")
		reset_to_defaults()
		last_discarded = 1
		return
	last_discarded = inventory.load_save_data(items)
	if last_discarded > 0:
		Log.warn(_TAG, "%d entrada(s) inválida(s) descartada(s) do inventário." % last_discarded)


func reset_to_defaults() -> void:
	last_discarded = 0
	if _apply_defaults.is_valid():
		_apply_defaults.call()
	else:
		inventory.clear()


func get_slot_summary() -> Dictionary:
	return {"item_count": inventory.get_entry_count()}


## Leva dados da versão `from_version` à atual. Versões futuras acrescentam
## passos aqui (v1 é a primeira). Dados de versão mais nova são lidos como v1
## no que for compatível.
static func migrate(data: Dictionary, from_version: int) -> Dictionary:
	if from_version > SECTION_VERSION:
		Log.warn(_TAG, "Inventário salvo por versão mais nova (v%d); lendo o compatível." % from_version)
	return data
