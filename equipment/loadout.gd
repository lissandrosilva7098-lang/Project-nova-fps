class_name Loadout
extends RefCounted
## O que o protagonista tem equipado: um item (id) por espaço de `LoadoutSlots`.
##
## Equipar valida: espaço existe, item existe, item é daquele espaço, o
## jogador tem o item (`inventory`) e o nível basta (`progression`). Sem
## inventário/progressão configurados, as duas últimas regras são ignoradas.
##
## Para a gameplay:
## - `get_equipped_weapon_id(slot)` / `get_weapon_ids()` → ids de
##   `WeaponDefinition` para `WeaponController.equip_by_id()`;
## - `get_stat_modifier(stat)` → multiplicador (ver `EquipmentStats`).

signal power_changed(power_id: StringName)

signal equipped_changed(slot: StringName, item_id: StringName)

enum Result { OK, UNKNOWN_SLOT, UNKNOWN_ITEM, WRONG_SLOT, NOT_OWNED, LEVEL_TOO_LOW }

const RESULT_TEXTS := {
	Result.OK: "equipado",
	Result.UNKNOWN_SLOT: "espaço inexistente",
	Result.UNKNOWN_ITEM: "item inexistente",
	Result.WRONG_SLOT: "o item não é deste espaço",
	Result.NOT_OWNED: "o item não está no inventário",
	Result.LEVEL_TOO_LOW: "nível insuficiente",
}

var catalog: ItemCatalog
var inventory: Inventory
var progression: PlayerProgression

## espaço -> id do item (todos os espaços presentes; `&""` = vazio)
var _equipped: Dictionary = {}
const BUILD_COUNT := 2
# Ler e regravar a terceira build histórica sem oferecê-la como espaço ativo.
const _LEGACY_BUILD_COUNT := 3
var saved_builds: Dictionary = {}
var equipped_power: StringName = NovaPower.DEFAULT
## ID de arma de fogo -> [pente, reserva]. Preserva cartuchos ao mudar de área.
var limited_ammo: Dictionary = {}
## Armas equipadas em saves legados antes da mudança de categoria.
var relocated_legacy_weapons: Array[StringName] = []


func _init(item_catalog: ItemCatalog = null, owner_inventory: Inventory = null,
		owner_progression: PlayerProgression = null) -> void:
	catalog = item_catalog if item_catalog != null else ItemCatalog.new()
	inventory = owner_inventory
	progression = owner_progression
	for slot: StringName in LoadoutSlots.ALL:
		_equipped[slot] = &""


static func result_to_text(result: Result) -> String:
	return str(RESULT_TEXTS.get(result, "?"))


## Diz se `item_id` pode ir para `slot` agora (sem equipar).
func check_equip(slot: StringName, item_id: StringName) -> Result:
	if not LoadoutSlots.is_valid_slot(slot):
		return Result.UNKNOWN_SLOT
	var item := catalog.get_item(item_id)
	if item == null:
		return Result.UNKNOWN_ITEM
	if item.slot != slot:
		return Result.WRONG_SLOT
	if inventory != null and not inventory.has_item(item_id):
		return Result.NOT_OWNED
	if progression != null and progression.get_level() < item.required_level:
		return Result.LEVEL_TOO_LOW
	return Result.OK


## Equipa no espaço do próprio item.
func equip(item_id: StringName) -> Result:
	var item := catalog.get_item(item_id)
	if item == null:
		return Result.UNKNOWN_ITEM
	return equip_in_slot(item.slot, item_id)


func equip_in_slot(slot: StringName, item_id: StringName) -> Result:
	var result := check_equip(slot, item_id)
	if result != Result.OK:
		return result
	_set_slot(slot, item_id)
	return Result.OK


## Esvazia o espaço. Devolve `false` se já estava vazio ou não existe.
func unequip(slot: StringName) -> bool:
	if get_equipped(slot) == &"":
		return false
	_set_slot(slot, &"")
	return true


func equip_power(power_id: StringName) -> void:
	var choice := NovaPower.normalize(power_id)
	if choice != equipped_power:
		equipped_power = choice
		power_changed.emit(choice)


func clear() -> void:
	equip_power(NovaPower.DEFAULT)
	saved_builds.clear()
	limited_ammo.clear()
	relocated_legacy_weapons.clear()
	for slot: StringName in LoadoutSlots.ALL:
		_set_slot(slot, &"")


## Coloca o id sem validar (carregar save e kit inicial). Ids de espaços
## inexistentes são ignorados. Quem chama confere a coerência depois.
func set_slot_unchecked(slot: StringName, item_id: StringName) -> void:
	if LoadoutSlots.is_valid_slot(slot):
		_set_slot(slot, item_id)


func get_equipped(slot: StringName) -> StringName:
	return _equipped.get(slot, &"")


func get_equipped_item(slot: StringName) -> ItemDefinition:
	return catalog.get_item(get_equipped(slot))


## Cópia de espaço -> id.
func get_equipped_items() -> Dictionary:
	return _equipped.duplicate()


func is_equipped(item_id: StringName) -> bool:
	return item_id != &"" and _equipped.values().has(item_id)


## Id da `WeaponDefinition` equipada no espaço de arma (`&""` se vazio).
func get_equipped_weapon_id(slot: StringName) -> StringName:
	if not LoadoutSlots.is_weapon_slot(slot):
		return &""
	var item := get_equipped_item(slot)
	return item.weapon_id if item != null else &""


## Ids das armas na ordem da troca: [cinética, energia, glaive] (`&""` = vazio).
func get_weapon_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		result.append(get_equipped_weapon_id(slot))
	return result


## Pontos brutos do atributo somando o equipado (sem teto).
func get_stat_points(stat: StringName) -> int:
	var total := 0
	for slot: StringName in LoadoutSlots.ALL:
		var item := get_equipped_item(slot)
		if item != null:
			total += item.get_stat_points(stat)
	return total


## atributo -> pontos, para todos os atributos.
func get_stat_totals() -> Dictionary:
	var totals := {}
	for stat: StringName in EquipmentStats.ALL:
		totals[stat] = get_stat_points(stat)
	return totals


## Multiplicador do atributo (1,0 = neutro). Ver `EquipmentStats`.
func get_stat_modifier(stat: StringName) -> float:
	return EquipmentStats.modifier_for_points(stat, get_stat_points(stat))


const _WEAPONS_ONLY_KEY := "_weapons_only"


static func weapons_from_build(snapshot: Dictionary) -> Dictionary:
	var weapons := {}
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		var key := String(slot)
		if snapshot.has(key):
			weapons[key] = snapshot[key]
	return weapons


func save_build(index: int, weapons_only: bool = false) -> void:
	if index < 0 or index >= BUILD_COUNT:
		return
	var key := str(index)
	var current := to_save_data()
	current["power"] = String(equipped_power)
	if not weapons_only:
		saved_builds[key] = current
		return
	# Preserve legacy armor data when replacing a saved weapons configuration.
	var snapshot := weapons_from_build(current)
	snapshot["power"] = current["power"]
	var previous: Dictionary = saved_builds.get(key, {})
	for slot: StringName in LoadoutSlots.ARMOR_SLOTS:
		if previous.has(String(slot)):
			snapshot[String(slot)] = previous[String(slot)]
	snapshot[_WEAPONS_ONLY_KEY] = true
	saved_builds[key] = snapshot


func apply_build(index: int, weapons_only: bool = false) -> Result:
	if index < 0 or index >= BUILD_COUNT:
		return Result.UNKNOWN_ITEM
	var key := str(index)
	if not saved_builds.has(key):
		return Result.UNKNOWN_ITEM
	var slots: Dictionary = saved_builds[key]
	if not slots.has(String(LoadoutSlots.KINETIC)):
		return Result.UNKNOWN_ITEM
	var plan := LoadoutSlots.WEAPON_SLOTS if weapons_only or slots.get(_WEAPONS_ONLY_KEY, false) == true else LoadoutSlots.ALL
	# Validate every selected slot before emitting any equipment changes.
	for slot: StringName in plan:
		if slots.has(String(slot)):
			var result := check_equip(slot, SaveValues.to_id(slots[String(slot)]))
			if result != Result.OK:
				return result
	for slot: StringName in plan:
		_set_slot(slot, SaveValues.to_id(slots.get(String(slot), "")))
	if slots.has("power"):
		equip_power(SaveValues.to_id(slots["power"]))
	return Result.OK


func restore_builds(value: Variant) -> void:
	saved_builds.clear()
	if not value is Dictionary:
		return
	for i in _LEGACY_BUILD_COUNT:
		var saved: Variant = value.get(str(i))
		if not saved is Dictionary:
			continue
		var clean := {}
		for slot: StringName in LoadoutSlots.ALL:
			var id := SaveValues.to_id(saved.get(String(slot)))
			if id != &"":
				clean[String(slot)] = String(id)
		var primary_key := String(LoadoutSlots.KINETIC)
		var was_build := clean.has(primary_key)
		clean = remap_old_weapon_slots(clean)
		if was_build and not clean.has(primary_key):
			# O padrão já pertence ao kit inicial. A reconciliação do save
			# mantém esse fallback se a velha cinética virou secundária.
			var starter := catalog.get_item(WeaponController.DEFAULT_WEAPON_ID)
			if starter != null and starter.slot == LoadoutSlots.KINETIC:
				clean[primary_key] = String(starter.id)
		if clean.has(primary_key):
			if saved.has("power"):
				clean["power"] = String(NovaPower.normalize(SaveValues.to_id(saved["power"])))
			if saved.get(_WEAPONS_ONLY_KEY, false) == true:
				clean[_WEAPONS_ONLY_KEY] = true
			saved_builds[str(i)] = clean


# --- Save ----------------------------------------------------------------------

## { "espaço": "id", ... } só com os espaços ocupados.
func to_save_data() -> Dictionary:
	var data := {}
	for slot: StringName in LoadoutSlots.ALL:
		var item_id := get_equipped(slot)
		if item_id != &"":
			data[String(slot)] = String(item_id)
	return data


## Restaura de `to_save_data()` sem validar regras de jogo (ver
## `PlayerDataService.reconcile`). Valores malformados viram espaço vazio.
## Não emite sinais. Devolve quantos valores foram descartados.
func load_save_data(data: Variant) -> int:
	relocated_legacy_weapons.clear()
	for slot: StringName in LoadoutSlots.ALL:
		_equipped[slot] = &""
	if not (data is Dictionary):
		return 0 if data == null else 1
	var discarded := 0
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		var legacy_item := catalog.get_item(SaveValues.to_id(data.get(String(slot))))
		if legacy_item != null and legacy_item.is_weapon() and legacy_item.slot != slot:
			relocated_legacy_weapons.append(legacy_item.id)
	var source := remap_old_weapon_slots(data)
	for key: Variant in source.keys():
		var slot := SaveValues.to_id(key)
		var item_id := SaveValues.to_id(source[key])
		if not LoadoutSlots.is_valid_slot(slot) or item_id == &"":
			discarded += 1
			continue
		_equipped[slot] = item_id
	return discarded


## Os mesmos IDs continuam nos saves. Só remapeamos armas de slots movidos.
## Quando duas armas disputam o mesmo slot, mantém a que já servia nesse slot;
## a outra continua no inventário.
func remap_old_weapon_slots(source: Dictionary) -> Dictionary:
	var result := source.duplicate()
	var misplaced: Array[ItemDefinition] = []
	for slot: StringName in LoadoutSlots.WEAPON_SLOTS:
		var key := String(slot)
		var item := catalog.get_item(SaveValues.to_id(source.get(key)))
		if item != null and item.is_weapon() and item.slot != slot:
			result.erase(key)
			misplaced.append(item)
	for item in misplaced:
		var key := String(item.slot)
		if not result.has(key):
			result[key] = String(item.id)
	return result


func _set_slot(slot: StringName, item_id: StringName) -> void:
	if _equipped.get(slot, &"") == item_id:
		return
	_equipped[slot] = item_id
	equipped_changed.emit(slot, item_id)
