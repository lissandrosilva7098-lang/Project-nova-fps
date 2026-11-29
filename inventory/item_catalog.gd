class_name ItemCatalog
extends RefCounted
## Visão do catálogo de itens, raridades e tabelas de drop.
##
## No jogo é preenchido a partir do `DataRegistry` (`load_from_registry`).
## Testes podem montar um catálogo próprio com `add_definition()` sem tocar
## no registro global. Listas devolvidas são ordenadas por id (raridades por
## `tier`): a ordem é estável, o que deixa o loot determinístico por semente.

## id -> ItemDefinition
var _items: Dictionary = {}
## id -> RarityDefinition
var _rarities: Dictionary = {}
## id -> LootTable
var _loot_tables: Dictionary = {}
var _sorted_item_ids: Array[StringName] = []
var _sorted_rarity_ids: Array[StringName] = []


static func from_registry() -> ItemCatalog:
	var catalog := ItemCatalog.new()
	catalog.load_from_registry()
	return catalog


## (Re)carrega tudo do `DataRegistry`.
func load_from_registry() -> void:
	clear()
	for category: StringName in [ItemDefinition.CATEGORY, RarityDefinition.CATEGORY, LootTable.CATEGORY]:
		for definition: GameDefinition in DataRegistry.get_all(category):
			add_definition(definition)


func clear() -> void:
	_items.clear()
	_rarities.clear()
	_loot_tables.clear()
	_sorted_item_ids.clear()
	_sorted_rarity_ids.clear()


## Acrescenta um item, uma raridade ou uma tabela. Devolve `false` se o tipo
## não for do catálogo ou o id estiver vazio.
func add_definition(definition: GameDefinition) -> bool:
	if definition == null or definition.id == &"":
		return false
	if definition is ItemDefinition:
		_items[definition.id] = definition
		_sorted_item_ids = _sorted_keys(_items)
	elif definition is RarityDefinition:
		_rarities[definition.id] = definition
		_sort_rarities()
	elif definition is LootTable:
		_loot_tables[definition.id] = definition
	else:
		return false
	return true


func get_item(item_id: StringName) -> ItemDefinition:
	return _items.get(item_id) as ItemDefinition


func has_item(item_id: StringName) -> bool:
	return _items.has(item_id)


func get_rarity(rarity_id: StringName) -> RarityDefinition:
	return _rarities.get(rarity_id) as RarityDefinition


func get_loot_table(table_id: StringName) -> LootTable:
	return _loot_tables.get(table_id) as LootTable


## Raridade do item (`&""` se o item não existir).
func get_item_rarity(item_id: StringName) -> StringName:
	var item := get_item(item_id)
	return item.rarity if item != null else &""


## Cor da raridade (cinza neutro se ela não existir).
func get_rarity_color(rarity_id: StringName) -> Color:
	var rarity := get_rarity(rarity_id)
	return rarity.color if rarity != null else Color(0.8, 0.8, 0.8, 1.0)


func get_item_ids() -> Array[StringName]:
	return _sorted_item_ids.duplicate()


## Raridades da mais comum para a mais rara.
func get_rarity_ids() -> Array[StringName]:
	return _sorted_rarity_ids.duplicate()


func get_items_for_slot(slot: StringName) -> Array[ItemDefinition]:
	var result: Array[ItemDefinition] = []
	for item_id: StringName in _sorted_item_ids:
		var item: ItemDefinition = _items[item_id]
		if item.slot == slot:
			result.append(item)
	return result


func get_item_count() -> int:
	return _items.size()


## Regras que cruzam definições (o `validate()` de cada uma não enxerga as
## outras): raridade existente, soma de atributos da armadura dentro da faixa
## da raridade, arma existente no catálogo de armas e itens das tabelas.
func validate_all() -> PackedStringArray:
	var problems := PackedStringArray()
	for item_id: StringName in _sorted_item_ids:
		var item: ItemDefinition = _items[item_id]
		for problem: String in item.validate():
			problems.append("%s: %s" % [item_id, problem])
		var rarity := get_rarity(item.rarity)
		if rarity == null:
			problems.append("%s: raridade '%s' não existe" % [item_id, item.rarity])
		elif item.is_armor() and not rarity.is_stat_total_in_range(item.get_stat_total()):
			problems.append("%s: soma de atributos %d fora da faixa %d..%d de '%s'" % [
				item_id, item.get_stat_total(), rarity.stat_total_min, rarity.stat_total_max, rarity.id])
		if item.is_weapon() and not item.has_tag(ItemDefinition.TAG_PENDING_WEAPON):
			if not DataRegistry.has_definition(WeaponDefinition.CATEGORY, item.weapon_id):
				problems.append("%s: arma '%s' não existe" % [item_id, item.weapon_id])
	for table_id: StringName in _sorted_keys(_loot_tables):
		var table: LootTable = _loot_tables[table_id]
		for problem: String in table.validate():
			problems.append("%s: %s" % [table_id, problem])
		for item_id: StringName in table.item_pool + table.guaranteed_items:
			if not has_item(item_id):
				problems.append("%s: item '%s' não existe" % [table_id, item_id])
		if table.fallback_item_id != &"" and not has_item(table.fallback_item_id):
			problems.append("%s: material '%s' não existe" % [table_id, table.fallback_item_id])
		for rarity_id: StringName in table.rarity_weights.keys():
			if get_rarity(rarity_id) == null:
				problems.append("%s: raridade '%s' não existe" % [table_id, rarity_id])
	return problems


func _sort_rarities() -> void:
	_sorted_rarity_ids = _sorted_keys(_rarities)
	_sorted_rarity_ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var tier_a: int = (_rarities[a] as RarityDefinition).tier
		var tier_b: int = (_rarities[b] as RarityDefinition).tier
		return tier_a < tier_b if tier_a != tier_b else String(a) < String(b))


static func _sorted_keys(source: Dictionary) -> Array[StringName]:
	var keys: Array[StringName] = []
	for key: StringName in source.keys():
		keys.append(key)
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return keys
