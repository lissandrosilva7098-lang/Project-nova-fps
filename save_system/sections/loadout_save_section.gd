class_name LoadoutSaveSection
extends SaveSection
## Seção `loadout` do save: o item equipado em cada espaço.
##
## Formato v1: `{ "slots": { "kinetic": "nemesis_vortex", "helmet": "vigil_helmet", ... } }`
## (só espaços ocupados). Ao carregar não se validam regras de jogo; o
## `PlayerData` reconcilia depois que todas as seções chegam (item que não
## existe mais sai, item fora do inventário volta para ele, nível baixo
## desequipa). Save antigo sem a seção ou seção corrompida: loadout inicial.

const SECTION_ID := &"loadout"
const SECTION_VERSION := 2
const KEY_SLOTS := "slots"
const _TAG := "LoadoutSave"

var loadout: Loadout
## Valores descartados no último carregamento (0 = save íntegro).
var last_discarded: int = 0
var _apply_defaults: Callable


## `apply_defaults` substitui o padrão (tudo vazio): deve esvaziar os espaços
## e equipar o loadout inicial.
func _init(target: Loadout, apply_defaults: Callable = Callable()) -> void:
	loadout = target
	_apply_defaults = apply_defaults


func get_section_id() -> StringName:
	return SECTION_ID


func get_section_version() -> int:
	return SECTION_VERSION


func capture_state() -> Dictionary:
	return {KEY_SLOTS: loadout.to_save_data(), "builds": loadout.saved_builds.duplicate(true),
		"ammo": loadout.limited_ammo.duplicate(true), "power": String(loadout.equipped_power)}


func restore_state(data: Dictionary, version: int) -> void:
	var migrated := migrate(data, version)
	var slots: Variant = migrated.get(KEY_SLOTS)
	if not (slots is Dictionary):
		Log.warn(_TAG, "Seção de loadout sem espaços; usando o loadout inicial.")
		reset_to_defaults()
		last_discarded = 1
		return
	last_discarded = loadout.load_save_data(slots)
	loadout.restore_builds(migrated.get("builds"))
	loadout.equip_power(SaveValues.to_id(migrated.get("power")))
	_restore_ammo(migrated.get("ammo"))
	if last_discarded > 0:
		Log.warn(_TAG, "%d valor(es) inválido(s) descartado(s) do loadout." % last_discarded)


func _restore_ammo(value: Variant) -> void:
	loadout.limited_ammo.clear()
	if not value is Dictionary:
		return
	for key: Variant in value:
		var weapon_id := SaveValues.to_id(key)
		var gun := DataRegistry.get_definition(WeaponDefinition.CATEGORY, weapon_id) as WeaponDefinition
		var counts: Variant = value[key]
		if gun == null or gun.is_melee() or gun.has_unlimited_reserve() or not counts is Array or counts.size() != 2:
			continue
		loadout.limited_ammo[gun.id] = [clampi(SaveValues.to_int(counts[0], 0), 0, gun.magazine_size),
			clampi(SaveValues.to_int(counts[1], 0), 0, gun.reserve_ammo)]


func reset_to_defaults() -> void:
	last_discarded = 0
	if _apply_defaults.is_valid():
		_apply_defaults.call()
	else:
		loadout.clear()


## Ver `InventorySaveSection.migrate`.
static func migrate(data: Dictionary, from_version: int) -> Dictionary:
	if from_version > SECTION_VERSION:
		Log.warn(_TAG, "Loadout salvo por versão mais nova (v%d); lendo o compatível." % from_version)
	return data
